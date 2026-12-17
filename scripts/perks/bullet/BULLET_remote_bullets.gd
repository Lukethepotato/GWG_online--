extends BULLET_PERK
class_name REMOTE_BULLETS

@export var min_distance_to_rotate: float = 50.0  # Minimum distance before rotation starts
@export var base_turn_speed: float = 8.0  # Base turn speed at low speeds
@export var turn_speed_reduction_per_speed: float = 0.01  # How much turn speed decreases per speed unit
@export var acceleration: float = 300.0  # How fast bullet speeds back up
@export var deceleration: float = 400.0  # How fast bullet slows down when turning

var original_speed: float = 0.0
var target_direction: Vector2 = Vector2.RIGHT

var local_broke: bool = false

var mouse_pos: Vector2

func on_stats_set():
	# Store the original speed when the perk is applied
	if parent_ref:
		original_speed = parent_ref.stats["SPEED"]
		target_direction = GameAutoload.rotation_to_direction(parent_ref.rotation)
		
		parent_ref.bullet_break_local.connect(on_bullet_break_local)
	
func _process(delta: float) -> void:
	if local_broke:
		return
	
	if parent_ref:
		if parent_ref.stats["OWNER_ID"] == multiplayer.get_unique_id():
			# on a controller the bullets turn toward the right stick direction
			mouse_pos= PersonalAutoload.get_aim_position(parent_ref.global_position, parent_ref.get_global_mouse_position())
		else:
			var owner_player = GameAutoload.get_player_from_ID(parent_ref.stats["OWNER_ID"])
			if owner_player == null:
				return
				
			var gun_ref: GUN = owner_player.gun_refrence
			
			mouse_pos = gun_ref.remote_mouse_pos
			
		# Update original speed to account for SPEED_CHANGE over time
		original_speed += (parent_ref.stats["SPEED_CHANGE"] * delta)
		
		
		# Get mouse position in world space (accounts for camera movement)
		var pos: Vector2 = parent_ref.global_position
		var mouse_dis: Vector2 = mouse_pos - pos
		
		# Get current direction bullet is moving
		var current_direction = GameAutoload.rotation_to_direction(parent_ref.rotation)
		
		# Only update target if mouse is beyond minimum distance
		if mouse_dis.length() > min_distance_to_rotate:
			# Direction towards mouse
			target_direction = mouse_dis.normalized()
		
		# Calculate how aligned we are with target (1 = same direction, -1 = opposite)
		var alignment = current_direction.dot(target_direction)
		
		# Calculate the angle difference
		var current_angle = parent_ref.rotation
		var target_angle = target_direction.angle()
		var angle_diff = angle_difference(current_angle, target_angle)
		
		# Calculate turn speed based on current speed - faster = harder to turn
		var current_turn_speed = base_turn_speed / (1.0 + (parent_ref.stats["SPEED"] * turn_speed_reduction_per_speed))
		
		# Rotate gradually towards target with speed-adjusted turn rate
		var rotation_step = clamp(angle_diff, -current_turn_speed * delta, current_turn_speed * delta)
		parent_ref.rotation += rotation_step
		
		# Speed control based on alignment
		if alignment < 0.9:  # If not facing the right direction
			# DECELERATE - slow down based on how misaligned we are
			# Remap alignment from [-1, 0.9] to [0, 1] for deceleration strength
			var misalignment = (0.9 - alignment) / 1.9  # 0 = aligned, 1 = opposite
			var decel_amount = deceleration * misalignment * delta
			parent_ref.stats["SPEED"] -= decel_amount
			parent_ref.stats["SPEED"] = max(parent_ref.stats["SPEED"], 10.0)  # Min speed
		else:
			# ACCELERATE - speed back up to original speed
			if parent_ref.stats["SPEED"] < original_speed:
				parent_ref.stats["SPEED"] += acceleration * delta
				parent_ref.stats["SPEED"] = min(parent_ref.stats["SPEED"], original_speed)
				
func on_bullet_break_local():
	local_broke = true
	# stop steering, fly straight the way it's facing at full speed
	if parent_ref:
		parent_ref.stats["SPEED"] = original_speed
	
