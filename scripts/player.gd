extends CharacterBody2D
class_name PLAYER

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var state_machine: AnimationNodeStateMachinePlayback

#animation related
enum AnimationState {
	IDLE,
	RUNNING,
	ROLLING
}
@export var current_state: AnimationState = AnimationState.IDLE
var last_state: AnimationState = AnimationState.IDLE
var current_animation_set: String = "normal" # Animation sets for different player states (normal, powered up, etc.)


#difrent speed values
@export var safe_roll_speed = 400
@export var unsafe_roll_speed = 100
@export var active_roll_state: GameAutoload.ROLL_STATE = GameAutoload.ROLL_STATE.NOT_IN_ROLL

@export var health_node: Health

@export var max_health = 100

@export var stats: Dictionary = {
	"PID" : 0,
	"HEALTH": 100, #changed from health node
	"SPEED": 300, #current speed applied to player
	"LIVES": 1,
	"MAX_LIVES": 1,
	"DEAD": false
	}
	
@export var steam_stats: Dictionary = {
	"NAME": "",
	"PROFILE": null
}

#input storing
@export var input_vector: Vector2 = Vector2.ZERO
var last_faced_direction : Vector2

#Gun
@export var initial_gun_module: Node2D
@export var current_gun_module: Node2D 

@export var game_stats: Dictionary = {
	"DEATHS": 0,
	"KILLS": 0,
	"DAMAGE_DONE": 0,
	"GAMES_WON": 0
	}

@export var team_key_refrence: int = -1

signal animation_changed
signal died #for when 

func _ready() -> void:
	
	print("READY!!")
	set_multiplayer_authority(int(str(name)))
	stats["PID"] = int(str(name))
	health_node.PID = stats["PID"]
	
	add_to_group("player_nodes")
	change_gun(get_multiplayer_authority(),preload("res://Scenes/modular presets/Pistol.tscn"))
	#animation_tree.animation_started.connect(sync_remote_puppet_animation.rpc)

	print("player spawned with multiplayer ID: " + name)
	push_warning("player spawned with multiplayer ID: " + name)
	#state_machine.changed
	#if !is_multiplayer_authority()s:
	GameAutoload.alive_players.append(self)
	GameAutoload.player_died.connect(on_player_died)
	GameAutoload.new_round.connect(on_new_round)
	GameAutoload.game_state_changed.connect(on_synced_game_state_change)

		#return
	if animation_tree:
		animation_tree.active = true
		state_machine = animation_tree.get("parameters/playback")
		
		# Set initial animation set
		set_animation_set(current_animation_set)
		
	if stats["PID"] == multiplayer.get_unique_id():
		NetworkAutoload.peer_connected.connect(_on_peer_connected)
		steam_stats["NAME"] = Steam.getPersonaName()
		steam_stats["PROFILE"] = Steam.AVATAR_MEDIUM
		
		animation_changed.connect(sync_remote_puppet_animation.rpc)
		
		#if multiplayer.is_server():
			#_change_team.rpc(stats["PID"], "1")
		#else:
			#_change_team.rpc(stats["PID"], "2")

func _on_peer_connected(PID):
	print(str(PID) + " just joined and peer: " + str(multiplayer.get_unique_id()) + " is sending data")
	_on_player_join_sync_stats.rpc_id(PID, stats, game_stats, team_key_refrence)
		
#called when player joined on new players device
#called from all players already in the game	
@rpc("call_remote", "any_peer", "reliable")
func _on_player_join_sync_stats(_player_stats: Dictionary, _game_stats_dict: Dictionary, _team_key: int):
	if stats["PID"] == _player_stats["PID"]:
		stats = _player_stats
		#steam_stats = _steam_dict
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
		print("changed teams")
		if team_key_refrence !=-1:
			get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_PIDS"].erase(stats["PID"])
		team_key_refrence = team_changed_to
		get_tree().current_scene.teams[team_key_refrence]["TEAM_PLAYERS_PIDS"].append(stats["PID"])
		
		GameAutoload.player_changed_teams.emit()

