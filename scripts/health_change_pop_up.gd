extends Control
class_name HealthChangePopUp

@export_group("Refrences:")
@export var text_ref: RichTextLabel

@export_group("Settings:")
@export var damage_color_thresholds: Array[Color]
@export var heal_color_thresholds: Array[Color]
@export var outline_thresholds: Array[Color] 
@export var text_size_mult: float = .5
@export var max_text_size: float = 5
@export var tween_duration: float = 0.5
@export var base_text_hold_time: float = 20
@export var max_text_hold_time: float = 1


func _ready() -> void:
	pass

func initlize(amount: int, heal_type: Health.HealType):
	text_ref.text = str(amount)
	set_colors(amount, heal_type)
	play_pop_up(amount, heal_type)
	
func play_pop_up(amount: int, heal_type: Health.HealType):
	# Calculate target size
	var target_size = amount * text_size_mult
	var min_text_size = .09
	if target_size < min_text_size:
		target_size = min_text_size
		
	if target_size > max_text_size:
		target_size = max_text_size
	
	
	# Create the tween and set easing/transition
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_EXPO)
	
	# Tween from 0 to target size
	tween.tween_property(self, "scale", Vector2(target_size, target_size), tween_duration).from(Vector2.ZERO)
	
	var hold_length = base_text_hold_time * amount
	if hold_length > max_text_hold_time:
		hold_length = max_text_hold_time
		
	tween.tween_interval(hold_length)
	
	# Tween back to 0
	tween.set_trans(Tween.TRANS_LINEAR)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector2.ZERO, tween_duration).from(Vector2(target_size, target_size))
	
	# Queue free when done
	await tween.finished
	queue_free()
	
func set_colors(amount: int, heal_type: Health.HealType):
	# setting default color:
	var color_threshold = damage_color_thresholds
	if heal_type != Health.HealType.NONE:
		color_threshold = heal_color_thresholds
	
	var default_color: Color = color_threshold[GameAutoload.find_threshold_index(amount, GameAutoload.damage_lev_thres)] 
	
	text_ref.add_theme_color_override("default_color", default_color)
	
	# setting outline:
	if heal_type == Health.HealType.NONE:
		var outline_color: Color = outline_thresholds[GameAutoload.find_threshold_index(amount, GameAutoload.damage_lev_thres)] 
		text_ref.add_theme_color_override("font_outline_color", outline_color)
	else:
		text_ref.add_theme_color_override("font_outline_color", Color.BLACK)
