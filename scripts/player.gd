extends CharacterBody2D
class_name PLAYER

@export_group("Refrences")
@export var phantom_cam_ref:PhantomCamera2D
@export var bounce_ref: BOUNCE_CONTROLL
@export var passive_perk_container: PASSIVE_PERK_CONTAINER
@export var health_node: Health
@export var fall_control: FALL_CONTROL
var emote_wheel_ref: RadialMenu = null

@export_group("Packed Scenes")
@export var dead_player_ghost: PackedScene
@export var emote_wheel: PackedScene

@export_group("Settings")
#difrent speed values
@export var roll_speed: float = 100
#these meant to be const
@export var ROLL_ACCELERATION_TIME = .3 # Time to reach max speed
@export var ROLL_DECELERATION_TIME = .1   # Time to slow down to 0
# NEW: Movement feel improvements
@export var acceleration: float = 2000.0  # How fast you reach max speed
@export var friction: float = 1500.0  # How fast you stop
@export var strafe_multiplier: float = 0.85  # Slightly slower diagonal movement for balance
@export var explo_wait_time = .1
@export var original_wall_min_slide_angle = 15.0  # Or whatever your default is

@export var emote_wheel_offset: Vector2
@export var can_emote_states: Array[AnimationState]

@export var physics_settings: Dictionary = {
	"WEIGHT": 0.0
}

# STATS: 
#stat getter gets the values to SET to on round start
@export var stats: Dictionary = {
	"ID" : 0,
	"TEMP_HEALTH": 0,
	"HEALTH": 8.0, #changed from health node #eventually when make vampire bullets need make half hearts and round to .5
	"SPEED": 300, #current speed applied to player
	"LIVES": 1,
	"DEAD": false,
	"ROLL_COOLDOWN" : .5,
	"ROLL_SPEED_MULT": 1,
	}
	
@export_group("Fall Prevention Settings")
@export var run_edge_lookahead: float = 12.0 # how far close a player has to be from an edge to make them stop
@export var roll_whiff_lookahead: float = 10.0 # how far the players position can adjust in both ways to help when you miss a roll
	
var object_id = -1
var is_player = true
# need to remove these from idviual modules and just
# acsess them here

var OFA_stats: Dictionary = {}
	
var second_hand_stats: Dictionary = {}

var defense: Dictionary = {}

@export_group("")
	
@export var steam_stats: Dictionary = {
	"NAME": "",
	"PROFILE": null
}

var game_stats: Dictionary = {
	"DEATHS": 0,
	"KILLS": 0,
	"DAMAGE_DONE": 0,
	#"GAMES_WON": 0 #held in team stats
}
	

# input storing:
var input_vector: Vector2 = Vector2.ZERO
var last_faced_direction : Vector2
# should only be changed in enable player
var input_enabled = true

# Gun:
var gun_refrence: GUN

# animation related:
enum AnimationState {
	IDLE,
	RUNNING,
	ROLLING,
	FALLING,
	EMOTE,
}

var current_state: AnimationState = AnimationState.IDLE
var last_state: AnimationState = AnimationState.IDLE
var current_animation_set: String = "BASIC" # Animation sets for different player states (normal, powered up, etc.)
var current_animation: String

var base_z_index = 1
var roll_z_index = 5

# roll_stuff:
enum ROLL_STATE {NOT_IN_ROLL, SAFE_ROLL, UNSAFE_ROLL}
@export var active_roll_state: ROLL_STATE = ROLL_STATE.NOT_IN_ROLL # needs to be export for anim man
var current_roll_speed: float = 0.0
var roll_tween: Tween
var can_roll = true

# signals:
signal emote_ended
signal animation_changed
signal died

# data syncing
var peers_ready_for_sync: Array[int]

# team related: 
var team_key_refrence: int = -1

# snapshot sending
var send_timer := 0.0
const SEND_RATE := 1.0 / 25.0   # 25 times a second
var last_snapshot: Dictionary = {
	#"ID": -1,
	#"GLOBAL_POSITION": Vector2.ZERO,
	#"VELOCITY": Vector2.ZERO,
	#"MOUSE_POS": Vector2.ZERO,
	#"ANIM_ID": -1,
	#"TIME_STAMP": -1.0,
} # all commented out so can check if empty in process

# misc:
var position_tween: Tween
var UIDS_health_effected: Array[int] #counted localy
var ready_to_sync: bool = false


