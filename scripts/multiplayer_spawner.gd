extends MultiplayerSpawner

var player_prefab = preload("res://Scenes/prephabs/player.tscn")

# IMPORTANT NOTE (about the ready function in game scene)
# because theirs "connection time" 
# the logic that makes the multiplayer.is_server() return true
# has not run yet when ready fires
# thats why when checking for that value you check on_party_started or on_party_initiated

func _ready() -> void:
	MPLogger.print_info("PlayerSpawner: ready fired")
	spawn_function = _add_player
	
	#if not multiplayer.is_server():
		#MPLogger.print_info("PlayerSpawner: not server, skip signal connectsions")
		#return
	
	MPLogger.print_info("PlayerSpawner: connecting party started signal")
	NetworkAutoload.party_started.connect(_on_party_ready, CONNECT_ONE_SHOT)

func _on_party_ready():
	if not multiplayer.is_server():
		MPLogger.print_info("PlayerSpawner: not server, skip party started")
		return
	
	MPLogger.print_info("PlayerSpawner: party_ready fired - beginning player spawns")
	
	for pid in multiplayer.get_peers():
		MPLogger.print_info("PlayerSpawner: spawning peer: " + str(pid))
		spawn(pid)
		
	MPLogger.print_info("PlayerSpawner: connecting on peer connected")
	NetworkAutoload.peer_connected.connect(_on_peer_connected)


func _on_peer_connected(pid):
	if not multiplayer.is_server():
		return
		
	MPLogger.print_info("PlayerSpawner: server spawning late-joining peer: " + str(pid))
	spawn(pid)

func _add_player(pid):
	MPLogger.print_info("PlayerSpawner: _add_player called for pid: " + str(pid))
	var player = player_prefab.instantiate()
	player.name = str(pid)
	player.set_multiplayer_authority(pid)
	
	if multiplayer.get_unique_id() == pid:
		MPLogger.print_info("PlayerSpawner: local player detected, setting governed_player and emitting your_player_spawned")
		PersonalAutoload.governed_player = player
		PersonalAutoload.your_player_spawned.emit()
	
	PersonalAutoload.call_deferred("on_player_spawned")
	return player
