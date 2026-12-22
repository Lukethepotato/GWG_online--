extends Node2D
class_name BOUNCE_CONTROLL

@export_group("Refrences")
@export var parent: Node

@export_group("Tween Settings")
@export var trans_type: Tween.TransitionType = Tween.TRANS_CUBIC
@export var ease_type: Tween.EaseType = Tween.EASE_OUT

@export_group("Visual Effects")
@export var squash_and_stretch: bool = false
@export var squash_amount: float = 0.2

@export_group("Explosion Settings")
@export var explosion_base_power: float
@export var explosion_base_dist: float

@export_group("Bullet Settings")

@export_group("Collision Bounce Settings")
@export var collision_bounce_enabled: bool = true
@export var collision_velocity_retention: float = 0.75  # How much velocity to keep after collision (0-1)
@export var min_bounce_velocity: float = 30.0  # Minimum velocity needed to bounce off collision

@export_group("")
@export var duration_calc_div: float = 200
@export var area_2d: Area2D

var active_tween: Tween
var target_node: CharacterBody2D  # Make sure parent is CharacterBody2D
var bounce_velocity: Vector2 = Vector2.ZERO

var in_bounce = false
var bounce_owner: int = -1 # the ID of the player that made you bounce

# Collision tracking to prevent multiple bounces
var last_collision_normal: Vector2 = Vector2.ZERO
var collision_cooldown: float = 0.0
var collision_cooldown_time: float = 0.1  # Seconds between allowed collision bounces

func _ready():
	#area_2d.area_entered.connect(on_area_entered)
	target_node = get_parent()
	
	if not target_node is CharacterBody2D:
		push_error("BOUNCE_CONTROL: Parent must be CharacterBody2D!")

func _physics_process(delta: float) -> void:
	# Update collision cooldown
	if collision_cooldown > 0:
		collision_cooldown -= delta
	
	# Handle collision-based bounce redirection
	if in_bounce and collision_bounce_enabled and bounce_velocity.length() > min_bounce_velocity:
		# Check if there was a collision during move_and_slide
		if target_node.get_slide_collision_count() > 0 and collision_cooldown <= 0:
			handle_collision_bounce()
		
	if in_bounce == false:
		bounce_owner = -1
		last_collision_normal = Vector2.ZERO

# Handle bouncing off collisions
func handle_collision_bounce():
	var collision = target_node.get_last_slide_collision()
	
	if not collision || collision is PLAYER:
		return
	
	var collision_normal = collision.get_normal()
	
	# Check if this is the same wall we just bounced off (prevent bouncing back and forth)
	if last_collision_normal.length() > 0 and last_collision_normal.dot(collision_normal) > 0.9:
		return  # Same wall, ignore
	
	var current_velocity = bounce_velocity
	
	# Reflect the velocity based on the collision normal
	var reflected_velocity = current_velocity.bounce(collision_normal)
	
	# Apply velocity retention (energy loss from collision)
	reflected_velocity *= collision_velocity_retention
	
	# If the reflected velocity is too small, just stop the bounce
	if reflected_velocity.length() < min_bounce_velocity:
		bounce_velocity = Vector2.ZERO
		if active_tween and active_tween.is_running():
			active_tween.kill()
		in_bounce = false
		return
	
	# Update the bounce velocity
	bounce_velocity = reflected_velocity
	last_collision_normal = collision_normal
	collision_cooldown = collision_cooldown_time
	
	# If we have an active tween, we need to restart it with the new direction
	if active_tween and active_tween.is_running():
		# Get remaining tween time
		var current_power = bounce_velocity.length()
		var new_duration = caculate_duration(current_power)
		
		# Kill the old tween and start a new one with the reflected direction
		active_tween.kill()
		restart_bounce_tween(new_duration)
		
		# Optional: Apply squash and stretch in the new direction
		if squash_and_stretch:
			apply_squash_stretch(bounce_velocity.normalized(), new_duration)

# Restart the bounce tween with current bounce_velocity
func restart_bounce_tween(duration: float):
	start_bounce_tween(duration)