func _ready() -> void:
	RpcNodeGuard.notify_node_ready(self)
	
	$MultiplayerSynchronizer.set_process_mode(Node.PROCESS_MODE_DISABLED)
	push_warning("player: " + name + "spawned")
	stats["ID"] = int(str(name))
	health_node.object_id = stats["ID"]
	object_id = stats["ID"]
	is_player = true
	
	add_to_group("player_nodes")
	#animation_tree.animation_started.connect(sync_remote_puppet_animation.rpc)
	#state_machine.changed
	#if !is_multiplayer_authority()s:
	reset_stats()
	GameAutoload.alive_players.append(self)
	GameAutoload.player_died.connect(on_player_died)
	
	
	GameAutoload.new_round.connect(on_new_round)
	GameAutoload.round_end.connect(on_round_end)
	GameAutoload.game_state_changed.connect(on_synced_game_state_change)
	GameAutoload.rematch_initiated.connect(on_rematch_initiated)
	GameAutoload.spawn_points_set.connect(on_player_placed_at_spawn)
	NetworkAutoload.final_data_sync.connect(final_data_sync)
	
	change_gun(get_multiplayer_authority(),preload("res://Scenes/prephabs/Gun.tscn"))
	#return
	MPLogger.print_info("PLAYER: player: " + name + ", _ready() settings confingured")
	
	# confirms that is a puppet player
	if stats["ID"] != multiplayer.get_unique_id():
		if PersonalAutoload.is_network_data_synced == false:
			await PersonalAutoload.network_data_synced
		
		_sync_puppet_data()
		
		
	elif stats["ID"] == multiplayer.get_unique_id():
		PersonalAutoload.governed_player = self
		#NetworkAutoload.peer_connected.connect(_on_remote_puppet_ready_to_sync)
		_set_steam_stats()	
		
		animation_changed.connect(sync_remote_puppet_animation.rpc)
	
		MPLogger.set_multiplayer_id(stats["ID"])
		MPLogger.set_multiplayer_username(steam_stats["NAME"])
	
		MPLogger.print_info("PLAYER: player spawned with multiplayer ID: " + name)
		
		# waiting for this players counterpart to be spawned on all the others
		# devices before you send the data
		
		MpLogger.print_info("PLAYER: Sending local steam stats..., steam_stats: " + str(steam_stats))
		
		var rpc_sent = false
		send_stats_on_join.rpc(stats["ID"], steam_stats, stats, team_key_refrence)
	
# Due to their often being problems with players joining after you not seeing their correct team
# this sends their data to the prexisting peers puppets
@rpc("call_remote", "any_peer", "reliable")
func send_stats_on_join(ID: int, _steam_stats: Dictionary, _stats: Dictionary, _team_key: int):
	if stats["ID"] != ID: 
		return
	MpLogger.print_info("PLAYER: received data from: " + _steam_stats["NAME"])
	MpLogger.print_info("PLAYER: data = steam_stats: " + str(_steam_stats) + ", stats: " + str(_stats) + ", team_key: "+ str(_team_key))
	
	team_key_refrence = _team_key
	stats = _stats
	steam_stats = _steam_stats
	
	PersonalAutoload.player_data_synced.emit(_stats["ID"])
	
# Called after network data synced on this computers PUPPET players
func _sync_puppet_data():
	MpLogger.print_info("PLAYER: Attempting to sync puppet of peer: " + str(stats["ID"]) +"...")
	var player_data = NetworkAutoload.player_data_bank.get(str(stats["ID"]))
	if player_data == null:
		# if peer just joined and their puppet spawned this will flag
		# need to stop this from being called in that case since they have no data to sync
		# since they make their data up after joining
		MpLogger.print_error("PLAYER: Data for puppet of peer: " + str(stats["ID"]) +", not found in player_data_bank")
		return
	
	stats = player_data["STATS"]
	steam_stats = player_data["STEAM_STATS"]
	team_key_refrence = player_data["TEAM_KEY"]

	PersonalAutoload.player_data_synced.emit(stats["ID"])
	
# for when right before game starts, sever sends all players data to make sure their all sync to one another
# team stats not neccary here, (maybe usfull for mid game joiners)
func final_data_sync(all_player_data: Dictionary, team_stats: Dictionary):
	var PID: int = stats["ID"]
	var player_data: Dictionary = all_player_data.get(str(PID))
	
	if player_data == null:
		MpLogger.print_error("PLAYER (ERROR): Final data sync failed to find peer: " + str(PID)+ "'s data, in all_player_data")
		return
	
	steam_stats = player_data["STEAM_STATS"]
	stats = player_data["STATS"]
	team_key_refrence = player_data["TEAM_KEY"]
	
		
