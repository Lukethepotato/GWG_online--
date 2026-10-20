extends Node
# temporary: dumps wizard positions in SewageStation_2. safe to delete.
func _ready():
	var lines: PackedStringArray = []
	var s = load("res://Scenes/maps/SewageStation/SewageStation_2.tscn").instantiate()
	s.get_node("Audience Wizards/wizards multimesh man").max_wiz_in_row = 100
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("Audience Wizards/wizards multimesh man")
	for key in man.multimesh_instances:
		var mm = man.get_node(man.multimesh_instances[key]).multimesh
		var parts = []
		for i in mm.visible_instance_count:
			var o = mm.get_instance_transform_2d(i).origin
			parts.append("%d,%d" % [o.x, o.y])
		lines.append(key + " " + " ".join(parts))
	var f = FileAccess.open("res://zz_debug_sewer2b.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
