extends Node2D

@export var hitstop_man: HITSTOP_MAN
@export var camera : CAMERA_MAN
@export var explo_shake_levels: Array[float]
#@export var death_hitstop_length: float

func _ready() -> void:
	GameAutoload.player_shot.connect(on_player_shot)
	GameAutoload.player_really_died.connect(on_player_died)
	GameAutoload.explosion.connect(on_explosion)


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
	
func on_explosion(owner_PID: int, damage: int, size: float, pos: Vector2):	
	var player = GameAutoload.get_player_from_PID(owner_PID, GameAutoload.game_tree_node.get_tree())
	
	var cool_input = damage * (size)
	var cool_level: String = GameAutoload.get_cool_level(cool_input)

	match cool_level:
		"COOL_1":
			var shake_amount = explo_shake_levels[0]
			hitstop_man.start_slowmo(.075, .001)
			camera.shake(pos, shake_amount)
			#MPLogger.print_info("NET_COOL/LAME: cool level one happened")
			
		"COOL_2":
			var shake_amount = explo_shake_levels[1]
			
		"COOL_3":
			var shake_amount = explo_shake_levels[2]
			
		"COOL_4":
			var shake_amount = explo_shake_levels[3]
			
		"COOL_5":
			var shake_amount = explo_shake_levels[4]
	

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
		
