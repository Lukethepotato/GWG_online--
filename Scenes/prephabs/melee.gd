extends Node2D
class_name FIRE_MODULE_MELEE

@export_group("Refrences")
@export var bullet_perk_container: BULLET_PERK_CONTAINER
@export var gun_parent: GUN
@export var anim_ref: AnimationPlayer
@export var module_ref: GUN_MODULE
@export var stat_getter: GenericStatGetter

# Timers:
@export var cooldown_timer: Timer
@export var combo_timer: Timer

@export var all_hitboxs: Array[GENERIC_AREA_DAMAGE_COLL]

@export_group("Settings")
@export var cooldown_percent = .75 # how much of the animation you have to wait before your inputs for the next attack will be taken
@export var combo_timer_leniency = .2 # how much time you get once the animnation is over to input another combo
@export var combo_end_cooldown = .2

@export_group("")


var in_loop = false
var current_attack: MELEE_ATTACK = null
var next_attack_pressed = false # if pressed at right time to continue combo


func _ready() -> void:
	disable_all_hitboxs()
	
	module_ref.stats_set.connect(on_stats_set)

# called network wide
func on_stats_set():
	in_loop = false
	# play your weapons idle
	
# called localy
func attack():
	in_loop = true
	var combo_array = module_ref.one_for_all_stats["COMBO_ARRAY"]
	for combo_index in range(0, combo_array.size()):
		
		if combo_index != 0 && next_attack_pressed == false:
			exit_loop()
			return
			
		next_attack_pressed = false
		
		var attack_res: MELEE_ATTACK = combo_array[combo_index]
		current_attack = attack_res
		
		var attack_stats: Dictionary = attack_res.stats
		var combined_stats = attack_stats.duplicate()
		stat_getter.add_stats_by_key_search(combined_stats, module_ref.stats)
		# this turns "combined_stats" into the combination of attack stats
		# and the guns stats
		
		var anim_name: String = attack_res.animation_name
		var time_stamp = NetworkAutoload.get_network_time()
		
		MpLogger.print_info("MELEE_MODULE: Initating attack in combo: (" + str(combo_index) + "), Animation Name: (" + anim_name + ")")
		
		remote_attack_set_up.rpc(attack_stats, anim_name, time_stamp)
		
		
		play_anim(anim_name, attack_stats)
		set_up_timers()
		disable_all_hitboxs()
		initlize_hit_boxs(attack_stats)
		
		await anim_ref.animation_finished
		# might have problem here cuz current attack is not null here
		if next_attack_pressed == false && combo_timer.is_stopped() == false:
			await combo_timer.timeout # this emmited early when input for combo
	
	# maybe add delay/cooldown for combo end here
	# and ability to continue loop
	exit_loop()
	
func _process(delta: float) -> void:
	handle_inputs()
			
func handle_inputs():
	if in_loop == false:
		return
	
	combo_input_detection()
		
func combo_input_detection():
	if next_attack_pressed:
		return
	
	if Input.is_action_pressed("fire"):
		if cooldown_timer.is_stopped() && combo_timer.is_stopped() == false:
			
			combo_timer.timeout.emit()
			next_attack_pressed = true
	

@rpc("any_peer","reliable","call_remote")	
func remote_attack_set_up(attack_stats,anim_name, time_stamp):
	play_anim(anim_name, attack_stats, time_stamp)		
	disable_all_hitboxs()
	initlize_hit_boxs(attack_stats)

func play_anim(anim_name: String,attack_stats: Dictionary, time_stamp: float = -1):
	# use timestamp to skip forward in animation if remote
	# if local just ignore the -1
	
	var anim_spd = attack_stats["ATTACK_SPEED"]
	var anim_lib = module_ref.one_for_all_stats["GUN_NAME"]
	anim_ref.play(anim_lib +"/" + anim_name, -1 , anim_spd)
	
func set_up_timers():
	await get_tree().process_frame
	var anim_length = anim_ref.current_animation_length
	
	cooldown_timer.wait_time = anim_length * cooldown_percent
	combo_timer.wait_time = anim_length + combo_timer_leniency
	
	cooldown_timer.start()
	combo_timer.start()
	
func initlize_hit_boxs(attack_stats: Dictionary):
	for hitbox: GENERIC_AREA_DAMAGE_COLL in all_hitboxs:
		attack_stats["OWNER_PID"] = gun_parent.owner_stats["PID"]  # need this for health persucutor
		hitbox.initilze_area_damage_coll(attack_stats, "MELEE")
		
func disable_all_hitboxs():
	for hitbox in all_hitboxs:
		hitbox.set_enable(false)

func enable_all_hitboxs():
	for hitbox in all_hitboxs:
		hitbox.set_enable(true)
		
func exit_loop():
	# maybe add delay or sum
	current_attack = null
	disable_all_hitboxs()
	cooldown_timer.stop()
	combo_timer.stop()
	in_loop = false
	

# ==== Helper Functions For Animator To Use =====

func flash_all_hitboxs_on():
	if gun_parent.owner_stats["PID"] == multiplayer.get_unique_id():
		return
		# dont want to damage self
	enable_all_hitboxs()
	await get_tree().process_frame
	disable_all_hitboxs()
	
func turn_hitbox_on():
	if gun_parent.owner_stats["PID"] == multiplayer.get_unique_id():
		return
		# dont want to damage self
	enable_all_hitboxs()
	
func turn_hitbox_off():
	disable_all_hitboxs()

func bounce_player():
	if gun_parent.owner_stats["PID"] != multiplayer.get_unique_id():
		return
	# bounces shared over net just through player velocity function 
		
	var attack_stats = current_attack.stats
	var bounce_ref: BOUNCE_CONTROLL = gun_parent.owner_ref.bounce_ref
	var direction = gun_parent.rotation
	
	var power = attack_stats["BOUNCE_POWER"] * anim_ref.speed_scale
	var length = attack_stats["BOUNCE_LENGTH"] / anim_ref.speed_scale
	
	if attack_stats["USE_ANIM_LENGTH"]:
		var remaining_time = anim_ref.current_animation_length - anim_ref.current_animation_position
		length = remaining_time
		
	bounce_ref.bounce(power, direction, length)
	
