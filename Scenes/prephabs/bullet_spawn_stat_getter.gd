extends Node2D
class_name BULLET_SPAWN_STAT_GETTER

@export var perk_container: BULLET_PERK_CONTAINER


@export var base_stats: Dictionary = {
	"DAMAGE": 0,
	"SPEED": 0,
	"SPEED_CHANGE": 0.0,
	"MAX_BOUNCES": 0,
	"PUSH_BACK": 0.0,
}
var ignore_stats: Array = ["UID", "OWNER_PID"]

# OFA = one for all
@export var base_OFA_stats: Dictionary = {
	"USE?": null, #uses are only inportant on perks here we just ignore them but need 
	#the spot in the dictionary anyway
	
	"ANIMATION": "",
	
	"SFX_SET": {
		"USE?": null,
		"BREAK": null, #SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"BOUNCE": null, # SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
	},
}



func _ready() -> void:
	pass

#these set on initlize
func get_spawn_stats()-> Dictionary:
	
	var real_stats: Dictionary = base_stats.duplicate()
	
	for perk: BULLET_PERK in perk_container.get_children():
		var perk_stat_mod: Dictionary = perk.get_stat_mod()
		
		for key in perk_stat_mod:
			if ignore_stats.has(key):
				continue
				
			if perk_stat_mod[key] == null:
				MPLogger.print_error("PERK_SPAWN_STAT_GETTER: perk mod is null?")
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
	for perk: BULLET_PERK in perk_container.get_children():
		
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
				
								
						
	
