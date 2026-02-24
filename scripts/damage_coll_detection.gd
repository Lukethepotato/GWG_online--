extends Node2D
class_name DamageCollDetection

@export_group("Node Refs")
@export var area_2d: Area2D
@export var parent_ref: Node
@export var bounce_con_ref: BOUNCE_CONTROLL
@export var health_node: Health

@export_group("Settings")
@export var explo_wait_time = .25 # how much grace time you get to roll after the explosion to bounce roll
@export var explo_push_div = 1.5
#@export var wont_self_apply_effects: Array[String] # if you are the one to spawn this hitbox the generic effects wont happem
#@export var detect_on_persecutor_pc: Array[String]
#@export var disable_upon_detection: Array[String]


@export_group("")

var in_explo = false
func _ready() -> void:
	area_2d.area_entered.connect(_on_area_entered)
	area_2d.area_exited.connect(_on_area_exited)

func _on_area_entered(area: Area2D):
	if GameAutoload.game_tree_node.active_game_sate != GAME.SYNCED_GAME_STATE.GAME:
		return
	
	if parent_ref.get("stats") != null:
		if parent_ref.stats["DEAD"]:
			return
			
	var coll_node = area			
	if !coll_node.get("stats"):
		if area.get_node(".").get_parent().get("stats") != null:
			coll_node = area.get_node(".").get_parent()
		else:
			return
	
	if !coll_node.get("collision_key"):
		MpLogger.print_error("DAM COLL DETECT: tried to detect area with (" + area.name + ") but no collison_key found")
		return
	
	if parent_ref.is_player:
		if parent_ref.active_roll_state ==  PLAYER.ROLL_STATE.SAFE_ROLL:
			return
			
	var col_pos = area.global_position
	var col_stats = coll_node.stats
	var col_ofa_stats = {}
	if coll_node.get("ofa_stats") != null:
		col_ofa_stats = coll_node.ofa_stats
		
	var collision_key = coll_node.collision_key
	
	var object_id = parent_ref.stats["ID"]
	
	match collision_key:
		"BULLET":
			var bullet: Bullet = area.get_node(".") as Bullet
			
			var bullet_stats = col_stats
			var bullet_pos = col_pos
			
			if parent_ref.is_player == false:
				if multiplayer.is_server():
					var bullet_uid = bullet_stats["UID"]
					execute_genaric_collision_effects.rpc(object_id, bullet_pos, bullet_stats, "BULLET", false)
					bullet._destroy_bullet.rpc("")
					return
				
			elif parent_ref.is_player: 
				var player_stats = parent_ref.stats
				if player_stats["ID"] == bullet_stats["OWNER_ID"]:
					if bullet.self_imune == true:
						return
				
				if player_stats["ID"] != multiplayer.get_unique_id():
					
					if bullet.stats["OWNER_ID"] == multiplayer.get_unique_id():
						#MPLogger.print_info("PLAYER: shot player localy with bullet UID:" + str(bullet.stats["UID"]))
						PersonalAutoload.you_shot_player.emit(player_stats["ID"], bullet.stats["DAMAGE"], bullet.stats["SPEED"], bullet.global_position)

					
					bullet._fake_destroy_bullet("PLAYER")
					
					#in here we do all the soley visual stuff on other players computers
					#that way when you shoot somone you feel the impact imeidotly (even if it has not hit them yet)
					return
					
				#every from this point is only on the victims pc, and they decide network wide if he is really shot or not
				
			
				if bullet.stats.get("UID") == null: # making sure UID set and sent from shooter computer
					MpLogger.print_info("PLAYER: shot by bullet waiting for UID")
					await bullet.object_UID_set_ref.object_UID_set
				
				if bullet.stats["PUSH_BACK"] > 0:
					var push_back = bullet.stats["PUSH_BACK"]
					var power = push_back
					var bounce_owner = bullet_stats["OWNER_ID"]
							
					bounce_con_ref.bounce(power, bullet.rotation, 0.3)
				
				MpLogger.print_info("PLAYER: sending damaged across net")
				parent_ref._on_shot.rpc(player_stats["ID"], bullet_stats, bullet_pos)
				parent_ref._im_shot_request.rpc_id(bullet_stats["OWNER_ID"],  player_stats, bullet_stats, bullet_pos)
				bullet._destroy_bullet("PLAYER")
				
			return
				
		"EXPLOSION":
			MPLogger.print_info("PLAYER: collided with explo")
			var explo_script: EXPLOSION_CONTAINER = area.get_parent()
			var explo_stats: Dictionary = explo_script.stats
			
			if parent_ref.is_player == false:
				if multiplayer.is_server():
					var explo_uid = explo_stats["UID"]
					execute_genaric_collision_effects.rpc(object_id, col_pos, explo_stats, "EXPLOSION", false)
					return
					
			elif parent_ref.is_player:
				var player_stats = parent_ref.stats
				if player_stats["ID"] != multiplayer.get_unique_id():
					return
				in_explo = true
			
				var rolled_in_time = false
			
			# Start monitoring for rolls
				var check_interval = 0.05  # Check every 50ms
				var elapsed = 0.0
			
				while elapsed < explo_wait_time:
					if parent_ref.active_roll_state == PLAYER.ROLL_STATE.SAFE_ROLL:
						rolled_in_time = true
						break
				
					var timer = GameAutoload.create_timer(check_interval)
					await timer.timeout
					elapsed += check_interval
			
				if !in_explo:
					return
					
				
				if rolled_in_time:
					MPLogger.print_info("Bounce roll exuctute")
					
					execute_bounce(area.global_position, explo_stats)
					return
					
				
				execute_bounce(area.global_position, explo_stats)
			# Didn't roll in time, take damage
				var explosion: EXPLOSION_CONTAINER = coll_node
				
				excute_collision_damage.rpc(object_id, explosion.stats, "EXPLOSION", false)
				
			return
		"MELEE":
			if multiplayer.get_unique_id() == col_stats["OWNER_ID"]:
				if col_stats["OWNER_ID"] != object_id:
					
					if parent_ref.UIDS_health_effected.has(col_stats["UID"]):
						return
					
					MpLogger.print_info("melee colision sending")
					
					#var gun: GUN = PersonalAutoload.governed_player.gun_refrence
					
					excute_collision_damage.rpc(object_id, col_stats, collision_key, false)
					
					if parent_ref.is_player:
						GameAutoload.network_emit_signal.rpc("player_meleed", [object_id ,col_stats["OWNER_ID"], col_stats["DAMAGE"], parent_ref.global_position])
					
					
					#if object_is_player:
						#execute_bounce.rpc_id(object_ID ,area.global_position, col_stats, gun.rotation)
					#else:
						#execute_bounce.rpc(area.global_position, col_stats, gun.rotation)
						
					#area.set_enable(false)
			
			return
		"PROP":
			return
	# every match statment has a return at end so if the collision
	# doesnt match any of those it can end up here
			
			
			
			
	if parent_ref.is_player == false:
		if multiplayer.is_server():
			execute_genaric_collision_effects.rpc(object_id, col_pos, col_stats, collision_key,  false)
	
					
	elif parent_ref.is_player:
		if parent_ref.stats["ID"] == multiplayer.get_unique_id():
			execute_genaric_collision_effects.rpc(object_id, col_pos, col_stats, collision_key, false)
		else:
			# perdiction
			execute_genaric_collision_effects(object_id, col_pos, col_stats, collision_key, true)
				
