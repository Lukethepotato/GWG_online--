@tool
extends Node2D

@export_tool_button("Player Killed") var player_killed_btn = on_player_killed
@export_tool_button("Fill Rows") var fill_rows_btn = fill_rows
@export_tool_button("Rebuild") var rebuild_btn = rebuild
@export_tool_button("Reset") var reset_btn = reset

@export var wizard_multimesh: MultiMeshManager # the one multimesh every stand draws into (uses full_sprite_sheet)
@export var row_point_parents: Dictionary

@export_group("Setting")
@export var instance_count: int = 100
@export var wizard_sep: float = 30 # how close the wizards are to eachother
@export var point_cutoff_dist: float = 12 # how close a wizard in a row has to be to the beginning of another row to end the orginal row
@export var max_wiz_in_row: int = 10
@export var max_height_levels: int = 2 # how many levels of wizards each row gets
@export var height_wiz_growth: int = 1 # how many more wizards show up on each level compared to the last

@export_group("Anim Setting")
@export var offset_range: float = 1.5

@export_subgroup("Kill Clap")
@export var kill_clap_chance: float = 20.0 # the chance (0-100) that any wizard will speed up when a player is killed
@export var clap_time_sclae: float = 1.7 # how fast the clapping wizards animate at the top of the tween (1 = normal)
@export var clap_tween_up_time: float = 0.3 # seconds to speed up
@export var kill_clap_time: float = 1.5 # seconds the clapping wizards stay at full speed
@export var clap_tween_down_time: float = 0.8 # seconds to slow back down
@export var clap_trans_type: Tween.TransitionType = Tween.TRANS_SINE
@export var clap_ease_up: Tween.EaseType = Tween.EASE_OUT
@export var clap_ease_down: Tween.EaseType = Tween.EASE_IN_OUT

var _clap_tween: Tween
var _clappers: PackedInt32Array = [] # instance ids clapping right now
var _clap_weight: float = 0.0 # 0 = normal speed, 1 = clap_time_sclae

func _process(_delta: float) -> void:
	_drive_shader_time()

# Hands the shader the time it animates on (its anim_time uniform), and returns it.
# The clap tween needs the exact time the shader is using to keep the sway smooth, and Godot's
# built-in TIME can't be read from a script. Every manager uses the same clock, so ones sharing a material agree.
func _drive_shader_time() -> float:
	# ponytail: wraps every hour like Godot's own TIME does; the sway jumps once when it wraps
	var t: float = fmod(Time.get_ticks_msec() / 1000.0, 3600.0)
	if wizard_multimesh and wizard_multimesh.material:
		wizard_multimesh.material.set_shader_parameter("anim_time", t)
	return t

@export_group("Color Setting")
@export var color_choices: Array[Color]
@export_range(0.0, 1.0, 0.01) var level_darken_step: float = 0.15

@export_group("Height")
@export var level_step_back: float = 20 # how far each level moves back, away from the field
@export var side_lift: float = 12 # how far each level moves up (-y) on vertical rows (LF / RF)
@export var front_back_lift: float = 12 # how far each level moves up (-y) or down if DF on horizontal rows (UF / DF), 
 
# which way the wizards in each stand look (toward the field)
const FACING := {
	"RF": Vector2.RIGHT,
	"LF": Vector2.LEFT,
	"DF": Vector2.DOWN,
	"UF": Vector2.UP,
}

# which frame of full_sprite_sheet each stand holds on (shader frames start at 1)
const SHEET_FRAME := {
	"DF": 1,
	"LF": 2,
	"RF": 3,
	"UF": 4,
}

func _ready() -> void:
	# don't auto-run in the editor; use the "Fill Rows" button instead
	if Engine.is_editor_hint():
		return
	fill_rows()
	
	GameAutoload.player_really_died.connect(on_player_killed)

