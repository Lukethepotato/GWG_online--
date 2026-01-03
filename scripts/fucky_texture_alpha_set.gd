extends Sprite2D

func _process(delta: float) -> void:
	var alpha = $"..".modulate.a
	material.set_shader_parameter("alpha", alpha)
