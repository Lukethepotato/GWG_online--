extends CanvasLayer
class_name round_end_screen

@export var time_till_queuefree: float
@export var win_team_text: RichTextLabel

@export var orgin_player_text: RichTextLabel
@export var player_names_parent: Node

# the winning teams dictionary
var team_dict: Dictionary

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(team_won: int):
	var game_tree: GAME = GameAutoload.game_tree_node
	team_dict = game_tree.teams[team_won]
	win_team_text.text = team_dict["TEAM_NAME"]
	
	var team_color: Color = team_dict["TEAM_COLOR"]
	win_team_text.add_theme_color_override("font_outline_color", team_color)
	
	set_player_names()
	
	$AnimationPlayer.play("round_end_animation")
	

	await $AnimationPlayer.animation_finished
	if multiplayer.is_server():
		# start_new_round will be called after perk menu
		game_tree.start_card_selection.rpc()
	
	var queue_timer = GameAutoload.create_timer(time_till_queuefree,true)
	await queue_timer.timeout
	queue_free()
	
# showing all the players on the winning team
func set_player_names():
	var player_pids = team_dict["TEAM_PLAYERS_PIDS"]

	var index = 0
	for PID: int in player_pids:
		var player: PLAYER = GameAutoload.get_player_from_PID(PID)
		
		# Duplicate creates a copy of the node
		var name_text: RichTextLabel
		
		if index == 0:
			name_text = orgin_player_text
		else:
			name_text = orgin_player_text.duplicate()
			
		var player_name = player.steam_stats["NAME"]
		name_text.text = player_name
		
		player_names_parent.add_child(name_text)
		
		index += 1
