extends Node2D
class_name Health

@export_group("Refrences:")
@export var parent: Node
@export var sprite: AnimatedSprite2D

@export_group("Prephabs:")
@export var pop_up_prephab: PackedScene

@export_group("Pop Up:")
@export var display_pop_ups: bool = true
@export var pop_up_radius: float
@export var offset: Vector2 = Vector2(0, 5)

@export_group("Damage Blink:")
@export var damage_blink_length: float
@export var damage_blink_mult: int

@export var low_health_blink_gate: int

@export var damage_blink_color: Color
@export var heal_blink_color: Color

@export_group("Outline:")
@export var outline_mat: Material
@export var color_mask_mat: Material

@export_group("")
@export var count_for_stats: bool = false
@export var object_is_player: bool = false
@export var self_dam_ignore_sources: Array[String] #sources of damage to igore if come from self

var object_id = -1
var can_damage: bool

signal object_died

# meant to be called from rpc functions so network wide
func _ready() -> void:
	if object_is_player:
		object_id = parent.stats["PID"]
	else:
		object_id = parent.stats["UID"]
	#if its a cpu they would have their own UID
	# and that would be set in place of PID

	GameAutoload.game_started.connect(on_new_round)
	GameAutoload.new_round.connect(on_new_round)
	GameAutoload.last_player_died.connect(on_round_end_initiated)
	GameAutoload.game_state_changed.connect(on_game_state_change)
	
func change_health(persecutor_PID: int, damage: int, source: String = "", heal: bool = false, object_UID: int = -1, display_effects = true, real_health_change = true):
	#MPLogger.print_info("HEALTH: on player "+ str(PID) +" determined as victim (" + str(object_id) + ") with damage: " + str(damage))
		
		var dead_stat = parent.stats.get("DEAD")
		
		if dead_stat != null:
			if dead_stat == true:
				return
		
		if display_effects:
			_display_effects(damage,heal)
			
		if real_health_change == false:
			return
		
		if heal == false:
			
			if (parent.stats["HEALTH"] - damage) <= 0: 
				_on_death(persecutor_PID,damage)
			
			_count_stats(persecutor_PID, "DAMAGE", damage)
			var defended_dam = defense_acounting(damage, source)
			if defended_dam > 0:
				inflict_damage(persecutor_PID, source, defended_dam)
			
		else:
			#called damage but really is heal amount
			_count_stats(persecutor_PID, "HEAL", damage)	
			inflict_heal(persecutor_PID,damage)
		
		if object_is_player:
			#put -1 when health effected by non object
			#example: player used active to heal them selfs
			if object_UID > 0:
				parent.UIDS_health_effected.append(object_UID)


func _display_effects(damage: int, heal = false):
	if display_pop_ups:
		_pop_up_display(damage, heal)
	
	if heal == false:
		_damage_shader(damage)
	else:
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
		
func inflict_damage( persecutor_PID: int, source: String, damage: int):
	if !can_damage:
		return
	if object_id == persecutor_PID:
		if self_dam_ignore_sources.has(source):
			return
		
	if object_is_player:
	
		GameAutoload.player_damaged.emit(object_id, damage)
		
		if object_id == multiplayer.get_unique_id():
			var old_health = parent.stats["HEALTH"]
			var new_health = parent.stats["HEALTH"] - damage
			PersonalAutoload.your_player_damaged.emit(damage, old_health, new_health)
			AudioParent.SFX_man.create_audio(SoundEffect.SOUND_EFFECT_TYPE.DAMAGED)
	
	parent.stats["HEALTH"] -= damage
	
func inflict_heal(persecutor_PID: int, heal: int):
	if object_is_player:
		GameAutoload.player_healed.emit(object_id, heal)
		
		if object_id == multiplayer.get_unique_id():
			var old_health = parent.stats["HEALTH"]
			var new_health = parent.stats["HEALTH"] + heal
			PersonalAutoload.your_player_healed.emit(heal, old_health, new_health)
	
	var heal_mult = 1
	if parent.second_hand_stats["HEALING"]["MULT"] != null:
		heal_mult =  parent.second_hand_stats["HEALING"]["MULT"]
	parent.stats["HEALTH"] += heal * heal_mult
	#need to add somthing to prohibbit healing over max health
			
func _on_death(persecutor_PID: int, damage: int):
	if object_is_player:
		GameAutoload.player_died.emit(object_id)
		
		var round_index = GameAutoload.game_tree_node.round_stats.size() -1
		GameAutoload.game_tree_node.round_stats[round_index]["PLAYER_DEATH_ORDER"].append(object_id)
		
		if multiplayer.get_unique_id() == persecutor_PID:
			var player = GameAutoload.get_player_from_PID(object_id)
			AudioParent.SFX_man.create_2d_audio_at_location(player.global_position, SoundEffect.SOUND_EFFECT_TYPE.KILL)
			
		#if GameAutoload.alive_players.size() == 2:
			#GameAutoload.last_player_died.emit()
			
		# done in game script
	
	_count_stats(persecutor_PID,"KILL", damage)
	object_died.emit()
	
func _count_stats(reciver_PID: int, type: String, damage: int):
	if !count_for_stats:
		return
		
	if reciver_PID == -1 || GameAutoload.get_player_from_PID(reciver_PID) == null:
		return
		
	match type:
		"FALL":
			pass
		"DAMAGE":
			GameAutoload.get_player_from_PID(reciver_PID).game_stats["DAMAGE_DONE"] += damage
	
		"KILL":
			GameAutoload.get_player_from_PID(reciver_PID).game_stats["KILLS"] += 1
			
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
		if object_is_player:
			parent._reset_outline_color()
		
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
	if object_is_player:
		parent._reset_outline_color()
				
	sprite.material.set_shader_parameter("blink_color", heal_blink_color)
	sprite.material.set_shader_parameter("blink_time_scale", 20.0)
			
	var cooldown_timer = GameAutoload.create_timer(damage_blink_length,true)
	await cooldown_timer.timeout
	sprite.material.set_shader_parameter("blink_time_scale", 0.0)

func _pop_up_display(damage: int, is_heal: bool):
	# need to make sure THIS NODE is in the center of the object
	# inorder for the radis to work
	var pos = GameAutoload.get_random_position_in_radius(global_position, pop_up_radius)
	var pop_up: HealthChangePopUp = pop_up_prephab.instantiate()
	
	GameAutoload.game_viewport.add_child(pop_up)
	pop_up.global_position = pos + offset
	
	pop_up.initlize(damage, is_heal)

func on_new_round(map):
	if sprite.material.get_shader_parameter("blink_time_scale") != null:
		sprite.material.set_shader_parameter("blink_time_scale", 0.0)
	
	can_damage = true
	
func on_round_end_initiated():
	can_damage = false

func on_game_state_change(new_game_state: int, old_game_state: int):
	match new_game_state:
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.LOBBY:
			can_damage = false
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.GAME:
			can_damage = true
			
		GameAutoload.game_tree_node.SYNCED_GAME_STATE.END_SCREEN:
			can_damage = false
			
	
