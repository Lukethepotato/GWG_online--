extends Node2D
class_name GUN

#enum gun_state {IDLE, COOLDOWN, RELOADING}
#@export var active_gun_state: gun_state = gun_state.IDLE
var can_fire: bool = true
signal cooldown_over

@export var module_refrence: GUN_MODULE

func _process(delta: float) -> void:
	if !is_multiplayer_authority():
		return
	_handling_inputs()
	_gun_handling()
	
func _handling_inputs():
	match module_refrence.active_gun_type:
		module_refrence.TYPES_OF_GUNS.SINGLE_SHOT:
			if Input.is_action_pressed("fire"):
				_fire()
		module_refrence.TYPES_OF_GUNS.CHARGE_RELEASE:
			pass
			#input.held or sum
			#road work ahead
		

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

@rpc("any_peer","call_local","unreliable")
func disable_gun(can_see: bool):
	visible = can_see
	can_fire = false
	#reload stuff also here
	#probbaly cut reload off if in one

@rpc("any_peer","call_local","unreliable")
func enable_gun():
	visible = true
	#would need to make sure had bullets before setting this
	can_fire = true
	
	
		
