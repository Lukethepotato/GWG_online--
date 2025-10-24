extends CanvasLayer
class_name round_end_screen

@export var time_till_queuefree: float
@export var winner_text: RichTextLabel

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(team_won: int):
	var game_tree: GAME = GameAutoload.game_tree_node
	var team_dict: Dictionary = game_tree.teams[team_won]
	winner_text.text = team_dict["TEAM_NAME"]
	
	$AnimationPlayer.play("round_end_animation")
	

	await $AnimationPlayer.animation_finished
	if multiplayer.is_server():
		#when complete, start_new_round will be called after perk menu
		game_tree.start_new_round.rpc(GameAutoload.get_random_map_index())
	
	var queue_timer = GameAutoload.create_timer(time_till_queuefree,true)
	await queue_timer.timeout
	queue_free()
	
