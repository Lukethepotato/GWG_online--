extends CanvasLayer
class_name END_SCREEN

@export var player_count: int
#@export var every_players_stats: Array[Dictionary] need to use this in final version
@export var anim_player: AnimationPlayer
@export var loading_screen_prephab: PackedScene
@export var players_readied_up: int = 0
@export var ready_up_pressed: bool = false
@export var quit_pressed: bool = false

func _ready() -> void:
	#if !multiplayer.is_server():
		#.queue_free()
	anim_player.play("start")
	
func initialize(_player_count: int):
	player_count = _player_count
	#needs to be lots here since all player data is deleted
	
func _on_ready_up_pressed() -> void:
	if ready_up_pressed:
		return
	else:
		ready_up_pressed = true
	player_readied_up.rpc()
		
@rpc("any_peer","call_local","reliable")
func player_readied_up():
	players_readied_up += 1
	if players_readied_up >= player_count:
		
		var loading_screen:LOAD_SCREEN = loading_screen_prephab.instantiate()
		loading_screen.initalize_scene_load("res://Scenes/game.tscn", NetworkAutoload.party_started)
		GameAutoload.game_tree_node.add_child(loading_screen)


func _on_quit_pressed() -> void:
	if quit_pressed:
		return
	else:
		quit_pressed = true	
	
	somone_pressed_quit.rpc()

	
	
@rpc("any_peer","call_local","reliable")
func somone_pressed_quit():
	print("quit received")
	quit_pressed = true
	anim_player.play("Quit")
	await anim_player.animation_finished
	
	PersonalAutoload.gracefull_disconect()
