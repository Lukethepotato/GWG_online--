extends CanvasLayer
class_name Settings
## Settings prefab. Front Settings buttons open the box with the same name;
## Back / Esc in a box returns to Front Settings, Back / Esc on the front closes the menu.

signal closed

const UI := "SubViewportContainer/SubViewport/Control/"
const CONTENT := "VBoxContainer/Scroll/Content"
const HIDDEN_ACTIONS := ["debug but 1", "copy_log"]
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


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("escape"):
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


func go_back() -> void:
	if current_box == null:
		return
	current_box.hide()
	current_box = null
	front.show()
	_pop(front)


func close() -> void:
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


# One label per input action, built from the InputMap so it never goes stale
func _fill_controls() -> void:
	var template: Label = controls_content.get_node("Header")
	for action in InputMap.get_actions():
		if action.begins_with("ui_") or action in HIDDEN_ACTIONS:
			continue
		var keys := PackedStringArray()
		for e in InputMap.action_get_events(action):
			keys.append(e.as_text().replace(" (Physical)", ""))
		var label: Label = template.duplicate()
		label.text = "%s: %s" % [String(action).capitalize(), ", ".join(keys)]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		controls_content.add_child(label)
