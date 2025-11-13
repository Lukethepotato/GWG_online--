extends Node2D
class_name BULLET_PERK_CONTAINER


func ready():
	$"..".bullet_initailized.connect(on_spawn)
	$"..".bullet_bounced.connect(on_bounce)
	$"..".bullet_break.connect(on_break)
	
	
func add_perk(_perk: PackedScene):
	var new_perk: BULLET_PERK = _perk.instantiate()
	var new_OFA_type = new_perk.OFA_type
	

	for perk: BULLET_PERK in get_children():
		if perk.OFA_type == new_OFA_type:
			perk.queue_free()
			
	add_child(new_perk)
	
	
	
	
func on_spawn():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_spawn()
		
func _process(delta: float) -> void:
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_process()
	
func on_bounce():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_bounce()
		
func on_break():
	for perk_node: BULLET_PERK in get_children():
		perk_node.on_break()
		
		
