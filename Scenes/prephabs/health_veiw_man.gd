extends Control
@export var health_sprite_prefab: PackedScene
@export var pos_x_offset: float
var governed_player: PLAYER
var last_health: int
var is_processing: bool = false
var health_change_queue: Array = []

func _ready() -> void:
	governed_player = PersonalAutoload.governed_player
	_on_new_round(null)
	GameAutoload.new_round.connect(_on_new_round)
	PersonalAutoload.your_player_damaged.connect(_on_damaged)
	PersonalAutoload.your_player_healed.connect(_on_healed)
	PersonalAutoload.your_player_really_died.connect(_on_died)

func _on_damaged(damage, old_health, new_health, old_temp_health, new_temp_health):
	health_change_queue.append({"type": "damage", "damage": damage, "old": old_health, "new": new_health})
	_process_queue()

func _on_healed(heal, old_health, new_health):
	health_change_queue.append({"type": "heal", "heal": heal, "old": old_health, "new": new_health})
	_process_queue()

func _on_died():
	health_change_queue.clear()
	health_change_queue.append({"type": "death"})
	_process_queue()

func _on_new_round(map):
	health_change_queue.clear()
	health_change_queue.append({"type": "new_round", "map": map})
	_process_queue()

func _process_queue():
	if is_processing:
		return
	
	is_processing = true
	
	while health_change_queue.size() > 0:
		var change = health_change_queue.pop_front()
		
		match change.type:
			"damage":
				await _execute_damage(change.damage, change.old, change.new)
			"heal":
				await _execute_heal(change.heal, change.old, change.new)
			"death":
				await _execute_death()
			"new_round":
				await _execute_new_round(change.map)
	
	is_processing = false

func _execute_damage(damage: int, old_health: int, new_health: int):
	var min_health_loss_sprite = get_child_count() - damage
	var max_health_loss_sprite = get_child_count()
	
	# Play loss animations
	for i in range(min_health_loss_sprite, max_health_loss_sprite):
		var child = get_child(i)
		if child != null:
			child.play("health_loss")
	
	# Wait for last animation
	var last_child = get_child(max_health_loss_sprite - 1)
	if last_child != null:
		await last_child.animation_finished
	
	# Remove sprites
	for i in range(min_health_loss_sprite, max_health_loss_sprite):
		var child = get_child(i)
		if child != null:
			child.queue_free()
	
	# Wait one frame to ensure nodes are freed
	await get_tree().process_frame

func _execute_heal(heal: int, old_health: int, new_health: int):
	# Create and position new health sprites
	for i in range(old_health, new_health):
		var health_sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(health_sprite)
		
		health_sprite.global_position.x = self.global_position.x + (pos_x_offset * (i + 1))
		health_sprite.play("health_gain")
	
	# Wait for last animation
	if new_health > 0:
		var last_sprite = get_child(new_health - 1)
		if last_sprite != null:
			await last_sprite.animation_finished
	
	# Switch to idle
	for i in range(old_health, new_health):
		var child = get_child(i)
		if child != null:
			child.play("Idle")
	
	# Wait one frame to ensure everything is settled
	await get_tree().process_frame

func _execute_death():
	# Play death animations
	for child in get_children():
		child.play("health_loss")
	
	# Wait for first child animation (they all play together)
	if get_child_count() > 0:
		var first_child = get_child(0)
		if first_child != null:
			await first_child.animation_finished
	
	# Remove all sprites
	for child in get_children():
		child.queue_free()
	
	# Wait one frame
	await get_tree().process_frame

func _execute_new_round(map):
	governed_player = PersonalAutoload.governed_player
	
	# Clear existing sprites
	for child in get_children():
		child.queue_free()
	
	# Wait for cleanup
	await get_tree().process_frame
	
	# Wait before creating new sprites
	var timer = GameAutoload.create_timer(.5, true)
	await timer.timeout
	
	# Create new health sprites
	for i in range(0, governed_player.stats["HEALTH"]):
		var health_sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(health_sprite)
		
		health_sprite.play("Idle")
		health_sprite.global_position.x = self.global_position.x + (pos_x_offset * (i + 1))
	
	# Wait one frame
	await get_tree().process_frame
