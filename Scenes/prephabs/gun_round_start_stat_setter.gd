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

# OFA = one for all
@export var base_OFA_stats: Dictionary = {
	"USE?": null, #uses are only inportant on perks here we just ignore them but need 
	#the spot in the dictionary anyway
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	
	"ANIMATION_SET":  {
		"USE?": null,
		"FIRE": "pistol_fire",
		"IDLE": "pistol_idle",
		"RELOAD": "",
		"CHARGE": "",
		"RELEASE": "", 
		"AUTOMATIC": "",
	},
	
	"SFX_SET": {
		"USE?": null,
		"FIRE": SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"RELOAD": SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
		"CHARGE": SoundEffect.SOUND_EFFECT_TYPE.CHARGE,
		"RELEASE": SoundEffect.SOUND_EFFECT_TYPE.RELEASE,
		"AUTOMATIC": SoundEffect.SOUND_EFFECT_TYPE.AUTOMATIC,
	},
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

func get_one_for_all_stats()-> Dictionary:
	var new_stats: Dictionary = base_OFA_stats.duplicate()
	
	#var most_recent_OFA_stats: 
	for perk: GUN_PERK in perk_container.get_children():
		
		var perk_OFA_stats: Dictionary = perk.get_OFA_stat_mod()
			
		if perk.get_OFA_stat_mod() == null:
			continue
		elif perk_OFA_stats["USE?"] == false:
			continue
		
		for key in perk_OFA_stats:
		
			if typeof(perk_OFA_stats[key]) == TYPE_DICTIONARY:
				var inner_stat_dict: Dictionary = perk_OFA_stats[key]
					
				for inner_key in inner_stat_dict:
					var stat = inner_stat_dict[inner_key]
						
					if inner_key == "USE?" && stat == false:
						break
							
					if stat == null:
						continue
						
					new_stats[key][inner_key] = stat
			else:
				if perk_OFA_stats[key] != null:

					new_stats[key] = perk_OFA_stats
				
	return new_stats
				
								
						
	
