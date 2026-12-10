extends Area2D
class_name Bullet

@export var bullet_break_effect: PackedScene
@export var bullet_scene: PackedScene
var touched_player: bool = false
@export var max_bounces: int = 0
@export var bounce_speed_multiplier: float = 0.9
@export var bounce_self_imune_time = .5
@export var bounce_dupe_spread: float = 15.0  # Degrees of spread per dupe
@export var bouce_dupe_speed_reduce: float = .25
@export var max_bullet_size: float = 3

# if your latency is less then this 
# it wont waste the effort rolling forward
@export var rollback_cut_off_time: float = .003

@export var collision_key = "BULLET"


#changing this will technilly do nothing since all these stats
#set by spawn stat getter and initilize
@export var stats: Dictionary = {
	"UID": 0,
	"OWNER_ID": 0,
	
	"DAMAGE": 0,
	"SPEED": 0,
	"SPEED_CHANGE": 0,
	"PUSH_BACK": 0.0,
	
	"BOUNCES_LEFT": 0,
	"BOUNCE_BULLET_DUPES": 0,
	
	"SIZE": 1.0,
	"LIFE_TIME": 0.0,
}

#nothing here since its just set from spawn stat getter
@export var OFA_stats: Dictionary = {}

@export var spawn_stat_getter: BULLET_SPAWN_STAT_GETTER
@export var bullet_TEMP_con_ref: BULLET_TEMP_PERK_CONTAINER
@export var object_UID_set_ref: OBJECT_UID_SETTER
@export var damage_boost_fx_ref: DAMAGE_BOOST_FX

@export var debug_overide_dam_0 = false

var last_collision_normal: Vector2 = Vector2.ZERO
var last_collision_point: Vector2 = Vector2.ZERO  # Store collision point

var imune_UIDs: Array[int] # collisions from objects that input theses UIDs wont destroy the bullet when requestedw
var self_imune = false # cant damage owner when true
var break_queued = false

var gun_ref: GUN = null

@export var rollback_ignore_coll: Array[String] # the names of all the colliders the rollback raycast should ignore
@onready var raycast: RayCast2D = $RayCast2D
signal perks_transfered
signal bullet_initailized
signal bullet_bounced
signal bullet_break_local # emmits on all computers (that have this bullet) when this bullet breaks on the peer the created the bullet
signal bullet_break
signal stats_set

func _ready() -> void:
	# Configure the RayCast2D
	raycast.enabled = true
	raycast.collide_with_areas = false
	raycast.collide_with_bodies = true
	raycast.exclude_parent = true
	
	
	
# charge amount (from gun) would probally be a parameter here
# raycast_hit_player_id: when the fire_basic script detects for players before nudging the bullets out of the shooters way, this is the ID of the player that raycast hit
func initailize_bullet(ID: int, UID_set: int, time_stamp: float = -1, bullet_UID_imunitys: Array[int] = [], stat_overide = {}, OFA_overide = {}, stat_mod = {}, self_imunity_time = -1, raycast_hit_player_id: int = -1):
	# intial stat setting	
	MpLogger.print_info("BULLET: inilize starting")
	
	
	if stat_overide.is_empty():
		stats = spawn_stat_getter.get_spawn_base_stats()
		MpLogger.print_info(str(stats))
		OFA_stats = spawn_stat_getter.get_one_for_all_stats()
		
		
		stats["OWNER_ID"] = ID
		stats["UID"] = UID_set
		stats["LIFE_TIME"] = 0.0
		
		stats["BOUNCES_LEFT"] = stats["MAX_BOUNCES"]
		
		spawn_stat_getter.add_stats_by_key_search(stats, stat_mod)
		
	else:
		stats = stat_overide
		
	# intial OFA stat setting	
	if OFA_overide.is_empty():
		OFA_stats = spawn_stat_getter.get_one_for_all_stats()
	else:
		OFA_stats = OFA_overide
	
	
	imune_UIDs = bullet_UID_imunitys
	print(bullet_UID_imunitys)
	# UID set on fire
	
	bullet_TEMP_con_ref._on_stats_set()
	stats_set.emit()
	
	update_bullet_scale()
	play_bullet_animation()
	if self_imunity_time != -1:
		set_self_imunity(self_imunity_time)
	
	if raycast_hit_player_id == -1:
		if time_stamp != -1:
			roll_back_bullet_sync(time_stamp)
	else:
		print(raycast_hit_player_id)
		position = GameAutoload.get_player_from_ID(raycast_hit_player_id).position
	
	name = name + str(stats["UID"])
	bullet_initailized.emit()
	
