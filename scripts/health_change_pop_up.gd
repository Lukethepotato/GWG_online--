extends Node2D
class_name HealthChangePopUp

@export_group("Refrences:")
@export var text_ref: RichTextLabel

@export_group("Settings:")
@export var damage_color_thresholds: Array[Color]
@export var heal_color_thresholds: Array[Color]
@export var outline_thresholds: Array[Color] 
@export var text_size_mult: float = .5
@export var tween_duration: float = 0.5
@export var base_text_hold_time: float = .25

func _ready() -> void:
	text_ref.size = Vector2.ZERO

func initlize(amount: int, is_heal = false):
	text_ref.text = str(amount)
	set_colors(amount, is_heal)
	play_pop_up(amount, is_heal)
	
func play_pop_up(amount: int, is_heal = false):
	# Calculate target size
	var target_size = Vector2(amount, amount) * text_size_mult
	
	# Create the tween and set easing/transition
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	
	# Tween from 0 to target size
	tween.tween_property(text_ref, "scale", target_size, tween_duration)
	
	var hold_length = base_text_hold_time * amount
	tween.tween_interval(hold_length)
	
	# Tween back to 0
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(text_ref, "scale", Vector2.ZERO, tween_duration)
	
	# Queue free when done
	tween.tween_callback(queue_free)
	
func set_colors(amount: int, is_heal = false):
	# setting default color:
	var color_threshold = damage_color_thresholds
	if is_heal:
		color_threshold = heal_color_thresholds
	
	var default_color: Color = color_threshold[GameAutoload.find_threshold_index(amount, GameAutoload.damage_lev_thres)] 
	
	text_ref.add_theme_color_override("default_color", default_color)
	
	# setting outline:
	if is_heal == false:
		var outline_color = outline_thresholds[GameAutoload.find_threshold_index(amount, GameAutoload.damage_lev_thres)] 
		text_ref.add_theme_color_override("outline_color", outline_color)
		
	else:
		text_ref.add_theme_color_override("outline_color", Color.BLACK)
