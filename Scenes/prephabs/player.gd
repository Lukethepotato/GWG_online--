extends CharacterBody2D
class_name PLAYER

@export var SPEED = 300.0
@export var roll_speed = 2000
@export var active_roll_state: GameAutoload.ROLL_STATE = GameAutoload.ROLL_STATE.NOT_IN_ROLL

var direction_h := Input.get_axis("left", "right")
var direction_v := Input.get_axis("up", "down")
var last_faced_direction : Vector2

func _ready() -> void:
	set_multiplayer_authority(int(str(name)))

func _process(delta: float) -> void:
	_detect_inputs()
	_set_blend_positions()
	

func _detect_inputs():
	
	if Input.is_action_just_pressed("roll"):
		print("m,opme")
		$AnimationTree.set("parameters/conditions/roll", true)	
		active_roll_state = GameAutoload.ROLL_STATE.SAFE_ROLL
		
	direction_h = Input.get_axis("left", "right")
	direction_v = Input.get_axis("up", "down")
	

func _set_blend_positions():
	$AnimationTree.set("parameters/run/blend_position", velocity.normalized())
	$AnimationTree.set("parameters/roll/blend_position", last_faced_direction.normalized())

func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority():
		return
	
	if active_roll_state == GameAutoload.ROLL_STATE.NOT_IN_ROLL:
		if direction_h:
			velocity.x = direction_h * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			
		if direction_v:
			velocity.y = direction_v * SPEED
		else:
			velocity.y = move_toward(velocity.y, 0, SPEED)
		
		last_faced_direction = velocity
		
		move_and_slide()

	
	
	
