extends Control
@export var anima_player: AnimationPlayer
@export var start_anim: String
signal switch_off_complete
signal switch_on_complete

func _ready() -> void:
	anima_player.play(start_anim)
	$"../background".play("Start")
	await anima_player.animation_finished
	$"../background".play("loop")
#all UIs should have this its whats called in start screen switch UI func
func on_switched_to():
	await get_tree().process_frame
	anima_player.play(start_anim)
	show()
	await anima_player.animation_finished
	switch_on_complete.emit()
	
func on_switched_off():
	await get_tree().process_frame
	anima_player.play("end")
	await anima_player.animation_finished
	hide()
	switch_off_complete.emit()
