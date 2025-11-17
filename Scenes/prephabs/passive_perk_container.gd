extends Node2D
class_name PASSIVE_PERK_CONTAINER

# done network wide on correct player through CARD_PREPHAB
func add_perk( _perk: PackedScene):
		
	var new_perk: BULLET_PERK = _perk.instantiate()
	var new_OFA_type = new_perk.OFA_type
	

	for perk: BULLET_PERK in get_children():
		if perk.OFA_type == new_OFA_type:
			perk.queue_free()
			
	add_child(new_perk)
