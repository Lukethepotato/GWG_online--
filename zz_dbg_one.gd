extends Node
# temporary: checks the single-multimesh wizards in each scene. safe to delete.
func _ready():
	var lines: PackedStringArray = []
	for path in ["res://Scenes/Audience Wizards.tscn", "res://Scenes/maps/SewageStation/SewageStation_1.tscn", "res://Scenes/maps/SewageStation/SewageStation_2.tscn"]:
		var packed = load(path)
		if packed == null:
			lines.append(path + " FAILED TO LOAD")
			continue
		var s = packed.instantiate()
		add_child(s)
		await get_tree().process_frame
		var man = s.find_child("wizards multimesh man", true, false)
		var mmi = man.wizard_multimesh
		var mm = mmi.multimesh
		var per_frame = {}
		for i in mm.visible_instance_count:
			var fr = int(mm.get_instance_custom_data(i).b)
			per_frame[fr] = per_frame.get(fr, 0) + 1
		var others = 0
		for c in man.get_parent().get_children():
			if c is MultiMeshInstance2D and c != mmi:
				others += 1
		lines.append(str(path, " | node=", mmi.name, " tex=", mmi.texture.resource_path, " frame_count=", mmi.material.get_shader_parameter("frame_count"), " instance_count=", mm.instance_count, " visible=", mm.visible_instance_count, " per_frame=", per_frame, " other_multimesh_nodes=", others))
		s.queue_free()
		await get_tree().process_frame
	var f = FileAccess.open("res://zz_dbg_one.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
