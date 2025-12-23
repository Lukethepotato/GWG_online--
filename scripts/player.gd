extends CharacterBody2D
class_name PLAYER


#animation related
enum AnimationState {
	IDLE,
	RUNNING,
	ROLLING,
	FALLING
}
@export var current_state: AnimationState = AnimationState.IDLE
var last_state: AnimationState = AnimationState.IDLE
var current_animation_set: String = "BASIC" # Animation sets for different player states (normal, powered up, etc.)
var current_animation: String

var base_z_index = 1
var roll_z_index = 5

#counted localy
var UIDS_health_effected: Array[int]

#var input_buffer: float = .5
var OFA_stats: Dictionary = {}

#roll_stuff

var can_roll = true

enum ROLL_STATE {NOT_IN_ROLL, SAFE_ROLL, UNSAFE_ROLL}
@export var active_roll_state: ROLL_STATE = ROLL_STATE.NOT_IN_ROLL

#difrent speed values
@export var roll_speed: float = 100

var roll_tween: Tween
var current_roll_speed: float = 0.0

#these meant to be const
@export var ROLL_ACCELERATION_TIME = .3 # Time to reach max speed
@export var ROLL_DECELERATION_TIME = .1   # Time to slow down to 0

@export var health_node: Health

# NEW: Movement feel improvements
@export var acceleration: float = 2000.0  # How fast you reach max speed
@export var friction: float = 1500.0  # How fast you stop
@export var strafe_multiplier: float = 0.85  # Slightly slower diagonal movement for balance

#current stats at runtime
#stat getter gets the values to SET to on round start
@export var stats: Dictionary = {
	"PID" : 0,
	"HEALTH": 8.0, #changed from health node #eventually when make vampire bullets need make half hearts and round to .5
	"SPEED": 300, #current speed applied to player
	"LIVES": 1,
	"DEAD": false,
	"ROLL_COOLDOWN" : .5,
	"ROLL_SPEED_MULT": 1,
	}
	
@export var explo_wait_time = .1
var in_explo: bool = false
	
@export var second_hand_stats: Dictionary = {}

@export var defense: Dictionary = {}
	
@export var steam_stats: Dictionary = {
	"NAME": "",
	"PROFILE": null
}

#input storing
@export var input_vector: Vector2 = Vector2.ZERO
var last_faced_direction : Vector2

#Gun
@export var gun_refrence: GUN

@export var game_stats: Dictionary = {
	"DEATHS": 0,
	"KILLS": 0,
	"DAMAGE_DONE": 0,
	#"GAMES_WON": 0 #held in team stats
	}

@export var dead_player_ghost: PackedScene
@export var team_key_refrence: int = -1
@export var phantom_cam_ref:PhantomCamera2D
@export var passive_perk_container: PASSIVE_PERK_CONTAINER

signal animation_changed
@warning_ignore("unused_signal")
signal died #for when 
var position_tween: Tween

# should only be changed in enable player
var input_enabled = true
var movement_dis = false

func _ready() -> void:
	
	set_multiplayer_authority(int(str(name)))
	stats["PID"] = int(str(name))
	health_node.PID = stats["PID"]
	
	add_to_group("player_nodes")
	change_gun(get_multiplayer_authority(),preload("res://Scenes/prephabs/Gun.tscn"))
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
	#return
	
		
	if stats["PID"] == multiplayer.get_unique_id():
		PersonalAutoload.governed_player = self
		NetworkAutoload.peer_connected.connect(_on_peer_connected)				
		_set_steam_stats()
		send_steam_stats_on_join.rpc(stats["PID"], steam_stats)		
		
		animation_changed.connect(sync_remote_puppet_animation.rpc)
	
		MPLogger.set_multiplayer_id(stats["PID"])
		MPLogger.set_multiplayer_username(steam_stats["NAME"])
	
		MPLogger.print_info("PLAYER: player spawned with multiplayer ID: " + name)
		
