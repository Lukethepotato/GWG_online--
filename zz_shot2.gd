extends Node
# temporary: renders 4 wizards (frames 1-4) big. safe to delete.
func _ready():
	var s = load("res://Scenes/Audience Wizards.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var mm: MultiMesh = s.get_node("Wizards").multimesh
	mm.visible_instance_count = 4
	for i in 4:
		mm.set_instance_transform_2d(i, Transform2D(0, Vector2(i * 50, 0)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(1, 0, i + 1, 0))
	var cam = s.get_node("Camera2D")
	cam.make_current()
	cam.zoom = Vector2(6, 6)
	cam.position = Vector2(77, 1)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://zz_shot2.png")
	get_tree().quit()
