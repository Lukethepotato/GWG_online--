extends Node
# temporary: checks wizard rows in SewageStation_1. safe to delete.
var lines: PackedStringArray = []

func dump(man, label):
	for key in man.multimesh_instances:
		var mm = man.get_node(man.multimesh_instances[key]).multimesh
		var minp = Vector2(INF, INF)
		var maxp = Vector2(-INF, -INF)
		for i in mm.visible_instance_count:
			var o = mm.get_instance_transform_2d(i).origin
			minp = minp.min(o)
			maxp = maxp.max(o)
		lines.append(str(label, " ", key, " count=", mm.visible_instance_count, " min=", minp, " max=", maxp))

func _ready():
	var s = load("res://Scenes/maps/SewageStation/SewageStation_1.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("Audience Wizards/wizards multimesh man")
	lines.append(str("global of Audience Wizards=", s.get_node("Audience Wizards").global_position))
	dump(man, "NOW")
	s.get_node("Audience Wizards/LF-wizard row points2/Marker2D").position = Vector2(750, -18)
	man.fill_rows()
	dump(man, "LF_MOVED")
	var f = FileAccess.open("res://zz_debug_sewer.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
