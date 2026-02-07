extends Control
@export var health_sprite_prefab: PackedScene
@export var temp_health_sprite_prephab: PackedScene
@export var pos_x_offset: float
var governed_player: PLAYER

func _ready() -> void:
	governed_player = PersonalAutoload.governed_player
	GameAutoload.new_round.connect(_on_new_round)
	PersonalAutoload.your_player_damaged.connect(_on_changed)
	PersonalAutoload.your_player_healed.connect(_on_changed)
	PersonalAutoload.your_player_temp_healed.connect(_on_changed)
	PersonalAutoload.your_player_really_died.connect(_on_changed)
	_rebuild_display()

func _on_new_round(map):
	await get_tree().create_timer(0.5).timeout
	_rebuild_display()

func _on_changed(_a=null, _b=null, _c=null, _d=null, _e=null):
	_rebuild_display()

func _rebuild_display():
	# Clear everything
	for child in get_children():
		child.queue_free()
	
	if not governed_player:
		return
	
	var current_health = governed_player.stats.get("HEALTH", 0)
	var max_health = governed_player.stats.get("MAX_HEALTH", 0)
	var temp_health = governed_player.stats.get("TEMP_HEALTH", 0)
	
	# Add regular health sprites
	for i in range(current_health):
		var sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(sprite)
		sprite.global_position.x = global_position.x + (pos_x_offset * (i + 1))
		sprite.play("Idle")
	
	# Add temp health sprites (positioned after MAX_HEALTH)
	for i in range(temp_health):
		var sprite: AnimatedSprite2D = temp_health_sprite_prephab.instantiate()
		add_child(sprite)
		sprite.global_position.x = global_position.x + (pos_x_offset * (max_health + i + 1))
		sprite.play("Idle")
