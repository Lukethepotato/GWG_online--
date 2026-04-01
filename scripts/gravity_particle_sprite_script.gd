extends Sprite2D
@export_group("Refrences")
@export var parent: GravityParticle
@export var shadow: Sprite2D

@export_group("Settings")
@export var indexed_texture = true
@export var possible_textures: Array[Texture2D]
@export var possible_colors: GradientTexture2D

func _ready() -> void:
	if indexed_texture:
		texture = possible_textures[parent.particle_index]
		shadow.texture = possible_textures[parent.particle_index]
		
	else:
		var rand = randf_range(0, possible_textures.size())
		texture = possible_textures[rand]
		shadow.texture = possible_textures[rand]
	
	
	if possible_colors != null:
		modulate = GameAutoload.get_random_color_from_gradient(possible_colors)
	
