extends Node2D
class_name FIRE_MODULE_SINGLE_SHOT

@export_group("Refrences")
@export var bullet_perk_container: BULLET_PERK_CONTAINER
@export var gun_parent: GUN
@export var anim_ref: AnimationPlayer
@export var module_ref: GUN_MODULE

@export_group("Settings")

# when your above this velocity all max's get doubled
@export var whiff_threshold: float = 500

# Minimum angle deflection in degrees when player is moving toward bullet path
@export var min_deflection_angle: float = 0
# Maximum angle deflection in degrees
@export var max_deflection_angle: float = 25
# Speed threshold - only deflect if player is moving faster than this
@export var player_speed_threshold: float = 50.0

@export var max_speed_inc: float = 70

# Maximum position nudge distance in pixels
@export var max_nudge_distance: float = 20.0

# Raycast settings
@export var raycast_distance: float = 60.0
@export var raycast_coll_ignore: Array[String]

@export var weapon_size_to_bullet_div: float = 3

# Sound Settings
@export var non_governed_sfx_mult = .5

func _ready() -> void:
	module_ref.stats_set.connect(on_stats_set)

# called network wide
func on_stats_set():
	pass
	# play your weapons idle

func initiate_fire(bullet_UID_imunitys: Array[int] = [], fire_point_overide: Vector2 = Vector2.ZERO, deflection_mult: float = 1, self_imunity_time: float =-1, fire_stat_mod: Dictionary = {}, bullet_stat_mod: Dictionary = {}, play_anim = true):
	var fire_poses: Array[Vector2]
	var fire_angles: Array[float]
	var stat_overides: Array[Dictionary]
	var hit_player_id: int = -1
	
	var fire_stats: Dictionary = module_ref.stats.duplicate(true)
	$"../../Round Start Stat Getter".add_stats_by_key_search(fire_stats, fire_stat_mod)
	
	var fire_point_num = fire_stats["FIRE_POINT_NUM"]
	fire_poses.resize(fire_point_num)
	fire_angles.resize(fire_point_num)
	stat_overides.resize(fire_point_num)
	
	for i in range(0, fire_point_num):
		var fire_pos
		if fire_point_overide== Vector2.ZERO:
			fire_pos =$"../../Fire_point".global_position
		else:
			fire_pos = fire_point_overide
			
		var fire_angle: float = $"../..".rotation
		var stat_overide: Dictionary = {}
		
		var spread_offset = get_random_spread(randi())
		fire_angle += spread_offset
		
		var predicted_stats = $"../../Bullet Perk Container".get_bullet_stats(bullet_stat_mod)
		
		var raycast_result = check_raycast_for_player(fire_angle, fire_pos, gun_parent.owner_stats["ID"])
		if raycast_result["hit"] == false:
			raycast_result = check_raycast_for_player(fire_angle + PI, fire_pos, gun_parent.owner_stats["ID"])
			# Trying to see if gun is past player pos (shotgun issue)
			
		# Apply deflection and position nudge to prevent self-collision
		var deflection_result = calculate_deflection_and_nudge(fire_angle, fire_pos, gun_parent.owner_stats["ID"], predicted_stats["SPEED"], deflection_mult)
		
		if raycast_result["hit"]:
			hit_player_id = raycast_result["hit_ID"]
			# Use base rotation without deflection
			#stat_overide["SPEED"] = .2
		else:
			# Use deflection result as normal
			fire_angle = deflection_result["rotation"]
			fire_pos = deflection_result["position"]
			stat_overide["SPEED"] = deflection_result["speed"]
		
		fire_poses[i]=fire_pos
		fire_angles[i] = fire_angle
		stat_overides[i] = stat_overide
		
	fire.rpc(multiplayer.get_unique_id(), fire_poses, fire_angles, fire_stats, stat_overides, NetworkAutoload.get_network_time(), bullet_UID_imunitys, bullet_stat_mod,self_imunity_time, play_anim, hit_player_id)
		
