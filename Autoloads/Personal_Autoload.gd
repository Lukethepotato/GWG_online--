extends Node

var governed_player: PLAYER

signal your_player_shot(damage: int, position: Vector2, bullet_type: String)
signal your_player_spawned()
signal network_data_synced() #emmits when data sync rpc in network manager happens
signal player_data_synced(PID:int) #emmited when player data synced an the PID of the player who was synced
signal all_data_synced()
signal i_got_disconected

var player_amount_synced: int = 0
var is_network_data_synced: bool = false

func _ready() -> void:
	network_data_synced.connect(on_network_data_synced)
	player_data_synced.connect(on_player_data_synced)
	
func on_player_data_synced(PID):
	player_amount_synced += 1
	print("1 player  has been synced")
	check_if_all_data_synced()
	
func on_network_data_synced():
	is_network_data_synced = true
	print("network data has synced")
	check_if_all_data_synced()
	
func check_if_all_data_synced():
	print("checking if everything synced?")
	if player_amount_synced == multiplayer.get_peers().size() && is_network_data_synced:
		all_data_synced.emit()
		print("it was and emmit all data synced")
		
		
func gracefull_disconect():
	if multiplayer.is_server():
		multiplayer.multiplayer_peer.close()
	else:
		multiplayer.multiplayer_peer.disconnect_peer(1)
	NetworkAutoload.cleanup_network()
	
	var loading_screen:LOAD_SCREEN = preload("res://Scenes/loading_screen.tscn").instantiate()
	loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn", null)
	GameAutoload.game_tree_node.add_child(loading_screen)
		
