extends Resource
class_name MELEE_ATTACK

# the values here are added and changed by the values of the players stats
# these are just the bases for the specific attack

@export_group("Animation Settings")
@export var animation_name: String

@export_group("Sound Settings")
@export var sound_effect: SoundEffect

@export_group("")
@export var stats: Dictionary ={
	# RECOIL:
	"RECOIL_POWER": 50.0,
	"RECOIL_LENGTH": .15,
	
	# BOUNCE:
	"BOUNCE_POWER": 100.0,
	"BOUNCE_LENGTH": .5,
	"USE_ANIM_LENGTH": false,
	
	# PUSH_BACK:
	"PUSH_BACK": 100.0,
	"PUSH_BACK_LENGTH": .5,
	
	# DAMAGE:
	"DAMAGE": 2,
	
	# ANIMATION
	"ATTACK_SPEED": .2,
	
	"REFLECT_POWER": 0,
}
