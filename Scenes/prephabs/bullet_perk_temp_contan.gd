extends Node2D
class_name BULLET_TEMP_PERK_CONTAINER

@export var bullet_ref: Bullet

# called from bullet parent
func _on_stats_set():
	#MpLogger.print_info("BULLET_TEMP_CON: bullet init recieved")
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_stats_set()	
		
		
#func on_process():
	#for perk_node: BULLET_PERK in get_children():
		#perk_node.on_process()	
#
#func on_bounced():
	#for perk_node: BULLET_PERK in get_children():
		#perk_node.on_break()			
		#
#func on_break():
	#for perk_node: BULLET_PERK in get_children():
		#perk_node.on_break()
		#
	
# transfers all the perks on this bullet to the bullet in the paramter
func transfer_bullet_perks(new_bullet: Bullet):
	var new_container: BULLET_TEMP_PERK_CONTAINER = new_bullet.bullet_TEMP_con_ref
	for perk: GenericPerk in get_children():
		var perk_dupe: GenericPerk = perk.duplicate()
		var owner_pid = bullet_ref.stats["OWNER_PID"]
		var stacks = perk.stacks
		
		perk_dupe.initilize_perk(owner_pid, new_bullet)
		perk_dupe.stacks = stacks
		new_container.add_child(perk_dupe)
		
	
		
