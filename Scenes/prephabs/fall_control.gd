extends Node2D
class_name FALL_CONTROL

@export var ground_detect_ref: Area2D
@export var is_player: bool = false
@export var health_ref: Health
@export var sprite: AnimationPlayer
@export_group("Fall Animation")
@export var fall_delay: float = 0.2
@export var fall_duration: float = 0.8
@export var shrink_scale: Vector2 = Vector2(0.1, 0.1)
@export var fall_y_offset: float = 50.0
@export var fall_ease_type: Tween.EaseType = Tween.EASE_IN
@export var fall_trans_type: Tween.TransitionType = Tween.TRANS_LINEAR
@export var fall_z_index: int = 0
@export var normal_z_index: int = 1

@export var fall_damage: float = 5
var parent_ref: Node

var falling = false
var in_fall_zone = false

func _ready() -> void:
	parent_ref = $".."
	ground_detect_ref.area_entered.connect(_on_area_entered)
	ground_detect_ref.area_exited.connect(_on_area_exited)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		in_fall_zone = true
		
		if falling: 
			return
			
		if is_player:
			var player_ref: PLAYER = parent_ref
			if player_ref.current_state == PLAYER.AnimationState.ROLLING:
				await $"../AnimationPlayer".animation_finished
				if in_fall_zone == false:
					return
			
			if multiplayer.get_unique_id() == parent_ref.stats["PID"]:
				object_fall.rpc(true)
		else:
			if multiplayer.is_server():
				object_fall.rpc(false)

func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("fall_collider"):
		in_fall_zone = false		
	
@rpc("call_local","reliable","any_peer")
func object_fall(player: bool):
	falling = true
	if player:
		var player_ref: PLAYER = parent_ref
		player_ref._enable_player(false, true, true, false)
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
	
	var display_timer = GameAutoload.create_timer(.5)
	await display_timer.timeout
	parent_ref.z_index = fall_z_index
	# Wait for tween to complete
	await tween.finished
	
	
	# Set parent global pos to nearest respawn point
	var respawn_pos = find_closest_fall_respawn()
	parent_ref.global_position = respawn_pos
	
	
	# Reset scale and z_index
	parent_ref.scale = Vector2(1, 1)
	
	parent_ref.z_index = normal_z_index
	
	var victim_PID
	var persecutor_PID = -1
	var object_UID = -1
	var source = "FALL"
	
	if player:
		var player_ref: PLAYER = parent_ref
		player_ref.input_vector = Vector2(0,0)
		victim_PID = player_ref.stats["PID"]
		player_ref._enable_player(true, true, true, true)
		player_ref.current_state = PLAYER.AnimationState.IDLE
	else:
		victim_PID = parent_ref.stats["UID"]
		
	health_ref.change_health(victim_PID, persecutor_PID, fall_damage, source)
	falling = false
	
func find_closest_fall_respawn() -> Vector2:
	var all_fall_respawns = get_tree().get_nodes_in_group("fall_respawn")
	
	if all_fall_respawns.is_empty():
		return parent_ref.global_position # Return current position if no respawns found
	
	var bsf: Node2D = all_fall_respawns[0]
	var bsf_distance: float = parent_ref.global_position.distance_to(bsf.global_position)
	
	for i in range(1, all_fall_respawns.size()):
		var respawn_point = all_fall_respawns[i]
		var current_distance = parent_ref.global_position.distance_to(respawn_point.global_position)
		
		if current_distance < bsf_distance:
			bsf = respawn_point
			bsf_distance = current_distance
	
	return bsf.global_position
