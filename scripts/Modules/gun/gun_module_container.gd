extends Node2D
class_name GUN_MODULE

@export var gun_name: String
@export var bullet_prephab: PackedScene

@export var stats: Dictionary = {
	#sets these things on bullet on spawn
	"SPAWN_BULLET_SPEED": 270.0,
	"SPAWN_BULLET_DAMAGE": 3,
	
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	"FIRE_COOLDOWN": .2,
	"CHAMBER_SIZE": 6,
	"RELOAD_TIME": 2,
	"FIRE_POINT_NUM": 1,
	"SPREAD": 20,
}

#sets these things on bullet on spawn
@export var bullet_speed: float
@export var	bullet_damage: int

enum TYPES_OF_GUNS {CHARGE_RELEASE, SINGLE_SHOT}
@export var active_gun_type: TYPES_OF_GUNS


@export var fire_cooldown_time: float #the time between shots
@export var chamber_size: int
@export var reload_time: float

@export var	fire_pont_num: int
@export var spread: float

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
	
func on_new_round(new_map):
	stats = round_start_stat_getter.get_round_start_stats()
	
	
