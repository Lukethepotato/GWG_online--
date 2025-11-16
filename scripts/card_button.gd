extends BUTTON_CLASS
class_name CARD_BUTTON

func _process(delta):
	material.set_shader_parameter("mouse_position",get_global_mouse_position())
	material.set_shader_parameter("sprite_position",global_position)
