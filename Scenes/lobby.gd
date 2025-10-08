extends CanvasLayer
class_name LOBBY

@export var client_control: Control
@export var server_control: Control

var is_readied_up: bool = false
var game_started:bool = false

#network wide stuff
var players_readied_up: int

func _ready() -> void:
	$all_visible/ready_up.pressed.connect(_on_ready_up_pressed)
	$only_server/start_game.pressed.connect(_on_start_game_pressed)
	
	if !multiplayer.is_server():
		server_control.queue_free()

		#this for loop is to find the team with the least players
		await PersonalAutoload.all_data_synced
		print("YEAH YEAH YEAH +!")
		var smallest_team = find_smallest_team()
		PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(), smallest_team)	
		$all_visible/OptionButton.select(smallest_team)	
		GameAutoload.player_changed_teams.connect(prevent_joining_full_teams)
		
	else:
		#print("dokwowd")
		var before_timer = GameAutoload.create_timer(.004,true)
		await before_timer.timeout
		GameAutoload.game_tree_node.change_game_state.rpc(GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY)
		PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(), 0)	
		$all_visible/OptionButton.select(0)	
		GameAutoload.player_changed_teams.connect(prevent_joining_full_teams)
		
	
		
	
func find_smallest_team() -> int:
	var team_with_least_players: int = -1
	for i in GameAutoload.game_tree_node.teams:
		if team_with_least_players == -1:
			team_with_least_players = i["KEY"]
			#print(str(i["KEY"]) + "penis")
				
		var team_with_least_players_count: int =  GameAutoload.game_tree_node.teams[team_with_least_players]["TEAM_PLAYERS_PIDS"].size()
			
		#print(str(team_with_least_players_count))
		if team_with_least_players_count > i["TEAM_PLAYERS_PIDS"].size():
			team_with_least_players = i["KEY"]
			#print(str(i["KEY"]) + "penis")
	return team_with_least_players
	
		
func prevent_joining_full_teams():
	print(str(multiplayer.get_unique_id()) + " is pid that emmited team change")
	for i in range($all_visible/OptionButton.item_count):
		$all_visible/OptionButton.set_item_disabled(i,false)
	
	for i in GameAutoload.game_tree_node.teams:
		var team_size: int = i["TEAM_PLAYERS_PIDS"].size()
		
		print(str(get_tree().get_nodes_in_group("player_nodes").size()) + " is amount of players")
		if (team_size + 1) >= get_tree().get_nodes_in_group("player_nodes").size():
			$all_visible/OptionButton.set_item_disabled(i["KEY"],true)
			
		#if (team_size + 1) < get_tree().get_nodes_in_group("player_nodes").size():
			#$all_visible/OptionButton.set_item_disabled(i["KEY"],false)

		#if (team_size) == get_tree().get_nodes_in_group("player_nodes").size():
			#if multiplayer.is_server() && PersonalAutoload.governed_player.team_key_refrence == i["KEY"]:
				#
				#var smallest_team = find_smallest_team()
				#PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(), smallest_team)	
				#$all_visible/OptionButton.select(smallest_team)
			


func _on_option_button_item_selected(index: int) -> void:
	PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(),index)


func _on_ready_up_pressed():
	is_readied_up = true
	player_readied_up.rpc()
	
@rpc("any_peer","call_local")
func player_readied_up():
	
	print("player readied up")
	players_readied_up += 1
	

func _on_start_game_pressed():
	if players_readied_up >= get_tree().get_nodes_in_group("player_nodes").size() && game_started == false:
		server_started_game.rpc(GameAutoload.get_random_map_index())
		game_started = true
	
@rpc("authority","call_local")
func server_started_game(random_map_index: int):
	NetworkAutoload.lock_lobby()
	GameAutoload.game_started.emit(GameAutoload.game_tree_node.all_map_resources[random_map_index])
	GameAutoload.game_tree_node.change_game_state(GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME)
	
	if multiplayer.is_server():
		GameAutoload.game_tree_node.change_game_state.rpc(GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME)
	queue_free()
