extends Node2D
@export_group("References")
@export var gun: GUN
@export var gun_module: GUN_MODULE
@export var ammo_indic_prephab: PackedScene
@export var ammo_indic_parent: Node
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
@export_group("Spread Indicator Settings")
@export var start_offset: float = 20.0
@export var cone_length: float = 150.0
@export_group("Ammo Indicator Settings")
@export var init_offset: Vector2
@export var pos_offset: Vector2
@export_group("Ammo Tween Settings")
@export var tween_duration: float = 0.2
@export var tween_randomness: float = 0.05
@export var tween_ease: Tween.EaseType = Tween.EASE_OUT
@export var gain_tween_trans: Tween.TransitionType = Tween.TRANS_ELASTIC
@export var release_tween_trans: Tween.TransitionType = Tween.TRANS_BACK

var ammo_indicators
var old_chamber_size = 0
var old_bullets_loaded = 0

var visible_draw = false

func _ready() -> void:
	if gun.owner_stats["ID"] != multiplayer.get_unique_id():
		return
	
	$"..".gun_fire.connect(update_ammo_indicators)
	$"..".reloaded.connect(update_ammo_indicators)
	GameAutoload.game_state_changed.connect(update_ammo_indicators.unbind(2))
	GameAutoload.game_state_changed.connect(on_game_state_changed)

func _process(_delta):
	if gun.owner_stats["ID"] == multiplayer.get_unique_id():
		var aim_dist = global_position.distance_to(PersonalAutoload.get_aim_position(global_position, get_global_mouse_position()))
		cone_length = clamp(aim_dist, 40.0, 300.0)
		queue_redraw()
		
		if $"../Animated_gun_sprite".flip_v:
			ammo_indic_parent.scale.y = 1
		else:
			ammo_indic_parent.scale.y = -1
		# Keep ammo indicator parent centered on the arc midpoint
		ammo_indic_parent.global_position = global_position + Vector2.RIGHT.rotated(global_rotation) * cone_length
		
func on_game_state_changed(new_state , old_state):
	match new_state:
		GAME.SYNCED_GAME_STATE.GAME:
			if $"../Gun Module".one_for_all_stats["GUN_TYPE"] == $"../Gun Module".TYPES_OF_GUNS.MELEE:
				visible_draw = false
				for child in $"Ammo Indicator Parent".get_children():
					child.queue_free()
			else:
				visible_draw = true
				# might wanna change this to an enum so it can switch to a melee version instead of disabling it

func _draw():
	if !visible_draw:
		return
	
	if gun.owner_stats["ID"] != multiplayer.get_unique_id():
		return
	
	var parent_scale = get_parent().global_scale
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / parent_scale)	
		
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
	var left_dir  = Vector2.RIGHT.rotated(-half_angle)
	var right_dir = Vector2.RIGHT.rotated( half_angle)
	var left_inner  = left_dir  * (cone_length - tick_length / 2.0)
	var left_outer  = left_dir  * (cone_length + tick_length / 2.0)
	var right_inner = right_dir * (cone_length - tick_length / 2.0)
	var right_outer = right_dir * (cone_length + tick_length / 2.0)
	draw_line(left_inner,  left_outer,  tick_color, tick_thickness)
	draw_line(right_inner, right_outer, tick_color, tick_thickness)

func update_ammo_indicators():
	for child in $"Ammo Indicator Parent".get_children():
		# Kill any in-flight tween before freeing
		var icon: Sprite2D = child.get_child(1)
		if icon.has_meta("tween"):
			icon.get_meta("tween").kill()
		child.queue_free()
		
	if !visible_draw:
		return
		# this is all the more reason to use an enum cuz this is stupid
	
	var chamber_size: int = gun_module.stats["CHAMBER_SIZE"]
	var bullets_loaded: int = $"..".bullets_loaded
	
	for i in range(0, chamber_size):
		var ammo_indic: Node2D = ammo_indic_prephab.instantiate()
		ammo_indic_parent.add_child(ammo_indic)
		
		
		
		## Alternates the offset sign so indicators spread symmetrically around index 0.
		## i=0 -> 0, i=1 -> +1, i=2 -> -1, i=3 -> +2, i=4 -> -2, ...
		#var sign = 1 if (i % 2 == 1) else -1
		#var step = (i + 1) / 2  # integer division: 0->0, 1->1, 2->1, 3->2, 4->2
		#var _pos_offset = pos_offset * sign * step
		var _init_offset = init_offset + pos_offset * -(chamber_size - 1) / 2.0
		var _pos_offset = i * pos_offset
		
		ammo_indic.position = _init_offset + _pos_offset
		
		if i < bullets_loaded:
			if i >= old_bullets_loaded:
				gain_ammo(ammo_indic)
			else:
				ammo_full_idle(ammo_indic)
		else:
			if i < old_bullets_loaded:
				release_ammo(ammo_indic)
			else:
				ammo_empty_idle(ammo_indic)
				
	old_bullets_loaded = bullets_loaded

func ammo_full_idle(ammo_indic: Node2D):
	var icon: Sprite2D = ammo_indic.get_child(1)
	icon.scale = Vector2.ONE
	icon.show()
	
func ammo_empty_idle(ammo_indic: Node2D):
	var icon: Sprite2D = ammo_indic.get_child(1)
	icon.scale = Vector2.ZERO
	icon.hide()
	
func gain_ammo(ammo_indic: Node2D):
	var icon: Sprite2D = ammo_indic.get_child(1)
	icon.scale = Vector2.ZERO
	icon.show()
	
	var rand_duration = tween_duration + (randf_range(-tween_randomness, tween_randomness) / 2)
	#var rand_overshoot = Vector2.ONE + Vector2(
		#randf_range(-tween_randomness, tween_randomness),
		#randf_range(-tween_randomness, tween_randomness)
	#)
	
	var tween = create_tween()
	tween.set_ease(tween_ease)
	tween.set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(icon, "scale", Vector2.ONE, rand_duration)
	
func release_ammo(ammo_indic: Node2D):
	var icon: Sprite2D = ammo_indic.get_child(1)
	icon.scale = Vector2.ONE
	icon.show()
	
	var rand_duration = tween_duration + randf_range(-tween_randomness, tween_randomness)
	#var rand_target = Vector2(
		#randf_range(-tween_randomness, tween_randomness),
		#randf_range(-tween_randomness, tween_randomness)
	#)
	
	var tween = create_tween()
	tween.set_ease(tween_ease)
	tween.set_trans(release_tween_trans)
	tween.tween_property(icon, "scale", Vector2.ZERO, rand_duration)
	tween.tween_callback(icon.hide)
