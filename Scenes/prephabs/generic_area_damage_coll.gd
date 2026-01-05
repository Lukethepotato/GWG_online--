extends Area2D
class_name GENERIC_AREA_DAMAGE_COLL

@export var stats: Dictionary = {
	"OWNER_PID": -1,
	"PUSH_BACK": 0,
	"PUSH_BACK_LENGTH": 0,
	"DAMAGE": 0,
}

@export var collision_key: String = ""


func initilze_area_damage_coll(_stats: Dictionary, _collision_key = ""):
	stats = _stats
	collision_key = _collision_key
