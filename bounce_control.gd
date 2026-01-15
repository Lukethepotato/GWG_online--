extends Node2D
class_name BOUNCE_CONTROLL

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
@export var bullet_base_power: float

@export_group("")
@export var area_2d: Area2D
@export var is_player: bool = false

var active_tween: Tween
var target_node: CharacterBody2D  # Make sure parent is CharacterBody2D
var bounce_velocity: Vector2 = Vector2.ZERO

var in_bounce = false
var bounce_owner: int = -1 # the pid of the player that made you bounce

func _ready():
	area_2d.area_entered.connect(on_area_entered)
	target_node = get_parent()
	
	if not target_node is CharacterBody2D:
		push_error("BOUNCE_CONTROL: Parent must be CharacterBody2D!")

func _physics_process(delta: float) -> void:
	# Add bounce velocity to the target's velocity
	#if bounce_velocity.length() > 0.01:
		#target_node.velocity += bounce_velocity
		
	# i think the problem is when the roll velocity doesnt hard set it
	# and its just set here it adds to it then adds to it and the veloity just increases
	# rather being an increased version of the already exisity velocity
	
	# try doing this in parent (player) Update Animation Parameters
	# and adding after everything
		
	if in_bounce == false:
		bounce_owner = -1
		# The parent's move_and_slide() will handle collision detection

# Main bounce function
func bounce(power: float, direction: float, duration: float = 0.5, _bounce_owner = -1):
	if not target_node:
		push_error("No target node set for bounce")
		return
	
	bounce_owner = _bounce_owner
	in_bounce = true
	# Cancel existing bounce
	if active_tween and active_tween.is_running():
		active_tween.kill()
	
	# Calculate direction vector
	var direction_vector = Vector2.RIGHT.rotated(direction)
	var target_impulse = direction_vector * power
	
	# Create tween
	active_tween = create_tween()
	active_tween.set_trans(trans_type)
	active_tween.set_ease(ease_type)
	
	active_tween.set_speed_scale(1.0 / Engine.time_scale)
	
	# Squash and stretch effect
	if squash_and_stretch:
		apply_squash_stretch(direction_vector, duration)
	
	MPLogger.print_info("BOUNCE_CONTROL: bounced yeah")
	
	# Tween bounce_velocity from impulse to zero
	bounce_velocity = target_impulse
	active_tween.tween_property(self, "bounce_velocity", Vector2.ZERO, duration)
	await active_tween.finished
	in_bounce = false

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
func bounce_away_from(source_pos: Vector2, max_power: float, duration: float = 0.5, bounce_owner = -1, max_distance: float = 500.0):
	var direction_away = (global_position - source_pos).normalized()
	var distance = global_position.distance_to(source_pos)
	# using the position of the bounce controll so you can offset to the
	# correct position (if doing y sorting the position to low)
	
	var falloff = 1.0 - clamp(distance / max_distance, 0.0, 1.0)
	var actual_power = max_power * falloff
	
	bounce(actual_power, direction_away.angle(), duration, bounce_owner)

func bounce_away_from_explo(area: Area2D, power_div: int =1):
	var container: EXPLOSION_CONTAINER = area.get_parent()
	var push_back = container.stats["PUSH_BACK"]
	var owner = container.stats["OWNER_PID"]
		
	bounce_owner = owner
	var max_dist = explosion_base_dist
	var max_power = (explosion_base_power * push_back) / power_div
		
	bounce_away_from(container.global_position, max_power, 0.5, max_dist)

func on_area_entered(area: Area2D):
	if $"..".stats["PID"] != multiplayer.get_unique_id():
		return
	
	if area.is_in_group("EXPLOSION"):
		if is_player == false:
			bounce_away_from_explo(area)
			# called here for objects cuz player needs time to roll
		
		
	if area.is_in_group("BULLET"):
		if target_node.active_roll_state != target_node.ROLL_STATE.SAFE_ROLL:
			var bullet = area
			var owner = bullet.stats["OWNER_PID"]
			var push_back = bullet.stats["PUSH_BACK"]
			var power = bullet_base_power * push_back
			
			bounce_owner = owner
			bounce(power, area.rotation, 0.3)
			
	
	
			
