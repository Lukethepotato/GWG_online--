extends PARTICLE_CLASS
class_name EXPLOSION_CONTAINER

@export var collider: CollisionShape2D
@export var zone_draw: DangerZoneDrawer
@export var coll_hold: float = .15

@export var explo_prephab: PackedScene
var warn_zone

var explo_delay: float
var stats : Dictionary = {
	"DAMAGE": 2,
 	"SIZE": 1.0, 
	"PUSH_BACK": 1.0,
	"DUPLICATIONS": 1,
	"DEFENSE": 1.0 # ignore this one only for player sending it
	}

func initilize(_explo_delay: float, explo_stats: Dictionary):
	stats = explo_stats
	explo_delay = _explo_delay
	collider.scale * stats["SIZE"]
	
	if explo_delay > .24:
		warn_zone = zone_draw.add_from_collision_shape(collider)
	
	var particle_increase: int = (int)(stats["DAMAGE"] * stats["SIZE"])
	var velocity_mult: float = stats["PUSH_BACK"]
	var excluded_cpu: Array[CPUParticles2D]
	excluded_cpu.append($Node2D/circle)
	
	mult_velocity("ALL",velocity_mult, excluded_cpu)
	increase_particle_amount("ALL", particle_increase, excluded_cpu)
	multiply_scale("ALL",stats["SIZE"] / 2)
	multiply_scale_and_range(stats["SIZE"])
	
	var delay = GameAutoload.create_timer(explo_delay, true)
	await delay.timeout
	
	
	enable_explosion()

func enable_explosion():
	collider.disabled = false
	turn_on_all_particles()
	
	if stats["DUPLICATIONS"] > 1:
		stats["DUPLICATIONS"] -= 1
		var explo_dupe:EXPLOSION_CONTAINER = explo_prephab.instantiate()
		get_parent().add_child(explo_dupe)
		explo_dupe.initilize(.3, stats)
	
	var coll_hold = GameAutoload.create_timer(coll_hold, true)
	await coll_hold.timeout
	if warn_zone:
		zone_draw.clear_all_zones()
	
	collider.disabled = false
	
	await_all_particles_finished()
	await all_particles_finished
	
	queue_free()
	
	
	
