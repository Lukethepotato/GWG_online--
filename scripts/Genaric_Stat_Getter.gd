# GenericStatGetter.gd
extends Node
class_name GenericStatGetter

@export var perk_container: Node

@export_group("Base Stats (Additive)")
@export var base_stats: Dictionary = {}

@export_group("One-For-All Stats (Overwrite)")
@export var base_OFA_stats: Dictionary = {}

@export_group("Settings")
@export var base_min:int = 0
@export var min_overides: Dictionary = {}

# Get additive stats - finds keys anywhere in nested structure
func get_start_stats(base_dict: Dictionary = {}, stat_get_func: String = "") -> Dictionary:
	var real_stats: Dictionary
	if base_dict.is_empty():
		real_stats = deep_duplicate(base_stats)
	else:
		real_stats = deep_duplicate(base_dict)
	
	for perk in perk_container.get_children():
		if not perk.has_method(stat_get_func):
			continue
		var callable = Callable(perk, stat_get_func)
		var perk_stat_mod: Dictionary = callable.call()
		
		# Add each stat by finding it anywhere in the nested structure
		add_stats_by_key_search(real_stats, perk_stat_mod)
	
	return real_stats

# Search for keys anywhere in nested dictionaries and add values
func add_stats_by_key_search(target: Dictionary, source: Dictionary):
	for key in source:
		# Skip ignored stats
		#if ignore_stats.has(key):
			#continue
		
		var value = source[key]
		
		# Skip null values
		if value == null:
			MPLogger.print_error("STAT_GETTER: perk mod is null for key: " + str(key))
			continue
		
		# Handle nested dictionaries recursively
		if typeof(value) == TYPE_DICTIONARY:
			add_stats_by_key_search(target, value)
		else:
			# Find and add this stat anywhere in target
			find_and_add_stat(target, key, value)

# Recursively find a key in nested dictionaries and add value
func find_and_add_stat(dict: Dictionary, search_key: String, value) -> bool:
	# Check if key exists at this level
	if search_key in dict:
		# Only add if both are numbers
		if typeof(dict[search_key]) in [TYPE_INT, TYPE_FLOAT] and typeof(value) in [TYPE_INT, TYPE_FLOAT]:
			
			# making sure doesnt go below min for some stats
			var min_overide = min_overides.get(search_key)
			if min_overide == null:
				min_overide = base_min
			
			if (dict[search_key] + value) < min_overide:
				dict[search_key] = min_overide
			else:
				dict[search_key] += value
		#else:
			## Non-numeric, just overwrite # I commented out since this should be done in OFA
			#dict[search_key] = value
			
		
			
		return true
	
	# Search in nested dictionaries
	for key in dict:
		if typeof(dict[key]) == TYPE_DICTIONARY:
			if find_and_add_stat(dict[key], search_key, value):
				return true
	
	# Key not found anywhere - add it at top level
	dict[search_key] = value
	return true

# Get "one for all" stats - checks USE? before proceeding
func get_one_for_all_stats() -> Dictionary:
	var new_stats: Dictionary = deep_duplicate(base_OFA_stats)
	
	for perk in perk_container.get_children():
		if not perk.has_method("get_OFA_stat_mod"):
			continue
		
		var perk_OFA_stats: Dictionary = perk.get_OFA_stat_mod()
		
		# Skip if null
		if perk_OFA_stats == null:
			continue
		
		# Check top-level USE? first
		if perk_OFA_stats.get("USE?", false) == false:
			continue
		
		# Merge stats with USE? checking
		merge_OFA_stats_with_use_check(new_stats, perk_OFA_stats)
	
	return new_stats

# Merge OFA stats while checking USE? at each level
func merge_OFA_stats_with_use_check(target: Dictionary, source: Dictionary):
	for key in source:
		# Skip USE? key itself
		if key == "USE?":
			continue
		
		var value = source[key]
		
		# Handle nested dictionaries
		if typeof(value) == TYPE_DICTIONARY:
			# Check if this nested dict should be used
			if value.get("USE?", true) == false:
				continue
			
			# Ensure target has this nested dict
			if not key in target:
				target[key] = {}
			
			# Recursively merge with USE? checking
			merge_OFA_stats_with_use_check(target[key], value)
		else:
			# Simple value - overwrite if not null
			if value != null:
				target[key] = value

# Deep duplicate for nested dictionaries
func deep_duplicate(dict: Dictionary) -> Dictionary:
	var result = {}
	for key in dict:
		if typeof(dict[key]) == TYPE_DICTIONARY:
			result[key] = deep_duplicate(dict[key])
		elif typeof(dict[key]) == TYPE_ARRAY:
			result[key] = dict[key].duplicate()
		else:
			result[key] = dict[key]
	return result
