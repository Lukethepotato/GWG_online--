extends Node2D
class_name SPECTATE_MAN

enum STATE {NONE, PLAYER, SPEC_TRANS, SPECTATE}
var current_state = STATE.NONE

var in_spectate: bool =false
var currently_spectating: PLAYER = null

var follow_target_ref: Node2D

func _ready() -> void:
	GameAutoload.player_really_died.connect(_on_player_died)
	PersonalAutoload.non_mouse_input.connect(_on_input)
	GameAutoload.game_started.connect(on_game_started)
	GameAutoload.game_state_changed.connect(on_game_state_changed)
	GameAutoload.rematch_initiated.connect(on_rematch_initiated)
	
	#var timer = GameAutoload.create_timer(.5,true)
	#await timer.timeout

# need this here since card selection dont happen
func on_game_started():
	set_spectate(false)

func on_rematch_initiated():
	set_spectate(false)

func on_game_state_changed(new_state, old_state):
	match new_state:
		# switch to hover over player while its concealed
		GAME.SYNCED_GAME_STATE.CARD_SELECTION:
			change_state(STATE.PLAYER)
		

func change_state(change_to: STATE):
	current_state = change_to
	var enum_string = GameAutoload.get_enum_name(STATE, current_state)
	MpLogger.print_important("SPECTATION_MAN: specation state changed to: (" + enum_string+")")
	on_state_changed(change_to)
	
func on_state_changed(changed_to: STATE):
	match changed_to:
		STATE.NONE:
			pass
			
		STATE.PLAYER:
			set_spectate(false)
		
		STATE.SPEC_TRANS:
			pass
			
		STATE.SPECTATE:
			# dont want to set spec to true
			# at the end of the trans
			if in_spectate == false:
				set_spectate(true)
	

func set_spectate(spectate: bool):
	match spectate:
		true:
			in_spectate = true
			
		false:
			in_spectate = false
			
	
func _on_player_died(PID: int):
	if PID == multiplayer.get_unique_id():
		#change_state(s)
		change_state(STATE.SPECTATE)
		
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
	
	currently_spectating = new_player
	new_player.phantom_cam_ref.set_priority(10)
	

	
	
	
