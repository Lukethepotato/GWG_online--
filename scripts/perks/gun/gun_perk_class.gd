extends Node2D
class_name GUN_PERK

var stacks: int = 1
@export var perk_name: String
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

@export var OFA_stat_mod: Dictionary = {
	"USE?": false,
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	
	"ANIMATION_SET":  {
		"USE?": false, # if false everything in the dict will be ignore
		"FIRE": "",
		"IDLE": "",
		"RELOAD": "",
		"CHARGE": "",
		"RELEASE": "", 
		"AUTOMATIC": "",
	},
	
	"SFX_SET": {
		"USE?": false,  # if false everything in the dict will be ignore
		"FIRE": SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"RELOAD": SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
		"CHARGE": SoundEffect.SOUND_EFFECT_TYPE.CHARGE,
		"RELEASE": SoundEffect.SOUND_EFFECT_TYPE.RELEASE,
		"AUTOMATIC": SoundEffect.SOUND_EFFECT_TYPE.AUTOMATIC,
	},
}

@export var OFA_type: String #if not "",
# when added will remove all other perks of this type

func _ready() -> void:
	if perk_name == null || perk_name == "":
		perk_name = name

func get_stat_mod() -> Dictionary:
	return round_start_stat_mod # maybe multplied by stacks
	
func get_OFA_stat_mod()-> Dictionary:
	return OFA_stat_mod

func on_process():
	pass
	
func on_fire():
	pass
	
func on_reload():
	pass
	
	