@rpc("call_local", "reliable", "any_peer")
func fire(shooter_ID: int, fire_poses: Array[Vector2], fire_angles: Array[float], fire_stats: Dictionary, stat_overides: Array[Dictionary], time_stamp: float, bullet_UID_imunitys:Array[int] = [], bullet_stat_mod: Dictionary = {}, self_imunity_time = -1, play_anim = true, raycast_hit_player_id: int = -1):
	if shooter_ID == $"../..".owner_stats["ID"]:
		if play_anim:
			play_fire_anim()
		
		play_fire_sfx()
		# this shit dont work right now
		
		if bullet_stat_mod.get("SIZE") == null:
			bullet_stat_mod["SIZE"] = 0
			bullet_stat_mod["SIZE"] += (module_ref.stats["SIZE"] -1) / weapon_size_to_bullet_div
		
		for i in range(0, fire_stats["FIRE_POINT_NUM"]):
			var bullet: Bullet = module_ref.bullet_prephab.instantiate()
			var UID_set = time_stamp + i
			
			GameAutoload.game_viewport.add_child(bullet, true)
			bullet_perk_container.transfer_perks(bullet)
			
			bullet.global_position = fire_poses[i]
			bullet.rotation = fire_angles[i]
			
			# Initialize bullet first to get its stats
			
			
			bullet.initailize_bullet(shooter_ID, UID_set, time_stamp, bullet_UID_imunitys, {}, {}, bullet_stat_mod, self_imunity_time)
			bullet.set_multiplayer_authority(shooter_ID)
			
			if stat_overides[i].is_empty() == false:
				bullet.stats = GameAutoload.replace_merge_dictionaries(bullet.stats, stat_overides[i])
		
			# Calculate base rotation with spread
			
				
func play_fire_anim():
	var anim_lib = module_ref.one_for_all_stats["GUN_NAME"]
	anim_ref.play(anim_lib + "/fire")
	
func play_fire_sfx():
	var volume_mult = 1
	if gun_parent.owner_stats["ID"] != multiplayer.get_unique_id():
		volume_mult = non_governed_sfx_mult
		
	var fire_sound_effect = module_ref.one_for_all_stats["SFX_SET"]["FIRE"]
	AudioParent.SFX_man.create_2d_audio_at_location($"../../Fire_point".global_position, fire_sound_effect.type, 0, volume_mult)
		
	#var idle_anim = module_ref.one_for_all_stats["ANIMATION_SET"]["IDLE"]
	#anim_ref.play(idle_anim)

func check_raycast_for_player(rotation: float, start_pos: Vector2, shooter_ID: int) -> Dictionary:
	# Get the direction from rotation
	
	var direction = Vector2.RIGHT.rotated(rotation)
	var end_pos = start_pos + direction * raycast_distance
	
	# Test for collisions/results you want to ignore (like the melee hit box)
	var current_hit_coll: CollisionObject2D = null
	var exclusion_list: Array[RID] = [self] # start with just self then add more until list complete
	var first_pass = true # have to have this so doesnt try to read current hit coll when null
	
	while first_pass || GameAutoload.contains_any(current_hit_coll.name, raycast_coll_ignore):
		current_hit_coll = GameAutoload.test_raycast(exclusion_list, start_pos, end_pos)
		
		if current_hit_coll == null:
			break
		
		exclusion_list.append(current_hit_coll.get_rid())
		
		first_pass = false
	
	# Set up raycast query
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(start_pos, end_pos)
	
	# Configure query to hit players
	# Adjust collision mask based on your game's layer setup
	# Example: if players are on layer 1, use collision_mask = 1
	query.collision_mask = 1  # Adjust this to match your player collision layer
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.hit_from_inside = true
	
	# Perform raycast
	var result = space_state.intersect_ray(query)
	
	if result:
		# Check if the hit object is a player and not the shooter
		var hit_object = result.collider
		MpLogger.print_info("FIRE_BASIC: deflection and nudge player raycast check hit collider: " + hit_object.name)
		MpLogger.print_info("FIRE_BASIC: deflection and nudge player raycast check hit collider parent: " + hit_object.get_parent().name)
		
		# Check if it's a player (adjust this check based on your player node structure)
		if hit_object is PLAYER or hit_object.get_parent() is PLAYER:
			var hit_player: PLAYER = hit_object if hit_object is PLAYER else hit_object.get_parent()
			
			# Make sure it's not the shooter
			if hit_player.stats["ID"] != shooter_ID:
				if shooter_ID == multiplayer.get_unique_id():
					MpLogger.print_info("RAYCAST HIT: Player detected at distance %.1f" % start_pos.distance_to(result.position))
				
				return {
					"hit": true,
					"hit_position": result.position,
					"hit_player": hit_player,
					"hit_ID": hit_player.stats["ID"]
				}
	
	return {"hit": false, "hit_position": start_pos, "hit_player": null, "hit_ID": -1}

