extends Node2D
class_name GAME

enum SYNCED_GAME_STATE { LOBBY, GAME, PRE_ROUND_END, ROUND_END, CARD_SELECTION, PRE_GAME, END_SCREEN, END_SCREEN_QUIT}
enum IN_GAME_STATE {DORMENT, FIGHT, CARD_SELECTION}
enum PAUSE_STATE {NOT_PAUSED, ANIMATION, PAUSED}
@export var active_pause_state: PAUSE_STATE = PAUSE_STATE.NOT_PAUSED
@export var active_in_game_state: IN_GAME_STATE = IN_GAME_STATE.DORMENT
@export var active_game_sate: SYNCED_GAME_STATE = SYNCED_GAME_STATE.LOBBY
@export var time_left: float
@export var current_map: map_class
@export var teams: Array[Dictionary] = [
	{"TEAM_NAME": "red team", "TEAM_COLOR": Color.RED, "TEAM_PLAYERS_IDS": [], "ROUNDS_WON" : -1, "COLOR_KEY": "RED", "KEY": 0},
	{"TEAM_NAME": "blue team", "TEAM_COLOR": Color.BLUE, "TEAM_PLAYERS_IDS": [],"ROUNDS_WON" : -1, "COLOR_KEY": "BLUE", "KEY": 1},
	{"TEAM_NAME": "green team", "TEAM_COLOR": Color.GREEN, "TEAM_PLAYERS_IDS": [],"ROUNDS_WON" : -1, "COLOR_KEY": "GREEN", "KEY": 2},
	{"TEAM_NAME": "yellow team", "TEAM_COLOR": Color.YELLOW, "TEAM_PLAYERS_IDS": [],"ROUNDS_WON" : -1, "COLOR_KEY": "YELLOW", "KEY": 3},
]
@export var team_stats: Dictionary = {
	"STANDINGS": [0, 1, 2, 3],
}

@export var votes: Dictionary = {
	"LOBBY_READY": {
		"AMOUNT": 0,
		"PLAYER_IDS": []
	},
	"END_SCREEN_READY": {
		"AMOUNT": 0,
		"PLAYER_IDS": []
	}
}

@export var round_stats: Array[Dictionary] = []

# Scene paths - load() only loads when needed, not all dependencies upfront
const round_win_screen_path = "res://Scenes/round_end_screen.tscn"
const loading_screen_path = "res://Scenes/loading_screen.tscn"
const lobby_path = "res://Scenes/lobby.tscn"
const disconected_path = "res://Scenes/disconected_scene.tscn"
const end_screen_path = "res://Scenes/end_screen.tscn"
const card_selection_path = "res://Scenes/card_selection.tscn"
const player_UI_path = "res://Scenes/player_ui.tscn"
const fight_pop_up_path = "res://Scenes/fight_pop_up.tscn"
const connection_screen_path = "res://Scenes/prephabs/connecting_screen.tscn"
const pause_screen_path = "res://Scenes/prephabs/pause_screen.tscn"

@export var round_end_buffer: float
@export var rounds_to_win_game: int = 5

@export var cant_pause_states: Array[SYNCED_GAME_STATE]
var pause_screen_ref: PauseScreen = null
	

var upcoming_maps_indices: Array[int]
var upcoming_stadium_selectors_teams: Array[int]
var active_map_node = null

var discard_pile: Array[Card] = []

signal vote_added(key: String, pid: int)
signal vote_removed(key: String, pid: int)

func _ready() -> void:
	GameAutoload.game_tree_node = self
	GameAutoload.game_viewport = $CanvasLayer/SubViewportContainer/SubViewport
	GameAutoload.y_sort_root = $CanvasLayer/SubViewportContainer/SubViewport/YSortRoot
	GameAutoload.spectate_man = $spectate_man
	GameAutoload.game_started.connect(on_game_started)
	GameAutoload.rematch_initiated.connect(initiate_rematch.rpc)
	GameAutoload.hitstop_man = $"hitstop man"
	
	NetworkAutoload.party_started.connect(on_party_started)
	NetworkAutoload.disconection.connect(on_disconection)
	PersonalAutoload.i_got_disconected.connect(on_you_disconected)
	
	# eventually want to make "back to lobby button"
	# need to find out if you pressed lobby or joined from menu
	# wont call if join from rematch
	connection_screen()
	
