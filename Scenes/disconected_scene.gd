extends Node2D
class_name DISCONECTED_SCENE

@export var loading_screen_prephab: PackedScene
@export var start_screen_scene_path: String
@export var animation_player: AnimationPlayer

@export var await_input_text: String
var detecting_inputs = false
	
func initialize(disconect_text: String):
	# i need to add somthing to disable everything else like freeze time maybe i dunno
	if disconect_text != "":
		$CanvasLayer/SubViewportContainer/SubViewport/Control/Panel/RichTextLabel.text = disconect_text + disconect_text
		
		
	animation_player.play("intro")
	
	await animation_player.animation_finished
	detecting_inputs = true
	
func _input(event: InputEvent) -> void:
	if not event.is_pressed(): # only real presses continue, not mouse moves or controller stick drift
		return
	if detecting_inputs:
		var load_screen: LOAD_SCREEN = loading_screen_prephab.instantiate()
		add_child(load_screen)
		load_screen.initalize_scene_load(start_screen_scene_path)
		detecting_inputs = false
