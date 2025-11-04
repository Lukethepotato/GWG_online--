extends Node2D
class_name GUN_MODULE

@export var gun_name: String
@export var bullet_prephab: PackedScene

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
