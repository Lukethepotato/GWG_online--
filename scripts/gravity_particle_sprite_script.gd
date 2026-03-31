extends Sprite2D

@export_group("Settings")
@export var possible_textures: Array[Texture]

func _ready() -> void:
	texture = possible_textures[randf_range(0, possible_textures.size())]
