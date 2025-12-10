extends CanvasLayer
class_name LOAD_SCREEN
@export var time_in_between_instantiates: float = .5
@export var nothing_timer: float =1
var to_instantiate: PackedScene
var last_parts_loaded: Array

func _enter_tree() -> void:
	hide()

func _ready() -> void:
	AudioParent.print_audio_state()
	GameAutoload.load_initiated.emit()
	var parent = get_parent()
	if parent != get_tree().root:
		parent.remove_child(self)
		GameAutoload.game_tree_node.make_persistent(self)
	
	# Now it won't be destroyed when scenes change

func initailize_part_load(what_to_instantiate: PackedScene, type: String = ""):
	MPLogger.print_info("LOAD_SCREEN: started part load")
	
	to_instantiate = what_to_instantiate
	await GameAutoload.game_tree_node.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	instantiate_part(type)
	
		
func initalize_scene_load(scene_load_file_path: String):
	MPLogger.print_info("LOAD_SCREEN: started scene load")
	await GameAutoload.game_tree_node.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	await $AnimationPlayer.animation_finished
	change_scene(scene_load_file_path)
	

func change_scene(scene_load_file_path: String):
	
	var before_timer = GameAutoload.create_timer(nothing_timer, true)
	await before_timer.timeout

	get_tree().call_deferred("change_scene_to_file", scene_load_file_path)
	GameAutoload.loaded.emit(scene_load_file_path)
	$AnimationPlayer.play("end")
	MPLogger.print_info("LOAD_SCREEN: emmit loaded")
	await $AnimationPlayer.animation_finished
	MPLogger.print_info("LOAD_SCREEN: quefree")
	queue_free()

func instantiate_part(type: String):
	var before_timer = GameAutoload.create_timer(nothing_timer,true)
	await before_timer.timeout
	#those where for if theres nothing to intantiate\
	for i in last_parts_loaded:
		i.queue_free()
	last_parts_loaded.clear()
	
	var part
	if to_instantiate != null:
		part = to_instantiate.instantiate()
		GameAutoload.game_viewport.add_child(part)
				
		last_parts_loaded.append(part)
		
		match type:
			"":
				pass
			"MAP":
				
				CheckpointAutoload.i_reached("MAP_SPAWNED")
				var game: GAME = GameAutoload.game_tree_node
				if game.active_map_node != null:
					game.active_map_node.call_deferred("queue_free")
				game.active_map_node = part
		
	var cooldown_timer = GameAutoload.create_timer(time_in_between_instantiates,true)
	await cooldown_timer.timeout
		
	
	$AnimationPlayer.play("end")
	GameAutoload.loaded.emit("PARTS")
	MPLogger.print_info("LOAD_SCREEN: emmit loaded")
	await $AnimationPlayer.animation_finished
	MPLogger.print_info("LOAD_SCREEN: quefree")
	queue_free()
	
	
