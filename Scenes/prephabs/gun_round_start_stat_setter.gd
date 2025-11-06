extends Node2D
class_name GUN_ROUND_START_STAT_SETTER

@export var base_stats: Dictionary = {
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
}

func _ready() -> void:
	GameAutoload.game_started.connect(on_round_start)
	GameAutoload.new_round.connect(on_round_start)

func on_round_start(new_map) -> Dictionary:
	pass
	var real_stats: Dictionary = base_stats
	#loop through all "round start stat modulate" functions in perks
	#and add the dictionarys to values to a tempary dict that will be used
	#to set the real values in the gun module
	return real_stats
	
	
