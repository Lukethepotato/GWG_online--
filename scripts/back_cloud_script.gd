extends ColorRect
@export var scroll_speed: float
var iteration = 0

func _process(delta: float) -> void:
	
	material.set_shader_parameter("wind_offset", iteration * (scroll_speed * delta))
	iteration += 1
