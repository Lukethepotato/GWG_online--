extends Node

var governed_player: PLAYER

signal your_player_shot(damage: int, position: Vector2, bullet_type: String)
signal your_player_spawned()
signal network_data_synced() #emmits when data sync rpc in network manager happens
signal player_data_synced(PID:int) #emmited when player data synced an the PID of the player who was synced
signal all_data_synced()

var player_amount_synced: int = 0
var is_network_data_synced: bool = false

func _ready() -> void:
	network_data_synced.connect(on_network_data_synced)
	player_data_synced.connect(on_player_data_synced)
	
func on_player_data_synced(PID):
	player_amount_synced += 1
	check_if_all_data_synced()
	
func on_network_data_synced():
	is_network_data_synced = true
	check_if_all_data_synced()
	
func check_if_all_data_synced():
	print("players in game = " + str(GameAutoload.game_tree_node.get_tree().get_nodes_in_group("player_nodes").size()))
	if player_amount_synced == GameAutoload.game_tree_node.get_tree().get_nodes_in_group("player_nodes").size() && is_network_data_synced:
		all_data_synced.emit()
		
