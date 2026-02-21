extends CanvasLayer
class_name LOAD_SCREEN
@export var time_in_between_instantiates: float = .5
@export var nothing_timer: float =1

var to_instantiate: PackedScene
static var last_parts_loaded: Node

# the time the synced timer subtracts from
# (clash royale style) # in secs
var synced_timer_length: float = 1.0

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


func initailize_part_load(what_to_instantiate: PackedScene):
	MPLogger.print_info("LOAD_SCREEN: started part load")
	
	to_instantiate = what_to_instantiate
	await GameAutoload.game_tree_node.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	instantiate_part()
	
		
func initalize_scene_load(scene_load_file_path: String):
	MPLogger.print_info("LOAD_SCREEN: started scene load")
	await GameAutoload.game_tree_node.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	await $AnimationPlayer.animation_finished
	change_scene(scene_load_file_path)
	
# a part load that needs to be controllel by the creator
#@rpc("call_local","authority","reliable")
func initalize_remote_part_load():
	MPLogger.print_info("LOAD_SCREEN: started remote part load")
	
	#to_instantiate = what_to_instan
	await GameAutoload.game_tree_node.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	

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

func instantiate_part():
	var before_timer = GameAutoload.create_timer(nothing_timer,true)
	await before_timer.timeout
	#those where for if theres nothing to intantiate\
	if last_parts_loaded != null:
		last_parts_loaded.call_deferred("queue_free")
	
	var cooldown_timer = GameAutoload.create_timer(time_in_between_instantiates,true)
	await cooldown_timer.timeout
	
	var part
	if to_instantiate != null:
		part = to_instantiate.instantiate()
		GameAutoload.game_viewport.add_child(part)
				
		last_parts_loaded = part
							
	$AnimationPlayer.play("end")
	GameAutoload.loaded.emit("PARTS")
	MPLogger.print_info("LOAD_SCREEN: emmit loaded")
	await $AnimationPlayer.animation_finished
	MPLogger.print_info("LOAD_SCREEN: quefree")
	queue_free()
	
#@rpc("call_local","authority","reliable")	
func remote_instant_part(to_instan: PackedScene):
	if last_parts_loaded != null:
		last_parts_loaded.call_deferred("queue_free")
	
	var part = to_instan.instantiate()
	GameAutoload.game_viewport.add_child(part)
	
	last_parts_loaded = part
	
	return part

@rpc("authority","call_local","reliable")
func remote_load_end(time_stamp: float = -1, delay: float = -1):
	if time_stamp != -1:
		await GameAutoload.create_synced_timer(time_stamp, 1)
	if delay != -1:
		await GameAutoload.create_timer(delay)
	
	$AnimationPlayer.play("end")
	GameAutoload.loaded.emit("PARTS")
	MPLogger.print_info("LOAD_SCREEN: emmit loaded")
	await $AnimationPlayer.animation_finished
	MPLogger.print_info("LOAD_SCREEN: quefree")
	queue_free()
	
	
	
	
	
	
