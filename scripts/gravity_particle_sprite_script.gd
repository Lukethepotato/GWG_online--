extends Sprite2D
@export_group("Refrences")
@export var parent: GravityParticle

@export_group("Settings")
@export var indexed_texture = true
@export var possible_textures: Array[Texture2D]

func _ready() -> void:
	if indexed_texture:
		texture = possible_textures[parent.particle_index]
	else:
		texture = possible_textures[randf_range(0, possible_textures.size())]
