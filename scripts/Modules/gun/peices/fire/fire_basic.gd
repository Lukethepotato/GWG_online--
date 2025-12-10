extends Node2D
class_name FIRE_MODULE_SINGLE_SHOT

@export var bullet_perk_container: BULLET_PERK_CONTAINER

@rpc("call_local", "unreliable_ordered", "any_peer")
func fire(shooter_PID : int, fire_pos: Vector2, spreed_seed: int, time_stamp: float):
	if shooter_PID == $"../..".owner_stats["PID"]:
		
		var fire_sound_effect = $"..".one_for_all_stats["SFX_SET"]["FIRE"]
		AudioParent.SFX_man.create_2d_audio_at_location(fire_pos, fire_sound_effect.type)
	
		var spawn_bullet_speed: float = $"..".stats["SPAWN_BULLET_SPEED"]
		var spawn_bullet_damage: int = $"..".stats["SPAWN_BULLET_DAMAGE"]
		
		# if this was like the charge fire module here it would change these values
		# acording to how much you charged
		
		for i in range(0, $"..".stats["FIRE_POINT_NUM"]):
			var bullet:Bullet = $"..".bullet_prephab.instantiate()
			
			# make sure when ever you make a new fire module it transfers the perks
			# and make sure its done BEFORE the bullet is initilized
			
			GameAutoload.game_viewport.add_child(bullet, true)

			bullet_perk_container.transfer_perks(bullet)
			
			bullet.global_position = fire_pos
			
			var spread_offset = get_random_spread(spreed_seed + i)
			bullet.rotation = $"../..".rotation + spread_offset
			
			# time stamp passed onto bullet and roll back done their
			bullet.initailize_bullet(shooter_PID, spawn_bullet_speed, spawn_bullet_damage, time_stamp)
			bullet.object_UID_set_ref.set_object_UID(spreed_seed + i)
			bullet.set_multiplayer_authority(shooter_PID)
		

# In your GUN_MODULE script - add this helper function
func get_random_spread(spread_seed: int) -> float:
	# Set the seed for deterministic randomness
	seed(spread_seed)
	
	var spread_radians = deg_to_rad($"..".stats["SPREAD"])
	var random_spread = randf_range(-spread_radians / 2.0, spread_radians / 2.0)
	
	# Reset to random seed after to not affect other random calls
	randomize()
	
	return random_spread
