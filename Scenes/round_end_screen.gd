extends CanvasLayer
class_name round_end_screen

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(team_won: String):
	var team_dict: Dictionary = GameAutoload.game_tree_node.teams[team_won]
	$Control/RichTextLabel.text = team_dict["TEAM_NAME"]
	
	$AnimationPlayer.play("round_end_animation")
	
