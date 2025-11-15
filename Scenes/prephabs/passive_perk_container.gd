extends Node2D
class_name PASSIVE_PERK_CONTAINER

@rpc("call_local","reliable","any_peer")
func add_perk(PID: int , _perk: PackedScene):
	if PID != $"..".stats["PID"]:
		return
		
	var new_perk: BULLET_PERK = _perk.instantiate()
	var new_OFA_type = new_perk.OFA_type
	

	for perk: BULLET_PERK in get_children():
		if perk.OFA_type == new_OFA_type:
			perk.queue_free()
			
	add_child(new_perk)
