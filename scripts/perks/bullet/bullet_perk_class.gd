extends Node2D
class_name BULLET_PERK

@export var perk_name: String = "" # neccary to change for stack checking
var stacks: int = 1

@export var spawn_stat_mod: Dictionary = {
	"SPEED": 0.0,
	"DAMAGE": 0,
	"SPEED_CHANGE": 0.0, # amount speed changes by every delta frame
	"PUSH_BACK": 0.0,
	
	"MAX_BOUNCES": 0,
}

@export var OFA_stat_mod: Dictionary = {
	"USE?": false,
	
	"ANIMATION": "",
	
	"SFX_SET": {
		"USE?": false,  # if false everything in the dict will be ignore
		"BREAK": null, #SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"BOUNCE": null, #SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
	}
}

@export var OFA_type: String = "" #if not "", when added will remove all other perks 
#of this type

# types: "MOVMENT", "STATUS EFFECT", esc

func get_stat_mod() -> Dictionary:
	return spawn_stat_mod # maybe multplied by stacks
	
func get_OFA_stat_mod()-> Dictionary:
	return OFA_stat_mod
	
#func remove_perk():
	#queue_free()
	
#im just quefreeing if I need to I will re add this
# but it just made things more confusing


func on_stats_set():
	pass

func on_process():
	pass
	
func on_bounce():
	pass
	
func on_break():
	pass
