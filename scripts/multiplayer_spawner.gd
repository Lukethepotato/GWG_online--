extends MultiplayerSpawner
var player_prephab  = preload("res://Scenes/prephabs/player.tscn")


func _ready() -> void:
	spawn_function = _add_player
	NetworkAutoload.peer_connected.connect(_on_peer_connected)
	for pid in multiplayer.get_peers():
		spawn(pid)
	
func _on_peer_connected(PID):
	spawn(PID)
	
func _add_player(PID):
	var player = player_prephab.instantiate()
	player.name = str(PID)
	set_multiplayer_authority(int(str(name)))
	#push_warning("player spawned" + str(PID))
	#player.position = _get_random_respawn_pos()
	
	#PersonalAutoload.player_nodes.append(player)
	if multiplayer.get_unique_id() == PID:
		PersonalAutoload.governed_player = player
		PersonalAutoload.your_player_spawned.emit()
		
		#push_warning("spawned player has PID = " + str(PID)+ " and computer PID is " + str(multiplayer.get_unique_id()) + " so give authority")
	
	#playersIn += 1
	
	
	return player
	
