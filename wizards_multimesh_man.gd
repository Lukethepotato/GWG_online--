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
	fill_rows()

# h_index = height_index (what level of the wizard seats are we on)
func fill_rows(h_index: int = 0):
	for key in multimesh_instances:
		# key is either RF, LF, DF, UF (__ facing)
		# both dictionarys (row_point_parents & multimesh_instances) take in only the prior keys (RF, LF, DF, UF)
		var wizard_multimesh: MultiMeshManager = get_node(multimesh_instances[key])
		var wiz_row_parent: Node2D = get_node(row_point_parents[key])
		
		# actually placing the wizards
		var i: int = 0
		for s_point: WizardRowStartPoint in wiz_row_parent.get_children():
			
			var height_offset: Vector2 = height_offset_calc(h_index, s_point.direction, key)
			
			var hit_other_s_point: bool = false
			var j: int = 0
			while hit_other_s_point == false && j < max_wiz_in_row:
				var wiz_pos: Vector2 
				
				wiz_pos = s_point.position + (s_point.direction * (j * wizard_sep))
				wiz_pos += height_offset
				
				var exlude: Array[WizardRowStartPoint]
				exlude.append(s_point)
				
				if is_near_start_point(wiz_pos, exlude):
					break
				
				wizard_multimesh.register_instance(wiz_pos)
				j += 1
				
			i += 1
		
		wizard_multimesh.sort_by_y()
		if h_index < max_height_levels:
			fill_rows(h_index + 1)
		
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
		match facing:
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
		
		multimesh_man.multimesh.set_instance_count(instance_count)
		multimesh_man.multimesh.set_visible_instance_count(0)
