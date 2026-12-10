extends Node2D
class_name Health

@export_group("Refrences:")
@export var parent: Node
@export var sprite: AnimatedSprite2D

@export_group("Prephabs:")
@export var pop_up_prephab: PackedScene

@export_group("Pop Up:")
@export var display_pop_ups: bool = true
@export var pop_up_radius: float = 30
@export var offset: Vector2 = Vector2(0, 5)

@export_group("Damage Blink:")
@export var use_damage_blink: bool = true
@export var use_heal_blink: bool = true
@export var damage_blink_length: float = 1.0
@export var damage_blink_mult: int = 7

@export var low_health_blink_gate: int = 2

@export var damage_blink_color: Color = Color("f9003f")
@export var heal_blink_color: Color = Color("00be3a")

@export_group("Outline:")
@export var outline_mat: Material = preload("res://materials/pixel_outline_shader.tres")
@export var color_mask_mat: Material = preload("res://materials/color_mask_mat.tres")

@export_group("Settings")
@export var ignore_game_states: Array[GAME.SYNCED_GAME_STATE] = [GAME.SYNCED_GAME_STATE.LOBBY, GAME.SYNCED_GAME_STATE.PRE_GAME, GAME.SYNCED_GAME_STATE.END_SCREEN] # Game states that it will ignore all health changes
@export var self_dam_ignore_sources: Array[String] #sources of damage to igore if come from self

@export_group("")
@export var hurt_sfx: SoundEffect = preload("res://Resources/sound_effects/1_damaged.tres")
@export var death_sfx: SoundEffect
@export var max_temp_health = 6
@export var count_for_stats: bool = false

enum HealType {
	NONE,
	BASIC,
	TEMP,	
}

var object_id = -1
var last_dam_source_pos: Vector2
var can_damage: bool = true

signal object_died(damage: int, source: String)



# meant to be called from rpc functions so network wide
func _ready() -> void:
	#if its a cpu they would have their own UID
	# and that would be set in place of ID

	GameAutoload.game_started.connect(on_new_round)
	GameAutoload.new_round.connect(on_new_round)
	#GameAutoload.last_player_died.connect(on_round_end_initiated)
	GameAutoload.game_state_changed.connect(on_game_state_change)
	
func change_health(persecutor_ID: int, damage: int, source: String = "", heal_type: HealType = HealType.NONE, temp_heal_length = -1,  object_UID: int = -1, display_effects = true, real_health_change = true):
	#MPLogger.print_info("HEALTH: on player "+ str(ID) +" determined as victim (" + str(object_id) + ") with damage: " + str(damage))
		
		var dead_stat = parent.stats.get("DEAD")
		
		if dead_stat != null:
			if dead_stat == true:
				return
		
		if display_effects:
			_display_effects(damage, heal_type)
			
		if real_health_change == false:
			return
		
		if heal_type == HealType.NONE:
			
			if ((parent.stats["HEALTH"] + parent.stats["TEMP_HEALTH"])- damage) <= 0: 
				
				if parent.is_player:
					if object_id == multiplayer.get_unique_id():
						_on_death.rpc(object_id, persecutor_ID, damage, source)
						
				else:
					_on_death(object_id ,persecutor_ID,damage, source)
					
				return
			
			_count_stats(persecutor_ID, "DAMAGE", damage)
			var defended_dam = defense_acounting(damage, source)
			if defended_dam > 0:
				inflict_damage(persecutor_ID, source, defended_dam)
			
		else:
			#called damage but really is heal amount
			match heal_type:
				HealType.BASIC:
					_count_stats(persecutor_ID, "HEAL", damage)	
					inflict_heal(persecutor_ID,damage)
				HealType.TEMP:
					inflict_temp_heal(persecutor_ID, damage, temp_heal_length)
		

		if object_UID > 0:
			parent.UIDS_health_effected.append(object_UID)
			if GameAutoload.get_object_from_UID(object_UID) != null:
				last_dam_source_pos = GameAutoload.get_object_from_UID(object_UID).global_position
			#put -1 when health effected by non object
			#example: player used active to heal them selfs
		else:
			last_dam_source_pos = Vector2.ZERO

func _display_effects(damage: int, heal_type: HealType = HealType.NONE):
	if display_pop_ups:
		_pop_up_display(damage, heal_type)
	
	match heal_type:
		HealType.NONE:
			_damage_shader(damage)
		HealType.BASIC:
			_heal_shader(damage)	
		
