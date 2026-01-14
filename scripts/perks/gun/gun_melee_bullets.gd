extends GUN_Co_Dependent_Perk
class_name GUN_MELEE_BULLETS

var local_player:PLAYER = PersonalAutoload.governed_player
var gun_ref: GUN
var melee_module: FIRE_MODULE_MELEE

func _ready() -> void:
	super()
	gun_ref = parent_ref
	melee_module = gun_ref.get_node("Gun Module/MELEE")
	
	melee_module.hitboxs_enabled.connect(on_melee_hitbox_enable)
	

func on_melee_hitbox_enable(damage:int, hitbox_UID: int):
	var single_shot_mod: FIRE_MODULE_SINGLE_SHOT = gun_ref.get_node("Gun Module/SINGLE SHOT")
	var imunitys_list: Array[int]
	imunitys_list.append(hitbox_UID)
	
	single_shot_mod.initiate_fire(imunitys_list)
	
