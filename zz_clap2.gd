extends Node
# temporary: checks the clap tween speed frame by frame. safe to delete.
func _ready():
	var lines: PackedStringArray = []
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var man = s.get_node("wizards multimesh man")
	var mm: MultiMesh = man.wizard_multimesh.multimesh
	var mat: ShaderMaterial = man.wizard_multimesh.material
	man.kill_clap_chance = 100.0
	await get_tree().process_frame
	man.on_player_killed(0)
	var prev_phase := -1.0
	var prev_t := 0.0
	var worst := 0.0
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 3200:
		await RenderingServer.frame_pre_draw # sample right before drawing, like the GPU sees it
		var t: float = mat.get_shader_parameter("anim_time")
		var d: Color = mm.get_instance_custom_data(0)
		var phase: float = (t + d.g) * d.r
		if prev_phase >= 0.0 and t > prev_t:
			var speed: float = (phase - prev_phase) / (t - prev_t)
			worst = max(worst, abs(speed - d.r))
			if int((t - prev_t) * 1000) > 0 and (Time.get_ticks_msec() - start) % 200 < 20:
				lines.append("ms=%d tween_speed=%.3f actual_speed=%.3f" % [Time.get_ticks_msec() - start, d.r, speed])
		prev_phase = phase
		prev_t = t
	lines.append("worst difference between actual and tween speed: %.3f" % worst)
	var f = FileAccess.open("res://zz_clap2.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
