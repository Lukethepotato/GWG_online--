extends Node2D
class_name Health

@export var PID: int
@export var count_for_stats: bool = false
@export var object_is_player: bool = false
@export var parent: Node
# meant to be called from rpc functions so network wide
func _ready() -> void:
	PID = parent.stats["PID"]

func damage(victim_PID: int, persecutor_PID: int, damage: float):
	if PID == victim_PID:
		parent.stats["HEALTH"] -= damage
		
	if count_for_stats:
		GameAutoload.get_player_from_PID(persecutor_PID, get_tree()).end_game_stats["DAMAGE_DONE"] += damage
		
		if (parent.stats["HEALTH"] - damage) <= 0: 
			GameAutoload.get_player_from_PID(persecutor_PID, get_tree()).end_game_stats["KILLS"] += 1
	
	#match node_given.get_node("."):
		#Bullet:
			#node_given.get_node(".")._destroy_bullet()	
		
			
	if object_is_player:
		GameAutoload.get_player_from_PID(victim_PID, get_tree()).emit_signal("died")
		GameAutoload.player_died.emit(PID)
		