@rpc("reliable","any_peer")
func sync_remote_puppet_animation():
	if $AnimationPlayer.current_animation != "":
		$AnimationPlayer.play($AnimationPlayer.current_animation)
	

func on_synced_game_state_change(new_game_state: int, old_game_state: int):
	match new_game_state:
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY:
			process_mode = Node.PROCESS_MODE_DISABLED
			
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME:
			$AnimatedSprite2D.material = $AnimatedSprite2D.material.duplicate()
			$AnimatedSprite2D.material.set_shader_parameter("outline_color", get_tree().current_scene.teams[team_key_refrence]["TEAM_COLOR"])
			print("oh yeah")
			process_mode = Node.PROCESS_MODE_INHERIT
			#stats["HEALTH"]

func _physics_process(delta: float) -> void:
	if stats["PID"] != multiplayer.get_unique_id():
		return
	move_and_slide()
	update_animation_state(delta)

func _process(delta: float) -> void:
	update_animation_parameters()
	_detect_inputs()


func _on_area_2d_area_entered(area: Area2D) -> void:
	if stats["DEAD"]:
		return
	if stats["PID"] != multiplayer.get_unique_id():
		#$AnimationPlayer.play($AnimatedSprite2D.an)
		return
	
	if area.is_in_group("BULLET"):#calls network wide stuff on shot and does all local stuff here
		
		var bullet: Bullet = area.get_node(".") as Bullet
		
		if stats["PID"] != multiplayer.get_unique_id():
			bullet._fake_destroy_bullet()
			#in here we do all the soley visual stuff on other players computers
			#that way when you shoot somone you feel the impact imeidotly (even if it has not hit them yet)
			return
			
		#every from this point is only on the victims pc, and they decide network wide if he is really shot or not
		_on_shot.rpc(stats["PID"], bullet.bullet_stats, bullet.position)
		bullet._destroy_bullet()
	
@rpc("any_peer","call_local", "reliable")
func _on_shot(victim_PID: int, bullet_stats, bullet_pos): 
	if stats["PID"] == victim_PID:
		push_warning(name + " was shot")
		health_node.damage(victim_PID, bullet_stats["OWNER_PID"], bullet_stats["DAMAGE"])
		GameAutoload.player_shot.emit(bullet_stats["DAMAGE"], bullet_pos, bullet_stats["TYPE"])
		if victim_PID == multiplayer.get_unique_id():
			PersonalAutoload.your_player_shot.emit(bullet_stats["DAMAGE"], bullet_pos, bullet_stats["TYPE"])
		
	


func _on_area_2d_body_entered(body: Node2D) -> void:
	pass # Replace with function body.
	
	

func _detect_inputs():
	
	if Input.is_action_just_pressed("roll"):
		start_roll()
		#print("m,opme")
		#$AnimationTree.set("parameters/conditions/roll", true)	
		#active_roll_state = GameAutoload.ROLL_STATE.SAFE_ROLL
		
	input_vector = Vector2(
		Input.get_axis("left", "right"),
		Input.get_axis("up", "down")
	).normalized()
	

func start_roll():
	current_state = AnimationState.ROLLING
	# Capture input direction at start of roll
	# Default roll direction
		
	await animation_tree.animation_finished
	end_roll()
		

func end_roll():
	print("end roll")
	if input_vector.length() > 0:
		current_state = AnimationState.RUNNING
	else:
		current_state = AnimationState.IDLE

#func _set_blend_positions():
	#$AnimationTree.set("parameters/run/blend_position", velocity.normalized())
	#$AnimationTree.set("parameters/roll/blend_position", last_faced_direction.normalized())
	
