extends Node2D
class_name GUN

#enum gun_state {IDLE, COOLDOWN, RELOADING}
#@export var active_gun_state: gun_state = gun_state.IDLE

var owner_stats: Dictionary
var owner_ref: PLAYER
var bullets_loaded: int
var can_fire: bool = true
var is_reloading: bool = false

# if this gun is a puppet, this var will return the mouse pos of the remote owner of this gun 
var remote_mouse_pos: Vector2 = Vector2.ZERO

var reload_timer:Timer
var cooldown_timer: Timer

##besides from disable func this should be read_only
#var gun_disabled: bool = false

signal cooldown_over
signal started_reload
signal reloaded
signal gun_disabled
signal gun_fire

@export_group("Refrences")
@export var module_refrence: GUN_MODULE
@export var gun_perk_container: GUN_PERK_CONTAINER
@export var bullet_perk_container: BULLET_PERK_CONTAINER
@export var anim_ref: AnimationPlayer

@export_group("Settings")
@export var max_weapon_size: float = 3


func _ready() -> void:
	module_refrence.stats_set.connect(on_stats_reset)
	bullets_loaded = module_refrence.stats["CHAMBER_SIZE"]

func initailize(stats: Dictionary):
	owner_stats = stats #this will update because its adress not duplicate
	owner_ref = GameAutoload.get_player_from_ID(owner_stats["ID"])
	
func _process(delta: float) -> void:
	update_weapon_size()
	_detect_and_play_idle()
	_initiate_gun_handling()
	if !is_multiplayer_authority():
		return
	_handling_inputs()
	
	
func on_stats_reset():
	set_fire_point_pos()
	
func set_fire_point_pos():
	$Fire_point.position = module_refrence.one_for_all_stats["FIRE_POINT_POS"]

	
func _handling_inputs():
	if !owner_ref.input_enabled:
		return
	
	if $"Gun Module/MELEE".in_loop:
		return
		
	if is_reloading:
		return
	
	if module_refrence.one_for_all_stats["GUN_TYPE"] != module_refrence.TYPES_OF_GUNS.MELEE:
		if Input.is_action_pressed("alt fire") && can_fire:
				$"Gun Module/MELEE".attack()
			# do melee punch
		
	match module_refrence.one_for_all_stats["GUN_TYPE"]:
		module_refrence.TYPES_OF_GUNS.SINGLE_SHOT:
			if Input.is_action_pressed("fire") && can_fire:
				_fire($"Gun Module/SINGLE SHOT")
				
			# maybe have melee punch and gun switch if press
			# F here
			
		module_refrence.TYPES_OF_GUNS.MELEE:
			if Input.is_action_pressed("fire") && can_fire:
				$"Gun Module/MELEE".attack()
			
			
		module_refrence.TYPES_OF_GUNS.LAZER:
			pass
			#input.held or sum
			#road work ahead
			#lead to diffrent fire module though as well
	var non_reload_gun_types: Array[int] = [1]
	var current_gun_type =  module_refrence.one_for_all_stats["GUN_TYPE"]
	
	if !non_reload_gun_types.has(current_gun_type):		
		if Input.is_action_pressed("reload"):
			reload()
		

func _initiate_gun_handling():
	if owner_stats["ID"] == multiplayer.get_unique_id():
		var mouse_pos = PersonalAutoload.get_aim_position(global_position, get_global_mouse_position())
		gun_handling(mouse_pos)
	else:
		gun_handling(remote_mouse_pos)
	
func gun_handling(mouse_pos):
	look_at(mouse_pos)
	
	if mouse_pos.x < global_position.x:
		$Animated_gun_sprite.flip_v = true
	else:
		$Animated_gun_sprite.flip_v =false
		
	
@rpc("call_local","unreliable","any_peer")	
func _fire(fire_module: Node):
	
	if can_fire && bullets_loaded > 0:
		
		bullets_loaded -= 1
		var fire_pos = $Fire_point.global_position
		var time_stamp = NetworkAutoload.get_network_time() # passed onto bullet and do roll back their
		fire_module.initiate_fire()
		gun_fire.emit()
		#current_gun.fire.rpc($Animated_gun_sprite, $Fire_point)
		
		can_fire = false
		
		var cooldown_time = module_refrence.stats["FIRE_COOLDOWN"]
		cooldown_timer = GameAutoload.create_timer(cooldown_time,true)
		
		await cooldown_timer.timeout
		cooldown_over.emit()
		
		if is_reloading == false:
			#the can fire will be set back to true once their done reloading
			can_fire = true
			
	elif bullets_loaded <= 0:
		reload()
		
# make an add function
func reload():
	if is_reloading:
		return
	
	if bullets_loaded == module_refrence.stats["CHAMBER_SIZE"]:
		return
		
	started_reload.emit()
	
	is_reloading = true
	can_fire = false
	
	var reload_time = module_refrence.stats["RELOAD_TIME"]
	reload_timer = GameAutoload.create_timer(reload_time,true)
	await reload_timer.timeout

	MPLogger.print_info("GUN: Reloaded")
	bullets_loaded = module_refrence.stats["CHAMBER_SIZE"]
	can_fire = true
	is_reloading = false
	
	reloaded.emit()

func _detect_and_play_idle():
	var anim_lib = module_refrence.one_for_all_stats["GUN_NAME"]
	var idle_name = anim_lib + "/idle"
	
	if anim_ref.is_playing() == false && anim_ref.current_animation != idle_name:
		if anim_ref.has_animation(idle_name):
			anim_ref.play(idle_name)
		
func update_weapon_size():
	var vector_size = Vector2(module_refrence.stats["SIZE"], module_refrence.stats["SIZE"])
	if module_refrence.stats["SIZE"] < max_weapon_size:
		scale = vector_size
	else:
		module_refrence.stats["SIZE"] = max_weapon_size
	
@rpc("any_peer","call_local","unreliable")
func disable_weapon(can_see: bool):
	var sender_ID: int = multiplayer.get_remote_sender_id()
	
	gun_disabled.emit()
	#if sender_ID == multiplayer.get_unique_id():
	if cooldown_timer && reload_timer:
		cooldown_timer.stop()
		reload_timer.stop()
		
	is_reloading = false
	visible = can_see
	can_fire = false
	
	#reload stuff also here
	#probbaly cut reload off if in one


@rpc("any_peer","call_local","unreliable")
func enable_gun():
	
	visible = true
	#would need to make sure had bullets before setting this
	can_fire = true
	
	