# Start or restart the bounce tween
func start_bounce_tween(duration: float):
	# Kill any existing tween
	if active_tween and active_tween.is_running():
		active_tween.kill()
	
	# Create new tween
	active_tween = create_tween()
	active_tween.set_trans(trans_type)
	active_tween.set_ease(ease_type)
	active_tween.set_speed_scale(1.0 / Engine.time_scale)
	
	# Tween from current bounce_velocity to zero
	active_tween.tween_property(self, "bounce_velocity", Vector2.ZERO, duration)
	active_tween.finished.connect(func(): in_bounce = false, CONNECT_ONE_SHOT)

# Main bounce function
func bounce(power: float, direction: float, _bounce_owner = -1, duration: float = -1):
	if not target_node:
		push_error("No target node set for bounce")
		return
	
	bounce_owner = _bounce_owner
	in_bounce = true
	
	# Reset collision tracking for new bounce
	last_collision_normal = Vector2.ZERO
	collision_cooldown = 0.0
	
	# Cancel existing bounce
	if active_tween and active_tween.is_running():
		active_tween.kill()
	
	var calc_power = caculate_power(power)
	
	# Calculate direction vector
	var direction_vector = Vector2.RIGHT.rotated(direction)
	var target_impulse = direction_vector * calc_power
	
	# Squash and stretch effect
	if squash_and_stretch:
		apply_squash_stretch(direction_vector, duration)
	
	MPLogger.print_info("BOUNCE_CONTROL: bounce")
	
	# Tween bounce_velocity from impulse to zero
	bounce_velocity = target_impulse
	
	var calc_duration = duration
	
	if calc_duration == -1:
		calc_duration = caculate_duration(power)
	
	MPLogger.print_info("BOUNCE_CONTROL: bounced with a power of " + str(calc_power)+ " and duratiom of "+ str(calc_duration) )

	# Start the bounce tween
	start_bounce_tween(calc_duration)
	
func caculate_power(orgin_power: float) -> float:
	var weight: float = target_node.physics_settings["WEIGHT"]
	var power: float = (orgin_power / weight)
	
	return power
	
	
func caculate_duration(orgin_power: float) -> float:
	var weight: float = target_node.physics_settings["WEIGHT"]
	var duration: float
	
	duration = (orgin_power / weight) / duration_calc_div
	
	return duration

func apply_squash_stretch(direction_vector: Vector2, duration: float):
	var squash_tween = create_tween()
	squash_tween.set_parallel(true)
	
	var squash_scale = Vector2(1.0 - squash_amount, 1.0 + squash_amount)
	
	var angle = direction_vector.angle()
	if abs(angle) > PI/4 and abs(angle) < 3*PI/4:
		squash_scale = Vector2(1.0 + squash_amount, 1.0 - squash_amount)
	
	squash_tween.tween_property(target_node, "scale", squash_scale, duration * 0.2)
	squash_tween.tween_property(target_node, "scale", Vector2.ONE, duration * 0.3).set_delay(duration * 0.2)

# Bounce away from a position
func bounce_away_from(source_pos: Vector2, max_power: float, bounce_owner = -1, duration: float = 0.5, max_distance: float = 500.0):
	var direction_away = (global_position - source_pos).normalized()
	var distance = global_position.distance_to(source_pos)
	# using the position of the bounce controll so you can offset to the
	# correct position (if doing y sorting the position to low)
	
	var falloff = 1.0 - clamp(distance / max_distance, 0.0, 1.0)
	var actual_power = max_power * falloff
	
	bounce(actual_power, direction_away.angle(), bounce_owner, duration)

func bounce_away_from_explo(area: Area2D, power_div: int = 1):
	var container: EXPLOSION_CONTAINER = area.get_parent()
	var push_back = container.stats["PUSH_BACK"]
	var owner = container.stats["OWNER_ID"]
		
	bounce_owner = owner
	var max_dist = explosion_base_dist 
	var max_power = (explosion_base_power * push_back) / power_div
		
	bounce_away_from(container.global_position, max_power, owner, 0.5, max_dist)

#func on_area_entered(area: Area2D):
	#if $"..".stats["ID"] != multiplayer.get_unique_id():
		#return
