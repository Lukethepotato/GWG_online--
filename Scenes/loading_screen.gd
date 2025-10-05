extends CanvasLayer
class_name LOAD_SCREEN
@export var time_in_between_instantiates: float = .5
@export var nothing_timer: float =1
var to_instantiate: Array[PackedScene]

func initailize(what_to_instantiate: Array[PackedScene]):
	to_instantiate = what_to_instantiate
	$AnimationPlayer.play("start")
	instantiate_parts()

func instantiate_parts():
	var before_timer = GameAutoload.create_timer(nothing_timer,true)
	await before_timer.timeout
	#those where for if theres nothing to intantiate
	if to_instantiate != null:
		for i in range(to_instantiate.size()):
			var part = to_instantiate[i].instantiate()
			GameAutoload.game_tree_node.add_child(part)
			var cooldown_timer = GameAutoload.create_timer(time_in_between_instantiates,true)
				
			await cooldown_timer.timeout
	
	GameAutoload.loaded.emit()
	$AnimationPlayer.play("end")
 	
	await $AnimationPlayer.animation_finished
	queue_free()