#network wide cuz steam stats on multiplayeer syncronizer
func _set_steam_stats():
	match  NetworkAutoload.active_network_type:
		NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
			steam_stats["NAME"] = Steam.getPersonaName()
			steam_stats["PROFILE"] = Steam.AVATAR_MEDIUM
			
		NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET:
			steam_stats["NAME"] = str(stats["ID"])
			steam_stats["PROFILE"] = null
			
@rpc("any_peer","call_local","reliable")
func _change_team(ID: int, team_changed_to: int):
	if stats["ID"] == ID:
		team_key_refrence = get_team_key_ref_manual()
		if team_key_refrence !=-1:
			get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_IDS"].erase(stats["ID"])
		team_key_refrence = team_changed_to
		get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_IDS"].append(stats["ID"])
		GameAutoload.player_changed_team.emit()
		

# if theirs multiple it will return last one	
func get_team_key_ref_manual() -> int:
	var bsf = -1
	var team_index: int = 0
	for team in GameAutoload.game_tree_node.teams:
		team_index = GameAutoload.game_tree_node.teams.find(team)
		
		var player_ids: Array = team["TEAM_PLAYERS_IDS"]
		
		for ID in player_ids:
			if ID == stats["ID"]:
				bsf = team_index
				
	return bsf
		

@rpc("any_peer")
func sync_remote_puppet_animation():
	if $AnimationPlayer.current_animation != "":
		$AnimationPlayer.play($AnimationPlayer.current_animation)
	

@warning_ignore("unused_parameter")
func on_synced_game_state_change(new_game_state: int, old_game_state: int):
	match new_game_state:
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY:
			process_mode = Node.PROCESS_MODE_DISABLED
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.PRE_GAME:
			_enable_player(false, true, true, true, true, false)
			process_mode = Node.PROCESS_MODE_INHERIT
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME:
			$AnimatedSprite2D.material = $AnimatedSprite2D.material.duplicate()
			$"Outline sprite".material = $"Outline sprite".material.duplicate()
			$"Outline sprite".material.set_shader_parameter("outline_color", get_tree().current_scene.teams[team_key_refrence]["TEAM_COLOR"])
			process_mode = Node.PROCESS_MODE_INHERIT
			#stats["HEALTH"]
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.END_SCREEN:
			process_mode = Node.PROCESS_MODE_DISABLED
			
	
func _update_game_state():
	match GameAutoload.game_tree_node.active_game_sate:
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY:
			process_mode = Node.PROCESS_MODE_DISABLED
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME:
			pass

func _physics_process(delta: float) -> void:
	move_and_slide()
	if stats["ID"] != multiplayer.get_unique_id():
		return
	update_velocity(delta)
	
	send_timer += delta
	if send_timer >= SEND_RATE:
		send_timer -= SEND_RATE
		
		var mouse_pos = PersonalAutoload.get_aim_position(global_position, get_global_mouse_position())
		var anim_id = GameAutoload.anim_name_to_int($AnimationPlayer, $AnimationPlayer.current_animation)
		var time_stamp = NetworkAutoload.get_network_time()
		
		send_snapshot_to_puppet.rpc(stats["ID"], global_position, velocity, mouse_pos, anim_id, time_stamp)
	

func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() == false:
		return
	
	if stats["ID"] == multiplayer.get_unique_id():
		update_animation_parameters()
		_detect_inputs()
		_update_game_state()
	
	else:
		# put it here so can smoothly interpolate to last location in the snapshot
		if last_snapshot.is_empty() == false:
			puppet_position_update(last_snapshot["ID"], last_snapshot["GLOBAL_POSITION"], last_snapshot["VELOCITY"], last_snapshot["TIME_STAMP"]) # put into process so can interpalte every frame
	
