extends Node2D
class_name Bullet

var speed = 0
@export var damage: int
@export var owner_pid: int

@export var type: String

func initailize_bullet(PID: int, speed_set: float, damage_set: int):
	owner_pid = PID
	speed = speed_set
	damage = damage_set
	
	if is_multiplayer_authority():
		pass
		set_network_wide_starting_pos(position, rotation)
	
@rpc("any_peer", "call_remote")
func set_network_wide_starting_pos(position_set: Vector2, rotation_set):
	rotation = rotation_set
	position = position_set
	

func _physics_process(delta: float) -> void:
	global_position += transform.x * speed


func _destroy_bullet():
	push_warning("bullet destroyed")
	queue_free()

func _fake_destroy_bullet():
	#do all fancy visual effects would normaly do 
	_destroy_bullet()


func _on_body_entered(body: Node2D) -> void:
	if  body != PLAYER: 	
		_destroy_bullet()
