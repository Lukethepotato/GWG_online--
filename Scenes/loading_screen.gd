extends CanvasLayer
class_name LOAD_SCREEN
@export var time_in_between_instantiates: float = .5
@export var nothing_timer: float =1


var scene_root: Node
var to_instantiate: PackedScene
static var last_parts_loaded: Node

# the time the synced timer subtracts from
# (clash royale style) # in secs
var synced_timer_length: float = 1.0

var loaded_text: String = "PARTS" # the text that goes along with the "loaded" signal

signal actually_loaded # when the part has been instianted or the scene has changed, but the load screen is still up


func _enter_tree() -> void:
	hide()
	
# Now it won't be destroyed when scenes change
func _ready() -> void:
	
	GameAutoload.all_loading_screens.append(self)
	AudioParent.print_audio_state()
	GameAutoload.load_initiated.emit()
	
	var parent = get_parent()
	parent.remove_child(self)
		
	#if _scene_root == null:
		#scene_root = GameAutoload.game_tree_node # last ditch effort
	scene_root = GameAutoload.get_root_parent()
	
	if scene_root == null:
		scene_root = GameAutoload.game_tree_node
		
	scene_root.get_tree().root.add_child(self)


func initailize_part_load(what_to_instantiate: PackedScene = null, remote_start: bool = false, remote_end: bool = false):
	MPLogger.print_info("LOAD_SCREEN: started part load")
	loaded_text = "PARTS"
	
	to_instantiate = what_to_instantiate
	await scene_root.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	
	
	if remote_start == false: # if remote_start, instantiate_part (the start of the load) needs to be called remotely
		instantiate_part()
		
	await actually_loaded	
	
	if remote_end == false: #if remote_end, load_end (the end of the load) needs to be called remotely
		load_end()
	
		
func initalize_scene_load(scene_load_file_path: String, remote_start: bool = false, remote_end: bool = false):
	MPLogger.print_info("LOAD_SCREEN: started scene load")
	loaded_text = scene_load_file_path
	
	await scene_root.get_tree().process_frame
	show()
	$AnimationPlayer.play("start")
	await $AnimationPlayer.animation_finished
	
	if remote_start == false:
		change_scene(scene_load_file_path)
		
	await actually_loaded	
		
	if remote_end == false:
		load_end()
	
# a part load that needs to be controllel by the creator
#@rpc("call_local","authority","reliable")
	

func change_scene(scene_load_file_path: String):
	#var before_timer = GameAutoload.create_timer(nothing_timer, true)
	#await before_timer.timeout

	get_tree().call_deferred("change_scene_to_file", scene_load_file_path)
	
	await scene_root.get_tree().process_frame
	
	actually_loaded.emit()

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
	
	actually_loaded.emit()	
	
#@rpc("call_local","authority","reliable")	
func remote_instant_part(to_instan: PackedScene):
	if last_parts_loaded != null:
		last_parts_loaded.call_deferred("queue_free")
	
	var part = to_instan.instantiate()
	GameAutoload.game_viewport.add_child(part)
	
	last_parts_loaded = part


@rpc("authority","call_local","reliable")
func load_end( time_stamp: float = -1, delay: float = -1):
	if time_stamp != -1:
		await GameAutoload.create_synced_timer(time_stamp, 1)
	if delay != -1:
		await GameAutoload.create_timer(delay)
	
	$AnimationPlayer.play("end")
	GameAutoload.loaded.emit(loaded_text)
	MPLogger.print_info("LOAD_SCREEN: emmit loaded")
	await $AnimationPlayer.animation_finished
	MPLogger.print_info("LOAD_SCREEN: quefree")
	
	GameAutoload.all_loading_screens.erase(self) # could remove the wrong load screen
	
	queue_free()
	
	
	
	
	
	