# returns damage after defense subracted and plays sheild animation if done	
func defense_acounting(pre_damage: int, source: String) -> int:
	var post_dam: int = pre_damage
	var defense = parent.defense.get(source)
	if defense != null:
		if defense > 0:
			pass
			# has defense!
			# maybe do sheild anim here
		else:
			pass
			# has weakness ):
			# maybe do sad weak shader
			
		post_dam -= defense
	return post_dam
		
func inflict_damage( persecutor_ID: int, source: String, damage: int, play_effects = true):
	if !can_damage:
		return
	if object_id == persecutor_ID:
		if self_dam_ignore_sources.has(source):
			return
	
	var old_health = parent.stats["HEALTH"]
	var old_temp_health = parent.stats["TEMP_HEALTH"]
	
	# actual damage acounting
	parent.stats["TEMP_HEALTH"] -= damage
	if parent.stats["TEMP_HEALTH"] < 0:
		parent.stats["HEALTH"] += parent.stats["TEMP_HEALTH"] # cuz temp health is negitive in this case works out
		parent.stats["TEMP_HEALTH"] = 0
		
	var new_health = parent.stats["HEALTH"]
	var new_temp_health = parent.stats["TEMP_HEALTH"]
	
		
	if play_effects:
		if hurt_sfx != null:
			AudioParent.SFX_man.create_2d_audio_at_location(global_position,hurt_sfx.type)
	
		if parent.is_player:
			GameAutoload.player_damaged.emit(object_id, damage, source)
			
			
	if object_id == multiplayer.get_unique_id() && parent.is_player:	
		PersonalAutoload.your_player_damaged.emit(damage, old_health, new_health, old_temp_health, new_temp_health)
			#if play_effects:
				#AudioParent.SFX_man.create_audio(SoundEffect.SOUND_EFFECT_TYPE.DAMAGED)
		
	
func inflict_heal(persecutor_ID: int, heal: int):
	var old_health = parent.stats["HEALTH"]
	
	var heal_mult = 1
	if parent.second_hand_stats["HEALING"]["MULT"] != null:
		heal_mult =  parent.second_hand_stats["HEALING"]["MULT"]
		
	# actual healing acounting
	parent.stats["HEALTH"] += heal * heal_mult
	
	
	if parent.stats["HEALTH"] > parent.stats["MAX_HEALTH"]:
		parent.stats["HEALTH"] = parent.stats["MAX_HEALTH"]
		
	var new_health = parent.stats["HEALTH"]
	
	
	if parent.is_player	&& old_health != new_health:
		GameAutoload.player_healed.emit(object_id, heal)
		
		if object_id == multiplayer.get_unique_id():
			PersonalAutoload.your_player_healed.emit(heal, old_health, new_health)
	#need to add somthing to prohibbit healing over max health
	
func inflict_temp_heal(persecutor_ID: int, heal: int, length: float = -1):
	var old_temp_health = parent.stats["TEMP_HEALTH"]
			
	var heal_mult = 1
	if parent.second_hand_stats["HEALING"]["MULT"] != null:
		heal_mult =  parent.second_hand_stats["HEALING"]["MULT"]
		
		
	parent.stats["TEMP_HEALTH"] += heal * heal_mult
	
	
	var new_temp_health = parent.stats["TEMP_HEALTH"]
	if parent.is_player:
		if object_id == multiplayer.get_unique_id():
			PersonalAutoload.your_player_temp_healed.emit(heal, old_temp_health, new_temp_health)
			
	if length != -1:
		await GameAutoload.create_timer(length).timeout
		if parent.stats["TEMP_HEALTH"] > 0:
			inflict_damage(parent.stats["ID"], "", parent.stats["TEMP_HEALTH"], false)
			
			
