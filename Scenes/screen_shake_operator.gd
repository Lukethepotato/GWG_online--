extends Node2D
@export var camera: CAMERA_MAN
@export var bullet_speed_damper: float = 1
@export var bullet_damage_damper: float = 1
@export var player_shot_damper: float = 1

func _ready() -> void:
	GameAutoload.player_shot.connect(_on_player_shot)
	
func _on_player_shot(shot_PID: int,shooter_PID: int, damage: int, speed: float, pos: Vector2):
	if shooter_PID == multiplayer.get_unique_id():
		var shake_amount: float = (damage/bullet_damage_damper) * (speed/bullet_speed_damper)
		shake_amount = shake_amount / player_shot_damper
		
		MPLogger.print_info("SHAKE_OPERATOR: shake baby")
		camera.shake(pos, shake_amount)
