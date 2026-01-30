extends Node2D
class_name BULLET_PERK_CONTAINER

var perk_storage: Array[PackedScene]
signal perks_transferd
	
# this just adds the perks to storage
# not meant to count stacks or any of that here
# thats for on bullet TEMP container to do

# done network wide on correct player through CARD_PREPHAB

func add_perk( perk: PackedScene):
	perk_storage.append(perk)
	
func transfer_perks(bullet: Bullet):
	for perk_scene in perk_storage:
		var new_perk: BULLET_PERK = perk_scene.instantiate()
		
		#if !(new_perk is BULLET_PERK):
			#MPLogger.print_error("Wrong perk type put on card")
			#
		var new_OFA_type = new_perk.OFA_type
		
		# STACK CHECKING
		var bullet_TEMP_con = bullet.bullet_TEMP_con_ref
		
		for perk_: BULLET_PERK in bullet_TEMP_con.get_children():
			if perk_.perk_name == new_perk.perk_name && perk_.stackable:
				perk_.stacks +=1
				#MPLogger.print_info("BULLET_P_CON: found stack queue orginal")
				new_perk.queue_free()
				
		
		# CHECKING FOR PERKS THAT TAKE UP SAME OFA TYPE TO REMOVE_
		for _perk: BULLET_PERK in bullet_TEMP_con.get_children():
			if _perk.OFA_type == new_OFA_type && _perk.OFA_type != "":
				MPLogger.print_info("BULLET_P_CON: found perk of same OFA type queing orginal, perk name: " + _perk.name)
				
				_perk.free()
				
		if new_perk != null:
			new_perk.initilize_perk($"..".owner_stats["PID"],bullet)
			bullet_TEMP_con.add_child(new_perk)
	#perks_transferd.emit()
		
func get_bullet_stats(bullet_stat_mod: Dictionary) -> Dictionary:
	var nothing_bullet: Bullet = load("res://Scenes/prephabs/nothing_bullet.tscn").instantiate()
	transfer_perks(nothing_bullet)
	
	nothing_bullet.initailize_bullet($"..".owner_stats["PID"], randi(), -1, [], {}, {}, bullet_stat_mod)
	var return_stats = nothing_bullet.stats
	nothing_bullet.call_deferred("queue_free")
	
	return return_stats
	
