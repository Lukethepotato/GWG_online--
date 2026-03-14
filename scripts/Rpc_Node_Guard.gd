## rpc_node_guard.gd
## Autoload as "RPCNodeGuard" (Project > Project Settings > Autoload)
##
## Solves the problem: "I want to RPC a peer, but I don't know if they have
## that node in their scene tree yet."
##
## HOW IT ACTUALLY WORKS
## ─────────────────────
## Godot has no remote scene-tree query API.  The only reliable solution is for
## each peer to self-report when a node enters/exits their tree.  This script
## provides two sides of that contract:
##
##   SENDER  side: safe_rpc / safe_rpc_async / safe_rpc_all
##     Checks the local registry before sending.  If the peer hasn't reported
##     the node yet, queues the call and retries until it does (or times out).
##
##   RECEIVER side: notify_node_ready / notify_node_removed
##     Call these from _ready() / _exit_tree() on any node that may be the
##     target of RPCs.  They broadcast the node's path to all peers so the
##     sender side can update its registry.
##
## QUICK SETUP
## ───────────
## 1. Autoload this script as "RPCNodeGuard".
## 2. In every node that is an RPC target, add:
##
##       func _ready() -> void:
##           RPCNodeGuard.notify_node_ready(self)
##
##       func _exit_tree() -> void:
##           RPCNodeGuard.notify_node_removed(self)
##
## 3. Send RPCs through the guard instead of directly:
##
##       RPCNodeGuard.safe_rpc(peer_id, $Player, "take_damage", [25], 5.0)
##       var ok = await RPCNodeGuard.safe_rpc_async(peer_id, $Player, "take_damage", [25], 5.0)

extends Node

# peer_id (int) -> Dictionary{ path_string: true } for all nodes that peer has reported ready
var _peer_registry : Dictionary = {}

# ---------------------------------------------------------------------------
# Internal pending-call record
# ---------------------------------------------------------------------------
class _PendingRPC:
	var peer_id    : int
	var node_path  : String
	var method     : String
	var args       : Array
	var timeout    : float
	var elapsed    : float = 0.0
	var resolve    : Callable

	func _init(p_id, p_path, p_method, p_args, p_timeout, p_resolve):
		peer_id   = p_id
		node_path = p_path
		method    = p_method
		args      = p_args
		timeout   = p_timeout
		resolve   = p_resolve

var _pending : Array[_PendingRPC] = []
var _signal_counter := 0

# ---------------------------------------------------------------------------
# RECEIVER SIDE – call these from your nodes
# ---------------------------------------------------------------------------

## Call from _ready() on any node that can be an RPC target.
## Tells all connected peers "I now have this node in my tree."
func notify_node_ready(node: Node) -> void:
	if not node.is_inside_tree():
		push_warning("[RPCNodeGuard] notify_node_ready called before node is in tree: %s" % node.name)
		return
	_register_node_ready.rpc(str(node.get_path()))


## Call from _exit_tree() on any node that can be an RPC target.
## Tells all connected peers "I no longer have this node."
func notify_node_removed(node: Node) -> void:
	# get_path() is still valid during _exit_tree
	_register_node_removed.rpc(str(node.get_path()))


# ---------------------------------------------------------------------------
# RPCs that maintain the registry (called on ALL peers including self)
# ---------------------------------------------------------------------------

