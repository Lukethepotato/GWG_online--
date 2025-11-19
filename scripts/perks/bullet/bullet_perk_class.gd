extends GenericPerk
class_name BULLET_PERK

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

func _ready() -> void:
	stat_mod = spawn_stat_mod
	if perk_name == null || perk_name == "":
		perk_name = name

	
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
