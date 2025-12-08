extends AnimatedSprite2D

func _ready() -> void:
	animation_changed.connect(on_animation_changed)
	
func on_animation_changed():
	play($"../AnimatedSprite2D".animation)
