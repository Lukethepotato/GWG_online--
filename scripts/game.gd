extends Node2D

enum SYNCED_GAME_STATE {DORMENT, LOBBY, GAME, CARD_SELECTION, END_SCREEN}
@export var active_game_sate: SYNCED_GAME_STATE = SYNCED_GAME_STATE.LOBBY
@export var time_left: float
@export var current_map: map_class

#not meant to be changed in code
@export var all_map_resources: Array[map_class] 
@export var games_needed_to_win: int
@export var round_win_screen_prephab: PackedScene

#meant to put fuctions called from sever here
func _ready() -> void:
	GameAutoload.game_tree_node = self
	
	if multiplayer.is_server():
		GameAutoload.player_died.connect(round_win_check)
	
#called on server every time a player has died 
func round_win_check():
	var players_dead = 0
	var current_winner_PID = 0
	for i in get_tree().get_nodes_in_group("player_nodes"):
		var player_checking: PLAYER = i
		if player_checking.stats["DEATH"] == true:
			players_dead += 1
		if current_winner_PID != 0:
			current_winner_PID = i.stats["PID"]
		else:
			return
			# found multiple people still alive
	on_round_win.rpc(current_winner_PID)
			
@rpc("call_local","authority")
func on_round_win(winner_PID: int):
	var player_winner: PLAYER = GameAutoload.get_player_from_PID(winner_PID, get_tree())
	
	player_winner.game_stats["GAMES_WON"] += 1
	
	var round_win_screen: round_end_screen = round_win_screen_prephab.instantiate()
	round_win_screen.initailize(winner_PID)
	add_child(round_win_screen)
		
		

@rpc("call_local","authority")
func _change_map(new_map: int):
	if current_map != null:
		get_node(current_map.map_name)
	
	var new_map_prephab = all_map_resources[new_map].map_prephab.instantiate()
	add_child(new_map_prephab)
	current_map = all_map_resources[new_map]
	
