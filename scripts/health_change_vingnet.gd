extends ColorRect
class_name HEALTH_CHANGE_OVERLAY

@export var damage_mat : Material
@export var heal_mat: Material

@export var damage_color: Color
@export var heal_color: Color

@export var heal_intensity_mult = 1.0
@export var damage_intensity_damp =1.0
@export var base_damage_ratio = .75
@export var damage_ratio_damp = 2.0

@export var damage_tweem_time = .2
@export var heal_tween_time = .3

@export var damage_hold_time = .5
@export var heal_hold_time = .5

func _ready() -> void:
	pass
	#PersonalAutoload.your_player_damaged.connect(_on_damaged)
	#PersonalAutoload.your_player_healed.connect(_on_heal)
	
#called from local cool operator
func apply_damage_overlay(damage):
	var intensity = (damage / damage_intensity_damp)
	var ratio = (base_damage_ratio / damage) * damage_ratio_damp
	
	material = damage_mat
	material.set_shader_parameter("flash_color", damage_color)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(material, "shader_parameter/inner_ratio", ratio, damage_tweem_time)
	tween.tween_property(material, "shader_parameter/intensity",intensity, damage_tweem_time)
	
	tween.set_parallel(false)
	tween.tween_interval(damage_hold_time) 
	
	tween.set_parallel(true)
	tween.tween_property(material, "shader_parameter/inner_ratio", 1, .5)
	tween.tween_property(material, "shader_parameter/intensity", 0, 0.3)
	
#called from local cool operator
func apply_heal_overlay(heal):
	var intensity = heal * heal_intensity_mult
	
	material = heal_mat
	material.set_shader_parameter("vignette_color", heal_color)
	var tween = create_tween()
	tween.tween_property(material, "shader_parameter/intensity",intensity, heal_tween_time)
	
	tween.tween_interval(heal_hold_time) 
	
	tween.tween_property(material, "shader_parameter/intensity", 0, 0.3)
