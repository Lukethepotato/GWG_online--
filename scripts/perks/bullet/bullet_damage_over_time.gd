extends BULLET_PERK
class_name BULLET_DAMAGE_OVER_TIME

@export var damage_inc_per_sec: float
var damage_inc_bank: float = 0  # Move this outside _process so it persists

func on_stats_set():
	pass

func _process(delta: float) -> void:
	if parent_ref != null:
		damage_inc_bank += damage_inc_per_sec * (delta / stacks)
		
		if damage_inc_bank >= 1:
			parent_ref.stats["DAMAGE"] += 1
			damage_inc_bank -= 1