@rpc("call_remote", "any_peer", "reliable")
func send_steam_stats_on_join(PID: int, _steam_stats: Dictionary):
	if stats["PID"] == PID:
		steam_stats = _steam_stats
	
func _on_peer_connected(PID):
	_on_player_join_sync_stats.rpc_id(PID, stats, game_stats, team_key_refrence, steam_stats)
		
		

#called when player joined on new players device
#called from all players already in the game	
@rpc("call_remote", "any_peer", "reliable")
func _on_player_join_sync_stats(_player_stats: Dictionary, _game_stats_dict: Dictionary, _team_key: int, _steam_dict: Dictionary):
	if stats["PID"] == _player_stats["PID"]:
		stats = _player_stats
		steam_stats = _steam_dict
		game_stats = _game_stats_dict
		team_key_refrence = _team_key
		
		PersonalAutoload.player_data_synced.emit(_player_stats["PID"])
	
#network wide cuz steam stats on multiplayeer syncronizer
func _set_steam_stats():
	match  NetworkAutoload.active_network_type:
		NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
			steam_stats["NAME"] = Steam.getPersonaName()
			steam_stats["PROFILE"] = Steam.AVATAR_MEDIUM
			
		NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET:
			steam_stats["NAME"] = str(stats["PID"])
			steam_stats["PROFILE"] = null
			
@rpc("any_peer","call_local","reliable")
func _change_team(PID: int, team_changed_to: int):
	if stats["PID"] == PID:
		if team_key_refrence !=-1:
			get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_PIDS"].erase(stats["PID"])
		team_key_refrence = team_changed_to
		get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_PIDS"].append(stats["PID"])
	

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
			_enable_player(false, true, true, true, true, false, true)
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
	if stats["PID"] != multiplayer.get_unique_id():
		return
	move_and_slide()
	update_velocity(delta)

@warning_ignore("unused_parameter")
func _process(delta: float) -> void:
	update_animation_parameters()
	if stats["PID"] != multiplayer.get_unique_id():
		return
	_detect_inputs()
	_update_game_state()


