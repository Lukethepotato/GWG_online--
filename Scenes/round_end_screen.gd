extends CanvasLayer
class_name round_end_screen

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(winner_PID: int):
	var winner_player: PLAYER = GameAutoload.get_player_from_PID(winner_PID, get_tree())
	$Control/RichTextLabel.text = winner_player.steam_stats["NAME"]
	
	$AnimationPlayer.play("round_end_animation")
	
