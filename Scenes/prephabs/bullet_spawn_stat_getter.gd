extends GenericStatGetter
class_name BULLET_SPAWN_STAT_GETTER

#@export var perk_container: BULLET_PERK_CONTAINER



#var ignore_stats: Array = ["UID", "OWNER_PID"]

# OFA = one for all
#@export var base_OFA_stats: Dictionary = {
	#"USE?": null, #uses are only inportant on perks here we just ignore them but need 
	##the spot in the dictionary anyway
	#
	#"ANIMATION": "",
	#
	#"SFX_SET": {
		#"USE?": null,
		#"BREAK": null, #SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		#"BOUNCE": null, # SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
	#},
#}



func _ready() -> void:
	pass

#these set on initlize
func get_spawn_base_stats()-> Dictionary:
	return get_start_stats(base_stats, "get_stat_mod")
	
