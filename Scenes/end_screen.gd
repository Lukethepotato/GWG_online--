extends CanvasLayer
class_name END_SCREEN

@export var player_count: int
#@export var every_players_stats: Array[Dictionary] need to use this in final version
@export var anim_player: AnimationPlayer
@export var quit_pressed: bool = false

@export var detecting_inputs: bool = false

func _ready() -> void:
	if multiplayer.is_server():
		GameAutoload.player_removed.connect(check_all_readied.rpc)
	#if !multiplayer.is_server():
		#.queue_free()
	anim_player.play("start")
	await anim_player.animation_finished
	anim_player.play("loop")
	
func initialize(_player_count: int):
	player_count = _player_count
	#needs to be lots here since all player data is deleted
	
	# huh?
	
func _on_ready_up_pressed() -> void:
	var already_readied: bool = GameAutoload.game_tree_node.votes["END_SCREEN_READY"]["PLAYER_IDS"].has(multiplayer.get_unique_id())
	
	if already_readied:
		return

	player_readied_up.rpc(multiplayer.get_unique_id())
		
@rpc("any_peer","call_local","reliable")
func player_readied_up(PID: int):
	GameAutoload.game_tree_node.add_vote("END_SCREEN_READY", PID)
	check_all_readied()
	
@rpc("any_peer","call_local","reliable")
func check_all_readied():
	var players_readied_up: int = GameAutoload.game_tree_node.votes["END_SCREEN_READY"]["AMOUNT"]
	if players_readied_up >= get_tree().get_nodes_in_group("player_nodes").size():
		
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
