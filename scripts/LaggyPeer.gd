# LaggyPeer.gd
# Wraps a real peer (ENet or Steam) and fakes lag + packet loss.
# Turned on with NetworkAutoload.use_laggy_peer; lag/drop are read live from NetworkAutoload.
class_name LaggyPeer
extends MultiplayerPeerExtension

var inner: MultiplayerPeer
var _queue: Array = []  # [release_ms, data, peer, channel, mode]

# Bandwidth stats, written once a second to user://net_log_<peer id>.csv
# (payload bytes only, ENet/UDP headers not counted). GameAutoload.copy_net_log_to_key_board()
# merges every instance's file, so on ENet (all instances on one PC) you get one log for everyone.
var _up_bytes := 0
var _up_pkts := 0
var _down_bytes := 0
var _down_pkts := 0
var _dropped := 0
var _last_write_ms := 0
var _target := 0      # who the next outgoing packet goes to (0 = everyone)
var _peer_count := 0  # connected peers, so a broadcast counts once per receiver
var _log: FileAccess = null

func _init(p: MultiplayerPeer) -> void:
	inner = p
	inner.peer_connected.connect(_on_inner_connected)
	inner.peer_disconnected.connect(_on_inner_disconnected)
	_get_log() # open now so the host clears old logs before any client joins

func _on_inner_connected(id: int) -> void:
	_peer_count += 1
	peer_connected.emit(id)

func _on_inner_disconnected(id: int) -> void:
	_peer_count -= 1
	peer_disconnected.emit(id)

func _poll() -> void:
	inner.poll()
	var now := Time.get_ticks_msec()
	while inner.get_available_packet_count() > 0:
		var peer := inner.get_packet_peer()
		var ch := inner.get_packet_channel()
		var mode := inner.get_packet_mode()
		var data := inner.get_packet()
		_down_bytes += data.size()
		_down_pkts += 1
		# drop only unreliable packets; reliable ones are never really lost
		if mode != TRANSFER_MODE_RELIABLE and randf() * 100.0 < NetworkAutoload.laggy_drop_pct:
			_dropped += 1
			continue
		_queue.append([now + NetworkAutoload.laggy_lag_ms, data, peer, ch, mode])

	if now - _last_write_ms >= 1000:
		_write_stats(now)

# Opens this instance's log the first time we know our peer id.
# The host (id 1) deletes every old net_log file first, so a log only holds the current session.
func _get_log() -> FileAccess:
	if _log != null:
		return _log
	var id := inner.get_unique_id()
	if id == 0:
		return null
	if id == 1:
		for file in DirAccess.get_files_at("user://"):
			if file.begins_with("net_log_") and file.ends_with(".csv"):
				DirAccess.remove_absolute("user://" + file)
	_log = FileAccess.open("user://net_log_%d.csv" % id, FileAccess.WRITE)
	if _log:
		_log.store_line("peer_id,%d" % id)
		_log.store_line("net_time_ms,peer_id,state,up_kb_s,up_pkts_s,down_kb_s,down_pkts_s,dropped")
	return _log

func _write_stats(now: int) -> void:
	var secs := (now - _last_write_ms) / 1000.0
	_last_write_ms = now
	if NetworkAutoload.use_laggy_peer and secs < 5.0: # skip the first (huge) window
		var f := _get_log()
		if f:
			var state := "NONE"
			var game = GameAutoload.game_tree_node
			if is_instance_valid(game):
				var keys = GAME.SYNCED_GAME_STATE.keys()
				if game.active_game_sate >= 0 and game.active_game_sate < keys.size():
					state = keys[game.active_game_sate]
			f.store_line("%d,%d,%s,%.2f,%.1f,%.2f,%.1f,%d" % [
				NetworkAutoload.get_network_time(), inner.get_unique_id(), state,
				_up_bytes / 1024.0 / secs, _up_pkts / secs,
				_down_bytes / 1024.0 / secs, _down_pkts / secs, _dropped])
			f.flush() # so other instances can read it while we're still running
	_up_bytes = 0
	_up_pkts = 0
	_down_bytes = 0
	_down_pkts = 0
	_dropped = 0

func _get_available_packet_count() -> int:
	var now := Time.get_ticks_msec()
	var n := 0
	for p in _queue:
		if p[0] > now: break
		n += 1
	return n

func _get_packet_script() -> PackedByteArray: return _queue.pop_front()[1]
func _get_packet_peer() -> int: return _queue[0][2]
func _get_packet_channel() -> int: return _queue[0][3]
func _get_packet_mode() -> TransferMode: return _queue[0][4]

# everything else passes straight through
func _put_packet_script(buf: PackedByteArray) -> Error:
	# a broadcast (0) or "everyone but X" (negative) really goes out once per receiver
	var copies := 1
	if _target == 0:
		copies = maxi(_peer_count, 1)
	elif _target < 0:
		copies = maxi(_peer_count - 1, 1)
	_up_bytes += buf.size() * copies
	_up_pkts += copies
	return inner.put_packet(buf)
func _get_max_packet_size() -> int: return 1 << 24
func _set_transfer_channel(c: int) -> void: inner.transfer_channel = c
func _get_transfer_channel() -> int: return inner.transfer_channel
func _set_transfer_mode(m: TransferMode) -> void: inner.transfer_mode = m
func _get_transfer_mode() -> TransferMode: return inner.transfer_mode
func _set_target_peer(p: int) -> void:
	_target = p
	inner.set_target_peer(p)
func _get_unique_id() -> int: return inner.get_unique_id()
func _is_server() -> bool: return inner.get_unique_id() == 1
func _close() -> void: inner.close()
func _disconnect_peer(p: int, force: bool) -> void: inner.disconnect_peer(p, force)
func _set_refuse_new_connections(e: bool) -> void: inner.refuse_new_connections = e
func _is_refusing_new_connections() -> bool: return inner.refuse_new_connections
func _is_server_relay_supported() -> bool: return inner.is_server_relay_supported()
func _get_connection_status() -> ConnectionStatus: return inner.get_connection_status()
