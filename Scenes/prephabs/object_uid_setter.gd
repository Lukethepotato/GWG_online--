extends Node2D
class_name OBJECT_UID_SETTER

signal object_UID_set
@export var object_to_set: Node

#meant to call on the instaniater PC with the generate UID func as a param
@rpc("call_local","any_peer","reliable")
func set_object_UID(UID_set_to: int):
	GameAutoload._id_counter += 1
	object_to_set.stats["UID"] = UID_set_to
	object_UID_set.emit()
	
	
