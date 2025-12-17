extends Node2D
class_name DangerZoneDrawer

# Store active danger zones
var active_zones: Array[DangerZone] = []

# Reference to the canvas layer for viewport drawing
var canvas_layer: CanvasLayer

# Inner class to store zone data
class DangerZone:
	var shape_type: String  # "circle", "rectangle", "polygon"
	var local_position: Vector2  # Relative to parent
	var size: Vector2  # For rectangle width/height, for circle x=radius
	var rotation: float
	var color: Color
	var line_width: float
	var polygon_points: PackedVector2Array  # For custom shapes
	var current_scale: float = 0.0
	var lifetime: float = -1.0  # -1 = infinite
	var elapsed_time: float = 0.0
	var is_removing: bool = false

# Tween settings
@export var default_spawn_duration: float = 0.3
@export var default_remove_duration: float = 0.2
@export var default_color: Color = Color(1.0, 0.0, 0.0, 0.5)  # Red semi-transparent
@export var default_line_width: float = 3.0
@export var default_warning_time: float = 0.5  # Time before attack when zone turns red
@export var warning_color: Color = Color.WHITE  # Color during warning phase
@export var antialiased: bool = false  # Disable for crisp pixel-perfect lines

#amount radius is over by
@export var hit_box_kindnes: float = 2

# Position mode
@export var use_parent_relative: bool = true  # If true, drawings follow parent movement

func _ready():
	# Create a CanvasLayer to draw in the viewport
	canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 100  # Draw on top
	
	# Get the game viewport and add our canvas layer to it
	if GameAutoload.game_viewport:
		GameAutoload.game_viewport.add_child(canvas_layer)
		# Add self to the canvas layer so we draw in the viewport
		get_parent().remove_child(self)
		canvas_layer.add_child(self) 
	else:
		push_error("GameAutoload.game_viewport not found!")
	
	# Make sure we're drawing on top
	z_index = 2

func _process(delta):
	# Update lifetimes
	for i in range(active_zones.size() - 1, -1, -1):
		var zone = active_zones[i]
		
		if zone.lifetime > 0:
			zone.elapsed_time += delta
			
			if zone.elapsed_time >= zone.lifetime and not zone.is_removing:
				remove_zone_by_index(i)
	
	queue_redraw()

func _draw():
	for zone in active_zones:
		if zone.current_scale <= 0.0:
			continue
		
		match zone.shape_type:
			"circle":
				_draw_circle_zone(zone)
			"rectangle":
				_draw_rectangle_zone(zone)
			"polygon":
				_draw_polygon_zone(zone)

func _get_adjusted_line_width(base_width: float) -> float:
	# Compensate for parent scale to keep line width consistent
	var parent_scale = get_parent().global_scale if get_parent() else Vector2.ONE
	var avg_scale = (parent_scale.x + parent_scale.y) / 2.0
	return base_width / avg_scale if avg_scale > 0.0 else base_width

func _draw_circle_zone(zone: DangerZone):
	var radius = (zone.size.x * zone.current_scale)
	var adjusted_width = _get_adjusted_line_width(zone.line_width)
	draw_arc(zone.local_position, radius, 0, TAU, 32, zone.color, adjusted_width, antialiased)

func _draw_rectangle_zone(zone: DangerZone):
	var half_size = zone.size * zone.current_scale * 0.5
	var rect = Rect2(-half_size, zone.size * zone.current_scale)
	var adjusted_width = _get_adjusted_line_width(zone.line_width)
	
	# Apply rotation
	draw_set_transform(zone.local_position, zone.rotation, Vector2.ONE)
	draw_rect(rect, zone.color, false, adjusted_width)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw_polygon_zone(zone: DangerZone):
	if zone.polygon_points.size() < 3:
		return
	
	# Scale and position points
	var scaled_points: PackedVector2Array = []
	for point in zone.polygon_points:
		scaled_points.append(zone.local_position + (point * zone.current_scale))
	
	var adjusted_width = _get_adjusted_line_width(zone.line_width)
	
	# Draw polygon outline
	for i in range(scaled_points.size()):
		var next_i = (i + 1) % scaled_points.size()
		draw_line(scaled_points[i], scaled_points[next_i], zone.color, adjusted_width, antialiased)

