extends Node2D
class_name CameraMouseTarget

@export var mouse_follow_strength = 0.3
@export var follow_smoothing = 5.0
@export var player: PLAYER # Assign your player
@export var max_mouse_dist = 200

var target_position = Vector2.ZERO

func _process(delta):
	if not player:
		return
		
	if player.stats["ID"] != multiplayer.get_unique_id():
		queue_free()
		return
	
	# If their dead this object will be controlled by spectation node
	if player.stats["DEAD"]:
		return
		
	if GameAutoload.game_tree_node.active_pause_state == GameAutoload.game_tree_node.PAUSE_STATE.PAUSED:
		return
	
	# Get viewport rect to clamp mouse position
	var viewport = get_viewport()
	var viewport_rect = viewport.get_visible_rect()
	
	# Get mouse position relative to viewport
	var mouse_pos_viewport = viewport.get_mouse_position()
	
	# Clamp mouse to viewport bounds
	mouse_pos_viewport.x = clamp(mouse_pos_viewport.x, 0, viewport_rect.size.x)
	mouse_pos_viewport.y = clamp(mouse_pos_viewport.y, 0, viewport_rect.size.y)
	
	# Convert clamped viewport position to global position
	var camera = viewport.get_camera_2d()
	var mouse_pos = mouse_pos_viewport
	if camera:
		# Account for camera position and zoom
		var camera_transform = camera.get_canvas_transform().affine_inverse()
		mouse_pos = camera_transform * mouse_pos_viewport
	
	var player_pos = player.global_position
	mouse_pos = PersonalAutoload.get_aim_position(player_pos, mouse_pos)

	# Calculate direction and distance
	var to_mouse = mouse_pos - player_pos
	var distance = to_mouse.length()
	
	# Limit the distance
	var view_range_limit = player.stats["VIEW_RANGE_LIMIT"]
	var direction = to_mouse.normalized()
	var clamped_distance = min(distance / view_range_limit, max_mouse_dist)
	
	# Calculate target position (between player and mouse)
	target_position = player_pos + (clamped_distance * direction)
	
	# Smooth movement
	global_position = global_position.lerp(target_position, delta * follow_smoothing)