# governed player sends all data at once to puppets (20-30 times a frame)
# this function handles the receiving of that data
@rpc("any_peer", "call_remote", "unreliable")
func send_snapshot_to_puppet(ID: int, global_position: Vector2, velocity:Vector2, remote_mouse_pos: Vector2, anim_id: int, time_stamp: float):
	last_snapshot["ID"] = ID
	last_snapshot["GLOBAL_POSITION"] = global_position
	last_snapshot["VELOCITY"] = velocity
	last_snapshot["MOUSE_POS"] = remote_mouse_pos
	last_snapshot["ANIM_ID"] = anim_id
	last_snapshot["TIME_STAMP"] = time_stamp
	
	#puppet_position_update(ID, global_position, velocity, time_stamp) # put into process so can interpalte every frame
	gun_refrence.remote_mouse_pos = remote_mouse_pos
	puppet_anim_update(anim_id)
	
func _detect_inputs():
	if input_enabled == false:
		return
		
	# might wanna make this a match statment
	if current_state == AnimationState.EMOTE:
		if input_vector.length() != 0 or Input.is_action_just_pressed("roll"):
			emote_ended.emit()
			return
	
	if Input.is_action_just_pressed("roll"):
		start_roll(stats["ID"])	
		#print("m,opme")
		#$AnimationTree.set("parameters/conditions/roll", true)	
		#active_roll_state = GameAutoload.ROLL_STATE.SAFE_ROLL
	if Input.is_action_just_pressed("debug but 1"):
		_on_debug_1_pressed.rpc(stats["ID"])
		
	if Input.is_action_just_pressed("emote"):
		open_emote_menu()
		
	if Input.is_action_just_released("emote"):
		close_emote_menu()
				
	
	# get_vector uses a round deadzone, so the left stick can move at any angle
	if PersonalAutoload.using_gamepad == false:
		input_vector = Input.get_vector("left", "right", "up", "down").normalized()
	else:
		input_vector = Input.get_vector("left", "right", "up", "down") # normalized can mess up the controllers stick value

#called remotly from victim PC to be run only on shooter PC
@rpc("any_peer", "call_remote", "reliable")
func _im_shot_request(victim_stats: Dictionary,bullet_stats: Dictionary, bullet_pos: Vector2):
	if stats["ID"] == victim_stats["ID"]:
		#checking that this player on this device was not infact shot by this bullet yet
		if UIDS_health_effected.find(bullet_stats["UID"]) == -1:
			PersonalAutoload.you_shot_player.emit(stats["ID"], bullet_stats["DAMAGE"],bullet_stats["SPEED"], bullet_pos)

	
@rpc("any_peer","call_local","reliable")
func _on_shot(victim_ID: int, bullet_stats, bullet_pos): 
	if stats["ID"] == victim_ID:
		MPLogger.print_player_info(multiplayer.get_unique_id(), "PLAYER: "+ name + " was shot", true)
		health_node.change_health(  bullet_stats["OWNER_ID"],  bullet_stats["DAMAGE"], "BULLET",  Health.HealType.NONE, -1 , bullet_stats["UID"])
		
		GameAutoload.player_shot.emit(stats["ID"], bullet_stats["OWNER_ID"],bullet_stats["DAMAGE"], bullet_stats["SPEED"], bullet_pos)
		if victim_ID == multiplayer.get_unique_id():
			PersonalAutoload.your_player_shot.emit(bullet_stats["DAMAGE"], bullet_pos)
		
	var bullet = GameAutoload.get_object_from_UID(bullet_stats["UID"])
			
	if bullet != null:
		bullet._destroy_bullet("PLAYER")
		
#@rpc("any_peer","call_local","reliable")
#@warning_ignore("unused_parameter")
#func _on_exploded(victim_ID: int, explosion_stats, player_pos):	
	#if stats["ID"] != victim_ID:
		#return
		#
	#var owner_ID = explosion_stats["OWNER_ID"]
	#var damage = explosion_stats["DAMAGE"]
	#health_node.change_health(victim_ID, owner_ID, damage, "EXPLOSION", false)
	

	
