extends Node

enum ROLL_STATE {NOT_IN_ROLL, SAFE_ROLL, UNSAFE_ROLL}
var timer
var game_tree_node: Node2D
	
func create_timer(duration: float, one_shot: bool = true) -> Timer:
	var timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = one_shot
	#timer.timeout.connect(callback)
	
	add_child(timer)
	timer.start()
	
	return timer
