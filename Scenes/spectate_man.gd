extends Node2D
class_name SPECTATE_MAN
var in_spectate: bool =false
var your_phantom_cam: PhantomCamera2D
var currently_spectating: PLAYER = null

func _ready() -> void:
	GameAutoload.player_really_died.connect(_on_player_died)
	PersonalAutoload.non_mouse_input.connect(_on_input)
	GameAutoload.game_started.connect(_on_new_round)
	GameAutoload.game_state_changed.connect(on_game_state_changed)
	
	#var timer = GameAutoload.create_timer(.5,true)
	#await timer.timeout

func on_game_state_changed(new_state, old_state):
	match new_state:
		GAME.SYNCED_GAME_STATE.CARD_SELECTION:
			your_phantom_cam = PersonalAutoload.governed_player.phantom_cam_ref
			turn_spectate_on(false)
				
	

func turn_spectate_on(spectate: bool):
	match spectate:
		true:
			in_spectate = true
			your_phantom_cam.set_priority(0)
		false:
			
			set_all_priority_to_0()
				
			in_spectate = false
			your_phantom_cam.set_priority(10)
			
func set_all_priority_to_0():
	for i in get_tree().get_nodes_in_group("player_nodes"):
				var player: PLAYER = i
				player.phantom_cam_ref.set_priority(0)

func _on_new_round(new_map):
	your_phantom_cam = PersonalAutoload.governed_player.phantom_cam_ref
	turn_spectate_on(false)
	
func _on_player_died(PID: int):
	if PID == multiplayer.get_unique_id():
		turn_spectate_on(true)
		_intiate_change_spectation()
		
	elif in_spectate:
		if currently_spectating == null || PID == currently_spectating.stats["PID"]:
			_intiate_change_spectation()
			
	
func _on_input():
	if in_spectate:
		_intiate_change_spectation()

	
func _intiate_change_spectation():
	var game: GAME = GameAutoload.game_tree_node
	
	if game.active_game_sate != game.SYNCED_GAME_STATE.GAME:
		return
	if GameAutoload.alive_players.size() == 0:
		return
	if multiplayer.multiplayer_peer == null:
		return
	
	
	if currently_spectating == null || !GameAutoload.alive_players.has(currently_spectating):
		change_spectation(GameAutoload.alive_players[0])
		return
		
	var player_spec_index = GameAutoload.alive_players.find(currently_spectating)
	if player_spec_index+1 > GameAutoload.alive_players.size() -1:
		change_spectation(GameAutoload.alive_players[0])
		
	else:
		change_spectation(GameAutoload.alive_players[player_spec_index + 1])
		
func change_spectation(new_player:PLAYER):
	
	set_all_priority_to_0()
	currently_spectating = new_player
	new_player.phantom_cam_ref.set_priority(10)
	

	
	
	
