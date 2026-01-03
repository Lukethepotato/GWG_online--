extends VSplitContainer

@export var team_text_ref: RichTextLabel
@export var name_text_ref: RichTextLabel

@export var name_text_parent: Node

func _ready() -> void:
	var game_tree: GAME = GameAutoload.game_tree_node
	var team_won_index: int = game_tree.team_stats["STANDINGS"][0]
	var team_won: Dictionary = game_tree.teams[team_won_index]
	
	set_team_name(team_won)
	set_player_names(team_won)
	

func set_team_name(team_dict: Dictionary):
	team_text_ref.text = team_dict["TEAM_NAME"]
	
func set_player_names(team_dict: Dictionary):
	GameAutoload.display_teams_player_names(team_dict,name_text_ref, name_text_parent)
	
