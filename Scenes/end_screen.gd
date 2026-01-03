extends CanvasLayer
class_name END_SCREEN

@export var player_count: int
#@export var every_players_stats: Array[Dictionary] need to use this in final version
@export var anim_player: AnimationPlayer
@export var players_readied_up: int = 0
@export var ready_up_pressed: bool = false
@export var quit_pressed: bool = false

@export var detecting_inputs: bool = false

func _ready() -> void:
	#if !multiplayer.is_server():
		#.queue_free()
	anim_player.play("start")
	await anim_player.animation_finished
	anim_player.play("loop")
	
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
		
		if multiplayer.is_server():
			detecting_inputs = true
			
		anim_player.play("Rematch")
		await anim_player.animation_finished
		rematch_initiated()
		
		
		
func rematch_initiated():
	MPLogger.print_important("END_SCREEN: rematch intiated")
	# server needs to decide this
	var keep_perks: bool = true
	GameAutoload.rematch_initiated.emit(keep_perks)
	#received mainly on GAME
	await GameAutoload.loaded
	queue_free() # maybe put a loading screen here
	

func _on_quit_pressed() -> void:
	if quit_pressed:
		return
	else:
		quit_pressed = true	
	
	MPLogger.print_info("END_SCREEN: server pressed quit")
	somone_pressed_quit.rpc()

	
	
@rpc("any_peer","call_local","reliable")
func somone_pressed_quit():
	MPLogger.print_important("END_SCREEN: quit received")
	quit_pressed = true
	anim_player.play("Quit")
	if multiplayer.is_server():
		detecting_inputs = true
	await anim_player.animation_finished
	
	PersonalAutoload.gracefull_disconect()
	MPLogger.print_important("END_SCREEN: called gracefull disconect")
	
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	if detecting_inputs && multiplayer.is_server():
		on_server_skip_cutscene.rpc()
		#this is only possible on server, once quit or rematch animation plays
	

@rpc("authority","call_local","reliable")
func on_server_skip_cutscene():
	anim_player.animation_finished.emit(anim_player.current_animation)
	#this emmits the animation finished signal early
	#skiping the animtion and letting everything else still happen
