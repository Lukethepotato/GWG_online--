extends Node2D
class_name BULLET_PERK_CONTAINER


func ready():
	$"..".bullet_initailized.connect(on_spawn)
	$"..".bullet_bounced.connect(on_bounce)
	$"..".bullet_break.connect(on_break)
	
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
		
