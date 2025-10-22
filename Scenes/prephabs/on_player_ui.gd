extends Control

@export var reload_animated_sprite: AnimatedSprite2D
@export var player_refrence: PLAYER

func _ready() -> void:
	await GameAutoload.game_tree_node.get_tree().process_frame
	if multiplayer.get_unique_id() != player_refrence.stats["PID"]:
		return
	player_refrence.gun_refrence.started_reload.connect(_on_reload_start)
	player_refrence.gun_refrence.reloaded.connect(_on_reload_finished)
	player_refrence.gun_refrence.gun_disabled.connect(_on_reload_finished)
	reload_animated_sprite.play("idle")
	
func _on_reload_start():
	reload_animated_sprite.play("reload")
	
	
func _on_reload_finished():
	reload_animated_sprite.play("idle")