# dont need to be rpc because animations are already shared across net
# and collisions are detected already on player (actually maybe problem with melee)	
func start_roll(ID: int):
	if stats["ID"] != ID || can_roll == false || gun_refrence.get_node("Gun Module/MELEE").in_attack:
		return
		
	if !input_vector:
		return
		
	current_state = AnimationState.ROLLING
	
	# Kill any existing tween
	if roll_tween:
		roll_tween.kill()
	
	# Create new tween for roll speed
	roll_tween = create_tween()
	
	# Determine target speed based on roll state
	var target_speed = roll_speed
	
	# Get roll animation duration
	var animation_sets = OFA_stats["ANIMATION_SETS"].duplicate()
	var direction_key = GameAutoload.get_direction_key(last_faced_direction)
	var roll_anim
	
	if direction_key != "IDLE":
		roll_anim = animation_sets["ROLL"][direction_key]
	else:
		return
		
	
	if roll_anim:
		$AnimationPlayer.play(roll_anim, -1, stats["ROLL_ANIM_SPD"])
		current_animation = roll_anim
		
		# Get animation length for timing
		var anim_length = $AnimationPlayer.get_animation(roll_anim).length
		
		var decel_time = ROLL_DECELERATION_TIME * stats["ROLL_DECEL_MULT"]
		var hold_time = max(0, anim_length - ROLL_ACCELERATION_TIME - decel_time)
		
		# Predict where the roll lands, using when the animation REALLY ends (end_roll cuts speed to 0 there)
		var roll_time = anim_length / stats["ROLL_ANIM_SPD"]
		
		# Tween speed up
		roll_tween.tween_property(self, "current_roll_speed", target_speed, ROLL_ACCELERATION_TIME)
		
		# Hold at max speed
		if hold_time > 0:
			roll_tween.tween_interval(hold_time)
		
		# Tween speed down
		roll_tween.tween_property(self, "current_roll_speed", 0.0, decel_time)
	else:
		return
	
	gun_refrence.disable_weapon.rpc(false)
	can_roll = false
	
	MPLogger.print_info("PLAYER: roll begun")
	#var roll_length = GameAutoload.create_timer($AnimationPlayer.get_animation(roll_anim).length, true)
	#await roll_length.timeout
	z_index = roll_z_index
	await $AnimationPlayer.animation_finished
	
	end_roll()

func end_roll():
	z_index = base_z_index
	MPLogger.print_info("PLAYER: roll end")
	# Ensure speed is reset
	current_roll_speed = 0.0
	
	if roll_tween:
		roll_tween.kill()
	
	if input_vector.length() > 0:
		change_anim_state(AnimationState.RUNNING)
	else:
		change_anim_state(AnimationState.IDLE)
	
	gun_refrence.enable_gun.rpc()
	var roll_cooldown = GameAutoload.create_timer(stats["ROLL_COOLDOWN"],true)
	await roll_cooldown.timeout
	can_roll = true

#func _set_blend_positions():
	#$AnimationTree.set("parameters/run/blend_position", velocity.normalized())
	#$AnimationTree.set("parameters/roll/blend_position", last_faced_direction.normalized())
	
# handle all velocity for player
func update_velocity(delta):
	var game_state = GameAutoload.game_tree_node.active_game_sate
	var velocity_set: Vector2
	
	update_min_slide_angle()
	match current_state:
		AnimationState.ROLLING:
			velocity_set = (last_faced_direction * current_roll_speed) * stats["ROLL_SPEED_MULT"]
		
		AnimationState.RUNNING:	
			
			if input_vector.length() == 0:
				change_anim_state(AnimationState.IDLE)
					
			
				
			# IMPROVED: Smooth acceleration instead of instant speed
			var target_velocity = input_vector * stats["SPEED"]
				
			# Apply strafe penalty for diagonal movement (bullet hell feel)
			if abs(input_vector.x) > 0.1 and abs(input_vector.y) > 0.1:
				target_velocity *= strafe_multiplier
			
			var axes := fall_control._safe_axes(input_vector, global_position, run_edge_lookahead)
			target_velocity *= axes                     # drop the blocked direction from where you're heading
			velocity_set = velocity.move_toward(target_velocity, acceleration * delta)
			velocity_set *= axes                        # also kill leftover speed on that axis, so you stop hard like at a wall

			last_faced_direction = input_vector
				
		
		AnimationState.IDLE:
		
			z_index = base_z_index
			if input_vector.length() > 0:
				change_anim_state(AnimationState.RUNNING)
			
			# IMPROVED: Friction for smooth stopping
			velocity_set = velocity.move_toward(Vector2.ZERO, friction * delta)
		AnimationState.FALLING:
			pass
			
	if $"Bounce Control".bounce_velocity.length() > 0.01:
		velocity_set += $"Bounce Control".bounce_velocity
	velocity = velocity_set
	
