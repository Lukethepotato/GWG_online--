extends AnimatedSprite2D
@export var goblin_sprite: AnimatedSprite2D

func _ready() -> void:
	play("drop")
	goblin_sprite.play("")
	await animation_finished
	play("idle")


func play_on_both(anim: String):
	play(anim)
	goblin_sprite.play(anim)