func connection_screen():
	var connection_screen = load(connection_screen_path).instantiate()
	add_child(connection_screen)
	connection_screen.get_child(0).play("start")
	
	await NetworkAutoload.party_started
	await get_tree().process_frame
	
	connection_screen.get_child(0).play("end")
	
	await connection_screen.get_child(0).animation_finished
	connection_screen.queue_free()

func on_party_started():
	if multiplayer.is_server():
		MPLogger.print_important("server started party")
		GameAutoload.player_really_died.connect(round_win_check)
		$CanvasLayer/SubViewportContainer/SubViewport/MultiplayerSpawner.spawn(multiplayer.get_unique_id())
		change_game_state.rpc(SYNCED_GAME_STATE.LOBBY)
		
	NetworkAutoload.start_continuous_ping(2)
	
	var lobby: LOBBY = load(lobby_path).instantiate()
	add_child(lobby)
	

func round_win_check(ID):
	if !multiplayer.is_server():
		return	
	if active_game_sate != SYNCED_GAME_STATE.GAME:
		return 
	
	var current_winner_team = -1
	
	for i in GameAutoload.alive_players:
		var player :PLAYER = i
		if current_winner_team == -1:
			current_winner_team = player.team_key_refrence 
			continue
		if player.team_key_refrence != current_winner_team:
			return
			
	on_round_win.rpc(current_winner_team)
	
@rpc("call_local","authority", "reliable")
func on_round_win(round_winner: int):
	var winning_team: Dictionary = teams[round_winner]
	teams[round_winner]["ROUNDS_WON"] += 1
	update_team_standings()
	# this needs to be before because of win ui
		
	change_game_state(SYNCED_GAME_STATE.PRE_ROUND_END)	
	GameAutoload.last_player_died.emit(round_winner)
	MPLogger.print_important("GAME: team: " + str(round_winner) + " has won round")
	
	if teams[round_winner]["ROUNDS_WON"] >= rounds_to_win_game:
		if multiplayer.is_server():
			on_game_over.rpc()
	else:
		var buffer = GameAutoload.create_timer(round_end_buffer, true)
		await buffer.timeout
		await GameAutoload.game_tree_node.get_tree().process_frame
			
		var round_index = round_stats.size() -1
		round_stats[round_index]["WINNING_TEAM"] = round_winner
		
		MPLogger.print_info("GAME: end screen instatinated")
		var round_win_screen: round_end_screen = load(round_win_screen_path).instantiate()
		add_child(round_win_screen)
		round_win_screen.initailize(round_winner)
		
		var timer = GameAutoload.create_timer(.5, true)
		await timer.timeout
		
		change_game_state(SYNCED_GAME_STATE.ROUND_END)	
		GameAutoload.round_end.emit(round_winner)

@rpc("authority","call_local","reliable")
func update_team_standings():
	var standings: Array[int] = []
	
	for i in range(teams.size()):
		standings.append(i)
	
	standings.sort_custom(func(a, b):
		var team_a = teams[a]
		var team_b = teams[b]
		
		if team_a["ROUNDS_WON"] != team_b["ROUNDS_WON"]:
			return team_a["ROUNDS_WON"] > team_b["ROUNDS_WON"]
		
		if team_a["TEAM_PLAYERS_IDS"].size() != team_b["TEAM_PLAYERS_IDS"].size():
			return team_a["TEAM_PLAYERS_IDS"].size() < team_b["TEAM_PLAYERS_IDS"].size()
		
		return team_a["KEY"] < team_b["KEY"]
	)
	
	team_stats["STANDINGS"] = standings
	
	print("\n=== TEAM STANDINGS ===")
	for rank in range(standings.size()):
		var team_idx = standings[rank]
		var team = teams[team_idx]
		print("%d. %s - %d rounds won" % [rank + 1, team["TEAM_NAME"], team["ROUNDS_WON"]])
		
