extends Node2D

var camera: PhantomCamera2D
@export var player_ref: PLAYER 
var in_spectate: bool =false
var currently_spectating: int = 0

func _ready() -> void:
	camera = $PhantomCamera2D
	_reset_priority()
	GameAutoload.player_died.connect(_on_player_death)
	
	
func _on_new_round():
	_reset_priority()
	
func _reset_priority():
	var cooldown_timer = GameAutoload.create_timer(.1,true)
	await cooldown_timer.timeout
	in_spectate = false
	
	if is_multiplayer_authority():
		push_warning("has multiplayer authority")
		camera.set_priority(10)
	else:
		camera.set_priority(0)
		
func _on_player_death(ID: int):
	if player_ref.stats["ID"] == ID:
		camera.set_priority(0)
		
		if ID == multiplayer.get_unique_id():
			in_spectate = true
	
