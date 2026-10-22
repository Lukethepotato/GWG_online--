extends Node
# temporary: screenshots the Audience Wizards scene. safe to delete.
func _ready():
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	add_child(s)
	var cam = s.get_node("Camera2D")
	cam.make_current()
	cam.zoom = Vector2(4, 4)
	cam.position = Vector2(-120, -60)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://zz_shot.png")
	var mm = s.get_node("Wizards").multimesh
	var lines = []
	for i in min(12, mm.visible_instance_count):
		lines.append(str(mm.get_instance_transform_2d(i).origin, " ", mm.get_instance_custom_data(i)))
	var f = FileAccess.open("res://zz_shot.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	get_tree().quit()