func _on_area_exited(area: Area2D):	
	if !area.get("collision_key"):
		return
		
	if area.collision_key == "EXPLOSION":
		in_explo = false
			
@rpc("any_peer","call_local","reliable")
func execute_genaric_collision_effects(victim_ID: int, col_pos: Vector2, col_stats: Dictionary, col_key: String, is_prediction = false,):
	MpLogger.print_info("object: (" + str(victim_ID) + ") collision with ("+ col_key+") and sending across net")
	
	if victim_ID != parent_ref.stats["ID"]: # if its a CPU it will be given a ID aswell
		return
	
	if parent_ref.is_player:
		if multiplayer.get_unique_id() == victim_ID:
			execute_bounce(col_pos,col_stats)
	else:
		if col_stats["OWNER_ID"] == multiplayer.get_unique_id(): # if the owner_ID is a cpu this could be a problem
			execute_bounce.rpc(col_pos,col_stats)
	
	excute_collision_damage(victim_ID, col_stats, col_key, is_prediction)

@rpc("any_peer","call_local","reliable")
func execute_bounce(col_pos: Vector2, col_stats: Dictionary, direction_overide: float = -1):
	# need to make its so only the local system does this but if not player
	# the "col_stats.get("OWNER_ID")"  
	
	if bounce_con_ref != null:
		var bounce_power = col_stats.get("PUSH_BACK")
			
		if bounce_power != null:
			var duration = col_stats.get("PUSH_BACK_LENGTH")
				
			if duration == null || duration < .001:
				duration = -1
					
			var bounce_owner = col_stats.get("OWNER_ID")
			if bounce_owner == null:
				bounce_owner = -1
				
			if direction_overide == -1:
				bounce_con_ref.bounce_away_from(col_pos, bounce_power,  bounce_owner, duration)
			else:
				MpLogger.print_important("bounce!!!")
				bounce_con_ref.bounce(bounce_power, direction_overide, bounce_owner, duration)
				

# for when you dont want need any pushback
@rpc("any_peer","call_local","reliable")
func excute_collision_damage(victim_ID: int, col_stats: Dictionary, col_key, is_prediction = false): 
	if victim_ID != parent_ref.stats["ID"]: # if its a CPU it will be given a ID aswell
		return
		
	var owner_ID = col_stats.get("OWNER_ID") 
	if owner_ID == null:
		owner_ID = -1
		
	var damage = col_stats.get("DAMAGE")
	var object_UID = col_stats.get("UID")
	var heal_type = col_stats.get("HEAL_TYPE")
	var temp_heal_length = col_stats.get("TEMP_HEAL_LENGTH")
	
	if heal_type == Health.HealType.NONE:
		MpLogger.print_info("GENERIC_HITBOX: executing damage: " + str(damage) + " from col_key: " + col_key)
	
	if heal_type == null:
		heal_type = health_node.HealType.NONE
	
	if temp_heal_length == null:
		temp_heal_length = -1
		
	var display_effects = true
	
	# only displaying the effect if their health has not been already effected by it
	# (might have already been perdicted)

	if object_UID != null:
		if parent_ref.UIDS_health_effected.find(object_UID) == -1:
			display_effects = true
		else:
			display_effects = false
	else:
		object_UID = -1
		
	health_node.change_health(owner_ID, damage, col_key, heal_type, temp_heal_length,  object_UID, display_effects, !is_prediction)
	# if this is all just a prediction the actual health wont change because "real_health_change" was set to the opistite
	# of true (is_prediction)
