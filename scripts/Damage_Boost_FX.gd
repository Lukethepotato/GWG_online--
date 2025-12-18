extends PARTICLE_CLASS
class_name DAMAGE_BOOST_FX

@export_group("Settings")
@export var pitch_increase: float

@export_group("Animation Names")
@export var animation_names: Array[String]

@export_group("Node Refrences")
@export var parent: Bullet
#@export var bullet_sprite: AnimatedSprite2D done from anim player
@export var anim_player: AnimationPlayer

@export_group("Animation Settings")
@export var base_size_min: float
@export var base_size_max: float
@export var animation_scale_mult: float = 1:
	set(value):
		_apply_animation_scale()

signal damage_changed(new_damage: int)
var last_damage: int = 0
var last_thres_met: int = 0


func _ready() -> void:
	pass
	#parent.stats_set.connect(on_damage_changed(parent.stats["DAMAGE"]))
	
func _process(delta: float) -> void:
	if parent == null:
		return
	
	if last_damage < parent.stats["DAMAGE"]:
		on_damage_changed(parent.stats["DAMAGE"])
		
		last_damage = parent.stats["DAMAGE"]



func _apply_animation_scale():
	if not is_node_ready():
		return
	
	var bullet_size = parent.stats.get("SIZE", 1.0) if parent else 1.0
	_set_scale("ALL", base_size_min * bullet_size * animation_scale_mult, 
					 base_size_max * bullet_size * animation_scale_mult)
					
func on_damage_changed(new_damage: int):
	var damage_thres = GameAutoload.damage_lev_thres.duplicate()
	var damage_level = GameAutoload.find_threshold_index(new_damage, damage_thres)
	
	if last_thres_met != damage_level:
		if damage_level == 0:
			return
		var pictch_add = pitch_increase * damage_level
		anim_player.play(animation_names[damage_level])
		AudioParent.SFX_man.create_2d_audio_at_location(parent.global_position,SoundEffect.SOUND_EFFECT_TYPE.BULLET_DAMAGE_BOOST, pictch_add)	
		last_thres_met = damage_level
		MpLogger.print_info("DAMAGE_BOOST_FX: threshold met")
	
	#if new_damage < nothing_thres:
		#return
	#
	#var highet_index = damage_thres.size() -1
	#if last_thres_met >= damage_thres[highet_index]:
		#return
	#elif new_damage < last_thres_met:
		#return
		#
	#for i in range(0,damage_thres.size()):
		#
		#if new_damage < damage_thres[i]:
			#var pictch_add = pitch_increase * i
			#anim_player.play(animation_names[i])
			#AudioParent.SFX_man.create_2d_audio_at_location(parent.global_position,SoundEffect.SOUND_EFFECT_TYPE.BULLET_DAMAGE_BOOST, pictch_add)	
			#last_thres_met = damage_thres[i]
			#return
			#
	#if new_damage >= damage_thres[highet_index]:
		#var pitch_add = pitch_increase * highet_index
		#anim_player.play(animation_names[highet_index])
		#AudioParent.SFX_man.create_2d_audio_at_location(parent.global_position,SoundEffect.SOUND_EFFECT_TYPE.BULLET_DAMAGE_BOOST, pitch_add)	
		#last_thres_met = damage_thres[highet_index]
		#return
