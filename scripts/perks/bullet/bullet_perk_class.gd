extends GenericPerk
class_name BULLET_PERK

@export var dependent_name_options: Array[String]
@export var dependent_names_set: Array[String]

@export var co_dependent: bool = false

var base_stat_mods
var base_ofa_mod

@export var spawn_stat_mod: Dictionary = {
	"SPEED": 0.0,
	"DAMAGE": 0,
	"SPEED_CHANGE": 0.0, # amount speed changes by every delta frame
	"PUSH_BACK": 0.0,
	
	"MAX_BOUNCES": 0,
}

@export var OFA_stat_mod: Dictionary = {
	"USE?": false,
	
	"ANIMATION": "",
	
	"SFX_SET": {
		"USE?": false,  # if false everything in the dict will be ignore
		"BREAK": null, #SoundEffect.SOUND_EFFECT_TYPE.FIRE,
		"BOUNCE": null, #SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
	}
}
	
func set_up_bullet_perk():
	stat_mod = spawn_stat_mod.duplicate(true)
	if perk_name == null || perk_name == "":
		perk_name = name
		
	base_stat_mods = stat_mod.duplicate(true)
	base_ofa_mod = OFA_stat_mod.duplicate(true)
	
	
func get_OFA_stat_mod()-> Dictionary:
	return OFA_stat_mod
	
	
func get_stat_mod() -> Dictionary:
	set_up_bullet_perk()
	
	if co_dependent:
		check_dependecys()
	else:
		set_stats()
		
	return super()
	
# VERY INPORTANT, if extend this class and use this function as well
# must call "super()" insde the function
func check_dependecys():
	clear_stats()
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
			
	if dependencys_completed == dependent_names_set.size() && !dependent_names_set.is_empty():
		set_stats()

func set_stats():
	MpLogger.print_important("Co Dependecny stats set")
	stat_mod = base_stat_mods
	OFA_stat_mod = base_ofa_mod 
	
func clear_stats():
	stat_mod.clear()
	OFA_stat_mod.clear()	
	


func on_stats_set():
	pass

func on_process():
	pass
	
func on_bounce():
	pass
	
func on_break():
	pass
