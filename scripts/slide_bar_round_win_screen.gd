extends RoundWinScreenGeneric

@export var color_rect: ColorRect
@export var looping_texts: Array[RichTextLabel]
@export var gradient_maps: Dictionary = {
	"RED": preload("res://Color Maps/Round_End_Screen_(RED).tres"),
	"BLUE": preload("res://Color Maps/Round_End_Screen_(BLUE).tres"),
	"GREEN": preload("res://Color Maps/Round_End_Screen_(GREEN).tres"),
	"YELLOW": preload("res://Color Maps/Round_End_Screen_(YELLOW).tres"),
}

func initailize(team_won: int):
	var game_tree: GAME = GameAutoload.game_tree_node
	team_dict = game_tree.teams[team_won]
	
	var before_bump: String = "     "
	var loop: String =  team_dict["TEAM_NAME"] + "     "
	loop = loop.repeat(10)
	
	for looping_text in looping_texts:
		looping_text.text = before_bump + loop
		looping_text.get_parent().initailize()
	
	var color_key: String = team_dict["COLOR_KEY"]
	var team_gradient: GradientTexture2D = gradient_maps[color_key]
	
	color_rect.material.set_shader_parameter("lut", team_gradient)
	
	$AnimationPlayer.play("round_end_animation")
	
	await GameAutoload.create_timer(card_select_timer).timeout

	if multiplayer.is_server():
		# start_new_round will be called after perk menu
		game_tree.start_card_selection.rpc()
		
	await $AnimationPlayer.animation_finished
	$"../../..".queue_free()
