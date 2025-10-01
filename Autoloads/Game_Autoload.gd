extends Node

enum ROLL_STATE {NOT_IN_ROLL, SAFE_ROLL, UNSAFE_ROLL}
var timer
var game_tree_node: Node2D

signal player_died
	
func create_timer(duration: float, one_shot: bool = true) -> Timer:
	var timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = one_shot
	#timer.timeout.connect(callback)
	
	add_child(timer)
	timer.start()
	
	return timer
	
func get_player_from_PID(search_PID: int, tree: SceneTree) -> PLAYER:
	for i in tree.get_nodes_in_group("player_nodes"):
		var player: PLAYER = i
		i.PID = search_PID
		return i
				
	return null
				
	
	
