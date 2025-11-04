extends Node2D

@rpc("call_local")
func fire(shooter_PID : int, spreed_seed: int):
	
	if shooter_PID == $"../..".get_multiplayer_authority():
		AudioParent.SFX_man.create_2d_audio_at_location(global_position,$"..".sound_effects["FIRE"])
		#AudioManager.create_2d_audio_at_location($"../..".position, $"..".sound_effects["FIRE"])
		for i in range(0, $"..".fire_pont_num):
			var bullet:Bullet = $"..".bullet_prephab.instantiate()
			bullet.initailize_bullet(shooter_PID, $"..".bullet_speed, $"..".bullet_damage)
			bullet.set_multiplayer_authority(shooter_PID)
			
			GameAutoload.game_viewport.add_child(bullet, true)
			bullet.global_position = global_position
			
			var spread_offset = get_random_spread(spreed_seed + i)
			bullet.rotation = $"../..".rotation + spread_offset
		

# In your GUN_MODULE script - add this helper function
func get_random_spread(spread_seed: int) -> float:
	# Set the seed for deterministic randomness
	seed(spread_seed)
	
	var spread_radians = deg_to_rad($"..".spread)
	var random_spread = randf_range(-spread_radians / 2.0, spread_radians / 2.0)
	
	# Reset to random seed after to not affect other random calls
	randomize()
	
	return random_spread
