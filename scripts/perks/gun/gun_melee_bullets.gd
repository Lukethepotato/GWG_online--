extends GUN_PERK
class_name GUN_MELEE_BULLETS

@export var spread_overide: float = 120

var local_player:PLAYER = PersonalAutoload.governed_player
var gun_ref: GUN
var melee_module: FIRE_MODULE_MELEE

func _ready() -> void:
	gun_ref = local_player.gun_refrence
	melee_module = gun_ref.get_node("Gun Module/MELEE")
	
	melee_module.hitboxs_enabled.connect(on_melee_hitbox_enable)
	

func on_melee_hitbox_enable(damage:int):
	var single_shot_mod: FIRE_MODULE_SINGLE_SHOT = gun_ref.get_node("Gun Module/SINGLE SHOT")
	single_shot_mod.initiate_fire(spread_overide)
	