func update_min_slide_angle():
	
	set_wall_min_slide_angle(deg_to_rad(1))

	## Check what we collided with
	#for i in range(get_slide_collision_count()):
		#var collision = get_slide_collision(i)
		#if collision.get_collider() is CharacterBody2D:  # Hit another player
			## Increase angle so players DON'T slide past each other
			#motion_mode = MOTION_MODE_FLOATING  # Optional: treat like obstacle
			#wall_min_slide_angle = deg_to_rad(5)  # Max angle = no sliding
		#else:  # Hit a wall
			## Normal sliding on walls
			#wall_min_slide_angle = deg_to_rad(original_wall_min_slide_angle)
	#
	if bounce_ref.in_bounce && bounce_ref.bounce_owner != stats["ID"]:
		wall_min_slide_angle = deg_to_rad(180)
		
# called from snapshot (only on puppets)
func puppet_position_update(ID: int, position: Vector2, velocity_received: Vector2, time_stamp: float):
	if stats["ID"] != ID:
		return
	
	# Calculate latency and apply rollback
	var current_time = NetworkAutoload.get_network_time()
	var time_elapsed_ms = current_time - time_stamp
	var time_elapsed_sec = time_elapsed_ms / 1000.0
	
	# Calculate predicted position using physics simulation
	var predicted_position = position
	if time_elapsed_ms > 30 and velocity_received.length() > 0.1:
		# Use physics to predict position (respects collisions)
		predicted_position = _predict_position_with_physics(position, velocity_received, time_elapsed_sec)
		
		var rollback_distance = position.distance_to(predicted_position)
		#MPLogger.print_info("PLAYER: Rollback - latency: %d ms, corrected: %.1f units" % [time_elapsed_ms, rollback_distance])
	
	# Calculate distance to predicted position
	var distance_to_target = global_position.distance_to(predicted_position)
	
	# Interpolate speed based on distance
	var lerp_speed = 0.3  # Base interpolation speed
	
	if distance_to_target > 150.0:
		# Large desync - snap immediately
		global_position = predicted_position
		velocity = velocity_received
	elif distance_to_target > 30.0:
		# Medium desync - faster interpolation
		lerp_speed = 0.5
		global_position = global_position.lerp(predicted_position, lerp_speed)
		velocity = velocity_received
	elif distance_to_target > 10.0:
		# Small desync - smooth interpolation
		global_position = global_position.lerp(predicted_position, lerp_speed)
		velocity = velocity_received
	else:
		# Very close - just use received velocity
		velocity = velocity_received
	
	# Update input_vector and last_faced_direction for animation system
	if velocity.length() > 0.1:
		input_vector = velocity.normalized()
		last_faced_direction = velocity.normalized()


# Physics-based position prediction that respects collisions
func _predict_position_with_physics(start_pos: Vector2, vel: Vector2, delta_time: float) -> Vector2:
	# Store current state
	var original_position = global_position
	var original_velocity = velocity
	
	# Temporarily set position and velocity for physics query
	global_position = start_pos
	velocity = vel
	
	# Simulate physics movement using move_and_collide or move_and_slide
	# depending on what your player uses
	var motion = velocity * delta_time
	
	# Option 1: If using CharacterBody2D with move_and_slide
		# Simulate the movement
	var collision = move_and_collide(motion, true)  # test_only = true
	if collision:
			# Hit a wall, return collision point
		var result = start_pos + collision.get_travel()
			# Restore original state
		global_position = original_position
		velocity = original_velocity
		return result
	else:
			# No collision, return predicted position
		var result = start_pos + motion
		# Restore original state
		global_position = original_position
		velocity = original_velocity
		return result
#this called on puppets as well
func update_animation_parameters():
	#if stats["ID"] != multiplayer.get_unique_id():
		#return
	match current_state:
		AnimationState.ROLLING:
			return
		
		AnimationState.FALLING:
			return
		
		AnimationState.EMOTE:
			return
		
	# Determine which direction to use
		AnimationState.RUNNING:
			var direction_key = GameAutoload.get_direction_key(input_vector)
			var animation_sets = OFA_stats["ANIMATION_SETS"]
			var anim_name = animation_sets[current_animation_set].get(direction_key)
			if anim_name != null and anim_name != current_animation:
				$AnimationPlayer.play(anim_name)
				current_animation = anim_name
				
		AnimationState.IDLE:
			# might need to change this to somthing more configurable
			$AnimationPlayer.play("idle")
			
# called from snapshot (only on puppets)
func puppet_anim_update(anim_id: int):
	var anim_name = GameAutoload.anim_int_to_name($AnimationPlayer, anim_id)
	$AnimationPlayer.play(anim_name)

