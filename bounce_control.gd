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
var active_tween: Tween
var target_node: Node2D

func _ready():
	area_2d.area_entered.connect(on_area_entered)
	target_node = get_parent()

# Main bounce function
func bounce(power: float, direction: float, duration: float = 0.5):
	if not target_node:
		push_error("No target node set for bounce")
		return
	
	# Cancel existing bounce
	if active_tween and active_tween.is_running():
		active_tween.kill()
	
	# Calculate direction vector and target position
	var direction_vector = Vector2.RIGHT.rotated(direction)
	var target_position = target_node.global_position + (direction_vector * power)
	
	# Create tween
	active_tween = create_tween()
	active_tween.set_trans(trans_type)
	active_tween.set_ease(ease_type)
	
	# Squash and stretch effect
	if squash_and_stretch:
		apply_squash_stretch(direction_vector, duration)
		
	MpLogger.print_info("BOUCE_CONTROL: bouced yeah")
	# Animate position
	active_tween.tween_property(target_node, "global_position", target_position, duration)

func apply_squash_stretch(direction_vector: Vector2, duration: float):
	var squash_tween = create_tween()
	squash_tween.set_parallel(true)
	
	# Squash in direction of movement, stretch perpendicular
	var squash_scale = Vector2(1.0 - squash_amount, 1.0 + squash_amount)
	
	# Rotate scale to match bounce direction
	var angle = direction_vector.angle()
	if abs(angle) > PI/4 and abs(angle) < 3*PI/4:
		# Vertical-ish bounce
		squash_scale = Vector2(1.0 + squash_amount, 1.0 - squash_amount)
	
	squash_tween.tween_property(target_node, "scale", squash_scale, duration * 0.2)
	squash_tween.tween_property(target_node, "scale", Vector2.ONE, duration * 0.3).set_delay(duration * 0.2)

# Bounce towards a position
func bounce_to_position(target_pos: Vector2, power_multiplier: float = 1.0, duration: float = 0.5):
	var direction_to_target = (target_pos - target_node.global_position).normalized()
	var distance = target_node.global_position.distance_to(target_pos)
	bounce(distance * power_multiplier, direction_to_target.angle(), duration)

# Bounce away from a position
# Bounce away from a position with power scaling based on distance
func bounce_away_from(source_pos: Vector2, max_power: float, duration: float = 0.5, max_distance: float = 500.0):
	pass


# Stop current bounce
func stop_bounce():
	if active_tween and active_tween.is_running():
		active_tween.kill()

# Check if bouncing
func is_bouncing() -> bool:
	return active_tween != null and active_tween.is_running()

# Set target node manually if needed
func set_target(node: Node2D):
	target_node = node
	
func on_area_entered(area: Area2D):
	if $"..".stats["PID"] != multiplayer.get_unique_id():
		return
	
	if area.is_in_group("EXPLOSION"):
		var container = area.get_parent()
		var push_back = container.stats["PUSH_BACK"]
		
		var max_dist = explosion_base_dist * push_back
		var max_power = explosion_base_power
		
		
		bounce_away_from(container.global_position, max_power, max_dist)
		
	if area.is_in_group("BULLET"):
		var push_back = area.stats["PUSH_BACK"]
		
		var power = bullet_base_power * push_back
		
		bounce(power, area.rotation)
		
