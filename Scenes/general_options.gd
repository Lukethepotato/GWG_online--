extends Control
@export var anima_player: AnimationPlayer
@export var start_anim: String
signal switch_off_complete
signal switch_on_complete
#all UIs should have this its whats called in start screen switch UI func
func on_switched_to():
	await get_tree().process_frame
	anima_player.play(start_anim)
	show()
	focus_first_button()
	await anima_player.animation_finished
	switch_on_complete.emit()

# Controller: select the top button of this menu
func focus_first_button():
	#PersonalAutoload.set_default_focus(find_children("*", "BaseButton")[0])
	PersonalAutoload.set_default_focus(find_child("QuickHost"))

func on_switched_off():
	await get_tree().process_frame
	anima_player.play("end")
	await anima_player.animation_finished
	hide()
	switch_off_complete.emit()