func set_self_imunity(self_imunity_time: float):
	self_imune = true
	await GameAutoload.create_timer(self_imunity_time)
	self_imune = false
	
func play_bullet_animation():
	$AnimatedSprite2D.play(OFA_stats["ANIMATION"])
	
func roll_back_bullet_sync(time_stamp: float):
	# Calculate how much time has passed since the bullet was fired
	var current_time = NetworkAutoload.get_network_time()
	var time_elapsed_ms = current_time - time_stamp
	var time_elapsed_sec = time_elapsed_ms / 1000.0
	MpLogger.print_info("BULLET: bullet sent: "+ str(time_elapsed_sec)+" secs ago")
	
	if time_elapsed_sec < rollback_cut_off_time:
		MpLogger.print_info("BULLET: met rollback cut off time")
		return
	# Store starting position for raycast check
	var start_position = global_position
	
	# Calculate where the bullet should be now
	var direction = GameAutoload.rotation_to_direction(rotation)
	var distance_traveled = stats["SPEED"] * time_elapsed_sec
	
	# Account for speed change over time (if SPEED_CHANGE is active)
	if stats["SPEED_CHANGE"] != 0:
		# Use kinematic equation: d = v0*t + 0.5*a*t^2
		# where a = SPEED_CHANGE
		var additional_distance = 0.5 * stats["SPEED_CHANGE"] * (time_elapsed_sec * time_elapsed_sec)
		distance_traveled += additional_distance
		
		# Update current speed to match what it should be
		stats["SPEED"] += stats["SPEED_CHANGE"] * time_elapsed_sec
	
	# Calculate target position
	var target_position = global_position + (direction * distance_traveled)
	
	# Test for collisions/results you want to ignore (like the melee hit box)
	var current_hit_coll: CollisionObject2D = null
	var exclusion_list: Array[RID] = [self] # start with just self then add more until list complete
	var first_pass = true # have to have this so doesnt try to read current hit coll when null
	
	while first_pass || GameAutoload.contains_any(current_hit_coll.name, rollback_ignore_coll):
		current_hit_coll = GameAutoload.test_raycast(exclusion_list, start_position, target_position)
		
		if current_hit_coll == null:
			break
		
		exclusion_list.append(current_hit_coll.get_rid())
		
		first_pass = false
	
	# Perform a raycast along the path to check for missed collisions
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(start_position, target_position)
	query.exclude = exclusion_list
	query.collide_with_areas = true	
	query.collide_with_bodies = true
	query.hit_from_inside = true 
	query.collision_mask = 1
	
	
	var result = space_state.intersect_ray(query)
	
	if result:
		var hit_object = result.collider
		var hit_parent = hit_object.get_parent()
		
		MPLogger.print_info("BULLET: rollback raycast hit object called: " + hit_object.name)
		MPLogger.print_info("BULLET: rollback raycast hit object with parent called: " + hit_parent.name)
		
		# Check if we hit a player
		if hit_parent is CharacterBody2D:
			var owner_player: PLAYER = GameAutoload.get_player_from_ID(stats["OWNER_ID"])
			if hit_parent == owner_player:
				MPLogger.print_info("BULLET: client thinks player shot themselves, they probbally wrong")
				return
			# Position bullet at collision point and let it handle the hit
			global_position = result.position
			MPLogger.print_info("BULLET: Rollback caught missed player/object collision")
			# The normal collision detection will handle it next frame
			return
		
		# Check if we hit a wall
		elif hit_object and not hit_object is GROUND_COLLIDER and not hit_object.is_in_group("bullet_ignore"):
			# Handle wall collision
			global_position = result.position
			last_collision_normal = result.normal
			#last_collision_point = result.position
			
			if stats["BOUNCES_LEFT"] > 0:
				_bullet_bounce()
			else:
				_destroy_bullet("", last_collision_point)
				MpLogger.print_info("BULLET predicted destruction")
			
			MPLogger.print_info("BULLET: Rollback caught missed wall collision")
			return
	
	# No collision detected, move to synced position
	global_position = target_position
	
	MPLogger.print_info("BULLET: Rolled back %.1f ms, traveled %.1f units" % [time_elapsed_ms, distance_traveled])