func _on_area_2d_area_entered(area: Area2D) -> void:
	if stats["DEAD"]:
		return
	#if stats["PID"] != multiplayer.get_unique_id():
		##$AnimationPlayer.play($AnimatedSprite2D.an)
		#return
	
	if area.is_in_group("BULLET"):#calls network wide stuff on shot and does all local stuff here
		if active_roll_state == ROLL_STATE.SAFE_ROLL:
			return
		
		var bullet: Bullet = area.get_node(".") as Bullet
		
		if stats["PID"] != multiplayer.get_unique_id():
			
			if bullet.stats["OWNER_PID"] == multiplayer.get_unique_id():
				#MPLogger.print_info("PLAYER: shot player localy with bullet UID:" + str(bullet.stats["UID"]))
				PersonalAutoload.you_shot_player.emit(stats["PID"], bullet.stats["DAMAGE"], bullet.stats["SPEED"], bullet.global_position)
				#var bullet_damage = bullet.stats["DAMAGE"]
				#var ping = NetworkAutoload.get_ping(stats["PID"])
				#if ping < 80:
						#_get_shot_request.rpc_id(stats["PID"],(stats["HEALTH"] - bullet_damage),bullet.stats, bullet.global_position)
				#MPLogger.print_info("PLAYER: shot request sent")
				#if you are the shooter and your ping between you and the victim is low enough
				#you will send a 
			
			bullet._fake_destroy_bullet("PLAYER")
			
			#in here we do all the soley visual stuff on other players computers
			#that way when you shoot somone you feel the impact imeidotly (even if it has not hit them yet)
			return
			
		#every from this point is only on the victims pc, and they decide network wide if he is really shot or not
	
		var bullet_stats: Dictionary = bullet.stats
		var bullet_pos: Vector2 = bullet.global_position
		
	
		if bullet.stats.get("UID") == null: # making sure UID set and sent from shooter computer
			MpLogger.print_info("PLAYER: shot by bullet waiting for UID")
			await bullet.object_UID_set_ref.object_UID_set
		
		MpLogger.print_info("PLAYER: sending damaged across net")
		_on_shot.rpc(stats["PID"], bullet_stats, bullet_pos)
		_im_shot_request.rpc_id(bullet_stats["OWNER_PID"], stats, bullet_stats, bullet_pos)
		bullet._destroy_bullet("PLAYER")
		
		# with connection
		
			#var damage_network_send = func(): 
			#MpLogger.print_info("PLAYER: sending damaged across net")
			#_on_shot.rpc(stats["PID"], bullet_stats, bullet_pos)
			#_im_shot_request.rpc_id(bullet_stats["OWNER_PID"], stats, bullet_stats, bullet_pos)
			#bullet._destroy_bullet("PLAYER")
	#
		#if bullet.stats.get("UID") == null: # making sure UID set and sent from shooter computer
			#MpLogger.print_info("PLAYER: shot by bullet waiting for UID")
			#bullet.object_UID_set_ref.object_UID_set.connect(damage_network_send.call())
		#else:
			#damage_network_send.call()
		
	if area.is_in_group("EXPLOSION"):
		MPLogger.print_info("PLAYER: collided with explo")
		if stats["PID"] != multiplayer.get_unique_id():
			return
		in_explo = true
	
		var rolled_in_time = false
	
	# Start monitoring for rolls
		var check_interval = 0.05  # Check every 50ms
		var elapsed = 0.0
	
		while elapsed < explo_wait_time:
			if active_roll_state == ROLL_STATE.SAFE_ROLL:
				rolled_in_time = true
				break
		
			var timer = GameAutoload.create_timer(check_interval)
			await timer.timeout
			elapsed += check_interval
	
		if !in_explo:
			return
		
		if rolled_in_time:
			MPLogger.print_info("Bounce roll exuctute")
			$"Bounce Control".bounce_away_from_explo(area)
			return
		$"Bounce Control".bounce_away_from_explo(area)
	# Didn't roll in time, take damage
		var explosion: EXPLOSION_CONTAINER = area.get_node(".").get_parent() as EXPLOSION_CONTAINER
		_on_exploded.rpc(stats["PID"], explosion.stats, global_position)
		
func on_area_exited(area: Area2D) -> void:
	if area.is_in_group("EXPLOSION"):
		in_explo = false
				
		

#called remotly from victim PC to be run only on shooter PC
@rpc("any_peer", "call_remote", "reliable")
func _im_shot_request(victim_stats: Dictionary,bullet_stats: Dictionary, bullet_pos: Vector2):
	if stats["PID"] == victim_stats["PID"]:
		#checking that this player on this device was not infact shot by this bullet yet
		if UIDS_health_effected.find(bullet_stats["UID"]) == -1:
			PersonalAutoload.you_shot_player.emit(stats["PID"], bullet_stats["DAMAGE"],bullet_stats["SPEED"], bullet_pos)
	
	
@rpc("any_peer","call_remote","reliable")
func _get_shot_request(health_should_be: int,  bullet_stats, bullet_pos):
	#dectecting if the victim on their computer for sure was not shot on their own computer
	#(preventing being damaged twice)
	if stats["PID"] == multiplayer.get_unique_id():
		if stats["HEALTH"] > health_should_be:
			_on_shot.rpc(stats["PID"],  bullet_stats, bullet_pos)
			MPLogger.print_info("PLAYER: shot request received and passed")
		
	
