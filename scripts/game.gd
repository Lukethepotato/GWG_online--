extends Node2D
class_name GAME

enum SYNCED_GAME_STATE { LOBBY, GAME, ROUND_END, CARD_SELECTION, END_SCREEN}
enum IN_GAME_STATE {DORMENT, FIGHT, CARD_SELECTION}
@export var active_in_game_state: IN_GAME_STATE = IN_GAME_STATE.DORMENT
@export var active_game_sate: SYNCED_GAME_STATE = SYNCED_GAME_STATE.LOBBY
@export var time_left: float
@export var current_map: map_class
@export var teams: Array[Dictionary] = [ #syncronized on change by multiplayer syncronizer
	{"TEAM_NAME": "red team", "TEAM_COLOR": Color.RED, "TEAM_PLAYERS_PIDS": [], "ROUNDS_WON" : 0, "KEY": 0},
	{"TEAM_NAME": "blue team", "TEAM_COLOR": Color.BLUE, "TEAM_PLAYERS_PIDS": [],"ROUNDS_WON" : 0, "KEY": 1},
	{"TEAM_NAME": "green team", "TEAM_COLOR": Color.GREEN, "TEAM_PLAYERS_PIDS": [],"ROUNDS_WON" : 0, "KEY": 2},
	{"TEAM_NAME": "yellow team", "TEAM_COLOR": Color.YELLOW, "TEAM_PLAYERS_PIDS": [],"ROUNDS_WON" : 0, "KEY": 3},
]
@export var team_stats: Dictionary = {
	"STANDINGS": [0]
}

@export var round_stats: Array[Dictionary] = []

#not meant to be changed in code
@export var round_win_screen_prephab: PackedScene
@export var loading_screen_prephab: PackedScene
@export var lobby_prephab: PackedScene
@export var disconected_prephab: PackedScene
@export var end_screen: PackedScene
@export var card_selection: PackedScene
@export var round_end_buffer: float

@export var rounds_to_win_game: int = 5


@export var player_UI: PackedScene


var upcoming_maps_indices: Array[int]
var upcoming_stadium_selectors_teams: Array[int]
var active_map_node = null

# emmited when spawn points set
# used to wait to end loading screen
signal spawn_points_set

# in final release everyone have own discard pile but for now
# the discard is shared so I keep it here

# but when done it will be kept on the player most likly
var discard_pile: Array[Card] = []





#meant to put fuctions called from sever here
func _ready() -> void:
	GameAutoload.game_tree_node = self
	GameAutoload.game_viewport = $CanvasLayer/SubViewportContainer/SubViewport
	GameAutoload.game_started.connect(on_game_started)
	GameAutoload.rematch_initiated.connect(initiate_rematch.rpc)
	GameAutoload.hitstop_man = $"CanvasLayer/SubViewportContainer/SubViewport/hitstop man"
	
	NetworkAutoload.party_started.connect(on_party_started)
	NetworkAutoload.disconection.connect(on_disconection)
	PersonalAutoload.i_got_disconected.connect(on_you_disconected)
	
	
	

#when computer joins party or just started one
func on_party_started():
	if multiplayer.is_server():
		MPLogger.print_important("server started party")
		GameAutoload.player_really_died.connect(round_win_check)
		$CanvasLayer/SubViewportContainer/SubViewport/MultiplayerSpawner.spawn(multiplayer.get_unique_id())
		change_game_state.rpc(SYNCED_GAME_STATE.LOBBY)
		
	NetworkAutoload.start_continuous_ping(2)
	
	var lobby: LOBBY = lobby_prephab.instantiate()
	add_child(lobby)
	
	
#called on server every time a player has died 
func round_win_check(PID):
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
			
	change_game_state.rpc(SYNCED_GAME_STATE.ROUND_END)		
	on_round_win.rpc(current_winner_team)
	
			
@rpc("call_local","authority", "reliable")
func on_round_win(round_winner: int):
	GameAutoload.last_player_died.emit()
	MPLogger.print_important("GAME: team: " + str(round_winner) + " has won round")
	
	var winning_team: Dictionary = teams[round_winner]
	#for i in winning_team["TEAM_PLAYERS_PIDS"]:
		#var winning_player: PLAYER = GameAutoload.get_player_from_PID(i, get_tree())
		#winning_player.game_stats["ROUNDS_WON"] +=1
		
	teams[round_winner]["ROUNDS_WON"] += 1
	if multiplayer.is_server():
		update_team_standings.rpc()
	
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
		var round_win_screen: round_end_screen = round_win_screen_prephab.instantiate()
		add_child(round_win_screen)
		round_win_screen.initailize(round_winner)
		
		# this is so the game waits untill the round end screen covers the screen
		# so that the players cant see the goblins being disabled
		var timer = GameAutoload.create_timer(.5, true)
		await timer.timeout
		GameAutoload.round_end.emit(round_winner)

