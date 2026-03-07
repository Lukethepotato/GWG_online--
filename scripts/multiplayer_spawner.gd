extends MultiplayerSpawner

var player_prefab = preload("res://Scenes/prephabs/player.tscn")

func _ready() -> void:
	spawn_function = _add_player
	
	if not multiplayer.is_server():
		return
	
	# Don't spawn here - wait until network is confirmed ready
	NetworkAutoload.party_started.connect(_on_party_ready, CONNECT_ONE_SHOT)
	NetworkAutoload.peer_connected.connect(_on_peer_connected)

func _on_party_ready():
	# Network is fully up now, safe to spawn
	if !multiplayer.is_server():
		spawn(multiplayer.get_unique_id())
	for pid in multiplayer.get_peers():
		spawn(pid)

func _on_peer_connected(pid):
	if not multiplayer.is_server():
		return
	# Small defer to let Godot finish registering the peer
	spawn(pid)

#func _deferred_spawn(pid):
	#spawn(pid)

func _add_player(pid):
	var player = player_prefab.instantiate()
	player.name = str(pid)
	player.set_multiplayer_authority(pid)
	
	if multiplayer.get_unique_id() == pid:
		PersonalAutoload.governed_player = player
		PersonalAutoload.your_player_spawned.emit()
	
	PersonalAutoload.call_deferred("on_player_spawned")
	return player
