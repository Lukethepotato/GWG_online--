extends CharacterBody2D
class_name PLAYER

const SPEED = 300.0

func _ready() -> void:
	set_multiplayer_authority(int(str(name)))

func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority():
		return
	
	var direction_h := Input.get_axis("left", "right")
	if direction_h:
		velocity.x = direction_h * SPEED * delta
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		
	var direction_v := Input.get_axis("up", "down")
	if direction_h:
		velocity.y = direction_v * SPEED * delta
	else:
		velocity.y = move_toward(velocity.y, 0, SPEED)
		

	move_and_slide()
