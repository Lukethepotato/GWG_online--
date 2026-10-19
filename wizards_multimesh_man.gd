@tool
extends Node2D


@export_tool_button("Fill Rows") var fill_rows_btn = fill_rows
@export_tool_button("Rebuild") var rebuild_btn = rebuild
@export_tool_button("Reset") var reset_btn = reset

@export var multimesh_instances: Dictionary 
@export var row_point_parents: Dictionary

@export_group("Setting")
@export var instance_count: int = 100
@export var wizard_sep: float = 30 # how close the wizards are to eachother
@export var point_cutoff_dist: float = 12 # how close a wizard in a row has to be to the beginning of another row to end the orginal row
@export var max_wiz_in_row: int = 10
@export var max_height_levels: int = 2 # how many levels of wizards each row gets

@export_group("Anim Setting")
@export var offset_range: float = 1.5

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

func _ready() -> void:
	# don't auto-run in the editor; use the "Fill Rows" button instead
	if Engine.is_editor_hint():
		return
	fill_rows()

func fill_rows():
	for key in multimesh_instances:
		# key is either RF, LF, DF, UF (__ facing)
		# both dictionarys (row_point_parents & multimesh_instances) take in only the prior keys (RF, LF, DF, UF)
		var wizard_multimesh: MultiMeshManager = get_node(multimesh_instances[key])
		var wiz_row_parent: Node2D = get_node(row_point_parents[key])
		wizard_multimesh.multimesh.visible_instance_count = 0 # start fresh, don't stack on old wizards
		
		# h_index = height_index (what level of the wizard seats are we on)
		for h_index in range(max_height_levels + 1):
			for s_point: WizardRowStartPoint in wiz_row_parent.get_children():
				var height_offset: Vector2 = height_offset_calc(h_index, s_point.direction, key)
				var exlude: Array[WizardRowStartPoint] = [s_point]
				
				for j in max_wiz_in_row:
					var wiz_pos: Vector2 = s_point.position + (s_point.direction * (j * wizard_sep)) + height_offset
					if is_near_start_point(wiz_pos, exlude):
						break
					wizard_multimesh.register_instance(wiz_pos)
					start_instance_anim(wizard_multimesh.multimesh, wizard_multimesh.multimesh.visible_instance_count -1)
		
		wizard_multimesh.sort_by_y()
		
func start_instance_anim(multimesh: MultiMesh,instance_id: int):
	#var multimesh_mat = multimesh.material
	
	var time_scale: float = 1.0
	var time_offset: float = randf_range(0, offset_range)
	var manual_frame: int = 1 # the frame it forces to hold on
	
	multimesh.set_instance_custom_data(instance_id, Color(time_scale,time_offset,manual_frame,0))
	
	
	#multimesh_mat.set_shader_parameter("", damage_blink_color)
		
# Returns true if pos (global) is within point_cutoff_dist of the nearest row start point.
# Pass the row's own start point as `exclude`, or it will always "hit" itself.
func is_near_start_point(pos: Vector2, exclude: Array[WizardRowStartPoint] = []) -> bool:
	var closest_dist: float = INF

	for key in row_point_parents:
		var parent: Node2D = get_node(row_point_parents[key])
		for point: Node2D in parent.get_children():
			if exclude.has(point):
				continue
			var d := pos.distance_to(point.global_position)
			if d < closest_dist:
				closest_dist = d

	return closest_dist <= point_cutoff_dist
	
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
		
		var multimesh_man: MultiMeshManager = get_node(multimesh_instances["RF"])
		multimesh_man.register_instance(origin)		
		
func reset():
	for key in multimesh_instances:
		var multimesh_man: MultiMeshManager = get_node(multimesh_instances[key])
		
		multimesh_man.multimesh.set_use_colors(true)
		multimesh_man.multimesh.set_use_custom_data(true)
		multimesh_man.multimesh.set_instance_count(instance_count)
		multimesh_man.multimesh.set_visible_instance_count(0)
