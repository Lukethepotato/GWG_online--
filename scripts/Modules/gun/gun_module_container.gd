extends Node2D
class_name GUN_MODULE

@export var gun_name: String
@export var bullet_prephab: PackedScene

enum TYPES_OF_GUNS {CHARGE_RELEASE, SINGLE_SHOT}
@export var gun_type: =TYPES_OF_GUNS.SINGLE_SHOT #probbally put somewhere 
#in one for all stats maybe in a dict

@export var stats: Dictionary = {
	#sets these things on bullet on spawn
	"SPAWN_BULLET_SPEED": 270.0,
	"SPAWN_BULLET_DAMAGE": 3,
	
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2.0,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
}

@export var one_for_all_stats: Dictionary = {
	
	"GUN_TYPE": TYPES_OF_GUNS.SINGLE_SHOT,
	"ANIMATION_SET":  {
		"FIRE": "",
		"IDLE": "",
		"RELOAD": "",
		"CHARGE": "",
		"RELEASE": "", 
		"AUTOMATIC": "",
	},
	
	"SFX_SET": {
		"FIRE": SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"RELOAD": SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
		"CHARGE": SoundEffect.SOUND_EFFECT_TYPE.CHARGE,
		"RELEASE": SoundEffect.SOUND_EFFECT_TYPE.RELEASE,
		"AUTOMATIC": SoundEffect.SOUND_EFFECT_TYPE.AUTOMATIC,
	},
	
}


@export var animation: Dictionary = {
	"FIRE": "",
	"IDLE": "",
	"RELOAD": "",
	"CHARGE": "",
	#"RELEASE": "",
	"AUTOMATIC": "",
}# Plays the animation name asigned to that key at the aprotiate moment

@export var sound_effects: Dictionary = {
	"FIRE": SoundEffect.SOUND_EFFECT_TYPE.FIRE,
	"RELOAD": SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
	"CHARGE": SoundEffect.SOUND_EFFECT_TYPE.CHARGE,
	##"RELEASE": AudioStreamMP3,
	"AUTOMATIC": SoundEffect.SOUND_EFFECT_TYPE.AUTOMATIC,
}

@export var round_start_stat_getter: GUN_ROUND_START_STAT_GETTER


func _ready() -> void:
	GameAutoload.new_round.connect(on_new_round)
	GameAutoload.game_started.connect(on_new_round)
	NetworkAutoload.party_started.connect(on_party_started)

func on_party_started():
	reset_stats()

func on_new_round(new_map):
	reset_stats()
	
func reset_stats():
	stats = round_start_stat_getter.get_round_start_stats()
	$"..".bullets_loaded = stats["CHAMBER_SIZE"]
	
	one_for_all_stats = round_start_stat_getter.get_one_for_all_stats()
	var gun_idle_anim: String = one_for_all_stats["ANIMATION_SET"]["IDLE"]
	$"../Animated_gun_sprite".play(gun_idle_anim)
	
