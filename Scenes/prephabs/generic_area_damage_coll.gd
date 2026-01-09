extends Area2D
class_name GENERIC_AREA_DAMAGE_COLL

@export var stats: Dictionary = {
	"OWNER_PID": -1,
	"PUSH_BACK": 0,
	"PUSH_BACK_LENGTH": 0,
	"DAMAGE": 0,
}

@export var no_re_enter_hits = false

@export var collision_key: String = ""

func start():
	area_entered.connect(on_area_entered)

func initilze_area_damage_coll(new_stats: Dictionary, _collision_key = ""):
	stats = GameAutoload.filter_to_base_keys(new_stats, stats).duplicate()
	collision_key = _collision_key
	
func set_enable(_set: bool):
	set_deferred("monitoring", _set)
	set_deferred("monitorable", _set)

func on_area_entered(area: Area2D):
	if GameAutoload.has_sibling_of_type(area, Health):
		if no_re_enter_hits:
			set_enable(false)
