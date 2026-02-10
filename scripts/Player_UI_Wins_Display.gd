extends Control

@export_group("Refrences")
@export var left_bar: TextureRect
@export var right_bar: TextureRect

@export var left_name: RichTextLabel
@export var right_name: RichTextLabel

@export var left_score: RichTextLabel
@export var right_score: RichTextLabel

@export var to_win_text: RichTextLabel

@export var anim_player: AnimationPlayer

@export_group("Settings")
@export var max_score_displayed: int = 99

func _ready() -> void:
	GameAutoload.game_state_changed.connect(game_state_changed) 

func game_state_changed(new_state: GAME.SYNCED_GAME_STATE, old_state):
	match new_state:
		GAME.SYNCED_GAME_STATE.PRE_ROUND_END:
			update_display()
			
			await GameAutoload.create_timer(1).timeout
			
			anim_player.play("up")
			await anim_player.animation_finished
			anim_player.play("idle")
			
			await GameAutoload.create_timer(3).timeout
			
			anim_player.play("down")

func update_display():
	
	# === finding correct teams ===
	
	var your_team_id: int = PersonalAutoload.governed_player.team_key_refrence
	var other_team_id: int = -1
	
	var standings: Array[int] = GameAutoload.game_tree_node.team_stats["STANDINGS"]
	
	if your_team_id == standings[0]:
		other_team_id = standings[1]
	else:
		other_team_id = standings[0]
		
	var your_team: Dictionary = GameAutoload.game_tree_node.teams[your_team_id]
	var other_team: Dictionary =  GameAutoload.game_tree_node.teams[other_team_id]

	update_text(your_team, other_team)
	update_bar_colors(your_team, other_team)
	

func update_text(your_team: Dictionary, other_team: Dictionary):
	# updating team score text:
	
	left_score.text = str(your_team["ROUNDS_WON"])
	left_name.text = your_team["TEAM_NAME"].substr(0, 3).to_upper()
	# sets left name text to the first 3 letters of your team name in upper case
	
	right_score.text = str(other_team["ROUNDS_WON"])
	right_name.text = other_team["TEAM_NAME"].substr(0, 3).to_upper()
	# sets right name text to the first 3 letters of your team name in upper case
	
	
	
	# updating to win text:
	
	var num_to_win: int = GameAutoload.game_tree_node.rounds_to_win_game
	to_win_text.text = str(num_to_win) + "  TO  WIN"
	
	
func update_bar_colors(your_team: Dictionary, other_team: Dictionary):
	left_bar.material.set_shader_parameter("tint_color", your_team["TEAM_COLOR"])
	right_bar.material.set_shader_parameter("tint_color", other_team["TEAM_COLOR"])
