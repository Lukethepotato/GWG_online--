extends Resource
class_name map_class

@export var map_name: String
@export var map_prephab_parts: Array[PackedScene]
@export var spawn_points: Array[Vector2]

@export var background_color: Color
@export var announcer_lines: Array[AudioStreamMP3]
@export var map_music: AudioStreamMP3


func on_map_spawn():
	pass
