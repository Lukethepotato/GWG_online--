extends Node2D

@rpc("call_local")
func fire(shooter_pid : int):
	
	if shooter_pid == $"../..".get_multiplayer_authority():
		print("hididly ho")
		var bullet:Bullet = $"..".bullet_prephab.instantiate()
		bullet.initailize_bullet(shooter_pid, $"..".bullet_speed, $"..".bullet_damage)
		bullet.set_multiplayer_authority(shooter_pid)
		
		get_tree().current_scene.add_child(bullet, true)
		bullet.global_position = $"../../Fire_point".global_position
		bullet.rotation = $"../..".rotation
