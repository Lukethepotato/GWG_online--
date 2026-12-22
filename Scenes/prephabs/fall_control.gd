extends Node2D
class_name FALL_CONTROL

@export var ground_detect_ref: Area2D
@export var health_ref: Health
@export var sprite: AnimationPlayer
@export var bounce_ref: BOUNCE_CONTROLL

@export var coyote_time: float = .1
@export var can_fall_game_states: Array[GAME.SYNCED_GAME_STATE] = [GAME.SYNCED_GAME_STATE.GAME, GAME.SYNCED_GAME_STATE.PRE_ROUND_END]
@export_group("Fall Animation")
@export var fall_delay: float = 0.2
@export var shrink_scale: Vector2 = Vector2(0.1, 0.1)
@export var fall_ease_type: Tween.EaseType = Tween.EASE_IN
@export var fall_z_index: int = 0
@export var normal_z_index: int = 1

@export_group("Settings")
@export var fall_damage: int = 5
@export var fall_respawn = false
# Position tracking
@export var position_history_duration: float = .5  # How far back to track
var position_history: Array[Dictionary] = []  # Stores {time: float, pos: Vector2}
var tracking_enabled: bool = true

var parent_ref: Node
var last_safe_pos: Vector2

var falling = false
var in_fall_zone = false
var locked_position: Vector2
var position_locked: bool = false

func _ready() -> void:
	ground_detect_ref.collision_layer = 0
	ground_detect_ref.collision_mask = 3
	# detect ground coll but should not detect anything else
	
	parent_ref = $".."
	ground_detect_ref.area_entered.connect(_on_area_entered)
	ground_detect_ref.area_exited.connect(_on_area_exited)
	last_safe_pos = global_position

func _physics_process(delta: float) -> void:
	if !falling:
		position_locked = false
		
	if in_fall_zone == false:
		last_safe_pos = global_position
		
		# Track position history
		if _should_track_position():
			_update_position_history()
	
	if position_locked:
		parent_ref.global_position = locked_position

func _should_track_position() -> bool:
	if not tracking_enabled:
		return false
	
	# If it's a player, check they're not rolling
	if parent_ref.is_player:
		var player: PLAYER = parent_ref
		return player.current_state != PLAYER.AnimationState.ROLLING
	
	return true

func _update_position_history() -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Add current position
	position_history.append({
		"time": current_time,
		"pos": parent_ref.global_position
	})
	
	# Remove old positions (older than history duration)
	var cutoff_time = current_time - position_history_duration
	while position_history.size() > 0 and position_history[0]["time"] < cutoff_time:
		position_history.remove_at(0)

func _get_position_from_history(seconds_ago: float) -> Vector2:
	if position_history.is_empty():
		return parent_ref.global_position
	
	var target_time = (Time.get_ticks_msec() / 1000.0) - seconds_ago
	
	# Find closest position in history
	var closest_entry = position_history[0]
	var closest_diff = abs(closest_entry["time"] - target_time)
	
	for entry in position_history:
		var diff = abs(entry["time"] - target_time)
		if diff < closest_diff:
			closest_diff = diff
			closest_entry = entry
	
	return closest_entry["pos"]

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		initiate_fall(area)

func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		if falling:
			if area.lock_fall_position:
				locked_position = parent_ref.global_position
				position_locked = true
			print("locked position while falling")
		else:
			in_fall_zone = false
			print("exited fall zone")

func initiate_fall(area): 
	var game: GAME = GameAutoload.game_tree_node
	var game_state = game.active_game_sate
	
	if !can_fall_game_states.has(game_state):
		return

	
	var dead_stat = parent_ref.stats.get("DEAD")
	if dead_stat != null:
		if dead_stat == true:
			return
	
	in_fall_zone = true
	
	# Stop tracking position while in fall zone
	tracking_enabled = false
		
	# If a player hits you with pushback bullets you don't get coyote time
	if bounce_ref != null && bounce_ref.in_bounce == false ||  bounce_ref != null && bounce_ref.bounce_owner == parent_ref.stats["ID"]:
		var coyote_timer = GameAutoload.create_timer(coyote_time)
		await coyote_timer.timeout
			
	if in_fall_zone == false:
		tracking_enabled = true
		return
	if area == null:
		tracking_enabled = true
		return
			
	var fall_coll: FALL_COLL_SCRIPT = area
		
	var fall_duration: float = fall_coll.fall_duration
	var fall_y_offset: float = fall_coll.fall_y_offset
	var fall_trans_type: = fall_coll.fall_trans_type
	var display_delay: = fall_coll.display_delay
		
	if falling: 
		return
			
	if parent_ref.is_player:
		var player_ref: PLAYER = parent_ref
		var persecutor_ID = $"../Bounce Control".bounce_owner
			
		if player_ref.current_state == PLAYER.AnimationState.ROLLING:
			await $"../AnimationPlayer".animation_finished
			if in_fall_zone == false:
				tracking_enabled = true
				return
		
		if multiplayer.get_unique_id() == parent_ref.stats["ID"]:
			object_fall.rpc(true, fall_duration, fall_y_offset, fall_trans_type, fall_delay, persecutor_ID)
	else:
		if multiplayer.is_server():
			object_fall.rpc(false, fall_duration, fall_y_offset, fall_trans_type, fall_delay)

