extends Node
# temporary: prints where the wizard rows actually end up. safe to delete.
func _ready():
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("wizards multimesh man")
	print("DBG step_back=", man.level_step_back, " sep=", man.wizard_sep, " growth=", man.height_wiz_growth, " levels=", man.max_height_levels, " max_in_row=", man.max_wiz_in_row, " cutoff=", man.point_cutoff_dist)
	for key in man.row_point_parents:
		for p in man.get_node(man.row_point_parents[key]).get_children():
			print("DBG ", key, " point pos=", p.position, " global=", p.global_position, " dir=", p.direction, " off=", p.wiz_offset)
	for key in man.multimesh_instances:
		var mm = man.get_node(man.multimesh_instances[key]).multimesh
		var arr = []
		for i in mm.visible_instance_count:
			arr.append(mm.get_instance_transform_2d(i).origin)
		print("DBG ", key, " count=", mm.visible_instance_count, " ", arr)
	get_tree().quit()
