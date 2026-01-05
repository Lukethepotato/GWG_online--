extends Node2D
class_name FIRE_MODULE_MELEE

@export_group("Refrences")
@export var bullet_perk_container: BULLET_PERK_CONTAINER
@export var gun_parent: GUN
@export var anim_ref: AnimationPlayer
@export var module_ref: GUN_MODULE

# Timers:
@export var cooldown_timer: Timer
@export var combo_timer: Timer

@export var all_hitboxs: Array[GENERIC_AREA_DAMAGE_COLL]

@export_group("Settings")
@export var cooldown_percent = .75 # how much of the animation you have to wait before your inputs for the next attack will be taken
@export var combo_timer_leniency = .2 # how much time you get once the animnation is over to input another combo
@export var combo_end_cooldown = .2

@export_group("")
@export var all_attack_resources: Array[MELEE_ATTACK]

var in_loop = false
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
		
		var anim_name: String = attack_res.animation_name
		var time_stamp = NetworkAutoload.get_network_time()
		var attack_res_index: int = all_attack_resources.find(attack_res)
		
		MpLogger.print_info("MELEE_MODULE: Initating attack in combo: (" + str(combo_index) + "), Animation Name: (" + anim_name + ")")
		
		remote_attack_set_up.rpc(attack_res_index, time_stamp)
		
		
		play_anim(anim_name)
		set_up_timers()
		disable_all_hitboxs()
		initlize_hit_boxs(attack_res)
		
		await anim_ref.animation_finished
		if next_attack_pressed == false && combo_timer.is_stopped() == false:
			await combo_timer.timeout # this emmited early when input for combo
	
	# maybe add delay/cooldown for combo end here
	# and ability to continue loop
	exit_loop()
			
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
func remote_attack_set_up(attack_res_index: int, time_stamp):
	var attack_res = all_attack_resources[attack_res_index]
	var anim_name: String = attack_res.animation_name
	
	play_anim(anim_name, time_stamp)		
	disable_all_hitboxs()
	initlize_hit_boxs(attack_res)

func play_anim(anim_name: String, time_stamp: float = -1):
	# use timestamp to skip forward in animation if remote
	# if local just ignore the -1
	anim_ref.play(anim_name)
	
func set_up_timers():
	await get_tree().process_frame
	var anim_length = anim_ref.current_animation_length
	
	cooldown_timer.wait_time = anim_length * cooldown_percent
	combo_timer.wait_time = anim_length + combo_timer_leniency
	
	cooldown_timer.start()
	combo_timer.start()
	
func initlize_hit_boxs(attack_res: MELEE_ATTACK):
	for hitbox: GENERIC_AREA_DAMAGE_COLL in all_hitboxs:
		var hit_box_stats: Dictionary = {
			"OWNER_PID": gun_parent.owner_stats["PID"],
			"PUSH_BACK": attack_res.push_back_power, # add the melee push back power from module
			"PUSH_BACK_LENGTH": attack_res.push_back_length, # add the melee push back power from module
			"DAMAGE": attack_res.damage,
		}
		
		# probally should just make these stats a dictionay so I can
		# more easily add more stats
		
		hitbox.initilze_area_damage_coll(hit_box_stats)
		
func disable_all_hitboxs():
	for hitbox in all_hitboxs:
		hitbox.monitoring = false
		
func exit_loop():
	# maybe add delay or sum
	disable_all_hitboxs()
	cooldown_timer.stop()
	combo_timer.stop()
	in_loop = false
	

# ==== Helper Functions For Animator To Use =====

#func bounce_player(): # ill figure out later
	#if 
