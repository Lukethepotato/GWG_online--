extends MultiplayerSpawner
var player_prephab  = preload("res://Scenes/prephabs/player.tscn")


func _ready() -> void:
	spawn_function = _add_player
	multiplayer.peer_connected.connect(_on_peer_connected)
	
func _on_peer_connected(pid):
	spawn(pid)
	
func _add_player(pid):
	push_warning("player added")
	var player = player_prephab.instantiate()
	player.name = str(pid)
	#push_warning("player spawned" + str(pid))
	#player.position = _get_random_respawn_pos()
	
	#PersonalAutoload.player_nodes.append(player)
	if multiplayer.get_unique_id() == pid:
		PersonalAutoload.governed_player = player
		
		#push_warning("spawned player has pid = " + str(pid)+ " and computer pid is " + str(multiplayer.get_unique_id()) + " so give authority")
	
	#playersIn += 1
	
	
	return player
	
