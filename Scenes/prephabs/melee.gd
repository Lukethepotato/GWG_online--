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

@export var hitbox: GENERIC_AREA_DAMAGE_COLL

@export_group("Settings")
@export var cooldown_percent = .75 # how much of the animation you have to wait before your inputs for the next attack will be taken
@export var combo_timer_leniency = .2 # how much time you get once the animnation is over to input another combo
@export var combo_end_cooldown = .2
@export var clash_pushback_mult = 75
@export var non_governed_sfx_mult = .5

@export_group("")

# signals
signal hitboxs_enabled(hitbox_dam: int, hitbox_UID: int)

var in_loop = false
var in_attack = false
# goes up every time a combo starts or ends, so a cancelled attack() still stuck on an await knows to quit
var combo_ID: int = 0
var current_attack_stats: Dictionary = {}
var next_attack_pressed = false # if pressed at right time to continue combo

# the intail UID for the current attack in the combo
var inital_attack_UID: int = -1
# the number of times the hit box has turned on for this attack in the combo
var attack_count: int = 0

func _ready() -> void:
	disable_all_hitboxs()
	
	module_ref.stats_set.connect(on_stats_set)
	GameAutoload.player_damaged.connect(on_player_damaged)
	

# called network wide
func on_stats_set():
	in_loop = false
	# play your weapons idle
	
# called localy
func attack():
	in_loop = true
	combo_ID += 1
	var my_combo_ID = combo_ID
	var combo_array = module_ref.one_for_all_stats["COMBO_ARRAY"]
	for combo_index in range(0, combo_array.size()):
		
		if combo_index != 0 && next_attack_pressed == false:
			exit_loop()
			return
			
		next_attack_pressed = false
		
		var attack_res: MELEE_ATTACK = combo_array[combo_index]
		
		var attack_stats: Dictionary = attack_res.stats # STOP USING THIS INSTEAD OF COMBINED STATS, thats why it doesnt work
		var combined_stats = attack_stats.duplicate(true)
		stat_getter.add_stats_by_key_search(combined_stats, module_ref.stats)
		# this turns "combined_stats" into the combination of attack stats
		# and the guns stats]
		current_attack_stats = combined_stats
		
		var anim_name: String = attack_res.animation_name
		var time_stamp = NetworkAutoload.get_network_time()
		
		MpLogger.print_info("MELEE_MODULE: Initating attack in combo: (" + str(combo_index) + "), Animation Name: (" + anim_name + ")")
		
		inital_attack_UID = time_stamp
		
		remote_attack_set_up.rpc(combined_stats, anim_name, time_stamp)
		
		in_attack = true
		play_anim(anim_name, combined_stats)
		set_up_timers()
		disable_all_hitboxs()
		#initlize_hit_boxs(combined_stats, attack_UID) done when hitbox enabled
		apply_temp_health(anim_name, combined_stats, -1)
		
		
		await anim_ref.animation_finished
		if my_combo_ID != combo_ID:
			return # this combo got cancelled (fell, died, etc)
		in_attack = false
		# might have problem here cuz current attack is not null here
		if next_attack_pressed == false && combo_timer.is_stopped() == false:
			await combo_timer.timeout # this emmited early when input for combo
			if my_combo_ID != combo_ID:
				return
	
	
	# maybe add delay/cooldown for combo end here
	# and ability to continue loop
		
	exit_loop()
	
func _process(delta: float) -> void:
	handle_inputs()
	copy_gun_flip()

func copy_gun_flip():
	if $"../../Animated_gun_sprite".flip_h:
		hitbox.scale.x = -abs(hitbox.scale.x)
	else:
		hitbox.scale.x = abs(hitbox.scale.x)

# Copy flip_v
	if $"../../Animated_gun_sprite" .flip_v:
		hitbox.scale.y = -abs(hitbox.scale.y)
	else:
		hitbox.scale.y = abs(hitbox.scale.y)
			
func handle_inputs():
	if in_loop == false:
		return
		
	#if gun_parent.owner_ref.fall_control.falling:
		#return
	
	combo_input_detection()
		
