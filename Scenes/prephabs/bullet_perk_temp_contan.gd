extends Node2D
class_name BULLET_TEMP_PERK_CONTAINER

func ready():
	$"..".bullet_initailized.connect(on_stats_set)
	$"..".bullet_bounced.connect(on_bounced)
	$"..".bullet_break.connect(on_break)
		

func on_stats_set():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_stats_set()	
		
func on_process():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_process()	

func on_bounced():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_break()			
		
func on_break():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_break()
		
		