@rpc("authority","call_local","reliable")
func update_team_standings():
	var standings: Array[int] = []
	
	# Create array of team indices [0, 1, 2, 3]
	for i in range(teams.size()):
		standings.append(i)
	
	# Sort indices based on rounds won (deterministic tiebreaker)
	standings.sort_custom(func(a, b):
		var team_a = teams[a]
		var team_b = teams[b]
		
		# Primary: Most rounds won
		if team_a["ROUNDS_WON"] != team_b["ROUNDS_WON"]:
			return team_a["ROUNDS_WON"] > team_b["ROUNDS_WON"]
		
		# Tiebreaker 1: Team with more players (more challenging win)
		if team_a["TEAM_PLAYERS_PIDS"].size() != team_b["TEAM_PLAYERS_PIDS"].size():
			return team_a["TEAM_PLAYERS_PIDS"].size() < team_b["TEAM_PLAYERS_PIDS"].size()
		
		# Tiebreaker 2: Use KEY (deterministic, same on all clients)
		return team_a["KEY"] < team_b["KEY"]
	)
	
	# Store in team_stats
	team_stats["STANDINGS"] = standings
	
	# Debug print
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
	var _end_screen: END_SCREEN = end_screen.instantiate()
	add_child(_end_screen)
	
	var final_rankings: Array[int] #havent figured out ranking code yet
	var player_count: int = get_tree().get_nodes_in_group("player_nodes").size()
	#this is temmparary untill I get final rankings and can use that
	_end_screen.initialize(player_count)
	
	if multiplayer.is_server():
		change_game_state.rpc(SYNCED_GAME_STATE.END_SCREEN)
	
	GameAutoload.game_ended.emit(final_rankings)
	#if multiplayer.is_server():
		#
		#remove_all_players.rpc()
#emmited from lobby on all devices (bulk of game start code their)
func on_game_started(new_map: map_class):
	if multiplayer.is_server():
		_initiate_map_change()
	var player_ui = player_UI.instantiate()
	reset_round_stats()
	add_child(player_ui)
	

func reset_round_stats():
	var round_stats_dict: Dictionary = {
	# first died to last died (winner)
	"PLAYER_DEATH_ORDER" : [],
	# first to last
	"TEAM_STANDINGS": [],
	"WINNING_TEAM": 0,
	}
	
	round_stats.append(round_stats_dict.duplicate())
		
@rpc("authority", "call_local", "reliable")
func initiate_rematch(keep_stats: bool):
	if multiplayer.is_server():
		start_new_round.rpc()
		await GameAutoload.loaded
		change_game_state.rpc(SYNCED_GAME_STATE.GAME)
	
	reset_team_stats_on_rematch()
		
	
func reset_team_stats_on_rematch():
	for i in teams:
		i["ROUNDS_WON"] = 0
	team_stats["STANDINGS"].clear()
	

@rpc("call_local", "authority", "reliable")
func start_new_round():
	if multiplayer.is_server():
		change_game_state.rpc(SYNCED_GAME_STATE.GAME)
	GameAutoload.alive_players.clear()
	GameAutoload.dead_players.clear()
	reset_round_stats()

	#players all apened to alive players on "new_round" func
	
	
	#var load_screen: LOAD_SCREEN = loading_screen_prephab.instantiate()
	#add_child(load_screen)
	_initiate_map_change()
	
	await GameAutoload.loaded
	
	GameAutoload.new_round.emit(current_map)
			
@rpc("call_local", "authority", "reliable")
func start_card_selection():
	if multiplayer.is_server():
		CheckpointAutoload.create_checkpoint.rpc("CARD_SELEC_SPAWN", -1)
	
	var card_selec: CARD_SELECTION = card_selection.instantiate()
	add_child(card_selec)
	CheckpointAutoload.i_reached("CARD_SELEC_SPAWN")
			
	
	
	if multiplayer.is_server():
		# waiting for everyone to instatiate the card selec screen 
		# before it calls an rpc on it
		var success = await CheckpointAutoload.wait_for_all_players("CARD_SELEC_SPAWN", 15.0)
	
		if success:
			MpLogger.print_important("GAME: card selec checkpoint reached")
				
		else:
			MpLogger.print_important("GAME: card selec checkpoint timedout ):")
			
		change_game_state.rpc(SYNCED_GAME_STATE.CARD_SELECTION)
		card_selec.server_selection_initilialize()
		#I removed this from here and put it in the card selection
		# so I can make sure the intro plays
		# card_selec.summon_cards.rpc(randi())
	
	
	
	
		
# might need to add somthing to make teamates spawn next to eachother
func _server_set_spawn_points():
	var gen_spawn_nodes = get_tree().get_nodes_in_group("spawn_point")
	var gen_spawn_points: Array[Vector2] = GameAutoload.get_global_positions(gen_spawn_nodes)
	
	var selector_spawn_nodes= get_tree().get_nodes_in_group("selector_spawn_point")
	var selector_spawn_points : Array[Vector2] = GameAutoload.get_global_positions(selector_spawn_nodes)
	
	var shuffled_gen_spawn_points: Array[Vector2] = GameAutoload.shuffle_array(gen_spawn_points)
	var shuffled_selector_spawn_points: Array[Vector2] = GameAutoload.shuffle_array(selector_spawn_points)
	
	var selector_team = upcoming_stadium_selectors_teams.get(0)
	if selector_team == null:
		selector_team = -1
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
		
	spawn_points_set.emit()
		
		
		
