extends PARTICLE_CLASS
class_name bullet_break_particles

@export var momentum_spread: float
@export var speed_damp : float
@export var velocity_sep: float

@export var particle_scale_damp: float = 2

var bullet_stats: Dictionary
	
func initlize(_bullet_stats):
	bullet_stats = _bullet_stats
	_set_gen_settings()
	turn_on_all_particles()
	
	
	var timer = GameAutoload.create_timer(5)
	await timer.timeout
	queue_free()

func _set_gen_settings():
	var bullet_scale = bullet_stats["SIZE"]
	scale += Vector2(bullet_scale -1, bullet_scale-1)
	
	var scale_damp = particle_scale_damp
	if (bullet_scale / particle_scale_damp) < 1:
		scale_damp = 1
	multiply_scale("ALL", bullet_scale / particle_scale_damp)
	

func _continue_bullet_momentum(bullet_speed: float, bullet_direction: float):
	var spread = momentum_spread / (bullet_speed / speed_damp)
	
	set_spread("CPU",spread)
	set_node_direction( bullet_direction)
	var mult_speed = bullet_speed / 2
	var min_vel = mult_speed - velocity_sep
	var max_vel = mult_speed + velocity_sep
	var excluded_partic: Array[CPUParticles2D]
	set_velocity("CPU", min_vel, max_vel, excluded_partic)
	multiply_scale_and_range(3)
	
	
	
	
