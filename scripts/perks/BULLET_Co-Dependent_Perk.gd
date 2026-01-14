extends BULLET_PERK
class_name BULLET_Co_Dependent_Perk

@export var dependent_names_set: Array[String] # this one requires all of these be their
@export var dependent_name_options: Array[String] # this one just finds one of theses and is good

var base_stat_mods
var base_ofa_mod


func _ready() -> void:
	base_stat_mods = spawn_stat_mod
	base_ofa_mod = OFA_stat_mod
	
	
	clear_stats()
	check_dependecys()
	

# VERY INPORTANT, if extend this class and use this function as well
# must call "super()" insde the function
func check_dependecys():
	
	var bullet_perk_container: BULLET_TEMP_PERK_CONTAINER
	var bullet: Bullet = parent_ref
	
	bullet_perk_container = bullet.bullet_TEMP_con_ref
	
	
	var dependencys_completed: int = 0
	for perk: GenericPerk in bullet_perk_container.get_children():
		if dependent_name_options.has(perk.perk_name):
			set_stats() 
			return
		
		if dependent_names_set.has(perk.perk_name):
			dependencys_completed +=1
			
	if dependencys_completed == dependent_names_set.size():
		set_stats()

func set_stats():
	MpLogger.print_important("Co Dependecny stats set")
	spawn_stat_mod = base_stat_mods
	OFA_stat_mod = base_ofa_mod 
	
func clear_stats():
	spawn_stat_mod.clear()
	OFA_stat_mod.clear()	
	
