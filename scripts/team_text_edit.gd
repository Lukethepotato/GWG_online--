extends LineEdit

@export var hover_style: StyleBox

func _ready():
	var normal_style := get_theme_stylebox("normal")
	mouse_entered.connect(func(): add_theme_stylebox_override("normal", hover_style))
	mouse_exited.connect(func(): add_theme_stylebox_override("normal", normal_style))

# Controller: A starts typing and opens Steam's on-screen keyboard
# (Steam only shows it in Big Picture / on Steam Deck, elsewhere this call does nothing)
func _gui_input(event: InputEvent) -> void:
	if not PersonalAutoload.using_gamepad or is_editing() or not event.is_action_pressed("ui_accept"):
		return
	accept_event()
	edit()
	var xf := get_screen_transform()
	Steam.showFloatingGamepadTextInput(Steam.FLOATING_GAMEPAD_TEXT_INPUT_MODE_SINGLE_LINE,
		int(xf.origin.x), int(xf.origin.y), int(size.x * xf.get_scale().x), int(size.y * xf.get_scale().y))
