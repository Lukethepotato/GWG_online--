extends BULLET_PERK
class_name BULLET_BOUNCE_DAMAGE_INC
@export var inc_per_bounce: float = 1
var damage_bank: float = 0


func on_stats_set():
	parent_ref.bullet_bounced.connect(on_bullet_bounced)
	
func on_bullet_bounced():
	damage_bank += inc_per_bounce
	
	if damage_bank >= 1:
		parent_ref.stats["DAMAGE"] +=1
		damage_bank -= 1
	
	
