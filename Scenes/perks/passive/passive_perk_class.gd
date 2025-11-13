extends Node2D
class_name PASSIVE_PERK

var stacks: int = 1
#all these things added to stats on round start
@export var round_start_stat_mod: Dictionary = {
	"HEALTH": 0,
	"SPEED": 0.0, 
	"LIVES": 0,
	"ROLL_COOLDOWN" : 0.0,
	"ROLL_SPEED_MULT": 0.0,
}
