extends Node

enum ROLL_STATE {NOT_IN_ROLL, SAFE_ROLL, UNSAFE_ROLL}
var timer
var game_tree_node: GAME

#these should be synced across network, meaing there called from rpc functions
signal game_started(new_map: map_class)
signal player_died(PID: int)
signal player_really_died(PID: int) #when player die with no lives left
signal player_shot(damage: int, position: Vector2, bullet_type: String) 
signal new_round(new_map: map_class)
signal loaded #called once all intsiated but before "end" anim
signal game_state_changed(new_state, old_state)
signal player_changed_teams

var dead_players: Array[PLAYER]
var alive_players: Array[PLAYER]
	
func create_timer(duration: float, one_shot: bool = true) -> Timer:
	var timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = one_shot
	#timer.timeout.connect(callback)
	
	add_child(timer)
	timer.start()
	
	return timer

#meant to only be called and received from server
func get_random_map_index() -> int:
	var new_map_int = randf_range(0, game_tree_node.all_map_resources.size() -1)
	return new_map_int
	
func get_player_from_PID(search_PID: int, tree: SceneTree) -> PLAYER:
	for i in tree.get_nodes_in_group("player_nodes"):
		var player: PLAYER = i
		if i.stats["PID"] == search_PID:
			return i
				
	return null
				
	
	