@rpc("call_local","reliable","any_peer")
func object_fall(player: bool, fall_duration: float, fall_y_offset: float, fall_trans_type, display_delay: float, persecutor_ID: int = -1):
	falling = true
	
	# Get position from 1 second ago in history
	var fall_respawn_pos = _get_position_from_history(1.0)
	
	if player:
		var player_ref: PLAYER = parent_ref
		
		var melee_module: FIRE_MODULE_MELEE = player_ref.gun_refrence.get_node("Gun Module/MELEE")
		if melee_module.in_loop:
			melee_module.exit_loop()
		
		player_ref._enable_player(false, true, true, false, false)
		player_ref.change_anim_state(PLAYER.AnimationState.FALLING)
	
	# Little delay time
	var timer = GameAutoload.create_timer(fall_delay)
	await timer.timeout
	
	var fall_anim: String = "idle"
	if sprite.get_animation("fall") != null:
		fall_anim = "fall"
		
	sprite.play(fall_anim)
	
	# Shrink scale with tween and lower transform y down over time
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(parent_ref, "scale", shrink_scale, fall_duration).set_ease(fall_ease_type).set_trans(fall_trans_type)
	tween.tween_property(parent_ref, "position:y", parent_ref.position.y + fall_y_offset, fall_duration).set_ease(fall_ease_type).set_trans(fall_trans_type)
	
	var display_timer = GameAutoload.create_timer(display_delay)
	await display_timer.timeout
	parent_ref.z_index = fall_z_index
	
	# Wait for tween to complete
	await tween.finished
	
	# Unlock position
	position_locked = false
	
	# Set parent global pos to the position from 1 second ago
	
	# Reset scale and z_index
	
	var source = "FALL"
	
	if player:
		var player_ref: PLAYER = parent_ref
		GameAutoload.player_fell.emit(player_ref.stats["ID"], persecutor_ID)
		player_ref._enable_player(true, true, true, true)
		player_ref.change_anim_state(PLAYER.AnimationState.IDLE)
		player_ref.input_vector = Vector2(0,0)
			
	else:
		pass
	
	if !fall_respawn:
		health_ref.change_health(persecutor_ID, parent_ref.stats["HEALTH"], source)
		return
		
	parent_ref.global_position = fall_respawn_pos
	parent_ref.scale = Vector2(1, 1)
	parent_ref.z_index = normal_z_index
	
	sprite.play("idle")
	health_ref.change_health( persecutor_ID, fall_damage, source)
	falling = false
	in_fall_zone = false
	
	# Re-enable position tracking
	tracking_enabled = true
	# Clear old history since we respawned
	position_history.clear()

#func find_closest_fall_respawn(fall_orgin: Vector2) -> Vector2:
	#var all_fall_respawns = get_tree().get_nodes_in_group("fall_respawn")
	#
	#if all_fall_respawns.is_empty():
		#return parent_ref.global_position
	#
	#var bsf: Node2D = all_fall_respawns[0]
	#var bsf_distance: float = fall_orgin.distance_to(bsf.global_position)
	#
	#for i in range(1, all_fall_respawns.size()):
		#var respawn_point = all_fall_respawns[i]
		#var current_distance = fall_orgin.distance_to(respawn_point.global_position)
		#
		#if current_distance < bsf_distance:
			#bsf = respawn_point
			#bsf_distance = current_distance
	#
	#return bsf.global_position
	
# == Helper Functions ==

# true if the spot `dir` * lookahead away from the start_pos is inside a fall area
func _is_fall_ahead(dir: Vector2, start_pos: Vector2, edge_lookahead: float = 12.0) -> bool:
	if dir == Vector2.ZERO:
		return false
	var query := PhysicsPointQueryParameters2D.new()
	query.position = start_pos + dir.normalized() * edge_lookahead
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 3
	for hit in get_world_2d().direct_space_state.intersect_point(query):
		if hit.collider is FALL_COLL_SCRIPT:
			return true
	return false
	
# Returns which axes are safe to move on: Vector2(1 or 0, 1 or 0)
func _safe_axes(dir: Vector2, start_pos: Vector2, edge_lookahead) -> Vector2:
	if _is_fall_ahead(dir, start_pos, edge_lookahead) == false:
		return Vector2.ONE                      # full move is fine
		
	var x_ok : bool = false
	if dir.x != 0 and not _is_fall_ahead(Vector2(dir.x, 0), start_pos, edge_lookahead):
		x_ok = true
	
	var y_ok : bool = false
	if dir.y != 0 and not _is_fall_ahead(Vector2(0, dir.y), start_pos, edge_lookahead):
		y_ok = true
		
	if x_ok and y_ok:
		# both axes are fine alone but the diagonal isn't (outside corner of a pit): keep the stronger one
		if abs(dir.x) >= abs(dir.y) :
			return Vector2(1, 0)
		else:
			return Vector2(0, 1)

	return Vector2(1 if x_ok else 0, 1 if y_ok else 0)
