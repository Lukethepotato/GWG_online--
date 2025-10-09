extends Node

#the values used before any perks applied on round start
@export var base_max_health: float = 8
@export var base_speed: float
@export var base_roll_speed_mult:float = 1
@export var base_roll_cooldown: float = .5
@export var base_max_lives: int #lives set on new round

#get values to set on round start

#right now they just give base values but when complete they will loop through
#passive perks to find any changes needed
func get_max_health() -> float:
	return base_max_health

func get_speed() -> float:
	return base_speed
	
func get_roll_speed_mult() -> float:
	return base_roll_speed_mult
	
func get_roll_cooldown()-> float:
	return base_roll_cooldown
	
func get_max_lives() -> int:
	return base_max_lives
