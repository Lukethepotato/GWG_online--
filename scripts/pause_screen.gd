extends CanvasLayer
class_name PauseScreen

@export_group("Refrences")
@export var anim_player: AnimationPlayer
@export var quit_but: BUTTON_CLASS
@export var resume: BUTTON_CLASS

func _ready() -> void:
	quit_but.pressed.connect(quit_pressed)
	resume.pressed.connect(resume_pressed)
	
	enable_player(false)
	anim_player.play("start")


func quit_pressed():
	PersonalAutoload.gracefull_disconect()
	remove_pause_screen()
	
func resume_pressed():
	enable_player(true)
	remove_pause_screen()
	
func remove_pause_screen():
	anim_player.play("end")
	await anim_player.animation_finished
	queue_free()

func enable_player(enable: bool):
	if GameAutoload.game_tree_node.active_game_sate == GAME.SYNCED_GAME_STATE.GAME:
		
		if enable == false:
			PersonalAutoload.governed_player._enable_player(false, true, true, false, true, true)
			
		elif enable == true:
			PersonalAutoload.governed_player._enable_player(true, true, true, true, true, true) # some possible problems here
