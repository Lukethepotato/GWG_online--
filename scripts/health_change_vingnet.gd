extends ColorRect

@export var damage_color: Color
@export var heal_color: Color

@export var heal_intensity_damp = 1.0
@export var damage_intensity_damp =1.0


@export var damage_tweem_time = .2
@export var heal_tween_time = .3
@export var vingnet_hold_time = .5

func _ready() -> void:
	PersonalAutoload.your_player_damaged.connect(_on_damaged)
	PersonalAutoload.your_player_healed.connect(_on_heal)
	
func _on_damaged(damage, old_health, new_health):
	var intensity = (damage / damage_intensity_damp)
	
	material.set_shader_parameter("vignette_rgb", damage_color)
	var tween = create_tween()
	tween.tween_property(material, "shader_parameter/vignette_intensity",intensity, damage_tweem_time)
	
	#var hold_timer = GameAutoload.create_timer(vingnet_hold_time,true)
	#await hold_timer.timeout
	
	tween.tween_property(material, "shader_parameter/vignette_intensity", 0, 0.3)
	
	
func _on_heal(heal, old_health, new_health):
	var intensity = heal / heal_intensity_damp
	
	material.set_shader_parameter("vignette_rgb", heal_color)
	var tween = create_tween()
	tween.tween_property(material, "shader_parameter/vignette_intensity",intensity, heal_tween_time)
	
	#var hold_timer = GameAutoload.create_timer(vingnet_hold_time,true)
	#await hold_timer.timeout
	
	tween.tween_property(material, "shader_parameter/vignette_intensity", 0, 0.3)
