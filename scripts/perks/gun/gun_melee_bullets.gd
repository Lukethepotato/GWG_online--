extends GUN_PERK
class_name GUN_MELEE_BULLETS

@export var fire_stat_mod: Dictionary
@export var bullet_stat_mod: Dictionary

@export var base_delflect_mult: float = .25
@export var self_imunity_time: float = 4

var local_player:PLAYER = PersonalAutoload.governed_player
var gun_ref: GUN
var melee_module: FIRE_MODULE_MELEE


func _ready() -> void:
	gun_ref = parent_ref
	melee_module = gun_ref.get_node("Gun Module/MELEE")
	
	melee_module.hitboxs_enabled.connect(on_melee_hitbox_enable)
	super()

func on_melee_hitbox_enable(damage:int, hitbox_UID: int):
	var single_shot_mod: FIRE_MODULE_SINGLE_SHOT = gun_ref.get_node("Gun Module/SINGLE SHOT")
	var imunitys_list: Array[int]
	imunitys_list.append(hitbox_UID)
	
	var hitbox: Area2D = GameAutoload.get_object_from_UID(hitbox_UID)
	var fire_point: Node2D= parent_ref.get_node("Melee Fire_point")
	
	var deflect_mult = 2
	
	
	single_shot_mod.initiate_fire(imunitys_list, fire_point.global_position, deflect_mult, self_imunity_time, fire_stat_mod, bullet_stat_mod,false)
	