@rpc("authority","call_local","reliable")
func on_game_over():
	var buffer = GameAutoload.create_timer(round_end_buffer, true)
	await buffer.timeout
	
	await GameAutoload.game_tree_node.get_tree().process_frame
	var _end_screen: END_SCREEN = load(end_screen_path).instantiate()
	add_child(_end_screen)
	
	var final_rankings: Array[int]
	var player_count: int = get_tree().get_nodes_in_group("player_nodes").size()
	_end_screen.initialize(player_count)
	
	if multiplayer.is_server():
		change_game_state.rpc(SYNCED_GAME_STATE.END_SCREEN)
	
	GameAutoload.game_ended.emit(final_rankings)

func on_game_started(new_map: map_class):
	if multiplayer.is_server():
		_initiate_map_change()
	var player_ui = load(player_UI_path).instantiate()
	reset_round_stats()
	reset_team_stats_on_new_game()
	
	var player_ui_wait: Timer = GameAutoload.create_timer(2)
	await player_ui_wait.timeout # dont want the UI appearing in the lobby
	
	add_child(player_ui)

func reset_round_stats():
	var round_stats_dict: Dictionary = {
		"PLAYER_DEATH_ORDER" : [],
		"TEAM_STANDINGS": [],
		"WINNING_TEAM": 0,
	}
	
	round_stats.append(round_stats_dict.duplicate())
	
func reset_team_stats_on_new_game():
	for i in teams:
		if i["TEAM_PLAYERS_IDS"].size() > 0:
			i["ROUNDS_WON"] = 0
		else:
			i["ROUNDS_WON"] = -1
			# so when displaying rankings teams with no players dont show up
	team_stats["STANDINGS"].clear()
		
@rpc("authority", "call_local", "reliable")
func initiate_rematch(keep_stats: bool):
	if multiplayer.is_server():
		start_new_round.rpc(NetworkAutoload.get_network_time())
		await GameAutoload.loaded
		change_game_state.rpc(SYNCED_GAME_STATE.GAME)
	
	reset_team_stats_on_new_game()

@rpc("call_local", "authority", "reliable")
func start_new_round(time_stamp: float):
	change_game_state(SYNCED_GAME_STATE.PRE_GAME)
	GameAutoload.pre_new_round.emit()
	MpLogger.print_important("GAME: Pre new round emmitted")
	
	GameAutoload.alive_players.clear()
	GameAutoload.dead_players.clear()
	reset_round_stats()
	
	_initiate_map_change()
	
	await GameAutoload.loaded
	
	var synced_timer = GameAutoload.create_synced_timer(time_stamp, 1)
	
	await synced_timer.timeout
	
	var fight_pop_up = load(fight_pop_up_path).instantiate()
	add_child(fight_pop_up)
	change_game_state(SYNCED_GAME_STATE.GAME)
	
	GameAutoload.new_round.emit(current_map)
			
@rpc("call_local", "authority", "reliable")
func start_card_selection():
	if multiplayer.is_server():
		CheckpointAutoload.create_checkpoint("CARD_SELEC_SPAWN", -1)
	
	var card_selec: CARD_SELECTION = load(card_selection_path).instantiate()
	add_child(card_selec)
	CheckpointAutoload.i_reached("CARD_SELEC_SPAWN")
	
	if multiplayer.is_server():
		var success = await CheckpointAutoload.wait_for_all_players("CARD_SELEC_SPAWN", 15.0)
	
		if success:
			MpLogger.print_important("GAME: card selec checkpoint reached")
		else:
			MpLogger.print_important("GAME: card selec checkpoint timedout ):")
			
		change_game_state.rpc(SYNCED_GAME_STATE.CARD_SELECTION)
		card_selec.server_selection_initilialize()

func _server_set_spawn_points():
	var gen_spawn_nodes = get_tree().get_nodes_in_group("spawn_point")
	var gen_spawn_points: Array[Vector2] = GameAutoload.get_global_positions(gen_spawn_nodes)
	
	if gen_spawn_points.is_empty():
		MPLogger.print_error("GAME: No spawn points found on map!")
		return
	
	var selector_spawn_nodes= get_tree().get_nodes_in_group("selector_spawn_point")
	var selector_spawn_points : Array[Vector2] = GameAutoload.get_global_positions(selector_spawn_nodes)
	
	var shuffled_gen_spawn_points: Array[Vector2] = GameAutoload.shuffle_array(gen_spawn_points)
	var shuffled_selector_spawn_points: Array[Vector2] = GameAutoload.shuffle_array(selector_spawn_points)
	
	var selector_team = upcoming_stadium_selectors_teams[0] if !upcoming_stadium_selectors_teams.is_empty() else -1
	
	place_players_at_spawn_points.rpc(shuffled_gen_spawn_points, selector_team, shuffled_selector_spawn_points)
	
	if selector_team != -1:
		upcoming_stadium_selectors_teams.remove_at(0)

