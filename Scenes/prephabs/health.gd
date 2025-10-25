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

var time_since_last_damaged: float = 0
# meant to be called from rpc functions so network wide
func _ready() -> void:
	PID = parent.stats["PID"]
	GameAutoload.game_started.connect(on_new_round)
	GameAutoload.new_round.connect(on_new_round)
	
	
func _process(delta: float) -> void:
	time_since_last_damaged += delta

func damage(victim_PID: int, persecutor_PID: int, damage: float):
	#MPLogger.print_info("HEALTH: on player "+ str(PID) +" determined as victim (" + str(victim_PID) + ") with damage: " + str(damage))
	if PID == victim_PID:
		
		if (parent.stats["HEALTH"] - damage) <= 0: 
			GameAutoload.get_player_from_PID(persecutor_PID, get_tree()).game_stats["KILLS"] += 1

			if object_is_player:
				#MPLogger.print_info("HEALTH: "+ str(multiplayer.get_unique_id()) + " has emmit player" + str(PID) + " died")
				#GameAutoload.get_player_from_PID(victim_PID, get_tree()).emit_signal("died")
				GameAutoload.player_died.emit(PID)
				
				
		if count_for_stats:
			GameAutoload.get_player_from_PID(persecutor_PID, get_tree()).game_stats["DAMAGE_DONE"] += damage
			
		if sprite != null:
			#detecting if outline sprite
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
		
		time_since_last_damaged = 0
		parent.stats["HEALTH"] -= damage
	
func on_new_round(map):
	if sprite.material.get_shader_parameter("blink_time_scale") != null:
		sprite.material.set_shader_parameter("blink_time_scale", 0.0)
		
