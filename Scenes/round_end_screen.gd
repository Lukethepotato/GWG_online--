extends CanvasLayer
class_name round_end_screen

@export var time_till_queuefree: float

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(team_won: String):
	var game_tree: GAME = GameAutoload.game_tree_node
	var team_dict: Dictionary = game_tree.teams[team_won]
	$Control/RichTextLabel.text = team_dict["TEAM_NAME"]
	
	$AnimationPlayer.play("round_end_animation")
	

	await $AnimationPlayer.animation_finished
	if multiplayer.is_server():
		#when complete, start_new_round will be called after perk menu
		var new_map_int = randf_range(0, game_tree.all_map_resources.size() -1)
		game_tree.start_new_round.rpc(new_map_int)
	
	var queue_timer = GameAutoload.create_timer(time_till_queuefree,true)
	await queue_timer.timeout
	queue_free()
	
