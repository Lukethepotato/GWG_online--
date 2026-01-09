extends Node2D

@export var hitstop_man: HITSTOP_MAN
@export var camera : CAMERA_MAN

@export_group("Explo Settings")
@export var explo_thres: Array[float]
@export var explo_shake_levels: Array[float]
@export var explo_stop_length_levs: Array[float]

@export_group("Player Shot")
@export var shot_thres: Array[float]
@export var shot_stop_length_levs: Array[float]

@export_group("Melee Attack")
@export var attack_dam_thres: Array[int]
@export var melee_stop_length_levs: Array[float]

#@export var death_hitstop_length: float

func _ready() -> void:
	GameAutoload.player_shot.connect(on_player_shot)
	GameAutoload.player_really_died.connect(on_player_died)
	GameAutoload.last_player_died.connect(on_last_player_died)
	GameAutoload.explosion.connect(on_explosion)
	GameAutoload.player_meleed.connect(on_player_meleed)


func on_player_shot(PID: int, shooter_PID: int, damage: int,speed: int, position: Vector2):
	var player = GameAutoload.get_player_from_PID(PID)
	if player.stats["DEAD"] == true:
		return
		#if they die will do die cool effects not both
	
	var input = damage * (speed / 75)
	var level: int = GameAutoload.find_threshold_index(input, shot_thres)

	var hit_stop_length = shot_stop_length_levs[level]
	hitstop_man.start_slowmo(hit_stop_length, .001)

	MpLogger.print_info("NETWORK_OP: Shot reached level: " + str(level) + ", DAMAGE: " + str(damage) + ", SPEED: "+ str(speed))
	match level:
		0:
			pass
			
		1:
			pass
			
		2:
			pass
			
		3:
			pass
			
		4:
			pass
			
func on_player_meleed(PID: int, persicuter_PID: int, damage: int, position: Vector2):
	var player = GameAutoload.get_player_from_PID(PID)
	if player.stats["DEAD"] == true:
		return
		#if they die will do die cool effects not both
	
	var input = damage 
	var level: int = GameAutoload.find_threshold_index(input, attack_dam_thres)

	var hit_stop_length = shot_stop_length_levs[level]
	hitstop_man.start_slowmo(hit_stop_length, .001)

	MpLogger.print_info("NETWORK_OP: Shot reached level: " + str(level) + ", DAMAGE: " + str(damage))
	match level:
		0:
			pass
			
		1:
			pass
			
		2:
			pass
			
		3:
			pass
			
		4:
			pass
			
	#MPLogger.print_info("NET_COOL/LAME: on player shot effects")
	
func on_explosion(owner_PID: int, damage: int, size: float, pos: Vector2):	
	var player = GameAutoload.get_player_from_PID(owner_PID)
	
	var input = damage * (size)
	var level: int = GameAutoload.find_threshold_index(input, explo_thres)
	
	var shake_amount = explo_shake_levels[level]
	camera.shake(pos, shake_amount)
		
	var hit_stop_length = explo_stop_length_levs[level]
	if hit_stop_length > 0:
		hitstop_man.start_slowmo(hit_stop_length, .001)
	
	MpLogger.print_info("NETWORK_OP: Explosion reached level: " + str(level) + ", DAMAGE: " + str(damage) + ", SIZE: "+ str(size))
	
	match level:
		0:
			pass
			#MPLogger.print_info("NET_COOL/LAME: cool level one happened")
			
		1:
			pass
			
		2:
			pass
			
		3:
			pass
			
		4:
			pass
	

func on_player_died(PID: int):
	if GameAutoload.alive_players.size() < 2:
		return
		#checking that not last kill so we can do last kill effects alone
	
	hitstop_man.start_slowmo(.1, .001)
	
func on_last_player_died(PID: int):
	MPLogger.print_important("NETWORK_OP: player died effect apply")
	hitstop_man.critical_impact()
		
