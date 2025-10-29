extends Node2D
class_name Health

@export var PID: int
@export var count_for_stats: bool = false
@export var object_is_player: bool = false
@export var parent: Node
@export var sprite: AnimatedSprite2D

@export var damage_blink_length: float
@export var damage_blink_mult: int

@export var low_health_blink_gate: int

var can_damage: bool

signal object_died

# meant to be called from rpc functions so network wide
func _ready() -> void:
	PID = parent.stats["PID"]
	#if its a cpu they would have their own unique PID as well
	#some randomly generated number that would be same for all intances of that
	#object
	GameAutoload.game_started.connect(on_new_round)
	GameAutoload.new_round.connect(on_new_round)
	GameAutoload.round_end_initiated.connect(on_round_end_initiated)
	GameAutoload.game_state_changed.connect(on_game_state_change)
	
func damage(victim_PID: int, persecutor_PID: int, damage: float):
	#MPLogger.print_info("HEALTH: on player "+ str(PID) +" determined as victim (" + str(victim_PID) + ") with damage: " + str(damage))
	if PID == victim_PID:
		
		if (parent.stats["HEALTH"] - damage) <= 0: 
			_on_death(victim_PID,persecutor_PID,damage)

		_count_stats(persecutor_PID, "DAMAGE", damage)
		_shader_code(victim_PID,persecutor_PID,damage)
		
		change_health(victim_PID,persecutor_PID,damage)
		
func change_health(victim_PID: int, persecutor_PID: int, damage: float):
	if !can_damage:
		return
		
	if object_is_player:
		GameAutoload.player_health_changed.emit(victim_PID, damage)
		
		if victim_PID == multiplayer.get_unique_id():
			var old_health = parent.stats["HEALTH"]
			var new_health = parent.stats["HEALTH"] - damage
			PersonalAutoload.your_health_changed.emit(damage, old_health, new_health)
			
	parent.stats["HEALTH"] -= damage
		
func _on_death(victim_PID: int, persecutor_PID: int, damage: float):
	if object_is_player:
		GameAutoload.player_died.emit(PID)
	
	_count_stats(persecutor_PID,"KILL", damage)
	object_died.emit()
	
func _count_stats(reciver_PID: int, type: String, damage: int):
	if !count_for_stats:
		return
		
	match type:
		"DAMAGE":
			GameAutoload.get_player_from_PID(reciver_PID, get_tree()).game_stats["DAMAGE_DONE"] += damage
	
		"KILL":
			GameAutoload.get_player_from_PID(reciver_PID, get_tree()).game_stats["KILLS"] += 1
			

func _shader_code(victim_PID: int, persecutor_PID: int, damage: float):
	if sprite == null:
		return
		
	if sprite.material.get_shader_parameter("blink_time_scale") != null:
				
		if parent.stats["HEALTH"] - damage > 0:
			var blink_time_scale = damage * damage_blink_mult
			sprite.material.set_shader_parameter("blink_time_scale", 20.0)
				
			if (parent.stats["HEALTH"] - damage) > low_health_blink_gate:
				var cooldown_timer = GameAutoload.create_timer(damage_blink_length,true)
				await cooldown_timer.timeout
				sprite.material.set_shader_parameter("blink_time_scale", 0.0)
			else:
				sprite.material.set_shader_parameter("blink_time_scale", 0.0)
	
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
			
	
