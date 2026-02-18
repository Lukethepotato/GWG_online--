extends CanvasLayer
class_name round_end_screen

@export var win_team_text: RichTextLabel

@export var orgin_player_text: RichTextLabel
@export var player_names_parent: Node

# this is just the timer untill the server sends out the rpc
# not when it actually happens (it waits for a checkpoint)
@export var card_select_timer: float = 4
# the winning teams dictionary
var team_dict: Dictionary

func _ready() -> void:
	pass

#called from rpc so happens on every device
func initailize(team_won: int):
	var game_tree: GAME = GameAutoload.game_tree_node
	team_dict = game_tree.teams[team_won]
	win_team_text.text = team_dict["TEAM_NAME"] + " won round"
	
	var team_color: Color = team_dict["TEAM_COLOR"]
	win_team_text.add_theme_color_override("font_outline_color", team_color)
	
	set_player_names()
	
	$AnimationPlayer.play("round_end_animation")
	
	await GameAutoload.create_timer(card_select_timer).timeout

	if multiplayer.is_server():
		# start_new_round will be called after perk menu
		game_tree.start_card_selection.rpc()
		
	await $AnimationPlayer.animation_finished
	queue_free()
	
# showing all the players on the winning team
func set_player_names():
	if NetworkAutoload.peer == null:
		return
	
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
			player_names_parent.add_child(name_text)
			
		var player_name = player.steam_stats["NAME"]
		name_text.text = player_name
		
		
		index += 1
