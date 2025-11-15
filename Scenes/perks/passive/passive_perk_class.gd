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

@export var sencond_hand_stat_mod: Dictionary = {
	"EXPLOSION": {"DAMAGE": 2, "SIZE": 1.0, "PUSH_BACK": 1.0,"DELAY": .5, "DUPLICATIONS": 1, "DEFENSE": 1.0},
	"FIRE": null,
	"WATER": null,
	"ELECTRICITY": null,
	"HEALING": {"MULT": 1, }
}

@export var defense_mod: Dictionary = {
	"EXPLOSION": 0,
	"FIRE": 0,
	"WATER": 0,
	"ELECTRICITY": 0,
}

@export var OFA_stat_mod: Dictionary = {
	"BASIC":
	{	
		"USE?": false,
		"UP": "run_backward",
		"L_UP": "run_backward_left",
		"R_UP": "run_backward_right",
		"LEFT": "run_forward_left",
		"RIGHT": "run_forward_right",
		"L_DOWN": "run_forward_left",
		"R_DOWN": "run_forward_right",
		"DOWN": "run_forward",
		"IDLE": "idle",
		"FIRE": null,
	},
	"ROLL":
	{	
		"USE?": false,
		"UP": "roll_back",
		"L_UP": "roll_back",
		"R_UP": "roll_back",
		"LEFT": "roll_left",
		"RIGHT": "roll_right",
		"L_DOWN": "roll_forward",
		"R_DOWN": "roll_forward",
		"DOWN": "roll_forward",
		"FIRE": null,
	},
}

@export var OFA_type: String = "" 

func get_stat_mod() -> Dictionary:
	return round_start_stat_mod # maybe multplied by stacks
	
func get_second_hand_stat_mod() -> Dictionary:
	return sencond_hand_stat_mod
	
func get_defense_mod() -> Dictionary:
	return defense_mod
	
func get_OFA_stat_mod()-> Dictionary:
	return OFA_stat_mod
	

	
func _process(delta: float) -> void:
	pass
	
func _on_roll():
	pass
	
func _on_damaged():
	pass
	
func _on_healed():
	pass
