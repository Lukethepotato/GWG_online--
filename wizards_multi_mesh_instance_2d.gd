@tool
extends MultiMeshInstance2D

@export_tool_button("Rebuild") var rebuild_btn = rebuild

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	for i in range(0, multimesh.instance_count):
		var t = Transform2D()
		
		t.origin = Vector2(randf_range(-50,50), randf_range(-50,50))
		
		multimesh.set_instance_transform_2d(i, t)
		
