extends Sprite2D

@export_group("Settings")
@export var min_size: float = .5
@export var max_size: float = 1.2
@export var gradient_texture: GradientTexture2D

func _ready() -> void:

	var scale_mult = randf_range(min_size, max_size)
	var warp_seed = round(randf_range(0, 900)) + $"..".particle_index
	
	print("scale_mult: "+ str(scale_mult) + ", warp_seed: " + str(warp_seed))

	scale *= scale_mult
	material.set_shader_parameter("warp_seed", warp_seed)
	
	if gradient_texture:
		material.set_shader_parameter("sprite_color", GameAutoload.get_random_color_from_gradient(gradient_texture))
	