func fill_rows():
	var multimesh: MultiMesh = wizard_multimesh.multimesh
	if multimesh.instance_count != instance_count:
		multimesh.instance_count = instance_count # all stands share this one multimesh, so it needs room for all of them
	multimesh.visible_instance_count = 0 # start fresh, don't stack on old wizards
	
	for key in row_point_parents:
		# key is either RF, LF, DF, UF (__ facing)
		var wiz_row_parent: Node2D = get_node(row_point_parents[key])
		
		# h_index = height_index (what level of the wizard seats are we on)
		for h_index in range(max_height_levels + 1):
			for s_point: WizardRowStartPoint in wiz_row_parent.get_children():
				var height_offset: Vector2 = height_offset_calc(h_index, s_point.direction, key)
				# how far this row can go: up to the next start point in front of it (minus the cutoff gap),
				# plus height_wiz_growth more wizards for each level back
				var stop_at: float = row_length(s_point) - point_cutoff_dist + h_index * height_wiz_growth * wizard_sep

				for j in max_wiz_in_row:
					var wiz_pos: Vector2 = s_point.position + (s_point.direction * (j * wizard_sep)) + height_offset
					wiz_pos += s_point.wiz_offset
					
					#if s_point.individual_wiz_x_offset_range != 0:
						#var individual_wiz_x_offset = randf_range(-s_point.individual_wiz_x_offset_range, s_point.individual_wiz_x_offset_range)
					#
						#wiz_pos.x += individual_wiz_x_offset
					
					# distance along the row from the marker (wiz_offset can start the row before/after it)
					var along: float = j * wizard_sep + s_point.wiz_offset.dot(s_point.direction)
					if along >= stop_at:
						break
					wizard_multimesh.register_instance(wiz_pos)
					set_instance_color(multimesh, multimesh.visible_instance_count -1, h_index)
					start_instance_anim(multimesh, multimesh.visible_instance_count -1, key)
	
	wizard_multimesh.sort_by_y()
		
func set_instance_color(multimesh: MultiMesh,instance_id: int, h_index: int):
	var chosen_color: Color = color_choices.pick_random()
	chosen_color = chosen_color.darkened(clampf(level_darken_step * h_index, 0.0, 1.0))
	
	multimesh.set_instance_color(instance_id, chosen_color)
		
func start_instance_anim(multimesh: MultiMesh,instance_id: int, key: String):
	#var multimesh_mat = multimesh.material
	
	var time_scale: float = 1.0
	var time_offset: float = randf_range(0, offset_range)
	var manual_frame: int = SHEET_FRAME.get(key, 1) # the frame it forces to hold on (which way this stand faces)
	
	multimesh.set_instance_custom_data(instance_id, Color(time_scale,time_offset,manual_frame,0))
	
func on_player_killed(_ID: int = -1):
	# making some wizards clap: tween their time scale up, hold, then back down
	if Engine.is_editor_hint() == false:
		if GameAutoload.game_tree_node.active_game_sate == GAME.SYNCED_GAME_STATE.PRE_ROUND_END:
			on_last_player_killed()
			return
	
	var multimesh: MultiMesh = wizard_multimesh.multimesh
	
	if _clap_tween and _clap_tween.is_valid():
		# already clapping from an earlier kill: keep the same clappers, just ramp back up from where we are
		_clap_tween.kill()
	else:
		_clappers.clear()
		for instance_id in multimesh.visible_instance_count:
			if randf_range(0, 100) < kill_clap_chance:
				_clappers.append(instance_id)
	
	_clap_tween = create_tween()
	_clap_tween.tween_method(_set_clap_weight, _clap_weight, 1.0, clap_tween_up_time).set_trans(clap_trans_type).set_ease(clap_ease_up)
	_clap_tween.tween_interval(kill_clap_time)
	_clap_tween.tween_method(_set_clap_weight, 1.0, 0.0, clap_tween_down_time).set_trans(clap_trans_type).set_ease(clap_ease_down)
	
