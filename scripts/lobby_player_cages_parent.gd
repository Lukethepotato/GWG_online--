extends Control
class_name PlayerCageParent

@export var player_cage_prephab: PackedScene
@export var cage_orgin_pos: Vector2
@export var x_cage_sep: float 
@export var y_variation: float
signal cage_slide_right

func _ready() -> void:
	NetworkAutoload.peer_connected.connect(spawn_cage)
	cage_slide_right.connect(on_cage_slide_emmit)
	
	# cages for me + anyone who connected before this scene existed
		
	spawn_cage(multiplayer.get_unique_id())
	
	if multiplayer.get_unique_id() != 1:
		spawn_cage(1)
	
	for pid in multiplayer.get_peers():
		spawn_cage(pid)
	
func spawn_cage(PID: int):
	var player_cage = player_cage_prephab.instantiate()
	var x_pos_set: float = (cage_orgin_pos.x) + (x_cage_sep * (multiplayer.get_peers().size()))
	var y_offset = randf_range(-y_variation, y_variation)
	
	player_cage.position = Vector2(x_pos_set, cage_orgin_pos.y + y_variation)
	
	add_child(player_cage)

	
func on_cage_slide_emmit():
	for cage: PlayerCage in get_children():
		cage.cage_slide_right()
