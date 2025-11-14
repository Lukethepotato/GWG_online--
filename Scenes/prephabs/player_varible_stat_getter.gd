extends GenericStatGetter
class_name PLAYER_ROUND_START_STAT_GETTER
	#"BASIC": 
	#{	
		#"UP": "run_backward",
		#"L_UP": "run_backward_left",
		#"R_UP": "run_backward_right",
		#"LEFT": "run_forward_left",
		#"RIGHT": "run_forward_right",
		#"L_DOWN": "run_forward_left",
		#"R_DOWN": "run_forward_right",
		#"DOWN": "run_forward",
		#"IDLE": "idle",
		#"FIRE": null,
	#},
	#"BASIC_ROLL":
	#{	
		#"UP": "roll_back",
		#"L_UP": "roll_back",
		#"R_UP": "roll_back",
		#"LEFT": "roll_left",
		#"RIGHT": "roll_right",
		#"L_DOWN": "roll_forward",
		#"R_DOWN": "roll_forward",
		#"DOWN": "roll_forward",
		#"FIRE": null,
	#},

@export var base_sencond_hand_stats: Dictionary = {
	"EXPLOSION": {"DAMAGE": 2, "SIZE": 1.0, "PUSH_BACK": 1.0,"DELAY": .5, "DUPLICATIONS": 1, "DEFENSE": 1.0},
	"FIRE": null,
	"WATER": null,
	"ELECTRICITY": null,
	"HEALING": {"MULT": 1, }
}


func _ready() -> void:
	pass
	
func get_round_start_stats() -> Dictionary:
	var stats = get_start_stats(base_stats)
	stats["PID"] = int(str($"..".name))
			
	return get_start_stats(stats, "get_stat_mod")
			
	
func get_second_hand_stats() -> Dictionary:
	return get_start_stats(base_sencond_hand_stats, "get_second_hand_stat_mod")
	
