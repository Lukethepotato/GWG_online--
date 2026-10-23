extends Node
# temporary: checks the kill clap tween. safe to delete.
func _ready():
	var lines: PackedStringArray = []
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("wizards multimesh man")
	var mm: MultiMesh = man.wizard_multimesh.multimesh
	man.kill_clap_chance = 100.0
	man.on_player_killed(0)
	var t0 = Time.get_ticks_msec()
	for step in 16:
		await get_tree().create_timer(0.2).timeout
		var d: Color = mm.get_instance_custom_data(0)
		var t = Time.get_ticks_msec() / 1000.0
		lines.append("t=%.2f scale=%.3f offset=%.3f phase=%.4f" % [(Time.get_ticks_msec() - t0) / 1000.0, d.r, d.g, fmod((t + d.g) * d.r, 1.0)])
	var f = FileAccess.open("res://zz_clap.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
