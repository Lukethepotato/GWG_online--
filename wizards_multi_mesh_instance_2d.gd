@tool
extends MultiMeshInstance2D

@export var count := 30
@export var area := Rect2(0, 0, 400, 40)  # region the crowd fills, in local coords
@export_tool_button("Rebuild") var rebuild_btn = rebuild

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	if multimesh == null:
		return
	multimesh.instance_count = 0
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 1  # same crowd every time; change it to reshuffle
	var pts: Array[Vector2] = []
	for i in count:
		pts.append((area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)).round())
	pts.sort_custom(func(a, b): return a.y < b.y)  # back rows draw first
	for i in count:
		var flip := 1.0 if rng.randf() < 0.5 else -1.0  # random left/right facing
		multimesh.set_instance_transform_2d(i, Transform2D(0.0, Vector2(flip, 1), 0.0, pts[i]))
