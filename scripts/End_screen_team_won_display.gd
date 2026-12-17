extends VBoxContainer

@export var team_text_ref: RichTextLabel
@export var name_text_pannel_ref: PanelContainer

@export var name_text_parent: Node

func _ready() -> void:
	var game_tree: GAME = GameAutoload.game_tree_node
	var team_won_index: int = game_tree.team_stats["STANDINGS"][0]
	var team_won: Dictionary = game_tree.teams[team_won_index]
	
	set_team_name(team_won)
	set_player_names(team_won)

func set_team_name(team_dict: Dictionary):
	team_text_ref.text = team_dict["TEAM_NAME"]
	team_text_ref.add_theme_color_override("default_color", team_dict["TEAM_COLOR"])
	
func set_player_names(team_dict: Dictionary):
	#GameAutoload.display_teams_player_names(team_dict,name_text_ref, name_text_parent)
	var player_IDs = team_dict["TEAM_PLAYERS_IDS"]
		
	var index = 0
	for ID: int in player_IDs:
		var player: PLAYER = GameAutoload.get_player_from_ID(ID)
			
		# Duplicate creates a copy of the node
		var pannel: PanelContainer
			
		if index == 0:
			pannel = name_text_pannel_ref
		else:
			pannel = name_text_pannel_ref.duplicate()
				
		var player_name = player.steam_stats["NAME"]
		pannel.get_child(0).text = player_name
			
		name_text_parent.add_child(pannel)
		
		index += 1
