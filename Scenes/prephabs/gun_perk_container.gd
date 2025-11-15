extends Node2D
class_name GUN_PERK_CONTAINER

func _ready() -> void:
	#connect the signals to these functions
	pass
	
@rpc("call_local", "any_peer","reliable")
func add_perk(PID: int, _perk: PackedScene):
	if PID != $"..".owner_stats["PID"]:
		return
		
	var new_perk: GUN_PERK = _perk.instantiate()
	var new_OFA_type = new_perk.OFA_type
	

	for perk: GUN_PERK in get_children():
		if perk.OFA_type == new_OFA_type:
			perk.queue_free()
			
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
