extends Node2D

@export var animation_tree: AnimationTree

func _physics_process(delta: float) -> void:
	if get_parent().get_multiplayer_authority() != multiplayer.get_unique_id():
		return
	animation_tree.set("parameters/blend_position", PersonalAutoload.governed_player.velocity.normalized())
