extends Resource
class_name Gun_Resource_Parent

@export var bullet_prephab: NodePath

#sets these things on bullet on spawn
@export var bullet_speed: float
@export var	bullet_damage:float

#enum TYPES_OF_GUNS {CHARGE_RELEASE, AUTOMATIC, SINGLE_SHOT}
#@export var GUN_TYPE: TYPES_OF_GUNS


@export var fire_rate_time: float #the time between shots
@export var chamber_size: int
@export var reload_time: float

func fire():
	pass
	
func hold():
	pass
	
func release():
	pass
	
