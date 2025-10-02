extends Node2D

@rpc("call_local")
func fire(shooter_PID : int):
	
	if shooter_PID == $"../..".get_multiplayer_authority():
		print("hididly ho")
		var bullet:Bullet = $"..".bullet_prephab.instantiate()
		bullet.initailize_bullet(shooter_PID, $"..".bullet_speed, $"..".bullet_damage)
		bullet.set_multiplayer_authority(shooter_PID)
		
		get_tree().current_scene.add_child(bullet, true)
		bullet.global_position = $"../../Fire_point".global_position
		bullet.rotation = $"../..".rotation
