extends Node2D
class_name SPECTATE_MAN

enum STATE {NONE, PLAYER, SPECTATE}
enum SPECTATION_STATE {NONE, TRANS, SPECTATE}

var current_state = STATE.NONE
var current_spectate_state = SPECTATION_STATE.NONE
var currently_spectating: PLAYER = null
var follow_target_ref: Node2D

# Transition settings
@export var transition_duration: float = 0.5
@export var follow_smoothness: float = 0.15  # Lower = smoother but slower

var active_tween: Tween = null

func _ready() -> void:
	
	GameAutoload.player_really_died.connect(_on_player_died)
	GameAutoload.game_state_changed.connect(_on_game_state_changed)
	GameAutoload.spawn_points_set.connect(_on_players_placed_at_spawn)


func _process(delta: float) -> void:
	if PersonalAutoload.governed_player:
		follow_target_ref = PersonalAutoload.governed_player.get_node("follow target")
	
	_detect_inputs()
	
	if current_spectate_state == SPECTATION_STATE.SPECTATE:
		_smooth_follow_player(delta)

# ========== STATE MANAGEMENT ==========

func change_state(new_state: STATE) -> void:
	if current_state == new_state:
		return
		
	current_state = new_state
	var enum_string = GameAutoload.get_enum_name(STATE, current_state)
	MpLogger.print_important("SPECTATE_MAN: State changed to: %s" % enum_string)
	_on_state_changed(new_state)

func _on_state_changed(new_state: STATE) -> void:
	match new_state:
		STATE.NONE:
			change_spectation_state(SPECTATION_STATE.NONE)
			
		STATE.PLAYER: 
			change_spectation_state(SPECTATION_STATE.NONE)
			currently_spectating = null
			
		STATE.SPECTATE:
			change_spectation_state(SPECTATION_STATE.TRANS)
			_initiate_spectate_change()
			

func change_spectation_state(new_state: SPECTATION_STATE) -> void:
	if current_spectate_state == new_state:
		return
		
	current_spectate_state = new_state
	var enum_string = GameAutoload.get_enum_name(SPECTATION_STATE, current_spectate_state)
	MpLogger.print_info("SPECTATE_MAN: Spectation state changed to: %s" % enum_string)

# ========== GAME EVENT HANDLERS ==========

func _on_game_state_changed(new_state, old_state) -> void:
	match new_state:
		GAME.SYNCED_GAME_STATE.CARD_SELECTION:
			pass
			
func _on_players_placed_at_spawn():
	change_state(STATE.PLAYER)
	MpLogger.print_info("SPECTATE_MAN: players placed at spawn so state changed to PLAYER")

func _on_player_died(PID: int) -> void:
	if PID == multiplayer.get_unique_id():
		change_state(STATE.SPECTATE)
		return
	
	# If spectating and the player we're watching died
	if current_spectate_state != SPECTATION_STATE.NONE:
		if currently_spectating == null or PID == currently_spectating.stats["PID"]:
			_initiate_spectate_change()

# ========== INPUT HANDLING ==========

func _detect_inputs() -> void:
	if current_state != STATE.SPECTATE:
		return
	
	if current_spectate_state != SPECTATION_STATE.SPECTATE:
		return
		
	var direction = int(Input.get_axis("left", "right"))
	if direction != 0:
		_initiate_spectate_change(direction)

func _initiate_spectate_change(direction: int = 0) -> void:
	var game: GAME = GameAutoload.game_tree_node
	
	# Validation checks
	if game.active_game_sate != game.SYNCED_GAME_STATE.GAME:
		return
	if GameAutoload.alive_players.is_empty():
		return
	if multiplayer.multiplayer_peer == null:
		return
	
	
	# If no one is being spectated or current target is dead
	# cant see it cuz on right 
	# but this also happens if direction == -1
	if currently_spectating == null or not GameAutoload.alive_players.has(currently_spectating) or direction == 0:
		var closest_player = GameAutoload.find_closest_player(follow_target_ref.global_position)
		_change_spectate_target(closest_player)
		return
	
	# Cycle through alive players
	var current_index = GameAutoload.alive_players.find(currently_spectating)
	var new_index = current_index + direction
	var alive_count = GameAutoload.alive_players.size()
	
	# Wrap around
	if new_index >= alive_count:
		new_index = 0
	elif new_index < 0:
		new_index = alive_count - 1
	
	_change_spectate_target(GameAutoload.alive_players[new_index])

# ========== SPECTATION LOGIC ==========

func _change_spectate_target(new_player: PLAYER) -> void:
	if new_player == null:
		return
	
	currently_spectating = new_player
	MpLogger.print_info("SPECTATE_MAN: Now spectating %s" % new_player.steam_stats["NAME"])
	
	# Start transition
	change_spectation_state(SPECTATION_STATE.TRANS)
	_transition_to_player(new_player)

func _transition_to_player(target_player: PLAYER) -> void:
	if active_tween:
		active_tween.kill()
	
	active_tween = create_tween()
	active_tween.set_ease(Tween.EASE_IN_OUT)
	active_tween.set_trans(Tween.TRANS_CUBIC)
	
	active_tween.tween_property(
		follow_target_ref,
		"global_position",
		target_player.global_position,
		transition_duration
	)
	
	await active_tween.finished
	
	# Transition complete, start smooth following
	change_spectation_state(SPECTATION_STATE.SPECTATE)

func _smooth_follow_player(delta: float) -> void:
	if currently_spectating == null or not is_instance_valid(currently_spectating):
		return
	
	# Smoothly lerp to the player's position
	follow_target_ref.global_position = follow_target_ref.global_position.lerp(
		currently_spectating.global_position,
		follow_smoothness
	)
