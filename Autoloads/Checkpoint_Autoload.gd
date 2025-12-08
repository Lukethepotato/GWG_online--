extends Node

# Signals
signal all_players_reached(checkpoint_id: String)
signal player_reached(checkpoint_id: String, player_pid: int)

# Tracking dictionary: {checkpoint_id: {player_pid: bool}}
var checkpoints: Dictionary = {}

# Timeout settings
@export var default_timeout: float = 10.0

func _ready():
	# Connect to multiplayer signals if needed
	if multiplayer.multiplayer_peer:
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

# Initialize a new checkpoint with all current players
func create_checkpoint(checkpoint_id: String, timeout: float = -1) -> void:
	if timeout == -1:
		timeout = default_timeout
	
	checkpoints[checkpoint_id] = {
		"players": {},
		"timeout": timeout,
		"start_time": Time.get_ticks_msec() / 1000.0
	}
	
	# Get all player PIDs
	var all_players = get_tree().get_nodes_in_group("player_nodes")
	for player in all_players:
		checkpoints[checkpoint_id]["players"][player.stats["PID"]] = false
	
	MPLogger.print_info("SYNC_TRACKER: Checkpoint '%s' created, waiting for %d players" % [checkpoint_id, all_players.size()])

# Player confirms they've reached the checkpoint
@rpc("any_peer", "call_remote", "reliable")
func confirm_reached(checkpoint_id: String, player_pid: int) -> void:
	if !checkpoints.has(checkpoint_id):
		push_warning("SYNC_TRACKER: Checkpoint '%s' doesn't exist!" % checkpoint_id)
		return
	
	var checkpoint = checkpoints[checkpoint_id]
	
	if !checkpoint["players"].has(player_pid):
		push_warning("SYNC_TRACKER: Player %d not tracked in checkpoint '%s'" % [player_pid, checkpoint_id])
		return
	
	checkpoint["players"][player_pid] = true
	player_reached.emit(checkpoint_id, player_pid)
	MPLogger.print_info("SYNC_TRACKER: Player %d reached checkpoint '%s'" % [player_pid, checkpoint_id])
	
	# Check if all players have reached
	_check_all_reached(checkpoint_id)

# Check if all players have reached this checkpoint
func _check_all_reached(checkpoint_id: String) -> void:
	if !checkpoints.has(checkpoint_id):
		return
	
	var checkpoint = checkpoints[checkpoint_id]
	
	for player_pid in checkpoint["players"]:
		if !checkpoint["players"][player_pid]:
			return  # Someone hasn't reached yet
	
	# All players reached!
	MPLogger.print_important("SYNC_TRACKER: All players reached checkpoint '%s'" % checkpoint_id)
	all_players_reached.emit(checkpoint_id)
	checkpoints.erase(checkpoint_id)

# Wait for all players to reach a checkpoint (call on server)
func wait_for_all_players(checkpoint_id: String, timeout: float = -1) -> bool:
	if !multiplayer.is_server():
		push_error("SYNC_TRACKER: wait_for_all_players should only be called on server!")
		return false
	
	if !checkpoints.has(checkpoint_id):
		push_error("SYNC_TRACKER: Checkpoint '%s' doesn't exist!" % checkpoint_id)
		return false
	
	if timeout == -1:
		timeout = checkpoints[checkpoint_id]["timeout"]
	
	var start_time = Time.get_ticks_msec() / 1000.0
	
	# Wait until all reached or timeout
	while checkpoints.has(checkpoint_id):
		var elapsed = (Time.get_ticks_msec() / 1000.0) - start_time
		
		if elapsed >= timeout:
			MPLogger.print_important("SYNC_TRACKER: Checkpoint '%s' timed out after %.1fs" % [checkpoint_id, timeout])
			checkpoints.erase(checkpoint_id)
			return false
		
		await get_tree().create_timer(0.1).timeout
	
	return true

# Client calls this when they reach a checkpoint
func i_reached(checkpoint_id: String) -> void:
	var my_pid = multiplayer.get_unique_id()
	
	if multiplayer.is_server():
		# Server can confirm directly
		confirm_reached(checkpoint_id, my_pid)
	else:
		# Client sends to server
		confirm_reached.rpc_id(1, checkpoint_id, my_pid)

# Clear a checkpoint (useful for cleanup)
func clear_checkpoint(checkpoint_id: String) -> void:
	if checkpoints.has(checkpoint_id):
		checkpoints.erase(checkpoint_id)
		MPLogger.print_info("SYNC_TRACKER: Checkpoint '%s' cleared" % checkpoint_id)

# Get progress of a checkpoint
func get_progress(checkpoint_id: String) -> Dictionary:
	if !checkpoints.has(checkpoint_id):
		return {"total": 0, "reached": 0, "percentage": 0.0}
	
	var checkpoint = checkpoints[checkpoint_id]
	var total = checkpoint["players"].size()
	var reached = 0
	
	for player_pid in checkpoint["players"]:
		if checkpoint["players"][player_pid]:
			reached += 1
	
	return {
		"total": total,
		"reached": reached,
		"percentage": (float(reached) / float(total)) * 100.0 if total > 0 else 0.0
	}

# Handle disconnections
func _on_peer_disconnected(peer_id: int) -> void:
	# Remove disconnected player from all checkpoints
	for checkpoint_id in checkpoints:
		var checkpoint = checkpoints[checkpoint_id]
		if checkpoint["players"].has(peer_id):
			checkpoint["players"].erase(peer_id)
			MPLogger.print_info("SYNC_TRACKER: Removed disconnected player %d from checkpoint '%s'" % [peer_id, checkpoint_id])
			_check_all_reached(checkpoint_id)
