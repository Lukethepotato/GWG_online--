extends BUTTON_CLASS
var is_mute: bool = false

	
func _mute_press():
	if is_mute:
		AudioServer.set_bus_mute(0, false)
	else:
		AudioServer.set_bus_mute(0, true)
