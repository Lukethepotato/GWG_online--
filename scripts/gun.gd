extends Node2D

#enum gun_state {IDLE, COOLDOWN, RELOADING}
#@export var active_gun_state: gun_state = gun_state.IDLE
var can_fire: bool = true
signal cooldown_over

@export var module_paths: Dictionary = {
	"FIRE": null,
	"CHARGE": null,
	"RELEASE": null,
	"AUTOMATIC": null,
	}

func _process(delta: float) -> void:
	if !is_multiplayer_authority():
		return
	_handling_inputs()
	_gun_handling()
	
func _handling_inputs():
	if module_paths.get("FIRE") != null:
		if Input.is_action_just_pressed("fire"):
			print("booty")
			_fire()
		

func _gun_handling():
		
	var mouse_pos = get_global_mouse_position()
	look_at(mouse_pos)
	
	if mouse_pos.x < global_position.x:
		$Animated_gun_sprite.flip_v = true
	else:
		$Animated_gun_sprite.flip_v =false

func _fire():
	
	if can_fire:
		
		
		$Gun_module_container/FIRE.fire.rpc(get_multiplayer_authority())
		#current_gun.fire.rpc($Animated_gun_sprite, $Fire_point)
		
		can_fire = false
		
		
		var cooldown_timer = GameAutoload.create_timer($Gun_module_container.fire_cooldown_time,true)
		
		await cooldown_timer.timeout
		cooldown_over.emit()
		
		can_fire = true
	
	
		
