extends Node2D
class_name GUN_ROUND_START_STAT_GETTER

@export var base_stats: Dictionary = {
	#sets these things on bullet on spawn
	#not really meant to be changed on round start more mid game 
	#EX (blood rage)
	"SPAWN_BULLET_SPEED": 270.0,
	"SPAWN_BULLET_DAMAGE": 3,
	
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
}

func _ready() -> void:
	pass

func get_round_start_stats()-> Dictionary:
	pass
	var real_stats: Dictionary = base_stats
	#loop through all "round start stat modulate" functions in perks
	#and add the dictionarys to values to "real stats
	#to set the real values in the gun module
	return real_stats
	
	