func change_anim_state(new_state: AnimationState):
	var old_state: AnimationState = current_state
	if emote_wheel_ref != null && emote_wheel_ref._is_open:
		emote_wheel_ref.close_menu()
		
	match new_state:
		AnimationState.IDLE:
			if input_vector.length() > 0:
				change_anim_state(AnimationState.RUNNING)
				return
			else:
				input_vector = Vector2(0,0)
				
		AnimationState.RUNNING:		
			if input_vector.length() == 0:
				change_anim_state(AnimationState.IDLE)
				return
		
		AnimationState.EMOTE:
			pass
			#input_vector = Vector2.ZERO
				
		
	current_state = new_state

# Function to switch animation sets (normal, powered up, etc.)
@warning_ignore("shadowed_variable_base_class")
func set_animation_set(set_name: String):
	current_animation_set = set_name


#this is called on all devices becuase when you take damage its an rpc and this is a 2nd hand extension of that
#ID recoeved from sigals paramter
func on_player_died(died_ID: int):
	if died_ID == stats["ID"]:
		
		var player_ghost: Node2D = dead_player_ghost.instantiate()
		player_ghost.global_position = global_position
		GameAutoload.game_viewport.add_child(player_ghost)
		
		stats["LIVES"] -= 1
		game_stats["DEATHS"] += 1
		
		if stats["LIVES"] > 0:
			var current_map: map_class = get_tree().current_scene.current_map
			stats["HEALTH"] = $round_start_stat_getter.get_max_health()
			
			if multiplayer.get_unique_id() == died_ID:
				position = current_map.spawn_points[randf_range(0, current_map.spawn_points.size() -1)]
		else:
			#data for when player actually dies
			if multiplayer.get_unique_id() == died_ID:
				PersonalAutoload.your_player_really_died.emit()
				
			on_player_really_died(died_ID)

#technicly the died ID check is pointless since its already filtered through
# where its called but who cares
func on_player_really_died(died_ID: int):
	if died_ID == stats["ID"]:
		MPLogger.print_player_info(multiplayer.get_unique_id(), "PLAYER: player " + str(died_ID) + " has died", true)
		GameAutoload.alive_players.erase(self)
		GameAutoload.dead_players.append(self)
		stats["DEAD"] = true
		GameAutoload.player_really_died.emit(stats["ID"])
		call_deferred("_enable_player", false, false, false)

		
#sets values of player to what you input
func _enable_player(enable_input: bool, _set_visible: bool, set_process_mode: bool = true, enable_gun: bool = true, enable_coll: bool = true, enable_ground_detect: bool = true):
	input_vector = Vector2(0,0)
	
	input_enabled = enable_input
	visible = _set_visible
	if set_process_mode:
		process_mode = Node.PROCESS_MODE_INHERIT
	
	else:
		process_mode = Node.PROCESS_MODE_DISABLED
	
	if enable_gun == false:
		gun_refrence.disable_weapon(false)
	else:
		gun_refrence.enable_gun()
		#can_move = enable
		#can_roll = enable
		#visible = enable
		
	$RIGID_GroundColl.set_disabled(!enable_coll)
	$DETECT_GroundColl.set_monitoring(enable_ground_detect)
	$"Body Coll".set_monitoring(enable_coll)
	if emote_wheel_ref != null && emote_wheel_ref._is_open:
		emote_wheel_ref.close_menu()

# need to reset stats here
# because follow target only updates 
# when player alive so need player alive before
# "on_new_round" called
func on_player_placed_at_spawn():
	reset_stats()

func on_new_round(new_map: map_class):
	UIDS_health_effected.clear()
	@warning_ignore("unused_variable")
	var current_map: map_class = new_map
	GameAutoload.alive_players.append(self)
	#alive players is cleared in "start_new_round" in GAME
	
	active_roll_state = ROLL_STATE.NOT_IN_ROLL
	current_state = AnimationState.IDLE
	input_vector = Vector2(0,0)
	
	_enable_player(true, true)
	
func reset_stats():
	stats = $"round start stat getter".get_round_start_stats()
	stats["LIVES"] = stats["MAX_LIVES"]
	stats["HEALTH"] = stats["MAX_HEALTH"]
	stats["TEMP_HEALTH"] = 0
	stats["DEAD"] = false
	#$"follow target".mouse_follow_max_distance = stats["VEIW_RANGE"]
	
	second_hand_stats = $"round start stat getter".get_second_hand_stats()
	OFA_stats = $"round start stat getter".get_one_for_all_stats()
	defense = $"round start stat getter".get_defense()