@rpc("authority","call_local","reliable")
func change_game_state(new_game_state: SYNCED_GAME_STATE):
	MPLogger.print_info("GAME: state change to " + str(new_game_state))
	GameAutoload.game_state_changed.emit(new_game_state, active_game_sate)
	active_game_sate = new_game_state
	_destroy_all_bullets()

func _reset_upcoming_maps():
	MPLogger.print_important("GAME: Map order reset-")
	var player_count: int =get_tree().get_nodes_in_group("player_nodes").size()
	#if player_count <= 3:
		#map_playlist = GameAutoload.maps_1_3
		## 
		#
	#elif player_count <= 6:
		#map_playlist = GameAutoload.maps_4_6
		#
	#else:
		#map_playlist = GameAutoload.maps_7_8
		#
		
	
	#var exluded_all_maps
	var exluded_map_indices: Array[int]
	
	if GameAutoload.debug_maps.is_empty():
		for i in range(0,GameAutoload.all_maps.size()):
			if !GameAutoload.playlist_exluded.has(i):
				MpLogger.print_info("GAME: map playlist add  "+ GameAutoload.all_maps[i].map_name)
				exluded_map_indices.append(i)
				
	else:
		exluded_map_indices = GameAutoload.debug_maps

	upcoming_maps_indices = GameAutoload.shuffle_array(exluded_map_indices)

#only spososed to be done on server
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
	#its set to the viewport node in the map script on ready
	
	#make sure all objects with UIDS destroyed before do this
	GameAutoload._id_counter = 0
	
	var load_screen: LOAD_SCREEN = loading_screen_prephab.instantiate()
	add_child(load_screen)
	load_screen.initalize_remote_part_load()
	
	var pre_load_cover = GameAutoload.create_timer(1)
	await pre_load_cover.timeout
	
	load_screen.remote_instant_part(new_map.map_prephap)
	
	
	
	
	
	# not perfect but will happen before loading screen ends 
	if multiplayer.is_server():
		var success = await CheckpointAutoload.wait_for_all_players("MAP_SPAWNED", 3.0)
			
		if success:
			MpLogger.print_important("LOAD_SCREEN: player spawn checkpoint reached")
		else:
			MpLogger.print_important("LOAD_SCREEN: player spawn checkpoin")
		_server_set_spawn_points()
		
		var time_stamp = NetworkAutoload.get_network_time()
		load_screen.remote_load_end.rpc(time_stamp)
	
	await GameAutoload.loaded
	
	RenderingServer.set_default_clear_color(Color(new_map.background_color))
	
	#if multiplayer.is_server():
		#_server_set_spawn_points(new_map)
		
	# spawn point setting put in load screen
	
	current_map = new_map

func _destroy_all_bullets():
	var bullets = get_tree().get_nodes_in_group("BULLET")
	
	for bullet in bullets:
		# Create a tween for fade effect
		var tween = create_tween()
		tween.tween_property(bullet, "modulate:a", 0.0, 0.3)
		tween.tween_callback(bullet.queue_free)
	
	#print("Cleared ", bullets.size(), " bullets with fade effect")
	
func make_persistent(node):
	get_tree().root.add_child(node)
	# Now it won't be destroyed when scenes change
	
func on_disconection(type: String, peer_id: int):
	match type:
		"PEER":
			match active_game_sate:
				SYNCED_GAME_STATE.GAME:
					PersonalAutoload.i_got_disconected.emit()
				SYNCED_GAME_STATE.ROUND_END:
					PersonalAutoload.i_got_disconected.emit()
				SYNCED_GAME_STATE.CARD_SELECTION:
					PersonalAutoload.i_got_disconected.emit()
				
				SYNCED_GAME_STATE.LOBBY:
					if multiplayer.is_server():
						var disconected_player: PLAYER = GameAutoload.get_player_from_PID(peer_id)
						disconected_player.remove_player.rpc(peer_id)
				SYNCED_GAME_STATE.END_SCREEN:
					
					if multiplayer.is_server():
						var disconected_player: PLAYER = GameAutoload.get_player_from_PID(peer_id)
						disconected_player.remove_player.rpc(peer_id)
						
					#just gotta make sure all data and results put on stuff second game ends
					
		
		"SERVER":
			PersonalAutoload.i_got_disconected.emit()
			
		"SELF":
			PersonalAutoload.i_got_disconected.emit()
@rpc("authority","call_local","reliable")
func remove_all_players():
	for player in get_tree().get_nodes_in_group("player_nodes"):
		var pid: int = player.stats["PID"]
		player.remove_player.rpc(pid)

func on_you_disconected():
	var disconect_scene: DISCONECTED_SCENE = disconected_prephab.instantiate()
	add_child(disconect_scene)
	disconect_scene.initialize("")

	
