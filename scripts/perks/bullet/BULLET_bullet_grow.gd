extends BULLET_PERK

@export var size_per_sec: float = .5

func _physics_process(delta: float):
	if parent_ref:
		parent_ref.stats["SIZE"] += (size_per_sec * .5)
		var bullet: Bullet = parent_ref
		bullet.update_bullet_scale()
