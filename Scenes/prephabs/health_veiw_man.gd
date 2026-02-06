extends Control
@export var health_sprite_prefab: PackedScene
@export var temp_health_sprite_prephab: PackedScene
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
	PersonalAutoload.your_player_temp_healed.connect(_on_temp_heal)
	PersonalAutoload.your_player_really_died.connect(_on_died)

func _on_damaged(damage, old_health, new_health, old_temp_health, new_temp_health):
	health_change_queue.append({
		"type": "damage", 
		"damage": damage, 
		"old": old_health, 
		"new": new_health,
		"old_temp": old_temp_health,
		"new_temp": new_temp_health
	})
	_process_queue()

func _on_healed(heal, old_health, new_health):
	health_change_queue.append({"type": "heal", "heal": heal, "old": old_health, "new": new_health})
	_process_queue()

func _on_temp_heal(heal, old_temp_health, new_temp_health):
	health_change_queue.append({
		"type": "temp_heal", 
		"heal": heal, 
		"old_temp": old_temp_health, 
		"new_temp": new_temp_health
	})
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
				await _execute_damage(change.damage, change.old, change.new, change.old_temp, change.new_temp)
			"heal":
				await _execute_heal(change.heal, change.old, change.new)
			"temp_heal":
				await _execute_temp_heal(change.heal, change.old_temp, change.new_temp)
			"death":
				await _execute_death()
			"new_round":
				await _execute_new_round(change.map)
	
	is_processing = false

func _execute_damage(damage: int, old_health: int, new_health: int, old_temp_health: int, new_temp_health: int):
	var temp_damage = old_temp_health - new_temp_health
	var health_damage = old_health - new_health
	
	# Handle temp health loss first
	if temp_damage > 0:
		var min_temp_loss_index = old_health + new_temp_health
		var max_temp_loss_index = old_health + old_temp_health
		
		# Play loss animations for temp health
		for i in range(min_temp_loss_index, max_temp_loss_index):
			if i < get_child_count():
				var child = get_child(i)
				if child != null:
					child.play("health_loss")
		
		# Wait for last temp health animation
		if max_temp_loss_index > 0 and max_temp_loss_index - 1 < get_child_count():
			var last_child = get_child(max_temp_loss_index - 1)
			if last_child != null:
				await last_child.animation_finished
		
		# Remove temp health sprites
		for i in range(min_temp_loss_index, max_temp_loss_index):
			if i < get_child_count():
				var child = get_child(i)
				if child != null:
					child.queue_free()
		
		# Wait one frame
		await get_tree().process_frame
	
	# Handle regular health loss
	if health_damage > 0:
		var min_health_loss_sprite = new_health
		var max_health_loss_sprite = old_health
		
		# Play loss animations for regular health
		for i in range(min_health_loss_sprite, max_health_loss_sprite):
			if i < get_child_count():
				var child = get_child(i)
				if child != null:
					child.play("health_loss")
		
		# Wait for last animation
		if max_health_loss_sprite > 0 and max_health_loss_sprite - 1 < get_child_count():
			var last_child = get_child(max_health_loss_sprite - 1)
			if last_child != null:
				await last_child.animation_finished
		
		# Remove sprites
		for i in range(min_health_loss_sprite, max_health_loss_sprite):
			if i < get_child_count():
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

func _execute_temp_heal(heal: int, old_temp_health: int, new_temp_health: int):
	var max_health = governed_player.stats["MAX_HEALTH"]
	var current_health = governed_player.stats["HEALTH"]
	
	# Create and position new temp health sprites (positioned after max health visually)
	for i in range(old_temp_health, new_temp_health):
		var temp_health_sprite: AnimatedSprite2D = temp_health_sprite_prephab.instantiate()
		add_child(temp_health_sprite)
		
		# Position after max health icons visually
		temp_health_sprite.global_position.x = self.global_position.x + (pos_x_offset * (max_health + i + 1))
		temp_health_sprite.play("health_gain")
	
	# Wait for last animation
	# Child index is current_health + temp_health_index
	if new_temp_health > 0:
		var last_sprite_index = current_health + new_temp_health - 1
		if last_sprite_index < get_child_count():
			var last_sprite = get_child(last_sprite_index)
			if last_sprite != null:
				await last_sprite.animation_finished
	
	# Switch to idle
	for i in range(old_temp_health, new_temp_health):
		var child_index = current_health + i
		if child_index < get_child_count():
			var child = get_child(child_index)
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
