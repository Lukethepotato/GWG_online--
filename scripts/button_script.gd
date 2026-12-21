extends Button
class_name BUTTON_CLASS

@export var hover_scale: float = 1.1
@export var hover_color: Color = Color(1.2, 1.2, 1.2)

@export var use_sfx: bool = true
@export var hover_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_SCROLL
@export var click_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_CLICK

@export_group("Tool Tip Settings")
@export var tool_tip_resources: Array[TOOL_TIP]
@export var start_offset: Vector2 = Vector2(-150, -5)
@export var inc_offset: Vector2 = Vector2(-140, 0)
@export var max_tool_tips: int = 2
@export var use_tweens: bool

var original_scale: Vector2 = Vector2.ONE
var original_color: Color = Color.WHITE
var hovering = false

var tool_tip_tracker: Array[TOOL_TIP_PREPHAB]

const tool_tip_base_ref = "res://Scenes/prephabs/tool_tip_prephab.tscn"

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
		
	remove_all_tooltips()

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
	
	create_all_tooltips()
	
func create_all_tooltips():
	if tool_tip_resources.is_empty():
		return
	
	for i in tool_tip_resources:
		create_tooltip(i)

func create_tooltip(tool_tip_res: TOOL_TIP):
	if tool_tip_tracker.size() > max_tool_tips:
		return
	
	var tool_tip: TOOL_TIP_PREPHAB = load(tool_tip_base_ref).instantiate()
	add_child(tool_tip)
	
	tool_tip.top_level = true  # stops it from inheriting the button's hover scale
	tool_tip.global_position = global_position + start_offset + (inc_offset * tool_tip_tracker.size())
	
	tool_tip.initlize(tool_tip_res, use_tweens)
	
	tool_tip_tracker.append(tool_tip)
	
func remove_all_tooltips():
	if tool_tip_tracker.is_empty():
		return
	
	for i: TOOL_TIP_PREPHAB in tool_tip_tracker:
		i.remove_tool_tip()
		
	tool_tip_tracker.clear()
	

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
	
	remove_all_tooltips()
