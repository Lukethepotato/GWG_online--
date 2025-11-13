extends Node2D
class_name GUN_PERK_CONTAINER

func _ready() -> void:
	#connect the signals to these functions
	pass

func _on_fire():
	for perk_node: GUN_PERK in get_children():
		perk_node.on_fire()

func _on_reload():
	for perk_node: GUN_PERK in get_children():
		perk_node.on_reload()

func _process(delta: float) -> void:
	for perk_node: GUN_PERK in get_children():
		perk_node.on_process()
