extends CanvasLayer
class_name PauseScreen

@export_group("Refrences")
@export var anim_player: AnimationPlayer
@export var quit_but: BUTTON_CLASS
@export var resume: BUTTON_CLASS
@export var settings_but: BUTTON_CLASS
@export_group("Prefabs")
@export var settings_prefab: PackedScene

var settings_ref: Settings

func _ready() -> void:
	quit_but.pressed.connect(quit_pressed)
	resume.pressed.connect(resume_pressed)
	settings_but.pressed.connect(settings_pressed)
	PersonalAutoload.set_default_focus(resume)
	enable_player(false)
	
	var game: GAME = GameAutoload.game_tree_node
	
	game.active_pause_state = GAME.PAUSE_STATE.ANIMATION
	game.pause_screen_ref = self
	
	anim_player.play("start")
	await anim_player.animation_finished
	game.active_pause_state = GAME.PAUSE_STATE.PAUSED

func _input(event: InputEvent) -> void:
	if not (event.is_action_pressed("escape") or event.is_action_pressed("ui_cancel")): # ui_cancel = B on a controller
		return
	if settings_ref == null:
		resume_pressed()

func quit_pressed():
	PersonalAutoload.gracefull_disconect()
	remove_pause_screen()
	
func resume_pressed():
	enable_player(true)
	remove_pause_screen()
	
func settings_pressed():
	settings_but.release_focus() # hidden menus still get key/controller presses, so don't leave a button selected
	hide()
	settings_ref = settings_prefab.instantiate()
	settings_ref.closed.connect(_on_settings_closed)

	GameAutoload.game_tree_node.add_child(settings_ref)

func _on_settings_closed():
	show()
	PersonalAutoload.set_default_focus(settings_but)

	
func remove_pause_screen():
	var game: GAME = GameAutoload.game_tree_node
	
	game.active_pause_state = GAME.PAUSE_STATE.ANIMATION
	anim_player.play("end")
	await anim_player.animation_finished
	game.active_pause_state = GAME.PAUSE_STATE.NOT_PAUSED
	queue_free()

func enable_player(enable: bool):
	if PersonalAutoload.governed_player.stats["DEAD"] == true:
		return
	
	if GameAutoload.game_tree_node.active_game_sate == GAME.SYNCED_GAME_STATE.GAME:
		
		if enable == false:
			PersonalAutoload.governed_player._enable_player(false, true, true, false, true, true)
			
		elif enable == true:
			PersonalAutoload.governed_player._enable_player(true, true, true, true, true, true) # some possible problems here
