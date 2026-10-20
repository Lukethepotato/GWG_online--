@tool
class_name MultiMeshManager extends MultiMeshInstance2D

var screen_size = Vector2(640,360)
var aabb: AABB = AABB(Vector3.ZERO, Vector3(screen_size.x, screen_size.y,0))
@onready var cam: Camera2D = $"../Camera2D"

#func _ready() -> void:
	##multimesh.instance_count = 40000
	##multimesh.visible_instance_count = 0

func register_instance(pos: Vector2):
	#multimesh.instance_count += 1 
	# no longer raising instance count (cuz when you do, resets all old instance posistions to multimesh node pos)
	# now just revealing more
	
	if multimesh.visible_instance_count >= multimesh.instance_count:
		return # full, raise instance_count on the MultiMesh if you need more
	multimesh.visible_instance_count += 1
	var instance_id = multimesh.visible_instance_count -1
	
	var t = Transform2D()
	t.origin = pos
		
	multimesh.set_instance_transform_2d(instance_id, t)

# makes the lower ones draw on top of higher ones
func sort_by_y() -> void:
	var count := multimesh.visible_instance_count
	# move color + custom data along with the transform, or colors end up on the wrong wizards
	var data: Array = []
	for i in count:
		data.append([multimesh.get_instance_transform_2d(i), multimesh.get_instance_color(i), multimesh.get_instance_custom_data(i)])
	data.sort_custom(func(a, b): return a[0].origin.y < b[0].origin.y)  # top drawn first, bottom drawn last = in front
	for i in count:
		multimesh.set_instance_transform_2d(i, data[i][0])
		multimesh.set_instance_color(i, data[i][1])
		multimesh.set_instance_custom_data(i, data[i][2])
	
#
#func _physics_process(delta: float) -> void:
	#aabb.position = Vector3(cam.position.x, cam.position.y, 0) -  Vector3(screen_size.x, screen_size.y, 0)/2.
	#multimesh.custom_aabb = aabb
