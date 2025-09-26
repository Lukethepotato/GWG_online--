extends Node2D

#enum gun_state {IDLE, COOLDOWN, RELOADING}
#@export var active_gun_state: gun_state = gun_state.IDLE
var can_fire: bool = true
signal cooldown_over

func _process(delta: float) -> void:
	_handling_inputs()
	_gun_handling()
	
func _handling_inputs():
	if Input.is_action_just_pressed("fire"):
		print("booty")
		_fire()

func _gun_handling():
	if !$"..".is_multiplayer_authority():
		return
		
	var mouse_pos = get_global_mouse_position()
	look_at(mouse_pos)
	
	if mouse_pos.x < global_position.x:
		$Animated_gun_sprite.flip_v = true
	else:
		$Animated_gun_sprite.flip_v =false

func _fire():
	
	if can_fire:
		var current_gun: Gun_Resource_Parent = $"..".current_gun
		
		_fire_rpc.rpc($"..".current_gun, multiplayer.get_unique_id())
		#current_gun.fire.rpc($Animated_gun_sprite, $Fire_point)
		
		can_fire = false
		
		
		var cooldown_timer = GameAutoload.create_timer(current_gun.fire_cooldown_time,true)
		
		await cooldown_timer.timeout
		cooldown_over.emit()
		
		can_fire = true
		
@rpc("call_local" )
func _fire_rpc(gun_resource: Gun_Resource_Parent, PID: int):	
	if str(PID) == $"..".name:
		gun_resource.fire($Animated_gun_sprite, $Fire_point, self, PID)