func on_last_player_killed():
	# making some wizards clap: tween their time scale up, hold, then back down
	var multimesh: MultiMesh = wizard_multimesh.multimesh
	
	if _clap_tween and _clap_tween.is_valid():
		# already clapping from an earlier kill: keep the same clappers, just ramp back up from where we are
		_clap_tween.kill()
	else:
		_clappers.clear()
		for instance_id in multimesh.visible_instance_count:
			_clappers.append(instance_id)
	
	var round_end_kill_clap_time: float = 10
	
	_clap_tween = create_tween()
	_clap_tween.tween_method(_set_clap_weight, _clap_weight, 1.0, clap_tween_up_time).set_trans(clap_trans_type).set_ease(clap_ease_up)
	_clap_tween.tween_interval(round_end_kill_clap_time)
	_clap_tween.tween_method(_set_clap_weight, 1.0, 0.0, clap_tween_down_time).set_trans(clap_trans_type).set_ease(clap_ease_down)

# weight 0 = normal speed, 1 = clap_time_sclae. Called every frame by the clap tween.
func _set_clap_weight(weight: float) -> void:
	_clap_weight = weight
	var multimesh: MultiMesh = wizard_multimesh.multimesh
	var new_scale: float = maxf(lerpf(1.0, clap_time_sclae, weight), 0.001) # never 0, we divide by it below
	# the shader animates with (TIME + offset) * time_scale, so changing time_scale alone makes every wizard
	# jump to a different point in its sway. Shift the offset too so (TIME + offset) * scale stays the same.
	var t: float = _drive_shader_time() # the exact time the shader will draw with
	for instance_id in _clappers:
		if instance_id >= multimesh.visible_instance_count:
			continue
		var data: Color = multimesh.get_instance_custom_data(instance_id)
		var old_scale: float = data.r
		var new_offset: float = (t + data.g) * old_scale / new_scale - t
		multimesh.set_instance_custom_data(instance_id, Color(new_scale, new_offset, data.b, data.a))
	
		#multimesh_mat.set_shader_parameter("", damage_blink_color)
		
# Distance from s_point to the closest other start point straight ahead of it on its row's line
# (within point_cutoff_dist sideways). That's the corner where this row should end.
# Returns INF if nothing is ahead, so the row just uses max_wiz_in_row.
func row_length(s_point: WizardRowStartPoint) -> float:
	var best: float = INF
	for key in row_point_parents:
		for point: Node2D in get_node(row_point_parents[key]).get_children():
			if point == s_point:
				continue
			var to: Vector2 = point.global_position - s_point.global_position
			var along: float = to.dot(s_point.direction)
			var sideways: float = absf(to.cross(s_point.direction))
			if along > 0 and sideways <= point_cutoff_dist and along < best:
				best = along
	return best
	
# How far to shift a wizard for its seat level.
# Every level steps back away from the field. Vertical rows (LF / RF) also lift up in -y.
func height_offset_calc(h_index: int, point_dir: Vector2, facing_key: String) -> Vector2:
	var facing: Vector2 = FACING.get(facing_key, Vector2.ZERO)
	
	# unknown key: wizards face perpendicular to their row
	if facing == Vector2.ZERO:
		facing = point_dir.orthogonal().normalized()
	
	# facing left/right means the row runs vertically
	var is_vertical_row: bool = absf(facing.x) > absf(facing.y)
	
	var back: Vector2 = -facing * level_step_back * h_index
	
	var lift_amount: float = 0
	
	if is_vertical_row:
		lift_amount = side_lift
	else:
		match facing_key:
			"UF":
				lift_amount = front_back_lift
			"DF":
				lift_amount = -front_back_lift
	
	var lift: Vector2 = Vector2(0, -lift_amount * h_index)
	
	return back + lift
	
func rebuild() -> void:
	for i in range(0, 10):
		
		var origin = Vector2(randf_range(-50,50), randf_range(-50,50))
		
		wizard_multimesh.register_instance(origin)
		
func reset():
	var multimesh: MultiMesh = wizard_multimesh.multimesh
	multimesh.set_instance_count(0)
	
	multimesh.set_use_colors(true)
	multimesh.set_use_custom_data(true)
	multimesh.set_instance_count(instance_count)
	multimesh.set_visible_instance_count(0)
