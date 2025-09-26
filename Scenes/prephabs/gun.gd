extends Node2D

#enum gun_state {IDLE, COOLDOWN, RELOADING}
#@export var active_gun_state: gun_state = gun_state.IDLE
var can_fire: bool = true

func _process(delta: float) -> void:
	_handling_inputs()
	
	
func _handling_inputs():
	if Input.is_action_just_pressed("fire"):
		print("booty")
		_fire()
		
func _fire():
	if can_fire:
		var current_gun: Gun_Resource_Parent = $"..".current_gun
		
		fire_callable.rpc($Animated_gun_sprite, $Fire_point)
		#current_gun.fire.rpc($Animated_gun_sprite, $Fire_point)
		
		can_fire = false
		
		var cooldown_timer = CustomTimer.new(current_gun.fire_cooldown_time)
		cooldown_timer.start()
		
		await cooldown_timer.timeout
		
		can_fire = true
		
@rpc("any_peer","call_local")
func _fire_rpc():		
	.fire.rpc($Animated_gun_sprite, $Fire_point)