@rpc("any_peer","call_local","reliable")
func _on_shot(victim_PID: int, bullet_stats, bullet_pos): 
	if stats["PID"] == victim_PID:
		MPLogger.print_player_info(multiplayer.get_unique_id(), "PLAYER: "+ name + " was shot", true)
		health_node.change_health(victim_PID,  bullet_stats["OWNER_PID"],  bullet_stats["DAMAGE"], "BULLET", false, bullet_stats["UID"])
		
		#might need to change the speed varible to their speed in motion at that time
		#cuz the speed of the bullet may change over time due to perks
		GameAutoload.player_shot.emit(stats["PID"], bullet_stats["OWNER_PID"],bullet_stats["DAMAGE"], bullet_stats["SPEED"], bullet_pos)
		if victim_PID == multiplayer.get_unique_id():
			PersonalAutoload.your_player_shot.emit(bullet_stats["DAMAGE"], bullet_pos)
		
	var bullet = GameAutoload.get_object_from_UID(bullet_stats["UID"])
			
	if bullet != null:
		bullet._destroy_bullet("PLAYER")
		
@rpc("any_peer","call_local","reliable")
@warning_ignore("unused_parameter")
func _on_exploded(victim_pid: int, explosion_stats, player_pos):	
	if stats["PID"] != victim_pid:
		return
		
	MPLogger.print_info("PENIS")
	var owner_pid = explosion_stats["OWNER_PID"]
	var damage = explosion_stats["DAMAGE"]
	health_node.change_health(victim_pid, owner_pid, damage, "EXPLOSION", false)

func _detect_inputs():
	if input_enabled == false:
		return
		
	# make inputs detect diffrently base on state
	
	if Input.is_action_just_pressed("roll"):
		start_roll(stats["PID"])
		#print("m,opme")
		#$AnimationTree.set("parameters/conditions/roll", true)	
		#active_roll_state = GameAutoload.ROLL_STATE.SAFE_ROLL
	if Input.is_action_just_pressed("debug but 1"):
		_on_debug_1_pressed.rpc(stats["PID"])
		
	
	input_vector = Vector2(
		Input.get_axis("left", "right"),
		Input.get_axis("up", "down")
	).normalized()
	

	
# called localy to determine if the player can roll
# before sending rpc
	
@rpc("any_peer","call_local")
func start_roll(PID: int):
	if stats["PID"] != PID || can_roll == false:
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
		$AnimationPlayer.play(roll_anim)
		current_animation = roll_anim
		
		# Get animation length for timing
		var anim_length = $AnimationPlayer.get_animation(roll_anim).length
		
		# Tween speed up
		roll_tween.tween_property(self, "current_roll_speed", target_speed, ROLL_ACCELERATION_TIME)
		
		# Hold at max speed
		var hold_time = max(0, anim_length - ROLL_ACCELERATION_TIME - ROLL_DECELERATION_TIME)
		if hold_time > 0:
			roll_tween.tween_interval(hold_time)
		
		
		# Tween speed down
		roll_tween.tween_property(self, "current_roll_speed", 0.0, ROLL_DECELERATION_TIME)
	
	can_roll = false
	gun_refrence.disable_gun.rpc(false)
	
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
		current_state = AnimationState.RUNNING
	else:
		current_state = AnimationState.IDLE
	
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
	match current_state:
		AnimationState.ROLLING:
			velocity_set = (last_faced_direction * current_roll_speed) * stats["ROLL_SPEED_MULT"]
		
		AnimationState.RUNNING:	
			
			if input_vector.length() == 0:
				current_state = AnimationState.IDLE
					
				
			# IMPROVED: Smooth acceleration instead of instant speed
			var target_velocity = input_vector * stats["SPEED"]
				
			# Apply strafe penalty for diagonal movement (bullet hell feel)
			if abs(input_vector.x) > 0.1 and abs(input_vector.y) > 0.1:
				target_velocity *= strafe_multiplier
				
			velocity_set = velocity.move_toward(target_velocity, acceleration * delta)
				
			last_faced_direction = input_vector
				
			var time_stamp = NetworkAutoload.get_network_time()
				
		
		AnimationState.IDLE:
		
			z_index = base_z_index
			if input_vector.length() > 0:
				current_state = AnimationState.RUNNING
			
			# IMPROVED: Friction for smooth stopping
			velocity_set = velocity.move_toward(Vector2.ZERO, friction * delta)
		AnimationState.FALLING:
			pass
			
	if $"Bounce Control".bounce_velocity.length() > 0.01:
		velocity_set += $"Bounce Control".bounce_velocity
	velocity = velocity_set
	var time_stamp = NetworkAutoload.get_network_time()
	remote_position_update.rpc(stats["PID"], global_position, velocity, time_stamp)
			
			
