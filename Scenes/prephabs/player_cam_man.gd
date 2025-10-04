extends Node2D

var camera: PhantomCamera2D

func _ready() -> void:
	camera = $PhantomCamera2D
	_reset_priority()
	GameAutoload.player_died.connect(_on_player_death)
	
	
func _on_player_death():
	camera.set_priority(0)
	
func _reset_priority():
	var cooldown_timer = GameAutoload.create_timer(.5,true)
	await cooldown_timer.timeout
	
	if is_multiplayer_authority():
		push_warning("has multiplayer authority")
		camera.set_priority(10)
	else:
		camera.set_priority(0)
	
	
