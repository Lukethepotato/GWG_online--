class_name Gun_Resource_Parent
extends Resource


@export var bullet_prephab: PackedScene

#sets these things on bullet on spawn
@export var bullet_speed: float
@export var	bullet_damage: int

#enum TYPES_OF_GUNS {CHARGE_RELEASE, AUTOMATIC, SINGLE_SHOT}
#@export var GUN_TYPE: TYPES_OF_GUNS


@export var fire_cooldown_time: float #the time between shots
@export var chamber_size: int
@export var reload_time: float

@export var animation: Dictionary = {
	"FIRE": "",
	"IDLE": "",
	"CHARGE": "",
	"RELEASE": "",
	"AUTOMATIC": "",
}# Plays the animation name asigned to that key at the aprotiate moment

@export var sound_effects: Dictionary = {
	"FIRE": AudioStreamMP3,
	"IDLE": AudioStreamMP3,
	"CHARGE": AudioStreamMP3,
	"RELEASE": AudioStreamMP3,
	"AUTOMATIC": AudioStreamMP3,
}


#@rpc("any_peer","call_local") cant do rpcs here but is called on all computers
func fire(PID: int, gun_sprite:AnimatedSprite2D, fire_point: Marker2D, parent: Node2D):
	print("hididly ho")
	var bullet:Bullet = bullet_prephab.instantiate()
	bullet.initailize_bullet(PID, bullet_speed, bullet_damage)
	bullet.set_multiplayer_authority(PID)
	
	GameAutoload.game_tree_node.add_child(bullet, true)
	bullet.global_position = fire_point.global_position
	bullet.rotation = parent.rotation
	
func charge():
	pass
	
func release():
	pass
	
