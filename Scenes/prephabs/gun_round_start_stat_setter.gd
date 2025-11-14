extends GenericStatGetter
class_name GUN_ROUND_START_STAT_GETTER


#@export var base_stats: Dictionary = {
	##sets these things on bullet on spawn
	##not really meant to be changed on round start more mid game 
	##EX (blood rage)
	#"SPAWN_BULLET_SPEED": 270.0,
	#"SPAWN_BULLET_DAMAGE": 3,
	#
	##"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT, set this in one for all stat getter
	#"FIRE_COOLDOWN": .2,
	#"CHAMBER_SIZE": 6,
	#"RELOAD_TIME": 2.0,
	#"FIRE_POINT_NUM": 1,
	#"SPREAD": 20,
#}


func _ready() -> void:
	pass

# used to stats set in GUN_MODULE
func get_round_start_stats()-> Dictionary:
	return get_start_stats(base_stats, "get_stat_mod")
	
				
								
						
	
