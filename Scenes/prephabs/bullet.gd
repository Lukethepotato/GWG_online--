extends Node2D
class_name Bullet

var speed = 0
@export var damage: int

func instansiate_bullet(speed_set: float, damage_set: int, shooter_pid: int):
	set_multiplayer_authority(shooter_pid)
	speed = speed_set
	damage = damage_set
	

func _physics_process(delta: float) -> void:
	global_position += transform.x * speed


func _on_area_2d_body_entered(body: Node2D) -> void:
	queue_free()