@rpc("call_local","any_peer","reliable")			
func _on_death(_object_id: int, persecutor_ID: int, damage: int, source: String):
	if object_id != _object_id:
		return
	parent.stats["HEALTH"] = 0
	parent.stats["TEMP_HEALTH"] = 0
		
	if parent.is_player:
		GameAutoload.player_died.emit(object_id)
		
		var round_index = GameAutoload.game_tree_node.round_stats.size() -1
		GameAutoload.game_tree_node.round_stats[round_index]["PLAYER_DEATH_ORDER"].append(object_id)
		
		if multiplayer.get_unique_id() == persecutor_ID:
			var player = GameAutoload.get_player_from_ID(object_id)
			AudioParent.SFX_man.create_2d_audio_at_location(player.global_position, SoundEffect.SOUND_EFFECT_TYPE.KILL)
	else:
		AudioParent.SFX_man.create_2d_audio_at_location(global_position, death_sfx.type)
			
		#if GameAutoload.alive_players.size() == 2:
			#GameAutoload.last_player_died.emit()
			
		# done in game script
	var killer: PLAYER = GameAutoload.get_player_from_ID(persecutor_ID)
	if killer != null:
		if parent.is_player:
			MpLogger.print_important("HEALTH: player: " + parent.steam_stats["NAME"] + " was killed by: " + killer.steam_stats["NAME"])
		else:
			MpLogger.print_info("HEALTH: object: " + str(parent.stats["ID"]) + ", Name: " + parent.name + ", was killed by player: " + killer.steam_stats["NAME"])
	else:
		if parent.is_player:
			MpLogger.print_important("HEALTH: player: " + parent.steam_stats["NAME"] + " was killed by OBJECT")
		else:
			MpLogger.print_info("HEALTH: object: " + str(parent.stats["ID"]) + ", Name: " + parent.name + ", was killed by OBJECT")
			
	_count_stats(persecutor_ID,"KILL", damage)
	object_died.emit(damage, source)
	parent.stats["DEAD"] = true
	
func _count_stats(reciver_ID: int, type: String, damage: int):
	if !count_for_stats:
		return
		
	if reciver_ID == -1 || GameAutoload.get_player_from_ID(reciver_ID) == null:
		return
		
	match type:
		"FALL":
			pass
		"DAMAGE":
			GameAutoload.get_player_from_ID(reciver_ID).game_stats["DAMAGE_DONE"] += damage
	
		"KILL":
			GameAutoload.get_player_from_ID(reciver_ID).game_stats["KILLS"] += 1
			
		"HEAL":
			pass
			
			#track this as well maybe (:
			
			#keep in mind the persicuter is the one being credited
			#so if you wanna make some stat show of who was the best healer
			#or who healed themselfs the most you would have to have some
			#specifications and input the victim as well			

func _damage_shader( damage: int):
	if sprite == null:
		return

	
	if parent.stats["HEALTH"] - damage > 0:
		sprite.material = color_mask_mat
		
		var cool_timer = GameAutoload.create_timer(.1,true)
		await cool_timer.timeout
		sprite.material  = outline_mat.duplicate()
		if parent.is_player:
			parent._reset_outline_color()
		
		if use_damage_blink:
			var blink_time_scale = damage * damage_blink_mult
			sprite.material.set_shader_parameter("blink_color", damage_blink_color)
			sprite.material.set_shader_parameter("blink_time_scale", blink_time_scale)
					
			var timer = GameAutoload.create_timer(1,true)
			await timer.timeout
			if (parent.stats["HEALTH"] - damage) > low_health_blink_gate:
				var cooldown_timer = GameAutoload.create_timer(damage_blink_length,true)
				await cooldown_timer.timeout
				sprite.material.set_shader_parameter("blink_time_scale", 0.0)
			else:
				sprite.material.set_shader_parameter("blink_time_scale", 0.0)

func _heal_shader( heal: int):
	if sprite == null:
		return
		
	sprite.material  =outline_mat.duplicate()
	if parent.is_player:
		parent._reset_outline_color()
				
	if use_heal_blink:
		sprite.material.set_shader_parameter("blink_color", heal_blink_color)
		sprite.material.set_shader_parameter("blink_time_scale", 20.0)
				
		var cooldown_timer = GameAutoload.create_timer(damage_blink_length,true)
		await cooldown_timer.timeout
		sprite.material.set_shader_parameter("blink_time_scale", 0.0)

func _pop_up_display(damage: int, heal_type: HealType):
	# need to make sure THIS NODE is in the center of the object
	# inorder for the radis to work
	var pos = GameAutoload.get_random_position_in_radius(global_position, pop_up_radius)
	var pop_up: HealthChangePopUp = pop_up_prephab.instantiate()
	
	GameAutoload.game_viewport.add_child(pop_up)
	pop_up.global_position = pos + offset
	
	pop_up.initlize(damage, heal_type)
	
func get_last_damage_source_dir() -> Vector2:
	if last_dam_source_pos == Vector2.ZERO:
		return Vector2.ZERO
		
	return (global_position - last_dam_source_pos).normalized()

func on_new_round(map):
	if sprite.material.get_shader_parameter("blink_time_scale") != null:
		sprite.material.set_shader_parameter("blink_time_scale", 0.0)
	
	can_damage = true
	
#func on_round_end_initiated():
	#can_damage = false

func on_game_state_change(new_game_state: int, old_game_state: int):
	match new_game_state:
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY:
			can_damage = false
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME:
			can_damage = true
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.END_SCREEN:
			can_damage = false
			
	
