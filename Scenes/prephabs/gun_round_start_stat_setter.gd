extends Node2D
class_name GUN_ROUND_START_STAT_GETTER

@export var perk_container: GUN_PERK_CONTAINER

@export var base_stats: Dictionary = {
	#sets these things on bullet on spawn
	#not really meant to be changed on round start more mid game 
	#EX (blood rage)
	"SPAWN_BULLET_SPEED": 270.0,
	"SPAWN_BULLET_DAMAGE": 3,
	
	#"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT, set this in one for all stat getter
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2.0,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
}

func _ready() -> void:
	pass

func get_round_start_stats()-> Dictionary:
	
	var real_stats: Dictionary = base_stats.duplicate()
	
	for perk: GUN_PERK in perk_container.get_children():
		var perk_stat_mod: Dictionary = perk.get_stat_mod()
		
		for key in perk_stat_mod:
			if perk_stat_mod[key] == null:
				MPLogger.print_error("GUN_ROUND_START_STAT: perk mod is null?")
				continue
			
			#if typeof(perk_stat_mod[key]) != TYPE_FLOAT:
				#MPLogger.print_error("GUN_ROUND_START_STAT: perk mod is not a number")
				#continue
				
			real_stats[key] += perk_stat_mod[key]
			
	#loop through all "round start stat modulate" functions in perks
	#and add the dictionarys to values to "real stats
	#to set the real values in the gun module
	return real_stats
	
	
