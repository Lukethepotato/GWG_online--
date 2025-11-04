extends Node2D

func _ready() -> void:
	$AnimationPlayer.play("die")
	await $AnimationPlayer.animation_finished
	queue_free()
