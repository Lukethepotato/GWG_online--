extends Node2D
class_name FALL_CONTROL

@export var ground_detect_ref: Area2D
@export var is_player: bool = false
@export var health_ref: Health
@export var sprite: AnimationPlayer
@export var bounce_ref: BOUNCE_CONTROLL

@export var coyote_time: float = .1
@export_group("Fall Animation")
@export var fall_delay: float = 0.2
#@export var fall_duration: float = 0.8 # Stored in fall coll
@export var shrink_scale: Vector2 = Vector2(0.1, 0.1)
#@export var fall_y_offset: float = 50.0 # Stored in fall coll
@export var fall_ease_type: Tween.EaseType = Tween.EASE_IN
#@export var fall_trans_type: Tween.TransitionType = Tween.TRANS_LINEAR # Stored in fall coll
@export var fall_z_index: int = 0
@export var normal_z_index: int = 1

@export var fall_damage: float = 5

var parent_ref: Node

var falling = false
var in_fall_zone = false
var locked_position: Vector2
var position_locked: bool = false

func _ready() -> void:
	parent_ref = $".."
	ground_detect_ref.area_entered.connect(_on_area_entered)
	ground_detect_ref.area_exited.connect(_on_area_exited)

func _physics_process(delta: float) -> void:
	if !falling:
		position_locked = false
	
	if position_locked :
		print(" setting pos to lock pos")
		parent_ref.global_position = locked_position

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		initiate_fall(area)
	
	if area.is_in_group("ANTI_fall_collider"):
		if falling:
			if area.lock_fall_position:
				locked_position = parent_ref.global_position
				position_locked = true
			
			# Stop any bounce velocity
			#if bounce_ref != null:
				#bounce_ref.bounce_velocity = Vector2(0, 0)
				#if bounce_ref.active_tween and bounce_ref.active_tween.is_running():
					#bounce_ref.active_tween.kill()
			
			print("locked position while falling")
		else:
			in_fall_zone = false
			print("exited fall zone")

		
func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		# Lock position when trying to exit while falling
		if falling:
			if area.lock_fall_position:
				locked_position = parent_ref.global_position
				position_locked = true
			
			# Stop any bounce velocity
			#if bounce_ref != null:
				#bounce_ref.bounce_velocity = Vector2(0, 0)
				#if bounce_ref.active_tween and bounce_ref.active_tween.is_running():
					#bounce_ref.active_tween.kill()
			
			print("locked position while falling")
		else:
			in_fall_zone = false
			print("exited fall zone")
	
	if area.is_in_group("ANTI_fall_collider"):
		initiate_fall(area)

func initiate_fall(area): 
	var game: GAME = GameAutoload.game_tree_node
	var game_state = game.active_game_sate
	
	if game_state != GAME.SYNCED_GAME_STATE.GAME:
		return
	
	var dead_stat = parent_ref.stats.get("DEAD")
	if dead_stat != null:
		if dead_stat == true:
			return
	
	in_fall_zone = true
		
		# if a player hits you with hits pushback bullets you dont get coyote time
	if bounce_ref != null && bounce_ref.in_bounce == false:
			
		var coyote_timer = GameAutoload.create_timer(coyote_time)
		await coyote_timer.timeout
			
	if in_fall_zone == false:
		return
	if area == null:
		return
			
	var fall_coll: FALL_COLL_SCRIPT = area
		
	var fall_duration: float = fall_coll.fall_duration
	var fall_y_offset: float = fall_coll.fall_y_offset
	var fall_trans_type: = fall_coll.fall_trans_type
	var display_delay: = fall_coll.display_delay
		
	if falling: 
		return
			
	if is_player:
		var player_ref: PLAYER = parent_ref
		var persecutor_PID = $"../Bounce Control".bounce_owner
			
		if player_ref.current_state == PLAYER.AnimationState.ROLLING:
			await $"../AnimationPlayer".animation_finished
			if in_fall_zone == false:
				return
		
		if multiplayer.get_unique_id() == parent_ref.stats["PID"]:
			object_fall.rpc(true, fall_duration, fall_y_offset, fall_trans_type, fall_delay, persecutor_PID)
	else:
		if multiplayer.is_server():
			object_fall.rpc(false, fall_duration, fall_y_offset, fall_trans_type, fall_delay)

					
					
@rpc("call_local","reliable","any_peer")
func object_fall(player: bool, fall_duration: float, fall_y_offset: float, fall_trans_type, display_delay: float, persecutor_PID: int = -1):
	falling = true
	#locked_position = parent_ref.global_position
	#position_locked = true
	
	# used to find fall respawn point
	var fall_orgin: Vector2 = parent_ref.global_position
	
	
	if player:
		var player_ref: PLAYER = parent_ref

		player_ref._enable_player(false, true, true, false, false)
		player_ref.current_state = PLAYER.AnimationState.FALLING
	
	# Little delay time
	var timer = GameAutoload.create_timer(fall_delay)
	await timer.timeout
	sprite.play("fall")
	
	# Make parent z order to fall_z_index
	
	# Shrink scale with tween and lower transform y down over time
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(parent_ref, "scale", shrink_scale, fall_duration).set_ease(fall_ease_type).set_trans(fall_trans_type)
	tween.tween_property(parent_ref, "position:y", parent_ref.position.y + fall_y_offset, fall_duration).set_ease(fall_ease_type).set_trans(fall_trans_type)
	# Only animate the visual y offset, don't actually move the position
	
	var display_timer = GameAutoload.create_timer(display_delay)
	await display_timer.timeout
	parent_ref.z_index = fall_z_index
	# Wait for tween to complete
	await tween.finished
	
	# Unlock position
	position_locked = false
	
	# Set parent global pos to nearest respawn point
	var respawn_pos = find_closest_fall_respawn(fall_orgin)
	parent_ref.global_position = respawn_pos
	
	
	# Reset scale and z_index
	parent_ref.scale = Vector2(1, 1)
	
	parent_ref.z_index = normal_z_index
	
	var victim_PID
	var object_UID = -1
	var source = "FALL"
	
	if player:
		var player_ref: PLAYER = parent_ref
		GameAutoload.player_fell.emit(player_ref.stats["PID"], persecutor_PID)
		victim_PID = player_ref.stats["PID"]
		player_ref._enable_player(true, true, true, true)
		player_ref.current_state = PLAYER.AnimationState.IDLE
		player_ref.input_vector = Vector2(0,0)
		
	else:
		victim_PID = parent_ref.stats["UID"]
	
	sprite.play("idle")
	health_ref.change_health(victim_PID, persecutor_PID, fall_damage, source)
	falling = false
	in_fall_zone = false
	
func find_closest_fall_respawn(fall_orgin: Vector2) -> Vector2:
	var all_fall_respawns = get_tree().get_nodes_in_group("fall_respawn")
	
	if all_fall_respawns.is_empty():
		return parent_ref.global_position # Return current position if no respawns found
	
	var bsf: Node2D = all_fall_respawns[0]
	var bsf_distance: float = fall_orgin.distance_to(bsf.global_position)
	
	for i in range(1, all_fall_respawns.size()):
		var respawn_point = all_fall_respawns[i]
		var current_distance = fall_orgin.distance_to(respawn_point.global_position)
		
		if current_distance < bsf_distance:
			bsf = respawn_point
			bsf_distance = current_distance
	
	return bsf.global_position
