extends CanvasLayer
class_name END_SCREEN

@export var player_count: int
#@export var every_players_stats: Array[Dictionary] need to use this in final version
@export var anim_player: AnimationPlayer
@export var quit_pressed: bool = false

@export var detecting_inputs: bool = false


func _ready() -> void:
	#if !multiplayer.is_server():
		#.queue_free()
	GameAutoload.player_removed.connect(on_player_removed)
	#NetworkAutoload.disconection.connect(on_disconection)
	PersonalAutoload.set_default_focus($"SubViewportContainer/SubViewport/Control/HBoxContainer/ready up")

	anim_player.play("start")
	await anim_player.animation_finished
	anim_player.play("loop")
	
func initialize(_player_count: int):
	player_count = _player_count
	#needs to be lots here since all player data is deleted
	
	# huh?
func on_player_removed():
	if multiplayer.is_server():
		check_all_readied.rpc()
		
#func on_disconection(type: String, peer_id: int):
	#pass
	##if peer_id == 1:
		##return
	##
	##if multiplayer.is_server():
		##check_all_readied.rpc()
		#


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
	if anim_player.is_playing():
		var skip_ready_check_anims: Array[String] = ["Quit", "Rematch"]
		if skip_ready_check_anims.has(anim_player.current_animation):
			return
	
	var players_readied_up: int = GameAutoload.game_tree_node.votes["END_SCREEN_READY"]["AMOUNT"]
	if players_readied_up >= get_tree().get_nodes_in_group("player_nodes").size():
		
		if multiplayer.is_server():
			detecting_inputs = true
			
		anim_player.play("Rematch")
		await anim_player.animation_finished
		rematch_initiated()
		
		
		
func rematch_initiated():
	GameAutoload.game_tree_node.votes["END_SCREEN_READY"]["AMOUNT"] = 0
	GameAutoload.game_tree_node.votes["END_SCREEN_READY"]["PLAYER_IDS"].clear()
	
	MPLogger.print_important("END_SCREEN: rematch intiated")
	# server needs to decide this
	var keep_perks: bool = true
	GameAutoload.rematch_initiated.emit(keep_perks)
	#received mainly on GAME
	
	# resyncing network time
	if not multiplayer.is_server():
		NetworkAutoload.sync_samples.clear()
		NetworkAutoload._perform_time_sync()
	
	await GameAutoload.loaded
	queue_free() # maybe put a loading screen here
	

func _on_quit_pressed() -> void:
	if quit_pressed:
		return
	else:
		quit_pressed = true	
	
	if multiplayer.is_server():
		MPLogger.print_info("END_SCREEN: server pressed quit")
		quit.rpc()
	else:
		MPLogger.print_info("END_SCREEN: client pressed quit")
		client_quit_prep.rpc(multiplayer.get_unique_id())
		quit()

@rpc("any_peer","call_local","reliable")
func client_quit_prep(PID: int):
	# makes so even if readied up before quit anim
	# game cant start until your player is removed and your fully disconected
	GameAutoload.game_tree_node.remove_vote("END_SCREEN_READY", PID)

@rpc("any_peer","call_local","reliable")
func quit():
	if anim_player.current_animation == "Quit":
		return
	
	MPLogger.print_important("END_SCREEN: quit received")

	GameAutoload.game_tree_node.change_game_state(GAME.SYNCED_GAME_STATE.END_SCREEN_QUIT)
	quit_pressed = true
	anim_player.play("Quit")
	detecting_inputs = true
	await anim_player.animation_finished
	
	PersonalAutoload.gracefull_disconect()
	MPLogger.print_important("END_SCREEN: called gracefull disconect")
	
func _input(event: InputEvent) -> void:
	if not event.is_pressed(): # only real presses skip, not mouse moves or controller stick drift
		return
	if detecting_inputs:
		if multiplayer.is_server():
			skip_cutscene.rpc()
			#this is only possible on server, once quit or rematch animation plays
			
		else:
			if anim_player.current_animation == "Quit":
				skip_cutscene()
				# the client can skip its own quit
	

@rpc("any_peer","call_local","reliable")
func skip_cutscene():
	anim_player.animation_finished.emit(anim_player.current_animation)
	#this emmits the animation finished signal early
	#skiping the animtion and letting everything else still happen