func combo_input_detection():
	if next_attack_pressed:
		return
	
	if Input.is_action_pressed("fire") || (Input.is_action_pressed("alt fire") && module_ref.one_for_all_stats["GUN_TYPE"] != $"..".TYPES_OF_GUNS.MELEE):
		if cooldown_timer.is_stopped() && combo_timer.is_stopped() == false:
			
			# has to be set before the emit, attack() resumes right when it emits
			next_attack_pressed = true
			combo_timer.timeout.emit()
	

@rpc("any_peer","reliable","call_remote")	
func remote_attack_set_up(attack_stats,anim_name, time_stamp):
	inital_attack_UID = time_stamp
	current_attack_stats = attack_stats
	
	disable_all_hitboxs()
	play_anim(anim_name, attack_stats, time_stamp)		
	apply_temp_health(anim_name, attack_stats, time_stamp)
	
func play_anim(anim_name: String, attack_stats: Dictionary, time_stamp: float = -1):
	attack_count = 0
	
	var anim_spd = attack_stats["ATTACK_SPEED"]
	var anim_lib = module_ref.one_for_all_stats["GUN_NAME"]
	if module_ref.one_for_all_stats["GUN_TYPE"] == $"..".TYPES_OF_GUNS.MELEE:
		anim_ref.play(anim_lib + "/" + anim_name, -1, anim_spd)
	else:
		# do it like this for Punch
		anim_ref.play(anim_name, -1, anim_spd)
	
	# If timestamp is provided (not -1), it means this is from a remote player
	if time_stamp != -1:
		var current_time = NetworkAutoload.get_network_time()
		var time_diff_ms = current_time - time_stamp  # In milliseconds
		var time_diff = time_diff_ms / 1000.0  # Convert to seconds
		
		# Only fast-forward if there's a positive time difference
		if time_diff > 0:
			return
			MPLogger.print_info("MELEE MODULE: rolling back animation, recieved (" + str(time_diff)+") secs late")
			# Calculate how much animation time needs to pass at normal speed
			var anim_time_to_catch_up = time_diff * anim_spd
			
			# Set super fast speed to catch up
			var fast_forward_multiplier = 1000.0
			anim_ref.speed_scale = fast_forward_multiplier * anim_spd
			
			# Wait for the real-world time needed to advance that much animation time
			await get_tree().create_timer(anim_time_to_catch_up / fast_forward_multiplier, false).timeout
			# Restore to the attack speed
			anim_ref.speed_scale = anim_spd
		

func apply_temp_health(anim_name: String, attack_stats: Dictionary, time_stamp = -1):
	var _anim_name = anim_name
	var anim_lib = module_ref.one_for_all_stats["GUN_NAME"]
	
	if module_ref.one_for_all_stats["GUN_TYPE"] == $"..".TYPES_OF_GUNS.MELEE:
		_anim_name = anim_lib + "/" + anim_name
		
	var animation_length: float = (anim_ref.get_animation(_anim_name).get_length() / attack_stats["ATTACK_SPEED"])
	
	if time_stamp != -1:
		var current_time = NetworkAutoload.get_network_time()
		var time_diff_ms = current_time - time_stamp  # In milliseconds
		var time_diff = time_diff_ms / 1000.0  # Convert to seconds
		
		animation_length -= time_diff
	
	var player: PLAYER = gun_parent.owner_ref
	var health_node: Health = player.health_node
	
	print("melee temp healyth = " + str(attack_stats["MELEE_TEMP_HEALTH"]))
	health_node.change_health(player.stats["ID"], attack_stats["MELEE_TEMP_HEALTH"], "", Health.HealType.TEMP, animation_length, -1, false)
	
	
		
	
	
func set_up_timers():
	await get_tree().process_frame
	var anim_length = anim_ref.current_animation_length
	
	cooldown_timer.wait_time = anim_length * cooldown_percent
	combo_timer.wait_time = anim_length + combo_timer_leniency
	
	cooldown_timer.start()
	combo_timer.start()
	
func initlize_hit_boxs(attack_stats: Dictionary, attack_UID):
	var new_attack_stats = attack_stats.duplicate()
	new_attack_stats["OWNER_ID"] = gun_parent.owner_stats["ID"]  # need this for health persucutor
	hitbox.initilze_area_damage_coll(new_attack_stats, "MELEE", attack_UID)
		
func disable_all_hitboxs():
	#if gun_parent.owner_stats["ID"] != multiplayer.get_unique_id():
		#return
		
	hitbox.set_enable(false)
		#MPLogger.print_info("MELEE_MOD: hitbox disabled")

