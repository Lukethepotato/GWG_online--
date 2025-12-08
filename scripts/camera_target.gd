extends Node2D
class_name CameraMouseTarget

@export var mouse_follow_strength = 0.3
@export var follow_smoothing = 5.0
@export var player: Node2D  # Assign your player

var target_position = Vector2.ZERO

func _process(delta):
	if not player:
		return
	
	var mouse_pos = get_global_mouse_position()
	var player_pos = player.global_position
	
	# Calculate direction and distance
	var to_mouse = mouse_pos - player_pos
	var distance = to_mouse.length()
	
	# Limit the distance\
	var max_mouse_dist = player.stats["VIEW_RANGE"]
	var clamped_distance = min(distance * mouse_follow_strength, max_mouse_dist)
	var direction = to_mouse.normalized()
	
	# Calculate target position (between player and mouse)
	target_position = player_pos + (direction * clamped_distance)
	
	# Smooth movement
	global_position = global_position.lerp(target_position, delta * follow_smoothing)
