extends Node2D
class_name START_SCREEN

#when party intiated emmit switch to game scene and play load animation
# until party_started emmits

func _ready() -> void:
	NetworkAutoload.party_initiated.connect(on_party_initated)
	
func on_party_initated():
	get_tree().call_deferred("change_scene_to_file", "res://Scenes/game.tscn")
