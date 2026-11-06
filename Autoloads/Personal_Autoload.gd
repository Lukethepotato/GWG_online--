extends Node

var governed_player: PLAYER

signal your_player_shot(damage: int, position: Vector2)
signal your_player_damaged(damage: int, old_health: int, new_health: int, old_temp_health: int, new_temp_health: int)
signal your_player_healed(heal: int, old_health: int, new_health: int)
signal your_player_temp_healed(heal: int, old_temp_health: int, new_temp_health:int)
signal your_player_really_died()
signal you_shot_player(victim_ID: int, damage: int,speed: int, position: Vector2)
signal your_player_spawned()
signal network_data_synced() #emmits when data sync rpc in network manager happens
signal player_data_synced(PID:int) #emmited when player data synced an the PID of the player who was synced
signal all_data_synced()
signal team_data_refreshed()
signal i_got_disconected



signal non_mouse_input()

var player_amount_synced: int = 0
var players_spawned: int = 0
var is_network_data_synced: bool = false
var is_all_data_synced:bool = false

# player set from "Game Play" Box in settings:
var screen_shake_scale: int = 1 # 0 to 1

func _ready() -> void:
	network_data_synced.connect(on_network_data_synced)
	player_data_synced.connect(on_player_data_synced)	
	NetworkAutoload.peer_connected.connect(on_peer_connected)
	
func on_player_data_synced(PID):
	player_amount_synced += 1
	MpLogger.print_info("PERSONAL: player: " +str(PID) +", has been synced")
	check_if_all_data_synced()
	
func on_player_spawned():
	players_spawned += 1
	check_if_all_data_synced()
	
func on_peer_connected(PID: int):
	check_if_all_data_synced()

func on_network_data_synced():
	is_network_data_synced = true
	MPLogger.print_info("PERSONAL: network data has synced")
	check_if_all_data_synced()
	
func check_if_all_data_synced():
	if is_all_data_synced:
		return
	
	if multiplayer.is_server():
		is_network_data_synced = true
		# if your the server (first in the server) than the data is synced
	
	# +1 on the players synced because we dont need to sync the governed player
	var all_players_synced: bool = (player_amount_synced +1) == players_spawned and players_spawned == (get_peer_count() +1)
	
	if all_players_synced && is_network_data_synced:
		all_data_synced.emit()
		is_all_data_synced = true
		MpLogger.print_info("All data SYNCED!! EMIT, player_amount_synced: " + str(player_amount_synced) + ", players_spawned: " + str(players_spawned) + ", peers connected: " + str(get_peer_count()) + ", network data synced?: "+ str(is_network_data_synced))
	else:
		MpLogger.print_info("Checked if all data synced, failed, player_amount_synced: " + str(player_amount_synced) + ", players_spawned: " + str(players_spawned) + ", peers connected: " + str(get_peer_count()) + ", network data synced?: "+ str(is_network_data_synced))
		
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("copy_log"):  # change to whatever key you want
		copy_log_to_clipboard()
			
	if event is InputEventMouseMotion:
		return
	non_mouse_input.emit()
	
func copy_log_to_clipboard():
	var file = FileAccess.open("user://logs/godot.log", FileAccess.READ)
	if file:
		MpLogger.print_info("PERSONAL: copied log file to clipboard")
		var content = file.get_as_text()
		file.close()
		DisplayServer.clipboard_set(content)
	else:
		MpLogger.print_info("PERSONAL: Could not open log file")
	
# including yourself
func get_peer_count() -> int:
	return multiplayer.get_peers().size()
	

func gracefull_disconect():
	var loading_screen:LOAD_SCREEN = preload("res://Scenes/loading_screen.tscn").instantiate()
	GameAutoload.game_tree_node.add_child(loading_screen)
	loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn")
	
	if multiplayer.is_server():
		multiplayer.multiplayer_peer.close()
	else:
		multiplayer.multiplayer_peer.disconnect_peer(1)
	NetworkAutoload.cleanup_network()
	
	#await GameAutoload.loaded
	#
	#if multiplayer.is_server():
		#multiplayer.multiplayer_peer.close()
	#else:
		#multiplayer.multiplayer_peer.disconnect_peer(1)
	#NetworkAutoload.cleanup_network()
		
