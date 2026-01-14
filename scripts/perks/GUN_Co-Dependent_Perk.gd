extends GUN_PERK
class_name GUN_Co_Dependent_Perk

@export var dependent_names_set: Array[String] # this one requires all of these be their
@export var dependent_name_options: Array[String] # this one just finds one of theses and is good

var base_stat_mods
var base_ofa_mod

func _ready() -> void:
	base_stat_mods = round_start_stat_mod
	base_ofa_mod = OFA_stat_mod
	
	clear_stats()
	GameAutoload.pre_new_round.connect(check_dependecys)
	

func check_dependecys():
	MpLogger.print_important("GUN: Co Dependecny checking for dependecys")
	clear_stats()
	
	var gun_perk_container: GUN_PERK_CONTAINER
	var gun: GUN = parent_ref
	
	gun_perk_container = gun.gun_perk_container
	
	
	var dependencys_completed: int = 0
	for perk: GenericPerk in gun_perk_container.get_children():
		if dependent_name_options.has(perk.perk_name):
			set_stats() 
			return
		
		if dependent_names_set.has(perk.perk_name):
			dependencys_completed +=1
			
	if dependencys_completed == dependent_names_set.size():
		set_stats()

func set_stats():
	MpLogger.print_important("GUN: Co Dependecny stats set")
	round_start_stat_mod = base_stat_mods
	OFA_stat_mod = base_ofa_mod 
	
func clear_stats():
	round_start_stat_mod.clear()
	OFA_stat_mod.clear()	
	