@rpc("authority", "call_local","reliable")
func place_players_at_spawn_points(points: Array[Vector2], selector_team: int = -1, selector_points: Array[Vector2] = []):
	var gen_point_index: int = 0
	var selector_point_index: int = 0
	for i in get_tree().get_nodes_in_group("player_nodes"):
		var all_players = get_tree().get_nodes_in_group("player_nodes")
		var player: PLAYER = i
		
		var players_spawn_point: Vector2
		
		if selector_team != -1 && player.team_key_refrence == selector_team:
			players_spawn_point= selector_points[selector_point_index]
			selector_point_index +=1
		else:
			players_spawn_point= points[gen_point_index]
			gen_point_index += 1
			
		player.global_position = players_spawn_point
		
	GameAutoload.spawn_points_set.emit()

@rpc("authority","call_local","reliable")
func change_game_state(new_game_state: SYNCED_GAME_STATE):
	MPLogger.print_info("GAME: state change to " + str(new_game_state))
	GameAutoload.game_state_changed.emit(new_game_state, active_game_sate)
	active_game_sate = new_game_state
	_destroy_all_bullets()

func _reset_upcoming_maps():
	MPLogger.print_important("GAME: Map order reset-")
	var player_count: int =get_tree().get_nodes_in_group("player_nodes").size()
	
	var exluded_map_indices: Array[int]
	
	if GameAutoload.debug_maps.is_empty():
		for i in range(0,GameAutoload.all_maps.size()):
			if !GameAutoload.playlist_exluded.has(i):
				MpLogger.print_info("GAME: map playlist add  "+ GameAutoload.all_maps[i].map_name)
				exluded_map_indices.append(i)
	else:
		exluded_map_indices = GameAutoload.debug_maps

	upcoming_maps_indices = GameAutoload.shuffle_array(exluded_map_indices)

func _initiate_map_change():
	if !multiplayer.is_server():
		return
		
	if upcoming_maps_indices.is_empty() || upcoming_maps_indices == null:
		_reset_upcoming_maps()
		
	change_map.rpc(upcoming_maps_indices[0])
	upcoming_maps_indices.remove_at(0)

@rpc("call_local","authority", "reliable")
func change_map(_new_map: int):
	if multiplayer.is_server():
		CheckpointAutoload.create_checkpoint("MAP_SPAWNED", -1)
	MPLogger.print_important("GAME: map change")
	var new_map: map_class = GameAutoload.all_maps[_new_map]
	_destroy_all_bullets()
	
	GameAutoload._id_counter = 0
	
	var load_screen: LOAD_SCREEN = load(loading_screen_path).instantiate()
	add_child(load_screen)
	load_screen.initailize_part_load(null, true, true)
	
	var pre_load_cover = GameAutoload.create_timer(.5)
	await pre_load_cover.timeout
	
	
	load_screen.remote_instant_part(new_map.map_prephap)
	active_map_node = load_screen.last_parts_loaded
	active_map_node.reparent(GameAutoload.y_sort_root, true)
	# need to figure this out for y sorting
	#_reparent_players_to_new_map()
	
	if multiplayer.is_server():
		var success = await CheckpointAutoload.wait_for_all_players("MAP_SPAWNED", 1.5)
			
		if success:
			MpLogger.print_important("LOAD_SCREEN: player spawn checkpoint reached")
		else:
			MpLogger.print_important("LOAD_SCREEN: player spawn checkpoin")
		_server_set_spawn_points()
		
		var time_stamp = NetworkAutoload.get_network_time()
		var load_buffer = .25
		load_screen.load_end.rpc(time_stamp, load_buffer)
	
	await GameAutoload.loaded
	
	RenderingServer.set_default_clear_color(new_map.background_color)
	
	current_map = new_map
	
