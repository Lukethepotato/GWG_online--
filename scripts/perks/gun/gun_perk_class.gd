extends Node2D
class_name GUN_PERK

var stacks: int = 1
#all these things added to stats on round start
@export var round_start_stat_mod: Dictionary = {
	#sets these things on bullet on spawn
	#not really meant to be changed on round start more mid game 
	#EX (blood rage)
	"SPAWN_BULLET_SPEED": 0.0,
	"SPAWN_BULLET_DAMAGE": 0,
	
	"FIRE_COOLDOWN": 0.0,
	"CHAMBER_SIZE": 3,
	"RELOAD_TIME": 0.0,
	"FIRE_POINT_NUM": 2,
	"SPREAD": 50,
}

func get_stat_mod() -> Dictionary:
	return round_start_stat_mod # maybe multplied by stacks
	

func on_process():
	pass
	
func on_fire():
	pass
	
func on_reload():
	pass
	
	
