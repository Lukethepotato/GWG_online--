extends Node
# temporary: compares render setups. safe to delete.
func make(tex: Texture2D, fc: int, y: float, frames: Array):
	var src: MultiMeshInstance2D = load("res://Scenes/Audience Wizards.tscn").instantiate().get_node("Wizards")
	var mmi := MultiMeshInstance2D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = src.multimesh.mesh
	mm.instance_count = frames.size()
	for i in frames.size():
		mm.set_instance_transform_2d(i, Transform2D(0, Vector2(i * 50, y)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(1, 0, frames[i], 0))
	mmi.multimesh = mm
	mmi.texture = tex
	var mat: ShaderMaterial = src.material.duplicate()
	mat.set_shader_parameter("frame_count", fc)
	mmi.material = mat
	add_child(mmi)
	print_rich("mesh size ", src.multimesh.mesh.size, " mesh class ", src.multimesh.mesh.get_class())

func _ready():
	var sheet = load("res://art/wizards/audience wizards/full_sprite_sheet.png")
	var df = load("res://art/wizards/audience wizards/DF Idle-grey_scale.png")
	make(df, 1, -60, [1, 1, 1, 1])
	make(sheet, 4, 0, [1, 2, 3, 4])
	make(sheet, 1, 60, [1, 1, 1, 1])
	var cam := Camera2D.new()
	add_child(cam)
	cam.make_current()
	cam.zoom = Vector2(5, 5)
	cam.position = Vector2(77, 0)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://zz_shot3.png")
	get_tree().quit()
