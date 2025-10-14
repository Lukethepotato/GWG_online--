extends Node2D
class_name DISCONECTED_SCENE

@export var loading_screen: PackedScene
@export var start_screen_scene: PackedScene
@export var animation_player: AnimationPlayer

@export var await_input_text: String

	
func initialize(disconect_text: String):
	if disconect_text != null || disconect_text != "":
		$Control/Panel/RichTextLabel.text = disconect_text + disconect_text
		
		
	animation_player.play("intro")