@rpc("any_peer", "reliable", "call_local")
func _register_node_ready(path: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	# get_remote_sender_id() returns 0 when called locally via call_local.
	# Record it under our own peer id in that case.
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if not _peer_registry.has(sender):
		_peer_registry[sender] = {}
	_peer_registry[sender][path] = true


@rpc("any_peer", "reliable", "call_local")
func _register_node_removed(path: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if _peer_registry.has(sender):
		_peer_registry[sender].erase(path)


# ---------------------------------------------------------------------------
# PUBLIC API – SENDER SIDE
# ---------------------------------------------------------------------------

## Fire-and-forget safe RPC.  Queues the call until the peer reports the node
## as ready, then sends it.  Drops after [param timeout_sec] seconds (pass <= 0
## to wait indefinitely).
func safe_rpc(
		peer_id     : int,
		node        : Node,
		method      : String,
		args        : Array = [],
		timeout_sec : float = 5.0
) -> void:
	safe_rpc_async(peer_id, node, method, args, timeout_sec)


## Awaitable version — returns true if sent, false if timed out / dropped.
##
##   var ok = await RPCNodeGuard.safe_rpc_async(peer_id, $Player, "heal", [50], 3.0)
func safe_rpc_async(
		peer_id     : int,
		node        : Node,
		method      : String,
		args        : Array = [],
		timeout_sec : float = 5.0
) -> bool:
	if not node.is_inside_tree():
		push_warning("[RPCNodeGuard] Node is not in the local tree — cannot send RPC.")
		return false

	var path := str(node.get_path())

	# Fast path: peer already has the node.
	if _peer_has_node(peer_id, path):
		_dispatch(peer_id, node, method, args)
		return true

	# Queue and await a one-shot signal.
	var sig := _unique_signal()
	add_user_signal(sig, [{"name": "ok", "type": TYPE_BOOL}])

	var resolved := false
	var rec := _PendingRPC.new(
		peer_id, path, method, args, timeout_sec,
		func(ok: bool):
			if not resolved:
				resolved = true
				emit_signal(sig, ok)
	)
	rec.set_meta("node_ref", node)
	_pending.append(rec)

	var result: Array = await self[sig]
	remove_user_signal(sig)
	return result[0]


## Broadcast to all currently connected peers, queuing for each one that isn't
## ready yet.
func safe_rpc_all(
		node        : Node,
		method      : String,
		args        : Array = [],
		timeout_sec : float = 5.0
) -> void:
	for pid in multiplayer.get_peers():
		safe_rpc(pid, node, method, args, timeout_sec)
		
func safe_rpc_all_async(
		node        : Node,
		method      : String,
		args        : Array = [],
		timeout_sec : float = 5.0
) -> bool:
	var peers := multiplayer.get_peers()
	if peers.is_empty():
		return false

	var total := peers.size()
	var completed := 0
	var all_ok := true

	for pid in peers:
		_safe_rpc_single.call_deferred(pid, node, method, args, timeout_sec, func(ok: bool):
			if not ok:
				all_ok = false
			completed += 1
		)

	# Wait until all callbacks have fired
	while completed < total:
		await get_tree().process_frame

	return all_ok
	
func _safe_rpc_single(peer_id: int, node: Node, method: String, args: Array, timeout_sec: float, on_done: Callable) -> void:
	var ok = await safe_rpc_async(peer_id, node, method, args, timeout_sec)
	on_done.call(ok)



## Check the registry directly — useful for conditional logic before sending.
##
##   if RPCNodeGuard.peer_has_node(peer_id, $HUD):
##       $HUD.rpc_id(peer_id, "show_message", ["hello"])
func peer_has_node(peer_id: int, node: Node) -> bool:
	if not node.is_inside_tree():
		return false
	return _peer_has_node(peer_id, str(node.get_path()))


# ---------------------------------------------------------------------------
# PROCESS – retry queued RPCs every frame
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _pending.is_empty():
		return

	var still_pending: Array[_PendingRPC] = []

	for rec in _pending:
		var node: Node = rec.get_meta("node_ref") if rec.has_meta("node_ref") else null

		# Node was freed while waiting.
		if not is_instance_valid(node):
			push_warning("[RPCNodeGuard] Node was freed before peer was ready — dropping RPC '%s'." % rec.method)
			rec.resolve.call(false)
			continue

		# Peer disconnected.
		if rec.peer_id not in multiplayer.get_peers():
			push_warning("[RPCNodeGuard] Peer %d disconnected — dropping RPC '%s'." % [rec.peer_id, rec.method])
			rec.resolve.call(false)
			continue

		# Peer now has the node!
		if _peer_has_node(rec.peer_id, rec.node_path):
			_dispatch(rec.peer_id, node, rec.method, rec.args)
			rec.resolve.call(true)
			continue

		# Check timeout.
		if rec.timeout > 0.0:
			rec.elapsed += delta
			if rec.elapsed >= rec.timeout:
				push_warning(
					"[RPCNodeGuard] Timed out (%.1fs) — dropping RPC '%s' to peer %d node '%s'."
					% [rec.timeout, rec.method, rec.peer_id, rec.node_path]
				)
				rec.resolve.call(false)
				continue

		still_pending.append(rec)

	_pending = still_pending


# ---------------------------------------------------------------------------
# Clean up registry when a peer disconnects
# ---------------------------------------------------------------------------
func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


func _on_peer_disconnected(peer_id: int) -> void:
	_peer_registry.erase(peer_id)


# ---------------------------------------------------------------------------
# PRIVATE HELPERS
# ---------------------------------------------------------------------------
func _peer_has_node(peer_id: int, path: String) -> bool:
	return _peer_registry.get(peer_id, {}).has(path)


func _dispatch(peer_id: int, node: Node, method: String, args: Array) -> void:
	node.rpc_id(peer_id, method, args)


func _unique_signal() -> String:
	_signal_counter += 1
	return "_rpc_guard_sig_%d" % _signal_counter
