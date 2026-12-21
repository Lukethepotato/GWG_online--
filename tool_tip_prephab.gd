# TOOL_TIP_PREPHAB Script
extends PanelContainer
class_name TOOL_TIP_PREPHAB

@export var icon_texture_ref: TextureRect
@export var text_ref: RichTextLabel

var resource: TOOL_TIP
var use_tweens: bool = true

var tween: Tween

func _process(_delta: float) -> void:
	pass
#	scale = Vector2.ONE / get_parent()
	# dont want buttons scale effeting ours (making text look weird)

func initlize(_resource: TOOL_TIP, _use_tweens: bool = true):
	top_level = true
	
	resource = _resource
	use_tweens = _use_tweens
	
	set_icon()
	format_text()
	
	if use_tweens:
		tween_in()

func tween_in():
	scale = Vector2.ZERO
	tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3)

func set_icon():
	if not icon_texture_ref:
		return
		
	if resource.icon == null:
		icon_texture_ref.queue_free()
	else:
		icon_texture_ref.texture = resource.icon

func format_text():
	if not text_ref or not resource:
		return
	
	# Build BBCode for title
	var title_bbcode = get_title_bbcode()
	
	# Center and enlarge title
	var formatted = "[center][font_size=10]" + title_bbcode + "[/font_size][/center]\n\n"
	
	# Add description
	formatted += resource.description
	
	text_ref.text = formatted

func get_title_bbcode() -> String:
	var title_text = resource.title
	var color_hex = resource.title_color.to_html()
	
	# Start with color
	var opening_tags = "[color=#" + color_hex + "]"
	var closing_tags = "[/color]"
	
	# Apply multiple effects based on flags
	if resource.title_effects & TOOL_TIP.BBCodeEffect.BOLD:
		opening_tags += "[b]"
		closing_tags = "[/b]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.ITALIC:
		opening_tags += "[i]"
		closing_tags = "[/i]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.WAVE:
		opening_tags += "[wave]"
		closing_tags = "[/wave]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.TORNADO:
		opening_tags += "[tornado]"
		closing_tags = "[/tornado]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.SHAKE:
		opening_tags += "[shake]"
		closing_tags = "[/shake]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.FADE:
		opening_tags += "[fade]"
		closing_tags = "[/fade]" + closing_tags
	
	if resource.title_effects & TOOL_TIP.BBCodeEffect.RAINBOW:
		opening_tags += "[rainbow]"
		closing_tags = "[/rainbow]" + closing_tags
	
	return opening_tags + title_text + closing_tags

func remove_tool_tip():
	if tween != null && tween.is_running():
		await tween.finished
	
	if !use_tweens:
		queue_free()
		return
	else:
		tween_out()
	

func tween_out():	
	tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.2)
	tween.tween_callback(queue_free)
