extends Node2D
class_name GUN_MODULE

@export var gun_name: String
@export var bullet_prephab: PackedScene

enum TYPES_OF_GUNS {SINGLE_SHOT, MELEE, LAZER}

@export var stats: Dictionary = {
	#sets these things on bullet on spawn
	"SPAWN_BULLET_SPEED": 270.0,
	"SPAWN_BULLET_DAMAGE": 3,
	
	# GENERIC GUN:
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2.0,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
	
	# MELEE: (mostly 0 starting out, cuz their added to attacks in combo stats)
	"ATTACK_SPEED": 1, # speed of anim
	"BOUNCE_POWER": 0,
	"BOUNCE_LENGTH": 0,
	"DAMAGE": 0, # this is specificly MELEE damage (I have to name it this for the damage coll)
	
	
	# GENERAL:
	"WEAPON_SIZE": 1,
	"PUSH_BACK": 0, 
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
	
	"COMBO_ARRAY": [],
	
}

@export var round_start_stat_getter: GUN_ROUND_START_STAT_GETTER

signal stats_set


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
	
	stats_set.emit()
	
