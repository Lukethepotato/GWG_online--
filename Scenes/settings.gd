extends CanvasLayer
class_name Settings
## Settings prefab. Front Settings buttons open the box with the same name;
## Back / Esc in a box returns to Front Settings, Back / Esc on the front closes the menu.

signal closed

const UI := "SubViewportContainer/SubViewport/Control/"
const CONTENT := "VBoxContainer/Scroll/Content"
const HIDDEN_ACTIONS := ["debug but 1", "copy_log", "aim_left", "aim_right", "aim_up", "aim_down"]
# Godot joypad button / axis index -> name shown on the Controls page
const PAD_BUTTONS := ["A", "B", "X", "Y", "Back", "Guide", "Start", "L3", "R3", "LB", "RB", "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right"]
const PAD_AXES := ["Left Stick", "Left Stick", "Right Stick", "Right Stick", "LT", "RT"]
const SCREEN_MODES := {
	"Fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	"Borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
	"Windowed": DisplayServer.WINDOW_MODE_WINDOWED,
}

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var front: Control = get_node(UI + "Front Settings")
# front button name -> box it opens
@onready var boxes := {
	"Audio": get_node(UI + "Audio"),
	"video": get_node(UI + "Video"),
	"Controls": get_node(UI + "Controls"),
	"Gameplay": get_node(UI + "Gameplay"),
}
@onready var audio_content: Control = boxes["Audio"].get_node(CONTENT)
@onready var video_content: Control = boxes["video"].get_node(CONTENT)
@onready var controls_content: Control = boxes["Controls"].get_node(CONTENT)
@onready var shake_slider: HSlider = boxes["Gameplay"].get_node(CONTENT + "/ScreenShake")

var current_box: Control = null


func _ready() -> void:
	for button_name in boxes:
		var box: Control = boxes[button_name]
		box.hide()
		box.get_node("VBoxContainer/Back").pressed.connect(go_back)
		# cull mask skips layer 1, so the built-in scrollbar needs layer 2 to be visible
		box.get_node("VBoxContainer/Scroll").get_v_scroll_bar().visibility_layer = 3
		box.get_node("VBoxContainer/Scroll").follow_focus = true # controller selection scrolls the box
		front.get_node("VBoxContainer/" + button_name).pressed.connect(open_box.bind(box))
	front.get_node("VBoxContainer/Back").pressed.connect(close)

	for slider in _audio_sliders():
		# slider node name == bus name
		slider.value_changed.connect(func(v): AudioParent.set_bus_chosen_volume(slider.name, v / 100.0))

	for mode_name in SCREEN_MODES:
		video_content.get_node(mode_name).pressed.connect(DisplayServer.window_set_mode.bind(SCREEN_MODES[mode_name]))
	video_content.get_node("VSync").toggled.connect(func(on): DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED))

	shake_slider.value_changed.connect(func(v): PersonalAutoload.screen_shake_scale = v / 100.0)

	_fill_controls()
	_sync()
	front.show()
	anim.play("start")
	PersonalAutoload.set_default_focus(front.get_node("VBoxContainer/Audio"))


func _input(event: InputEvent) -> void:
	if not (event.is_action_pressed("escape") or event.is_action_pressed("ui_cancel")): # ui_cancel = B on a controller
		return
	get_viewport().set_input_as_handled()
	if current_box:
		go_back()
	else:
		close()


func open_box(box: Control) -> void:
	_sync()
	front.hide()
	current_box = box
	box.show()
	_pop(box)
	PersonalAutoload.set_default_focus(_first_focusable(box))


func go_back() -> void:
	if current_box == null:
		return
	current_box.hide()
	var opener: Control = front.get_node("VBoxContainer/" + boxes.find_key(current_box))
	current_box = null
	front.show()
	_pop(front)
	PersonalAutoload.set_default_focus(opener) # back on the button that opened the box


func close() -> void:
	set_process_input(false) # ignore Esc/B while the close animation plays
	front.get_viewport().gui_release_focus() # and A on whatever was still selected
	closed.emit()
	anim.play("End")
	await anim.animation_finished
	queue_free()


func _pop(control: Control) -> void:
	control.scale = Vector2.ONE * 0.6
	create_tween().tween_property(control, "scale", Vector2.ONE, 0.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Pull every control back to the real current values (called on start and every box open)
func _sync() -> void:
	for slider in _audio_sliders():
		slider.set_value_no_signal(AudioParent.get_bus_chosen_volume(slider.name) * 100.0)

	var mode := DisplayServer.window_get_mode()
	if mode not in SCREEN_MODES.values():
		mode = DisplayServer.WINDOW_MODE_WINDOWED # maximized/minimized count as windowed
	for mode_name in SCREEN_MODES:
		video_content.get_node(mode_name).set_pressed_no_signal(SCREEN_MODES[mode_name] == mode)
	video_content.get_node("VSync").set_pressed_no_signal(
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)

	shake_slider.set_value_no_signal(PersonalAutoload.screen_shake_scale * 100.0)


func _audio_sliders() -> Array:
	return audio_content.get_children().filter(func(c): return c is HSlider)


# First slider/checkbox/label a controller can select in a box, else its Back button
func _first_focusable(box: Control) -> Control:
	for c in box.get_node(CONTENT).get_children():
		if c is Control and c.focus_mode == Control.FOCUS_ALL:
			return c as Control
	return box.get_node("VBoxContainer/Back") as Control


# One label per input action, built from the InputMap so it never goes stale
func _fill_controls() -> void:
	var template: Label = controls_content.get_node("Header")
	_add_controls_label(template, "Aim: Mouse  |  Right Stick") # aim_* actions are hidden, the mouse aims by itself
	for action in InputMap.get_actions():
		if action.begins_with("ui_") or action in HIDDEN_ACTIONS:
			continue
		var keys := PackedStringArray()
		var pad := PackedStringArray()
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton and e.button_index < PAD_BUTTONS.size():
				pad.append(PAD_BUTTONS[e.button_index])
			elif e is InputEventJoypadMotion and e.axis < PAD_AXES.size():
				pad.append(PAD_AXES[e.axis])
			else:
				keys.append(e.as_text().replace(" (Physical)", ""))
		var text := "%s: %s" % [String(action).capitalize(), ", ".join(keys)]
		if not pad.is_empty():
			text += "  |  " + ", ".join(pad)
		_add_controls_label(template, text)


func _add_controls_label(template: Label, text: String) -> void:
	var label: Label = template.duplicate()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.focus_mode = Control.FOCUS_ALL # so a controller can scroll through the list
	controls_content.add_child(label)
