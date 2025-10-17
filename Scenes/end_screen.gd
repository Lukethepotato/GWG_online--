extends CanvasLayer
class_name END_SCREEN
@export var anim_player: AnimationPlayer
@export var loading_screen_prephab: PackedScene

func _ready() -> void:
	if !multiplayer.is_server():
		$Control/HBoxContainer/lobby.queue_free()
	anim_player.play("start")
	



func _on_quit_pressed() -> void:
	if !multiplayer.is_server():
		anim_player.play("Quit")
		await anim_player.animation_finished
		NetworkAutoload.graceful_client_disconnect()
	else:
		server_pressed_quit.rpc()
	
@rpc("authority","call_local","reliable")
func server_pressed_quit():
	anim_player.play("Quit")
	await anim_player.animation_finished
	if multiplayer.is_server():
		NetworkAutoload.gracefull_server_shutting_down()
	else:
		NetworkAutoload.graceful_client_disconnect()
	
	#var loading_screen:LOAD_SCREEN = loading_screen_prephab.instantiate()
	#loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn")
	
