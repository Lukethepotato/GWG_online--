extends PARTICLE_CLASS
class_name EXPLOSION_CONTAINER
@export var collider: CollisionShape2D
@export var zone_draw: DangerZoneDrawer
@export var coll_hold: float = .15
@export var explo_prephab: PackedScene =  preload("res://Scenes/prephabs/explosion_container.tscn")
@export var explo_2_thres: float = 20.0
@export var explsion_sets: Array[Node2D]

@export_group("Particle Damps")
@export var push_back_vel_damp: float

@export_group("")
@export var collision_key = "EXPLOSION"

var warn_zone
var explo_delay: float
var stats : Dictionary = {
	"DAMAGE": 2,
	"SIZE": 1.0, 
	"PUSH_BACK": 200.0,
	"PUSH_BACK_LENGTH": .5,
	"DELAY": .5,
	"DUPLICATIONS": 1,
	"DEFENSE": 1.0, # ignore this one only for player sending it
	"OWNER_PID": -1, # new to this script
	"UID": -1
	}

func initilize(owner_PID :int, _explo_stats: Dictionary = {},  _explo_delay: float = -1, time_stamp: float = -1):
	# Wait for the node to be fully ready
	var owner_player: PLAYER = GameAutoload.get_player_from_PID(owner_PID)
	
	var explo_stats:Dictionary = _explo_stats
	
	if _explo_stats.is_empty():
		explo_stats = owner_player.second_hand_stats["EXPLOSION"]
	
	if not is_node_ready():
		await ready
	
	# Safety check for exported variables
	if collider == null:
		push_error("EXPLOSION_CONTAINER: collider is null!")
		return
	if zone_draw == null:
		push_error("EXPLOSION_CONTAINER: zone_draw is null!")
		return
	
	if _explo_delay < 0:
		explo_delay = explo_stats["DELAY"]
	else:
		explo_delay = _explo_delay
		
	if time_stamp != -1:
		var current_time = NetworkAutoload.get_network_time()
		var time_to_recieve = current_time - time_stamp
		# converting to seconds
		time_to_recieve = time_to_recieve / 1000 	
		
		explo_delay -= time_to_recieve
		
	stats = explo_stats.duplicate()
	stats["OWNER_PID"] = owner_PID  # Fixed: was missing =
	stats["UID"] = GameAutoload.generate_unique_id(time_stamp)
	
	if (stats["DAMAGE"] * stats["SIZE"]) >= explo_2_thres:
		explsion_sets[0].visible = false
		explsion_sets[1].visible = true
	else:
		explsion_sets[0].visible = true
		explsion_sets[1].visible = false

	
	var particle_increase: int = (int)(stats["DAMAGE"] * stats["SIZE"])
	var velocity_mult: float = stats["PUSH_BACK"] / push_back_vel_damp 
	if velocity_mult < .5:
		velocity_mult = .5
		
	var excluded_cpu: Array[CPUParticles2D]
	excluded_cpu.append($Explo_1/circle)
	excluded_cpu.append($Explo_2/circle)
	
	mult_velocity("ALL", velocity_mult, excluded_cpu)
	increase_particle_amount("ALL", particle_increase, excluded_cpu)
	multiply_scale("ALL", stats["SIZE"] / 2, excluded_cpu)
	
	scale *= stats["SIZE"]
	
	if explo_delay > .05:
		warn_zone = zone_draw.add_from_collision_shape(collider, explo_delay + coll_hold)
	else:
		explo_delay = 0
		
	var delay = GameAutoload.create_timer(explo_delay, true)
	await delay.timeout
	
	enable_explosion()

func enable_explosion():
	AudioParent.SFX_man.create_2d_audio_at_location(global_position, SoundEffect.SOUND_EFFECT_TYPE.EXPLOSION)
	GameAutoload.explosion.emit(stats["OWNER_PID"], stats["DAMAGE"], stats["SIZE"], global_position)
	collider.disabled = false
	turn_on_all_particles()
	
	if stats["DUPLICATIONS"] > 1:
		stats["DUPLICATIONS"] -= 1
		var explo_dupe: EXPLOSION_CONTAINER = explo_prephab.instantiate()
		GameAutoload.game_viewport.add_child(explo_dupe)
		
		# Set the duplicated explosion's position to match this one
		explo_dupe.global_position = global_position
		
		# Call deferred to ensure the node is fully in the tree
		explo_dupe.initilize(stats["OWNER_PID"], stats)
		
	var coll_hold_timer = GameAutoload.create_timer(coll_hold, true)
	await coll_hold_timer.timeout
	
	collider.disabled = true  # Changed: should be true to disable after explosion
	
	await_all_particles_finished()
	await all_particles_finished
