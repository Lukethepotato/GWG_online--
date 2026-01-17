extends BULLET_PERK
class_name BULLET_BOUNCE_DAMAGE_INC
@export var inc_per_bounce: float = 1
@export var picth_offset: float = 50
var curent_boucne: int = 0
var damage_bank: float = 0


func on_stats_set():
	parent_ref.bullet_bounced.connect(on_bullet_bounced)
	
func on_bullet_bounced():
	#var pitch_add = (picth_offset * curent_boucne) * stacks
	#AudioParent.SFX_man.create_2d_audio_at_location(parent_ref.global_position,SoundEffect.SOUND_EFFECT_TYPE.BULLET_DAMAGE_BOUNCE,pitch_add)	
	damage_bank += inc_per_bounce
	
	if damage_bank >= 1:
		parent_ref.stats["DAMAGE"] += (1 * stacks)
		damage_bank -= 1
		
	curent_boucne += 1
	
	
