extends CharacterBody2D
class_name GenericObject

@export_group("Refrences")
@export var sprite_ref: AnimatedSprite2D
@export var bounce_ref: BOUNCE_CONTROLL
@export var health_node: Health

@export_group("Object Crucial Vars")
@export var collision_key: String = ""
@export var stats: Dictionary = {
	"UID": -1,
	"TEMP_HEALTH": 0,
	"HEALTH": 10,
	"DEAD": false,
}

@export var physics_settings: Dictionary = {
	"WEIGHT": 1.0
}

var UIDS_health_effected: Array[int]
var object_id = -1
var is_player = false
signal died
