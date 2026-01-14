extends Node
class_name GenericPerk


@export var perk_name: String = "" # neccary to change for stack checking
@export var OFA_type: String = "" #if not "", when added will remove all other perks 
@export var stackable: bool = true # this just decides if the stack value is tracked
@export var non_stackable_stats: Array[String]

#of this type
# types: "MOVMENT", "STATUS EFFECT", esc

var stacks: int = 1
var stat_mod: Dictionary

var parent_ref: Node
var owner_PID: int

func initilize_perk(owner_PID_set: int, parent_set: Node,):
	owner_PID = owner_PID_set
	parent_ref = parent_set

func multiply_dict_values(dict: Dictionary, multiplier: int, ignore_list: Array[String] = []) -> Dictionary:
	var result = {}
	for key in dict:
		if dict[key] is int or dict[key] is float && !ignore_list.has(key):
			result[key] = dict[key] * multiplier
		else:
			result[key] = dict[key]
	return result
	
func get_stat_mod() -> Dictionary:
	var stacked_stat_mod
	if stackable:
		stacked_stat_mod = multiply_dict_values(stat_mod, stacks, non_stackable_stats)
	else:
		stacked_stat_mod = stat_mod	
	return stacked_stat_mod
