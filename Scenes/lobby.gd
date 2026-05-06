extends CanvasLayer
class_name LOBBY

@export var client_control: Control
@export var server_control: Control

@export var team_options:OptionButton
@export var team_text_edit: TextEdit
@export var ready_up_but:Button
@export var start_game_but:Button

var game_started:bool = false

#network wide stuff


func _ready() -> void:
	ready_up_but.pressed.connect(_on_ready_up_pressed)
	start_game_but.pressed.connect(_on_start_game_pressed)
	team_text_edit.text_changed.connect(_on_team_text_changed)
	
	if !multiplayer.is_server():
		server_control.queue_free()
		
		##this for loop is to find the team with the least players
			## Steam relay may have dropped or reordered the initial sync
		#if NetworkAutoload.active_network_type == NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
			#await get_tree().create_timer(0.3).timeout
			#request_team_sync.rpc_id(1)
			#await PersonalAutoload.team_data_refreshed
		
		if PersonalAutoload.is_all_data_synced == false:
			# this casues empty lobby in begging
			print("all data sync wait...")
			await PersonalAutoload.all_data_synced
			print("all data synced!")
			
			#if PersonalAutoload.is_all_data_synced == false:
				#MPLogger.print_info("LOBBY: all data sync wait...")
				#var time_out_time = 4
				#var synced_in_time: bool = await GameAutoload.await_signal_timeout(PersonalAutoload, "all_data_synced", time_out_time)
				#
				#if synced_in_time:
					#MPLogger.print_info("LOBBY: all data synced!")
				#else:
					#MPLogger.print_info("LOBBY: did not sync in time, updating lobby anyway")
			
		var team_with_least_players: int = -1
		for i in GameAutoload.game_tree_node.teams:
			if team_with_least_players == -1:
				team_with_least_players = i["KEY"]
				#print(str(i["KEY"]) + "penis")
				
			var team_with_least_players_count: int =  GameAutoload.game_tree_node.teams[team_with_least_players]["TEAM_PLAYERS_IDS"].size()
			
			#print(str(team_with_least_players_count))
			if team_with_least_players_count > i["TEAM_PLAYERS_IDS"].size():
				team_with_least_players = i["KEY"]
				#print(str(i["KEY"]) + "penis")
				
		PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(), team_with_least_players)	
		team_options.select(team_with_least_players)
		
		update_team_name_UI()
	else:
		#print("dokwowd")
		
		var before_timer = GameAutoload.create_timer(.5,true) #do not know why this timer is need but it is best guess is its time to set up server
		#but I dont know, could be varible so gotta play test
		await before_timer.timeout
		GameAutoload.game_tree_node.change_game_state.rpc(GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY)
		PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(), 0)	
		team_options.select(0)	
		update_team_name_UI()

#@rpc("any_peer", "call_remote", "reliable")
#func request_team_sync():
	## Only server handles this
	#if !multiplayer.is_server():
		#return
	#var sender = multiplayer.get_remote_sender_id()
	#receive_team_sync.rpc_id(sender, GameAutoload.game_tree_node.teams)
#
#@rpc("authority", "call_local", "reliable")  
#func receive_team_sync(teams: Array):
	#GameAutoload.game_tree_node.teams = teams
	##update_team_name_UI() # commented out cuz will happen at correct time in ready
	#PersonalAutoload.team_data_refreshed.emit()


func _on_option_button_item_selected(index: int) -> void:
	PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(),index)
	update_team_name_UI()
	
func _on_team_text_changed():
	var team_index: int = PersonalAutoload.governed_player.team_key_refrence
	# Route through server so all peers get it reliably
	if NetworkAutoload.active_network_type == NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
		set_team_name.rpc_id(1, team_text_edit.text, team_index)
	else:
		set_team_name.rpc(team_text_edit.text, team_index)
	
	
@rpc("call_local","any_peer","reliable")
func set_team_name(new_team_name: String, team_index: int):
	GameAutoload.game_tree_node.teams[team_index]["TEAM_NAME"] = new_team_name
	# If server, rebroadcast to all (star topology instead of mesh)
	if NetworkAutoload.active_network_type == NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
		if multiplayer.is_server():
			broadcast_team_name.rpc(new_team_name, team_index)
		return
		
	update_team_name_UI()
	
@rpc("authority", "call_remote", "reliable")
func broadcast_team_name(new_team_name: String, team_index: int):
	GameAutoload.game_tree_node.teams[team_index]["TEAM_NAME"] = new_team_name
	update_team_name_UI()
	
func update_team_name_UI():
	var governed_team_id = PersonalAutoload.governed_player.team_key_refrence

	for i in range(0, team_options.item_count):
		var team_dict: Dictionary = GameAutoload.game_tree_node.teams[i]
		var team_name: String = team_dict["TEAM_NAME"]
		team_options.set_item_text(i, team_name)
		
		if i == governed_team_id:
			if team_text_edit.text != team_name:
				team_text_edit.text = team_name
				
	
func _on_ready_up_pressed():
	if PersonalAutoload.is_all_data_synced: 
		var already_readied: bool = GameAutoload.game_tree_node.votes["LOBBY_READY"]["PLAYER_IDS"].has(multiplayer.get_unique_id())
		if already_readied == false:
			GameAutoload.game_tree_node.add_vote.rpc("LOBBY_READY", multiplayer.get_unique_id())
	

func _on_start_game_pressed():
	if !multiplayer.is_server():
		return

	var players_readied_up: int = GameAutoload.game_tree_node.votes["LOBBY_READY"]["AMOUNT"]
	
	if players_readied_up >= get_tree().get_nodes_in_group("player_nodes").size() && game_started == false:
		server_started_game.rpc(GameAutoload.get_random_map_index())
		send_final_player_data.rpc(NetworkAutoload.server_get_all_player_data(), GameAutoload.game_tree_node.team_stats)
		game_started = true

@rpc("authority", "call_local", "reliable")
func send_final_player_data(all_player_data: Dictionary, team_stats: Dictionary):
	NetworkAutoload.final_data_sync.emit(all_player_data, team_stats)
	GameAutoload.game_tree_node.team_stats = team_stats
	
@rpc("authority","call_local")
func server_started_game(random_map_index: int):
	NetworkAutoload.lock_lobby()
	GameAutoload.game_started.emit(GameAutoload.all_maps[random_map_index])
	GameAutoload.game_tree_node.change_game_state(GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME)
	
	if multiplayer.is_server():
		GameAutoload.game_tree_node.change_game_state.rpc(GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME)
		
	queue_free()