func _reparent_players_to_new_map():
	MpLogger.print_important("GAME: players reparented to map node: " + active_map_node.name)
	for player: PLAYER in get_tree().get_nodes_in_group("player_nodes"):
		player.reparent(active_map_node, true)
	

func _destroy_all_bullets():
	var bullets = get_tree().get_nodes_in_group("BULLET")
	
	for bullet in bullets:
		var tween = create_tween()
		tween.tween_property(bullet, "modulate:a", 0.0, 0.3)
		tween.tween_callback(bullet.queue_free)
		
@rpc("call_local", "any_peer","reliable")
func add_vote(key: String, pid: int):
	if votes[key]["PLAYER_IDS"].has(pid) == false:
		votes[key]["AMOUNT"] += 1
		votes[key]["PLAYER_IDS"].append(pid)
		
		vote_added.emit(key, pid)
	
@rpc("call_local", "any_peer","reliable")
func remove_vote(key: String, pid: int):
	if votes[key]["PLAYER_IDS"].has(pid):
		votes[key]["AMOUNT"] -= 1
		votes[key]["PLAYER_IDS"].erase(pid)
		
		vote_removed.emit(key, pid)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("escape"):
		on_pause_pressed()
		
func on_pause_pressed():
	# might want to add more requirments
	if !cant_pause_states.has(active_game_sate) && pause_screen_ref == null:
		var pause_screen = load(pause_screen_path).instantiate()
		add_child(pause_screen)
		
		pause_screen_ref = pause_screen


func on_disconection(type: String, peer_id: int):
	match type:
		"PEER":
			match active_game_sate:
				SYNCED_GAME_STATE.PRE_GAME:
					PersonalAutoload.i_got_disconected.emit()
				
				SYNCED_GAME_STATE.GAME:
					PersonalAutoload.i_got_disconected.emit()
				
				SYNCED_GAME_STATE.PRE_ROUND_END:
					PersonalAutoload.i_got_disconected.emit()
				
				SYNCED_GAME_STATE.ROUND_END:
					PersonalAutoload.i_got_disconected.emit()
					
				SYNCED_GAME_STATE.CARD_SELECTION:
					PersonalAutoload.i_got_disconected.emit()
					
				SYNCED_GAME_STATE.LOBBY:
					#if multiplayer.is_server():
					if peer_id != 1:
						
						if multiplayer.is_server():
							var disconected_player: PLAYER = GameAutoload.get_player_from_ID(peer_id)
							disconected_player.remove_player.rpc(peer_id)
							
							remove_vote.rpc("LOBBY_READY", peer_id) # wont remove if not in
						
							MpLogger.print_info("GAME: lobby disconection recieved, removing player: " + str(peer_id))
						
					else:
						PersonalAutoload.i_got_disconected.emit()

					
				SYNCED_GAME_STATE.END_SCREEN:
					
					if peer_id != 1:
						
						if multiplayer.is_server():
							var disconected_player: PLAYER = GameAutoload.get_player_from_ID(peer_id)
							disconected_player.remove_player.rpc(peer_id)
						
							remove_vote.rpc("END_SCREEN_READY", peer_id) # wont remove if not in
						
							MpLogger.print_info("GAME: End Screen disconection recieved, removing player: " + str(peer_id))
							
					else:
						PersonalAutoload.i_got_disconected.emit()
						
					# need to make a state for end screen quit animation so you dont get disconected when the host skips the animation
				SYNCED_GAME_STATE.END_SCREEN_QUIT:
					pass
							
		"SERVER":
			PersonalAutoload.i_got_disconected.emit()
		"SELF":
			PersonalAutoload.i_got_disconected.emit()

@rpc("authority","call_local","reliable")
func remove_all_players():
	for player in get_tree().get_nodes_in_group("player_nodes"):
		var ID: int = player.stats["ID"]
		player.remove_player.rpc(ID)

func on_you_disconected():
	var disconect_scene: DISCONECTED_SCENE = load(disconected_path).instantiate()
	add_child(disconect_scene)
	disconect_scene.initialize("")
