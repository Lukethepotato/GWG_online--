extends AnimatedSprite2D
class_name PlayerCage

@export var goblin_sprite: AnimatedSprite2D
@export var slide_start_time_vari: float = .5
@export var player_name_container: Control
@export var y_var: float = 15

func _ready() -> void:
	player_name_container.cage_slide_right.connect(cage_slide_right)
	GameAutoload.player_changed_team.connect(update_outline_color)
	
	set_rand_y_pos()
	play_on_both("drop") 
	visible = true
	await animation_finished
	update_outline_color()
	play_on_both("idle")
	
func set_rand_y_pos():
	var y_var_set: float = randf_range(-y_var, y_var / 2) # dont want to go past name template
	position.y += y_var_set
	

# runs when "cage_slide_right" emmits on parent
func cage_slide_right():
	var start_delay: float = randf_range(0, slide_start_time_vari)
	var start_delay_timer: Timer = GameAutoload.create_timer(start_delay)
	await start_delay_timer.timeout
	play_on_both("slide right")
	await animation_finished
	queue_free()
	

# sets the outline to the team color of the player whose name panel this cage is on
func update_outline_color():
	var pid: int = get_parent().assigned_pid
	
	for team: Dictionary in GameAutoload.game_tree_node.teams:
		if team["TEAM_PLAYERS_IDS"].has(pid):
			goblin_sprite.material = goblin_sprite.material.duplicate()
			goblin_sprite.material.set_shader_parameter("outline_color", team["TEAM_COLOR"])
			return

func play_on_both(anim: String):
	play(anim)
	goblin_sprite.play(anim)
	
