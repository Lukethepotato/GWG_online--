extends BUTTON_CLASS
class_name TOOL_TIP_BUTTON

@export var tool_tip_resource: TOOL_TIP

@export var mouse_offset: Vector2 = Vector2(50, -50)

const tool_tip_prephab_path = "res://Scenes/prephabs/tool_tip_prephab.tscn"
var hovered_tool_tip_ref: TOOL_TIP_PREPHAB

func _ready() -> void:
	mouse_entered.connect(_on_button_hover)
	mouse_exited.connect(_on_button_exit)
	focus_mode = Control.FOCUS_NONE # controller skips badges, their card shows the tool tips when selected
	icon_set_failsafe()
	
func icon_set_failsafe():
	if icon == null && tool_tip_resource.icon != null:
		icon = tool_tip_resource.icon
	
func _on_button_hover():
	var tool_tip: TOOL_TIP_PREPHAB = load(tool_tip_prephab_path).instantiate()
	get_parent().add_child(tool_tip)
	
	
	var mouse_pos = global_position + size / 2 if PersonalAutoload.using_gamepad else get_global_mouse_position()
	var pos_set: Vector2 = Vector2(mouse_pos.x + mouse_offset.x, mouse_pos.y + mouse_offset.y)
	
	tool_tip.global_position = pos_set
	tool_tip.initlize(tool_tip_resource, true)
	
	hovered_tool_tip_ref = tool_tip
	
	
	
func _on_button_exit():
	if hovered_tool_tip_ref != null:
		hovered_tool_tip_ref.remove_tool_tip()
