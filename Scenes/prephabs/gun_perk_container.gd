extends Node2D
class_name GUN_PERK_CONTAINER

func _ready() -> void:
	#connect the signals to these functions
	pass

# done network wide on correct player through CARD_PREPHAB
func add_perk( _perk: PackedScene):
	var new_perk: GUN_PERK = _perk.instantiate()
	var new_OFA_type = new_perk.OFA_type

	for perk_: GUN_PERK in get_children():
		if perk_.perk_name == new_perk.perk_name:
			perk_.stacks += 1
			new_perk.queue_free()
			return
				

	for perk: GUN_PERK in get_children():
		if perk.OFA_type == new_OFA_type && perk.OFA_type != "":
			perk.queue_free()
			
	if new_perk != null:
		new_perk.initilize_perk($"..".owner_stats["PID"],$"..")
		add_child(new_perk)
		


func _on_fire():
	for perk_node: GUN_PERK in get_children():
		perk_node.on_fire()

func _on_reload():
	for perk_node: GUN_PERK in get_children():
		perk_node.on_reload()

func _process(delta: float) -> void:
	for perk_node: GUN_PERK in get_children():
		perk_node.on_process()
