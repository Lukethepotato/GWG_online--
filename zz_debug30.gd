extends Node
# temporary: prints where the wizard rows actually end up. safe to delete.
var lines: PackedStringArray = []
func out(a):
	lines.append(a)

func _ready():
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	s.get_node("wizards multimesh man").level_step_back = 30
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("wizards multimesh man")
	out(str("DBG step_back=", man.level_step_back, " sep=", man.wizard_sep, " growth=", man.height_wiz_growth, " levels=", man.max_height_levels, " max_in_row=", man.max_wiz_in_row, " cutoff=", man.point_cutoff_dist))
	for key in man.row_point_parents:
		for p in man.get_node(man.row_point_parents[key]).get_children():
			out(str("DBG ", key, " point pos=", p.position, " global=", p.global_position, " dir=", p.direction, " off=", p.wiz_offset))
	for key in man.multimesh_instances:
		var mm = man.get_node(man.multimesh_instances[key]).multimesh
		var arr = []
		for i in mm.visible_instance_count:
			arr.append(mm.get_instance_transform_2d(i).origin)
		out(str("DBG ", key, " count=", mm.visible_instance_count, " ", arr))
	var f = FileAccess.open("res://zz_debug30.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