func _process(delta: float) -> void:
	update_bullet_scale()
	
	stats["LIFE_TIME"] += delta

func _physics_process(delta: float) -> void:
	# Update raycast to point forward based on bullet speed
	raycast.target_position = Vector2(stats["SPEED"] * 1.5  * delta, 0)
	raycast.force_raycast_update() 
	
	# Check for collision BEFORE moving
	if raycast.is_colliding(): 
		var collider = raycast.get_collider() 
		
		# Check if it's a wall (not a player)
		if collider and not collider is PLAYER:
			
			if collider is GROUND_COLLIDER:
				return
				
			if collider.is_in_group("bullet_ignore"):
				return
				
			last_collision_normal = raycast.get_collision_normal()
			last_collision_point = raycast.get_collision_point()  # Store collision point
			
			if stats["BOUNCES_LEFT"] > 0:
				_bullet_bounce()
				#queue_redraw() #debuging, shows normals
			else:
				#MPLogger.print_info("BULLET_DESTROY")
				_destroy_bullet("", last_collision_point)
				#MpLogger.print_info("YTOOO")
				return
	
	# Move bullet
	if stats["SPEED"] > 0:
		stats["SPEED"] += (stats["SPEED_CHANGE"] * delta)
	else:
		_destroy_bullet("")
		return
	# never change global position (outside of this)
	# just change speed and rotation
	
	global_position += GameAutoload.rotation_to_direction(rotation) * stats["SPEED"] * delta

# not really calling on update
# only do when have to
# ex: on bullet grow over time perk
func update_bullet_scale():
	var size_stat = stats["SIZE"]
	if scale.x < max_bullet_size:
		scale = Vector2(size_stat, size_stat)
	else:
		scale = Vector2(max_bullet_size, max_bullet_size)
		stats["SIZE"] = max_bullet_size
		
		#damage_boost_fx_ref.multiply_scale_curve("ALL", size_stat
@rpc("any_peer","call_local","reliable")
func _destroy_bullet(sender: String, collision_pos: Vector2 = Vector2.ZERO, persictor_ID: int =-1):
	var can_destroy = _can_destroy(persictor_ID)
	if can_destroy == false:
		return
		
	if break_queued:
		return
	
	break_queued = true
	
	MpLogger.print_info("BULLET: bullet: " + str(stats["UID"])+ " break emmit")
	bullet_break.emit()
	if stats["OWNER_ID"] == multiplayer.get_unique_id():
		bullet_break_local_emmit.rpc()
	
	damage_boost_fx_ref.remove_particles_gracefully(3)		
	await get_tree().process_frame
	
	var break_particles: bullet_break_particles = bullet_break_effect.instantiate()
	break_particles.initlize(stats)
	# Use collision position if provided, otherwise use bullet position
	if collision_pos != Vector2.ZERO:
		break_particles.global_position = collision_pos
	else:
		break_particles.global_position = global_position
		
	match sender:
		"PLAYER":
			break_particles._continue_bullet_momentum(stats["SPEED"], rotation)
	
	GameAutoload.game_viewport.call_deferred("add_child", break_particles)
	
	call_deferred("queue_free")

