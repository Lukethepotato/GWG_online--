extends Node2D

@export_group("References")
@export var gun: GUN
@export var gun_module: GUN_MODULE
@export_group("Color Tweaks")
@export var alpha: float = 0.6
@export var brightness: float = 1.0
@export var saturation: float = 1.0
@export_group("Arc")
@export var arc_thickness: float = 1.5
@export_group("Tick Marks")
@export var tick_length: float = 6.0
@export var tick_thickness: float = 2.0
@export var tick_color: Color = Color(1, 1, 1, 0.9)
@export_group("")
@export var start_offset: float = 20.0
@export var cone_length: float = 150.0

func _process(_delta):
	if gun.owner_stats["ID"] == multiplayer.get_unique_id():
		var aim_dist = global_position.distance_to(get_global_mouse_position())
		cone_length = clamp(aim_dist, 40.0, 300.0)
		queue_redraw()

func _draw():
	if gun.owner_stats["ID"] != multiplayer.get_unique_id():
		return
		
	var team_key = gun.owner_ref.team_key_refrence
	var base_color: Color = GameAutoload.game_tree_node.teams[team_key]["TEAM_COLOR"]

	var grey = (base_color.r + base_color.g + base_color.b) / 3.0
	var color = Color(
		lerp(grey, base_color.r, saturation) * brightness,
		lerp(grey, base_color.g, saturation) * brightness,
		lerp(grey, base_color.b, saturation) * brightness,
		alpha
	)

	var half_angle = deg_to_rad(gun_module.stats["SPREAD"] / 2)

	draw_arc(Vector2.ZERO, cone_length, -half_angle, half_angle, 32, color, arc_thickness)

	# Tick marks sit on the arc endpoints, pointing outward radially
	# They are drawn in local space so they don't scale with cone_length
	var left_dir  = Vector2.RIGHT.rotated(-half_angle)
	var right_dir = Vector2.RIGHT.rotated( half_angle)

	var left_inner  = left_dir  * (cone_length - tick_length / 2.0)
	var left_outer  = left_dir  * (cone_length + tick_length / 2.0)
	var right_inner = right_dir * (cone_length - tick_length / 2.0)
	var right_outer = right_dir * (cone_length + tick_length / 2.0)

	draw_line(left_inner,  left_outer,  tick_color, tick_thickness)
	draw_line(right_inner, right_outer, tick_color, tick_thickness)
