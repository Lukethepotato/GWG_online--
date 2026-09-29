extends Control
@export var player_cage_prephab: PackedScene
@export var cage_orgin_pos: Vector2
@export var y_variation: float

func _ready() -> void:
	NetworkAutoload.peer_connected.connect(peer_connected)
	
func peer_connected(PID: int):
	var player_cage = player_cage_prephab.instantiate()
	var pos_set: Vector2 = cage_orgin_pos * (multiplayer.get_peers().size() + 1)
	var y_offset = randf_range(-y_variation, y_variation)
	
	player_cage.position = Vector2(pos_set.x, pos_set.y + y_variation)
	
	add_child(player_cage)
	# need to spawn cage
	pass
