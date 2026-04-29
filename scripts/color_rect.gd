extends ColorRect

func _ready():

	material.set_shader_parameter("viewport_size", get_viewport().get_visible_rect().size)