func update_animation_state(delta):
	match current_state:
		AnimationState.ROLLING:
			if active_roll_state == GameAutoload.ROLL_STATE.SAFE_ROLL:
				velocity = last_faced_direction * safe_roll_speed
			elif active_roll_state == GameAutoload.ROLL_STATE.UNSAFE_ROLL:
				velocity = last_faced_direction * unsafe_roll_speed
		
		AnimationState.RUNNING:	
			if input_vector.length() == 0:
				current_state = AnimationState.IDLE
			
			velocity = input_vector * stats["SPEED"]
			
			last_faced_direction = velocity
		
		AnimationState.IDLE:
			if input_vector.length() > 0:
				current_state = AnimationState.RUNNING
			velocity = Vector2(0,0)
		
	

#this called on puppets as well
func update_animation_parameters():
	# Update blend space parameters based on current state
	if last_state != current_state:
		emit_signal("animation_changed")
		last_state = current_state
	
	match current_state:
		AnimationState.IDLE:
			state_machine.travel("idle")
			
		AnimationState.RUNNING:
			state_machine.travel("run")
			# Set blend space parameters for direction
			if str(get_multiplayer_authority()) == name:
				animation_tree.set("parameters/run/blend_position", input_vector)
			
		AnimationState.ROLLING:			
			state_machine.travel("roll")
			
			# Keep the roll direction from when it started
			if str(get_multiplayer_authority()) == name:
				animation_tree.set("parameters/roll/blend_position", input_vector)
			
func apply_powerup(powerup_type: String):
	match powerup_type:
		"big_goblin":
			set_animation_set("powered_up")
		#"fire_mode":
			#set_animation_set("special")

# Public function to revert to normal animations
func remove_powerup():
	set_animation_set("normal")

	# Function to switch animation sets (normal, powered up, etc.)
func set_animation_set(set_name: String):
	current_animation_set = set_name
	
	# Update the animation tree to use the new set
	# This assumes you have different blend spaces for different sets
	match set_name:
		"normal":
			animation_tree.set("parameters/run/current", 0)
			animation_tree.set("parameters/roll/current", 0)
		#"powered_up":
			#animation_tree.set("parameters/run_blend_space_selector/current", 1)
			#animation_tree.set("parameters/roll_blend_space_selector/current", 1)
		#"special":
			#animation_tree.set("parameters/run_blend_space_selector/current", 2)
			#animation_tree.set("parameters/roll_blend_space_selector/current", 2)

#this is called on all devices becuase when you take damage its an rpc and this is a 2nd hand extension of that
#PID recoeved from sigals paramter
func on_player_died(died_PID: int):
	push_warning("player " + str(died_PID) + " has died on comp " +str( multiplayer.get_unique_id()))
	if died_PID == stats["PID"]:
		stats["LIVES"] -= 1
		game_stats["DEATHS"] += 1
		
		if stats["LIVES"] > 0:
			var current_map: map_class = get_tree().current_scene.current_map
			stats["HEALTH"] = max_health
			
			if multiplayer.get_unique_id() == died_PID:
				position = current_map.spawn_points[randf_range(0, current_map.spawn_points.size() -1)]
		else:
			#data for when player actually dies
			GameAutoload.alive_players.erase(self)
			GameAutoload.dead_players.append(self)
			stats["DEAD"] = true
			process_mode = Node.PROCESS_MODE_DISABLED
			visible = false
			GameAutoload.player_really_died.emit(stats["PID"])



#called on all players on all devices at same time
func on_new_round(new_map: map_class):
	
	var current_map: map_class = new_map
	GameAutoload.alive_players.append(self)
	#alive players is cleared in "start_new_round" in GAME
	
	stats["HEALTH"] = max_health
	stats["LIVES"] = stats["MAX_LIVES"]
	stats["DEAD"] = false
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true
	if is_multiplayer_authority():
		position = current_map.spawn_points[randf_range(0, current_map.spawn_points.size() -1)]
		#this ok cuz its synced through node

@rpc("call_local","reliable")
func change_gun(PID: int, new_gun_prephab: PackedScene):
	if PID == get_multiplayer_authority():
		if current_gun_module != null:
			current_gun_module.queue_free()
			
		var new_gun: Node2D = new_gun_prephab.instantiate()
		add_child(new_gun)
		
		new_gun.set_multiplayer_authority(int(str(name)))
		current_gun_module = new_gun
	