# Convert position based on mode
func _convert_position(pos: Vector2) -> Vector2:
	if use_parent_relative:
		return pos  # Already local
	else:
		return to_local(pos)  # Convert global to local

# ========== PUBLIC FUNCTIONS ==========

# Draw a circle danger zone
func add_circle(pos: Vector2, radius: float, lifetime: float, color: Color = default_color, line_width: float = default_line_width, spawn_duration: float = -1.0) -> int:
	var zone = DangerZone.new()
	zone.shape_type = "circle"
	zone.local_position = _convert_position(pos)
	zone.size = Vector2(radius, radius)
	zone.rotation = 0.0
	zone.color = warning_color if default_warning_time > 0 else color
	zone.line_width = line_width
	zone.lifetime = lifetime
	zone.current_scale = 0.0
	
	active_zones.append(zone)
	var zone_index = active_zones.size() - 1
	
	# Tween scale up
	var tween_time = spawn_duration if spawn_duration > 0 else default_spawn_duration
	var tween = create_tween()
	tween.tween_property(zone, "current_scale", 1.0, tween_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	# Schedule color change if warning time is set
	if default_warning_time > 0:
		_schedule_warning_transition(zone_index, color, default_warning_time)
	
	return zone_index

# Draw a rectangle danger zone
func add_rectangle(pos: Vector2, size: Vector2, lifetime: float, rotation_deg: float = 0.0, color: Color = default_color, line_width: float = default_line_width, spawn_duration: float = -1.0) -> int:
	var zone = DangerZone.new()
	zone.shape_type = "rectangle"
	zone.local_position = _convert_position(pos)
	zone.size = size
	zone.rotation = deg_to_rad(rotation_deg)
	zone.color = warning_color if default_warning_time > 0 else color
	zone.line_width = line_width
	zone.lifetime = lifetime
	zone.current_scale = 0.0
	
	active_zones.append(zone)
	var zone_index = active_zones.size() - 1
	
	# Tween scale up
	var tween_time = spawn_duration if spawn_duration > 0 else default_spawn_duration
	var tween = create_tween()
	tween.tween_property(zone, "current_scale", 1.0, tween_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	# Schedule color change if warning time is set
	if default_warning_time > 0:
		_schedule_warning_transition(zone_index, color, default_warning_time)
	
	return zone_index

# Draw a square danger zone (convenience function)
func add_square(pos: Vector2, size: float, lifetime: float, rotation_deg: float = 0.0, color: Color = default_color, line_width: float = default_line_width, spawn_duration: float = -1.0) -> int:
	return add_rectangle(pos, Vector2(size, size), lifetime, rotation_deg, color, line_width, spawn_duration)

# Helper function to schedule warning color transition
func _schedule_warning_transition(zone_index: int, final_color: Color, warning_time: float):
	await get_tree().create_timer(warning_time).timeout
	
	if zone_index >= 0 and zone_index < active_zones.size():
		set_zone_color(zone_index, final_color, 0.1)  # Quick transition to danger color

# Draw from a CollisionShape2D
func add_from_collision_shape(collision_shape: CollisionShape2D, lifetime: float, color: Color = default_color, line_width: float = default_line_width, spawn_duration: float = -1.0) -> int:
	if not collision_shape or not collision_shape.shape:
		push_error("Invalid collision shape")
		return -1
	
	var shape = collision_shape.shape
	var pos = collision_shape.position
	var rotation_deg = rad_to_deg(collision_shape.global_rotation)
	
	if shape is CircleShape2D:
		return add_circle(pos, shape.radius, lifetime, color, line_width, spawn_duration)
	
	elif shape is RectangleShape2D:
		return add_rectangle(pos, shape.size, lifetime, rotation_deg, color, line_width, spawn_duration)
	
	elif shape is CapsuleShape2D:
		# Draw as rectangle with rounded ends
		var size = Vector2(shape.radius * 2, shape.height)
		return add_rectangle(pos, size, lifetime, rotation_deg, color, line_width, spawn_duration)
	
	elif shape is ConvexPolygonShape2D or shape is ConcavePolygonShape2D:
		var points = shape.points if shape is ConvexPolygonShape2D else shape.segments
		return add_polygon(pos, points, lifetime, color, line_width, spawn_duration)
	
	else:
		push_error("Unsupported collision shape type: " + str(shape.get_class()))
		return -1

# Draw a custom polygon
func add_polygon(pos: Vector2, points: PackedVector2Array, lifetime: float, color: Color = default_color, line_width: float = default_line_width, spawn_duration: float = -1.0) -> int:
	if points.size() < 3:
		push_error("Polygon needs at least 3 points")
		return -1
	
	var zone = DangerZone.new()
	zone.shape_type = "polygon"
	zone.local_position = _convert_position(pos)
	zone.polygon_points = points
	zone.rotation = 0.0
	zone.color = warning_color if default_warning_time > 0 else color
	zone.line_width = line_width
	zone.lifetime = lifetime
	zone.current_scale = 0.0
	
	active_zones.append(zone)
	var zone_index = active_zones.size() - 1
	
	# Tween scale up
	var tween_time = spawn_duration if spawn_duration > 0 else default_spawn_duration
	var tween = create_tween()
	tween.tween_property(zone, "current_scale", 1.0, tween_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	# Schedule color change if warning time is set
	if default_warning_time > 0:
		_schedule_warning_transition(zone_index, color, default_warning_time)
	
	return zone_index

# Remove a specific zone by index
func remove_zone_by_index(index: int, remove_duration: float = -1.0):
	if index < 0 or index >= active_zones.size():
		return
	
	var zone = active_zones[index]
	if zone.is_removing:
		return
	
	zone.is_removing = true
	
	# Tween scale down
	var tween_time = remove_duration if remove_duration > 0 else default_remove_duration
	var tween = create_tween()
	tween.tween_property(zone, "current_scale", 0.0, tween_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	await tween.finished
	
	# Remove from array
	active_zones.remove_at(index)

# Remove all zones
func clear_all_zones(remove_duration: float = -1.0):
	MPLogger.print_info("hodgydyfw")
	for i in range(active_zones.size() - 1, -1, -1):
		remove_zone_by_index(i, remove_duration)
	canvas_layer.queue_free()
	
# Remove zones at a specific position
func remove_zones_at_position(pos: Vector2, radius: float = 10.0, remove_duration: float = -1.0):
	var local_pos = _convert_position(pos)
	for i in range(active_zones.size() - 1, -1, -1):
		var zone = active_zones[i]
		if zone.local_position.distance_to(local_pos) <= radius:
			remove_zone_by_index(i, remove_duration)

# Change zone color (useful for warnings)
func set_zone_color(index: int, new_color: Color, tween_duration: float = 0.0):
	if index < 0 or index >= active_zones.size():
		return
	
	var zone = active_zones[index]
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(zone, "color", new_color, tween_duration)
	else:
		zone.color = new_color

# Flash a zone (warning effect)
func flash_zone(index: int, flash_color: Color, flash_count: int = 3, flash_speed: float = 0.2):
	if index < 0 or index >= active_zones.size():
		return
	
	var zone = active_zones[index]
	var original_color = zone.color
	
	for i in range(flash_count):
		var tween = create_tween()
		tween.tween_property(zone, "color", flash_color, flash_speed * 0.5)
		tween.tween_property(zone, "color", original_color, flash_speed * 0.5)
		await tween.finished
