extends Node2D
class_name BULLET_TEMP_PERK_CONTAINER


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
		
