extends GenericPerk
class_name GUN_PERK

@export var co_dependent: bool = false
@export var dependent_names_set: Array[String] # this one requires all of these be their
@export var dependent_name_options: Array[String] # this one just finds one of theses and is good

var base_stat_mods : Dictionary 
var base_ofa_mod: Dictionary 

#all these things added to stats on round start
@export var round_start_stat_mod: Dictionary = {
	#sets these things on bullet on spawn
	#not really meant to be changed on round start more mid game 
	#EX (blood rage)
	"SPAWN_BULLET_SPEED": 0.0,
	"SPAWN_BULLET_DAMAGE": 0,
	
	"FIRE_COOLDOWN": 0.0,
	"CHAMBER_SIZE": 3,
	"RELOAD_TIME": 0.0,
	"FIRE_POINT_NUM": 2,
	"SPREAD": 50,
}

@export var OFA_stat_mod: Dictionary = {
	"USE?": false,
	"GUN_TYPE": GUN_MODULE.TYPES_OF_GUNS.SINGLE_SHOT,
	
	"ANIMATION_SET":  {
		"USE?": false, # if false everything in the dict will be ignore
		"FIRE": "",
		"IDLE": "",
		"RELOAD": "",
		"CHARGE": "",
		"RELEASE": "", 
		"AUTOMATIC": "",
	},
	
	"SFX_SET": {
		"USE?": false,  # if false everything in the dict will be ignore
		"FIRE": SoundEffect.SOUND_EFFECT_TYPE.PISTOL_FIRE,
		"RELOAD": SoundEffect.SOUND_EFFECT_TYPE.RELOAD,
		"CHARGE": SoundEffect.SOUND_EFFECT_TYPE.CHARGE,
		"RELEASE": SoundEffect.SOUND_EFFECT_TYPE.RELEASE,
		"AUTOMATIC": SoundEffect.SOUND_EFFECT_TYPE.AUTOMATIC,
	},
}

func _ready() -> void:

	stat_mod = round_start_stat_mod
	if perk_name == null || perk_name == "":
		perk_name = name
	
	base_stat_mods = stat_mod.duplicate(true)
	base_ofa_mod = OFA_stat_mod.duplicate(true)

func get_stat_mod() -> Dictionary:
	if co_dependent:
		check_dependecys()
	else:
		set_stats()
		
	return super()
	
func get_OFA_stat_mod()-> Dictionary:
	return OFA_stat_mod
	
	
func check_dependecys():
	MpLogger.print_important("GUN: Co Dependecny checking for dependecys")
	clear_stats()
	
	var gun_perk_container: GUN_PERK_CONTAINER
	var gun: GUN = parent_ref
	
	gun_perk_container = gun.gun_perk_container
	
	
	var dependencys_completed: int = 0
	for perk: GenericPerk in gun_perk_container.get_children():
		if dependent_name_options.has(perk.perk_name):
			MpLogger.print_important("GUN: found dependency option, perk name: " + perk.perk_name)
			set_stats() 
			return
		
		if dependent_names_set.has(perk.perk_name):
			dependencys_completed +=1
			
	
	if dependencys_completed == dependent_names_set.size() && !dependent_names_set.is_empty():
		set_stats()

func set_stats():
	#MpLogger.print_important("GUN: Co Dependecny stats set")
	stat_mod = base_stat_mods.duplicate(true) 
	OFA_stat_mod = base_ofa_mod.duplicate(true) 
	
func clear_stats():
	stat_mod.clear()
	OFA_stat_mod.clear()		
	

func on_process():
	pass
	
func on_fire():
	pass
	
func on_reload():
	pass
	
	
