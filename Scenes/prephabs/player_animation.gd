extends Node2D

@export var animation_tree: AnimationTree

#@warning_ignore("unused_parameter")
func _physics_process(delta: float) -> void:
	if get_parent().get_multiplayer_authority() != multiplayer.get_unique_id():
		return
		
	
	

	
