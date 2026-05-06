extends MultiplayerSpawner

var player_prefab = preload("res://Scenes/prephabs/player.tscn")

func _ready() -> void:
	spawn_function = _add_player
	
	NetworkAutoload.party_started.connect(_on_party_ready, CONNECT_ONE_SHOT)
	
	if not multiplayer.is_server():
		return
		
	NetworkAutoload.peer_connected.connect(_on_peer_connected)

func _on_party_ready():
	MPLogger.print_info("PlayerSpawner: party_ready fired - beginning player spawns")
	if !multiplayer.is_server():
		MPLogger.print_info("PlayerSpawner: not server, spawning self: " + str(multiplayer.get_unique_id()))
		spawn(multiplayer.get_unique_id())
		
	for pid in multiplayer.get_peers():
		MPLogger.print_info("PlayerSpawner: spawning peer: " + str(pid))
		spawn(pid)

func _on_peer_connected(pid):
	MPLogger.print_info("PlayerSpawner: peer_connected fired for pid: " + str(pid))
	
	if not multiplayer.is_server():
		MPLogger.print_info("PlayerSpawner: not server, ignoring peer_connected")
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
	
	MPLogger.print_info("PlayerSpawner: calling on_player_spawned deferred for pid: " + str(pid))
	PersonalAutoload.call_deferred("on_player_spawned")
	return player