@rpc("call_remote","unreliable","any_peer")
func remote_position_update(PID: int, position: Vector2, velocity_received: Vector2, time_stamp: float):
	if stats["PID"] != PID:
		return
	
	# Set velocity directly - this already accounts for everything:
	# - Rolling speed with multipliers
	# - Bounce velocity
	# - Acceleration/friction
	# - Strafe penalty
	velocity = velocity_received
	
	# Calculate latency and apply rollback
	var current_time = NetworkAutoload.get_network_time()
	var time_elapsed_ms = current_time - time_stamp
	var time_elapsed_sec = time_elapsed_ms / 1000.0
	
	# Calculate target position with rollback correction
	var target_position = position
	if time_elapsed_ms > 30 and velocity.length() > 0.1:
		var rollback_distance = velocity * time_elapsed_sec
		target_position += rollback_distance
		
		MPLogger.print_info("PLAYER: Rollback - latency: %d ms, corrected: %.1f units" % 
			[time_elapsed_ms, rollback_distance.length()])
	
	# Calculate distance to target
	var distance_to_target = global_position.distance_to(target_position)
	
	# Only tween if the correction is significant enough to notice
	if distance_to_target > 5.0:  # Adjust threshold as needed
		# Kill existing tween
		if position_tween:
			position_tween.kill()
		
		# Create smooth interpolation to target position
		# Interpolation time based on distance (faster for small corrections, slower for large)
		var interpolation_time = clamp(distance_to_target / 500.0, 0.05, 0.2)
		
		position_tween = create_tween()
		position_tween.tween_property(self, "global_position", target_position, interpolation_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		# Small correction, just snap
		global_position = target_position
	
	# Update input_vector and last_faced_direction for animation system
	if velocity.length() > 0.1:
		input_vector = velocity.normalized()
		last_faced_direction = velocity.normalized()

#this called on puppets as well
func update_animation_parameters():
	#if stats["PID"] != multiplayer.get_unique_id():
		#return
	if current_state == AnimationState.ROLLING:
		return
		
	if current_state == AnimationState.FALLING:
		return
		
	# Determine which direction to use
	var direction_key = GameAutoload.get_direction_key(input_vector)
	var animation_sets = OFA_stats["ANIMATION_SETS"]
	var anim_name = animation_sets[current_animation_set].get(direction_key)
	if anim_name != null and anim_name != current_animation:
		
		$AnimationPlayer.play(anim_name)
		current_animation = anim_name
	

	# Function to switch animation sets (normal, powered up, etc.)
@warning_ignore("shadowed_variable_base_class")
func set_animation_set(set_name: String):
	current_animation_set = set_name
	


#this is called on all devices becuase when you take damage its an rpc and this is a 2nd hand extension of that
#PID recoeved from sigals paramter
func on_player_died(died_PID: int):
	if died_PID == stats["PID"]:
		
		var player_ghost: Node2D = dead_player_ghost.instantiate()
		player_ghost.global_position = global_position
		GameAutoload.game_viewport.add_child(player_ghost)
		
		stats["LIVES"] -= 1
		game_stats["DEATHS"] += 1
		
		if stats["LIVES"] > 0:
			var current_map: map_class = get_tree().current_scene.current_map
			stats["HEALTH"] = $round_start_stat_getter.get_max_health()
			
			if multiplayer.get_unique_id() == died_PID:
				position = current_map.spawn_points[randf_range(0, current_map.spawn_points.size() -1)]
		else:
			#data for when player actually dies
			if multiplayer.get_unique_id() == died_PID:
				PersonalAutoload.your_player_really_died.emit()
				
			on_player_really_died(died_PID)

#technicly the died PID check is pointless since its already filtered through
# where its called but who cares
func on_player_really_died(died_PID: int):
	if died_PID == stats["PID"]:
		MPLogger.print_player_info(multiplayer.get_unique_id(), "PLAYER: player " + str(died_PID) + " has died", true)
		GameAutoload.alive_players.erase(self)
		GameAutoload.dead_players.append(self)
		stats["DEAD"] = true
		GameAutoload.player_really_died.emit(stats["PID"])
		_enable_player(false, false, false)
		
#sets values of player to what you input
func _enable_player(enable_input: bool, _set_visible: bool, set_process_mode: bool = true, enable_gun: bool = true, enable_coll: bool = true, enable_ground_detect: bool = true, move_dis = false):
	input_vector = Vector2(0,0)
	
	input_enabled = enable_input
	visible = _set_visible
	movement_dis = move_dis
	if set_process_mode:
		process_mode = Node.PROCESS_MODE_INHERIT
	
	else:
		process_mode = Node.PROCESS_MODE_DISABLED
	
	if enable_gun == false:
		gun_refrence.disable_gun(false)
	else:
		gun_refrence.enable_gun()
		#can_move = enable
		#can_roll = enable
		#visible = enable
		
	$RIGID_GroundColl.set_disabled(!enable_coll)
	$DETECT_GroundColl.set_monitoring(enable_ground_detect)
	$"Body Coll".set_monitoring(enable_coll)
#called on all players on all devices at same time
func on_new_round(new_map: map_class):
	
	UIDS_health_effected.clear()
	@warning_ignore("unused_variable")
	var current_map: map_class = new_map
	GameAutoload.alive_players.append(self)
	#alive players is cleared in "start_new_round" in GAME
	reset_stats()
	
	active_roll_state = ROLL_STATE.NOT_IN_ROLL
	current_state = AnimationState.IDLE
	input_vector = Vector2(0,0)
	
	_enable_player(true, true)
	
func reset_stats():
	stats = $"round start stat getter".get_round_start_stats()
	stats["LIVES"] = stats["MAX_LIVES"]
	stats["HEALTH"] = stats["MAX_HEALTH"]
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
func change_gun(PID: int, new_gun_prephab: PackedScene):
	if PID == get_multiplayer_authority():
		if gun_refrence != null:
			gun_refrence.queue_free()
			
		var new_gun: GUN = new_gun_prephab.instantiate()
		new_gun.initailize(stats)
		add_child(new_gun)
		
		new_gun.set_multiplayer_authority(int(str(name)))
		gun_refrence = new_gun

@rpc("authority","call_local","reliable")
func remove_player(remove_PID: int):
	if stats["PID"] == remove_PID:
		GameAutoload.alive_players.erase(self)
		GameAutoload.dead_players.erase(self)
		GameAutoload.game_tree_node.teams[team_key_refrence]["TEAM_PLAYERS_PIDS"].erase(remove_PID)
		queue_free()
	#else:
		#print("shouldn't being destroying players should just disconect them, unless its end of game")




@rpc("call_local","reliable", "any_peer")
func _on_debug_1_pressed(PID: int):
	if PID == stats["PID"]:
		pass
		#var explo = preload("res://Scenes/prephabs/explosion_container.tscn").instantiate()
		#GameAutoload.game_viewport.add_child(explo)
		#explo.global_position = global_position
		#explo.initilize(-1, second_hand_stats["EXPLOSION"], stats["PID"])
		
		#health_node.change_health(PID, PID, 1, true, -1)
		#put negitive one cuz not changed by an object
