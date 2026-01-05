extends Resource
class_name MELEE_ATTACK

# the values here are added and changed by the values of the players stats
# these are just the bases for the specific attack

@export_group("Recoil Settings")
@export var recoil_power: float = 50
@export var recoil_length: float = .15 # time reduced by attack_spd stat

@export_group("Bounce Settings")
@export var bounce_power: float = 100
@export var bounce_length: float = .25  # time reduced by attack_spd stat
@export var use_anim_length: bool = false # use the length of the anim instead of "bounce length"

@export_group("Push Back Settings")
@export var push_back_power: float = 50
@export var push_back_length: float = .1

@export_group("Damage Settings")
@export var damage: int = 3

@export_group("Animation Settings")
@export var animation_name: String