func enable_all_hitboxs():
	#if gun_parent.owner_stats["ID"] != multiplayer.get_unique_id():
		#return
	
	var attack_UID = inital_attack_UID + attack_count
	attack_count += 1
	
	initlize_hit_boxs(current_attack_stats, attack_UID)
	
	var attack_dam = current_attack_stats.get("DAMAGE" , 0)
	hitboxs_enabled.emit(attack_dam, hitbox.stats["UID"])
	hitbox.set_enable(true)
		#MPLogger.print_info("MELEE_MOD: hitbox enabled")
		
func play_sound_effect(sound_effect: SoundEffect):
	var volume_mult = 1
	if gun_parent.owner_stats["ID"] != multiplayer.get_unique_id():
		volume_mult = non_governed_sfx_mult
		
	AudioParent.SFX_man.create_2d_audio_at_location($"../..".global_position, sound_effect.type, 0 , volume_mult)
	MpLogger.print_info("MELEE_MOD: sfx play")
	
func exit_loop():
	combo_ID += 1
	var anim_lib = module_ref.one_for_all_stats["GUN_NAME"]
	var idle_name = anim_lib + "/idle"
	
	if anim_ref.current_animation != idle_name:
		anim_ref.stop()
	# maybe add delay or sum
	current_attack_stats.clear()
	disable_all_hitboxs()
	cooldown_timer.stop()
	combo_timer.stop()
	in_loop = false
	in_attack = false
	
# ==== MELEE ON MELEE STRATEGY MAXING ====

func on_player_damaged(ID: int, damage: int, collision_key: String = ""):
	if ID == gun_parent.owner_stats["ID"]:
		pass
		
		# thought wasnt super fun, just screwed over sword players
		#if gun_parent.owner_ref.stats["TEMP_HEALTH"] <= 0 && collision_key == "MELEE" && hitbox.enabled == false:
			#on_break()

# when some one attacks you mid wind up it interupts your combo
func on_break():
	MpLogger.print_info("MELEE: player: " + gun_parent.owner_ref.steam_stats["NAME"] +" has been broken")
	exit_loop()
	
func _on_hitbox_entered_area(area: Area2D) -> void:
	var collision_key = area.get("collision_key")
	if collision_key == null:
		return
		
	var col_stats = area.stats
		
	match collision_key:
		"MELEE":
			pass
			#on_clash(area.global_position, col_stats, area)

func on_clash(clash_pos: Vector2, col_stats, clasher_hitbox: GENERIC_AREA_DAMAGE_COLL):
	clasher_hitbox.set_enable(false)
	disable_all_hitboxs()
	var player_ref: PLAYER = gun_parent.owner_ref
	var bounce_ref: BOUNCE_CONTROLL = player_ref.bounce_ref
	
	var bounce_power = col_stats["DAMAGE"] * clash_pushback_mult
	
	bounce_ref.bounce_away_from(clash_pos, bounce_power)
	exit_loop()
		

# ==== Helper Functions For Animator To Use =====

func flash_all_hitboxs_on():
	#if gun_parent.owner_stats["ID"] == multiplayer.get_unique_id():
		#return
		# dont want to damage self
	enable_all_hitboxs()
	await get_tree().process_frame
	disable_all_hitboxs()
	
	# can also use enable && and disable all hitboxs
	
func bounce_player():
	if gun_parent.owner_stats["ID"] != multiplayer.get_unique_id():
		return
	# bounces shared over net just through player velocity function 
		
	var attack_stats = current_attack_stats
	var bounce_ref: BOUNCE_CONTROLL = gun_parent.owner_ref.bounce_ref
	var direction = gun_parent.rotation
	
	var power = (attack_stats["BOUNCE_POWER"] * module_ref.stats["MELEE_BOUNCE_MULT"]) * anim_ref.speed_scale
	var length = (attack_stats["BOUNCE_LENGTH"] * module_ref.stats["MELEE_BOUNCE_MULT"]) / anim_ref.speed_scale
	
	if attack_stats["USE_ANIM_LENGTH"]:
		var remaining_time = anim_ref.current_animation_length - anim_ref.current_animation_position
		length = remaining_time
		
	bounce_ref.bounce(power, direction,gun_parent.owner_stats["ID"],length )
	