# emmits bullet_break_local on all peers that arent the creator of bullet
@rpc("any_peer","call_remote","reliable")
func bullet_break_local_emmit():
	bullet_break_local.emit()
	
func _can_destroy(persicutor_ID: int) -> bool:
	if imune_UIDs.has(persicutor_ID):
		return false
	
	return true

func _fake_destroy_bullet(sender: String):
	_destroy_bullet(sender, Vector2.ZERO)

func _bullet_bounce(change_stats = true):
	if change_stats:
		stats["BOUNCES_LEFT"] -= 1
		
	set_self_imunity(bounce_self_imune_time)
	
	# Get the current direction vector
	var current_direction = GameAutoload.rotation_to_direction(rotation)
	
	# Use bounce instead of reflect - it handles the normal direction correctly
	var reflected_direction = current_direction.bounce(last_collision_normal)
	
	# Update rotation to match new direction
	rotation = reflected_direction.angle()
	
	# Reduce speed on bounce
	if change_stats:
		stats["SPEED"] *= bounce_speed_multiplier
	
	#MPLogger.print_info("BULLET: bullet reflect - normal: " + str(last_collision_normal) + " new direction: " + str(reflected_direction))
	if stats["BULLET_BOUNCE_DUPES"] > 0:
		spawn_bounce_dupes(reflected_direction)
		
	bullet_bounced.emit()
	
func spawn_bounce_dupes(base_direction: Vector2):
	if stats.get("UID") == null:
		return
		
	var dupe_count = stats["BULLET_BOUNCE_DUPES"] +1
	
	# Calculate spread angles
	var total_spread = bounce_dupe_spread * dupe_count
	var start_angle = base_direction.angle() - deg_to_rad(total_spread / 2.0)
	
	var index = 0
	for i in range(dupe_count):
		# Calculate angle for this dupe
		var angle_offset = deg_to_rad(bounce_dupe_spread * i)
		var dupe_angle = start_angle + angle_offset
		var dupe_direction = Vector2.RIGHT.rotated(dupe_angle)
		
		# Spawn the duplicate bullet
		var bullet_prephab =load("res://Scenes/prephabs/bullet.tscn")
		var dupe_bullet: Bullet = bullet_prephab.instantiate()
		dupe_bullet.global_position = global_position
		dupe_bullet.rotation = dupe_angle
		# Add to scene
		GameAutoload.game_viewport.add_child(dupe_bullet)
		
		# Neccary inintalizeing
		bullet_TEMP_con_ref.transfer_bullet_perks(dupe_bullet)
		
		var dupe_stat_mod = {}
		dupe_bullet.initailize_bullet(stats["OWNER_ID"], stats["UID"], -1, [], stats.duplicate(true), OFA_stats.duplicate(true), dupe_stat_mod)
		dupe_bullet.object_UID_set_ref.set_object_UID(stats["UID"] + index +1)
		dupe_bullet.set_multiplayer_authority(stats["OWNER_ID"])
		
		MPLogger.print_info("BULLET: Spawned bounce dupe " + str(i + 1))
		index += 1
		
	queue_free()
	
		
# BONUS: Debug visualization - add this to see the normals
func _draw():
	if last_collision_normal != Vector2.ZERO:
		return
		# Draw the collision normal as a red line
		draw_line(Vector2.ZERO, last_collision_normal * 50, Color.RED, 2.0)
		# Draw the bullet direction as a green line
		var direction = GameAutoload.rotation_to_direction(rotation)
		draw_line(Vector2.ZERO, direction * 50, Color.GREEN, 2.0)
