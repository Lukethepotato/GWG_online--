extends BULLET_PERK

@export var size_per_sec: float = .25

func _physics_process(delta: float):
	if parent_ref:
		await get_tree().process_frame
		parent_ref.stats["SIZE"] += ((size_per_sec * stacks) * delta)
		var bullet: Bullet = parent_ref
		bullet.update_bullet_scale()
