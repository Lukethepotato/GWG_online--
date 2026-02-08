extends BULLET_PERK
class_name BULLET_BREAK_EXPLO_PERK

@export var explo_prephab: PackedScene
@export var bullet_size_div = 6
#@export var bullet_size_limiter: float = 2

func on_stats_set():
	#MPLogger.print_info("BULL_BREAK_EXPLO_PERK: stats set recieved")
	parent_ref.bullet_break.connect(on_break)

func on_process():
	pass
	
func on_bounce():
	pass
	
func on_break():
	MpLogger.print_info("BULL_BREAK_EXPLO_PERK: bullet break now explode")
	var bullet_stats = parent_ref.stats
	var explo:EXPLOSION_CONTAINER = explo_prephab.instantiate()
	
	var player_owner: PLAYER = GameAutoload.get_player_from_PID(owner_PID)
	var explo_stats: Dictionary = player_owner.second_hand_stats["EXPLOSION"].duplicate()
	
	explo_stats["SIZE"] += (parent_ref.stats["SIZE"] / bullet_size_div)
	explo_stats["SIZE"] *= stacks 
	explo_stats["DAMAGE"] *= stacks
	explo_stats["PUSH_BACK"] *= stacks
	
	#var bullet_size_add = (bullet_stats["SIZE"] -1) / bullet_size_limiter
	#if bullet_size_add < 1:
		#bullet_size_add = 1
		#
	#explo_stats["SIZE"] += (bullet_size_add)
	# if just got the stats here in case i wanna do sum wit it later
	
	explo.initilize(owner_PID, explo_stats)
	GameAutoload.game_viewport.call_deferred("add_child", explo)
	explo.global_position = parent_ref.global_position
