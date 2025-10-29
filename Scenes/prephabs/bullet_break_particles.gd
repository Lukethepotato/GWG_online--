extends PARTICLE_CLASS
class_name bullet_break_particles

@export var momentum_spread: float
@export var speed_mult : float
@export var velocity_sep: float


func _ready() -> void:
	turn_on_all_particles()
	

func _continue_bullet_momentum(bullet_speed: float, bullet_direction: float):
	var spread = momentum_spread / bullet_speed
	set_spread("CPU",spread)
	set_node_direction( bullet_direction)
	var mult_speed = bullet_speed * speed_mult
	var min_vel = mult_speed - velocity_sep
	var max_vel = mult_speed + velocity_sep
	set_velocity("CPU", min_vel, max_vel)
	multiply_scale_and_range(3)
	
	
	
	
