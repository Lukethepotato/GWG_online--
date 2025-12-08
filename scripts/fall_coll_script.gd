extends Area2D
class_name FALL_COLL_SCRIPT

@export var fall_duration: float = 0.8
@export var fall_y_offset: float = 50.0
@export var fall_trans_type: Tween.TransitionType = Tween.TRANS_LINEAR
@export var display_delay: float = .5 # how long into the fall until the z index 
@export var lock_fall_position: bool = true # go below the ground