#called on all players on all devices at same time
func on_round_end(winning_team: int):
	MPLogger.print_info("round ednd")
	_enable_player(false, true, false, false, false, false)
	if winning_team != team_key_refrence:
		pass
		#gun_refrence.module_refrence.bullet_speed += 1
		#gun_refrence.module_refrence.bullet_damage += 1

#emmited from rpc so happens on clients at same time
@warning_ignore("unused_parameter")
func on_rematch_initiated(keeep_perks: bool):
	game_stats["DEATHS"] = 0
	game_stats["KILLS"] = 0
	game_stats["DAMAGE_DONE"] = 0
	#start new round is emmited shortly after this so all that inportant stuff happens as well

func _reset_outline_color():
	var game: GAME = GameAutoload.game_tree_node
	$"Outline sprite".material.set_shader_parameter("outline_color", game.teams[team_key_refrence]["TEAM_COLOR"])	
		

@rpc("call_local","reliable")
func change_gun(ID: int, new_gun_prephab: PackedScene):
	if ID == get_multiplayer_authority():
		if gun_refrence != null:
			gun_refrence.queue_free()
			
		var new_gun: GUN = new_gun_prephab.instantiate()
		new_gun.set_multiplayer_authority(int(str(name)))
		new_gun.initailize(stats)
		add_child(new_gun)
		
		gun_refrence = new_gun

@rpc("any_peer","call_local","reliable")
func remove_player(remove_ID: int):
	if stats["ID"] == remove_ID:
		GameAutoload.alive_players.erase(self)
		GameAutoload.dead_players.erase(self)
		
		team_key_refrence = get_team_key_ref_manual()
		
		GameAutoload.game_tree_node.teams[team_key_refrence]["TEAM_PLAYERS_IDS"].erase(remove_ID)
		remove_from_group("player_nodes")
		
		GameAutoload.player_removed.emit()
		MpLogger.print_important("PLAYER: player: " + steam_stats["NAME"] +", removed")
		
		queue_free()
	#else:
		#print("shouldn't being destroying players should just disconect them, unless its end of game")

func open_emote_menu():
	if !can_emote_states.has(current_state):
		return
	
	if emote_wheel_ref == null:
		emote_wheel_ref = emote_wheel.instantiate()
		add_child(emote_wheel_ref)
		emote_wheel_ref.position += emote_wheel_offset
			
	emote_wheel_ref.pointer = gun_refrence
	emote_wheel_ref.open_menu()
	
func close_emote_menu():
	if emote_wheel_ref == null:
		return
	
	if emote_wheel_ref != null && can_emote_states.has(current_state):
		play_emote.rpc(multiplayer.get_unique_id(),emote_wheel_ref.get_hovered_key())
		emote_wheel_ref.close_menu()
			
	elif !can_emote_states.has(current_state):
		emote_wheel_ref.close_menu()

@rpc("any_peer","call_local", "reliable")
func play_emote(sender_id: int, animation_name: String):
	gun_refrence.disable_weapon(false)
	if sender_id != multiplayer.get_unique_id():
		MpLogger.print_info("PLAYER: remote emote play")
		return

	$AnimationPlayer.play(animation_name)
	change_anim_state(AnimationState.EMOTE)

	# Accept the anim_name param that animation_finished passes
	var callable = func(_anim_name: String): emote_ended.emit()
	$AnimationPlayer.animation_finished.connect(callable, CONNECT_ONE_SHOT)

	await emote_ended

	change_anim_state(AnimationState.IDLE)
	gun_refrence.enable_gun.rpc()

func _exit_tree() -> void:	
	RpcNodeGuard.notify_node_removed(self)

@rpc("call_local","reliable", "any_peer")
func _on_debug_1_pressed(ID: int):
	if ID == stats["ID"]:
		health_node.change_health(stats["ID"], 10, "", Health.HealType.NONE)
		#var explo = preload("res://Scenes/prephabs/explosion_container.tscn").instantiate()
		#GameAutoload.game_viewport.add_child(explo)
		#explo.global_position = global_position
		#explo.initilize(-1, second_hand_stats["EXPLOSION"], stats["ID"])
		
		#health_node.change_health(ID, 2, "", Health.HealType.BASIC)
		#put negitive one cuz not changed by an object
