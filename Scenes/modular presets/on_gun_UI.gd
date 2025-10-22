extends Control

@export var reload_animated_sprite: AnimatedSprite2D
@export var animated_gun_sprite: AnimatedSprite2D
@export var gun_refrence: GUN

@export var reload_icon_sep: float

func _ready() -> void:
	await GameAutoload.game_tree_node.get_tree().process_frame
	if !is_multiplayer_authority():
		return
	gun_refrence.started_reload.connect(_on_reload_start)
	gun_refrence.reloaded.connect(_on_reload_finished)
	gun_refrence.gun_disabled.connect(_on_reload_finished)
	reload_animated_sprite.play("idle")

func _process(delta: float) -> void:
	if	animated_gun_sprite.flip_v:
		reload_animated_sprite.offset = Vector2(0, reload_icon_sep)
	else:
		reload_animated_sprite.offset = Vector2(0, -reload_icon_sep)
	
func _on_reload_start():
	reload_animated_sprite.play("reload")
	
	
func _on_reload_finished():
	reload_animated_sprite.play("idle")