func calculate_deflection_and_nudge(base_rotation: float, fire_pos: Vector2, shooter_ID: int, bullet_speed: float, deflection_mult: int = 1) -> Dictionary:
	# Get the shooter player
	var shooter: PLAYER = GameAutoload.get_player_from_ID(shooter_ID)
	if !shooter:
		return {"rotation": base_rotation, "position": fire_pos, "speed": bullet_speed}
	
	# Get player velocity
	var player_velocity = shooter.velocity
	var player_speed = player_velocity.length()
	
	MpLogger.print_info(str(player_speed))
	
	# Only deflect if player is moving fast enough
	if player_speed < player_speed_threshold:
		return {"rotation": base_rotation, "position": fire_pos, "speed": bullet_speed}
	
	var max_angle = max_deflection_angle * deflection_mult
	var max_nudge = max_nudge_distance * deflection_mult
	var max_speed = max_speed_inc * deflection_mult
	
	if player_speed > whiff_threshold:
		max_angle *= 2
		max_nudge *= 2
		max_speed *= 2
		
	
	
	
	# Get bullet direction from base rotation
	var bullet_direction = Vector2.RIGHT.rotated(base_rotation)
	
	# Normalize player velocity to get direction
	var player_direction = player_velocity.normalized()
	
	# Calculate dot product (-1 to 1)
	# -1: player moving directly toward bullet path (worst case)
	#  0: player moving perpendicular to bullet
	#  1: player moving away from bullet path
	var dot = player_direction.dot(bullet_direction)
	
	if dot == clamp(dot, -1, .5):
		return {"rotation": base_rotation, "position": fire_pos, "speed": bullet_speed}
		
	
	# Calculate deflection amount based on:
	# 1. How much player is moving toward bullet (dot product)
	# 2. Player speed relative to bullet speed (uses actual bullet speed after modifiers)
	var speed_ratio = clamp(player_speed / bullet_speed, 0.0, 1.0)
	
	# Map dot product from [-1, 0.5] to [1, 0] for deflection strength
	# More negative dot = stronger deflection needed
	var deflection_strength = clamp(dot / 1.5, 0.0, 1.0)
	
	# Combine factors: stronger deflection when player is moving fast toward bullet
	var combined_strength = deflection_strength * speed_ratio
	
	# Calculate final deflection angle
	var deflection_degrees = lerp(min_deflection_angle, max_angle, combined_strength)
	var deflection_radians = deg_to_rad(deflection_degrees)
	
	# Determine deflection direction using cross product
	# Cross product tells us which side the player velocity is on
	var cross = player_direction.cross(bullet_direction)
	
	# If cross > 0: player is to the left, deflect right (add angle)
	# If cross < 0: player is to the right, deflect left (subtract angle)
	var deflection_sign = sign(cross)
	if deflection_sign == 0:
		# Player moving exactly along bullet path, deflect upward by default
		deflection_sign = 1.0
	
	var final_rotation = base_rotation + (deflection_radians * deflection_sign)
	
	# Calculate position nudge based on how severe the collision risk is
	# More negative dot = more severe (player running into bullet)
	var nudge_strength = clamp(dot / 1.5, 0.0, 1.0)  # Same calculation as deflection_strength
	var nudge_distance = nudge_strength * max_nudge
	
	# Calculate perpendicular direction to nudge (sideways from bullet path)
	# Use the same cross product to determine which side to nudge
	var perpendicular_direction = Vector2(-bullet_direction.y, bullet_direction.x) * deflection_sign
	
	# Apply the nudge to the fire position
	var nudged_position = fire_pos + (bullet_direction* nudge_distance)
	
	var speed_inc = max_speed * dot
	var new_speed = bullet_speed + speed_inc
	
	
	# Debug info
	if shooter_ID == multiplayer.get_unique_id():
		MpLogger.print_info("BULLET_DEFLECTION: dot=%.2f, speed_ratio=%.2f, deflection=%.1f°, nudge=%.1fpx" % 
			[dot, speed_ratio, rad_to_deg(deflection_radians * deflection_sign), nudge_distance])
	
	return {
		"rotation": final_rotation,
		"position": nudged_position,
		"speed": new_speed
	}

func get_random_spread(spread_seed: int, spread_overide: float = -1) -> float:
	seed(spread_seed)
	var spread_radians
	
	var spread_input
	
	if spread_overide == -1:
		spread_input = ($"..".stats["SPREAD"] / $"..".stats["SPREAD_DIV"])
	else:
		spread_radians = spread_overide
		
	
	if spread_input > 180:
		spread_input = 180
	
	spread_radians = deg_to_rad(spread_input)
	
	var random_spread = randf_range(-spread_radians / 2.0, spread_radians / 2.0)
	
	randomize()
	
	return random_spread
