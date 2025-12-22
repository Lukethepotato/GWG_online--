extends CanvasLayer
@export var animated_sprite: AnimatedSprite2D

func _ready() -> void:
	var game = GameAutoload.game_tree_node
	await game.get_tree().process_frame
	
	show()
	animated_sprite.play("FIGHT")
	await animated_sprite.animation_finished
	call_deferred("queue_free")
