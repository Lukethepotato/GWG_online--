extends BUTTON_CLASS
var is_mute: bool = false

	
func _mute_press():
	AudioParent.set_bus_volume_linear("Master", 0)
