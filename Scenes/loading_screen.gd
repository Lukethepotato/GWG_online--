extends CanvasLayer
class_name LOAD_SCREEN
@export var time_in_between_instantiates: float = .5
@export var nothing_timer: float =1
var to_instantiate: Array[PackedScene]

func _ready() -> void:
	hide()
	var parent = get_parent()
	if parent != get_tree().root:
		parent.remove_child(self)
		GameAutoload.game_tree_node.make_persistent(self)
	# Now it won't be destroyed when scenes change

func initailize_part_load(what_to_instantiate: Array[PackedScene]):
	to_instantiate = what_to_instantiate
	$AnimationPlayer.play("start")
	show()
	instantiate_parts()
		
func initalize_scene_load(scene_load_file_path: String):
	$AnimationPlayer.play("start")
	show()
	await $AnimationPlayer.animation_finished
	change_scene(scene_load_file_path)

func change_scene(scene_load_file_path: String):
	
	var before_timer = GameAutoload.create_timer(nothing_timer, true)
	await before_timer.timeout

	get_tree().call_deferred("change_scene_to_file", scene_load_file_path)
	
	$AnimationPlayer.play("end")
	await $AnimationPlayer.animation_finished
	GameAutoload.loaded.emit()
	queue_free()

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
	
	$AnimationPlayer.play("end")
 	
	await $AnimationPlayer.animation_finished
	GameAutoload.loaded.emit()
	queue_free()
