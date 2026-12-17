extends Node2D
@export var camera: CAMERA_MAN

#shake controlls
@export var bullet_damage_damper: float = 1

func _ready() -> void:
	await GameAutoload.game_started
	PersonalAutoload.your_player_damaged.connect(_you_got_damaged)
	
func _you_got_damaged(damage: int, old_health: int, new_health: int, temp_old: int, temp_new: int):
	if GameAutoload.player_UI_node == null:
		return
	
	var temp_damage = temp_old - temp_new
	var real_damage = damage - temp_damage
	
	var shake_amount: float = (real_damage/bullet_damage_damper)
	
	var health_overlay:HEALTH_CHANGE_OVERLAY= GameAutoload.player_UI_node.health_change_overlay
	health_overlay.apply_damage_overlay(real_damage)
	
	var player_pos = PersonalAutoload.governed_player.global_position
	MPLogger.print_info("LOCAL_COOL_OPERATOR: shake baby")
	camera.shake(player_pos, shake_amount)
