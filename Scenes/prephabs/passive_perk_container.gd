extends Node2D
class_name PASSIVE_PERK_CONTAINER

# done network wide on correct player through CARD_PREPHAB
func add_perk( _perk: PackedScene):
	
		
	var new_perk: PASSIVE_PERK = _perk.instantiate()
	#if not (new_perk is PASSIVE_PERK):
		#MPLogger.print_error("Wrong perk type put on card")
	
	var new_OFA_type = new_perk.OFA_type
	
	for perk_: PASSIVE_PERK in get_children():
		if perk_.perk_name == new_perk.perk_name:
			perk_.stacks +=1
			new_perk.queue_free()
			return
	

	for perk: PASSIVE_PERK in get_children():
		if perk.OFA_type == new_OFA_type:
			perk.queue_free()
	
	if new_perk != null:
		new_perk.initilize_perk($"..".stats["PID"],$"..")		
		add_child(new_perk)
