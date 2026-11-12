extends Button
class_name BUTTON_CLASS

@export var hover_scale: float = 1.1
@export var hover_color: Color = Color(1.2, 1.2, 1.2)

@export var use_sfx: bool = true
@export var hover_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_SCROLL
@export var click_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_CLICK

var original_scale: Vector2 = Vector2.ONE
var original_color: Color = Color.WHITE
var hovering = false

func _ready():
	# Store original values
	pivot_offset = size / 2
	original_scale = scale
	original_color = modulate
	
	# Connect signals to virtual functions
	pressed.connect(_on_button_pressed)
	mouse_entered.connect(_on_button_hover)
	mouse_exited.connect(_on_button_exit)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_button_exit)

# Controller selection shows the same hover effect as the mouse
func _on_focus_entered():
	if PersonalAutoload.using_gamepad:
		_on_button_hover()

# Virtual function - override in child scripts
func _on_button_pressed():
	if disabled:
		return
	
	if use_sfx:
		AudioParent.SFX_man.create_audio(click_sfx)

# Virtual function - override in child scripts (has default behavior)
func _on_button_hover():
	if disabled:
		return
	
	hovering = true
	if use_sfx:
		AudioParent.SFX_man.create_audio(hover_sfx)
	# Default hover effect
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", original_scale * hover_scale, 0.1)
	tween.tween_property(self, "modulate", hover_color, 0.1)

# Virtual function - override in child scripts (has default behavior)
func _on_button_exit():
	if disabled:
		return
	
	# Undo hover effect
	hovering = false
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", original_scale, 0.1)
	tween.tween_property(self, "modulate", original_color, 0.1)
