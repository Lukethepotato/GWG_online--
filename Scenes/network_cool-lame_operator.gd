extends Node2D

@export var hitstop_man: HITSTOP_MAN
#@export var death_hitstop_length: float

func _ready() -> void:
	GameAutoload.player_shot.connect(on_player_shot)
	GameAutoload.player_really_died.connect(on_player_died)


func on_player_shot(PID: int, shooter_PID: int, damage: int,speed: int, position: Vector2):
	var player = GameAutoload.get_player_from_PID(PID, GameAutoload.game_tree_node.get_tree())
	if player.stats["DEAD"] == true:
		return
		#if they die will do die cool effects not both
	
	var cool_input = damage * (speed / 75)
	var cool_level: String = GameAutoload.get_cool_level(cool_input)

	match cool_level:
		"COOL_1":
			hitstop_man.start_slowmo(.05, .001)
			MPLogger.print_info("NET_COOL/LAME: cool level one happened")
			
		"COOL_2":
			pass
			
		"COOL_3":
			pass
			
		"COOL_4":
			pass
			
		"COOL_5":
			pass
			
	MPLogger.print_info("NET_COOL/LAME: on player shot effects")
	
func on_player_died(PID: int):
	if GameAutoload.alive_players.size() < 2:
		on_last_player_died(PID)
		return
		#checking that not last kill so we can do last kill effects alone
	
	hitstop_man.start_slowmo(.1, .001)
	
func on_last_player_died(PID: int):
	if GameAutoload.alive_players.size() != 1:
		MpLogger.print_error("NET_COOL: should be only one player left")
		push_error("ERROR")
		return
		
	hitstop_man.critical_impact()
		
