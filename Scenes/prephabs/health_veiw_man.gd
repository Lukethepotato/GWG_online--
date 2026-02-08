extends Control
@export var health_sprite_prefab: PackedScene
@export var temp_health_sprite_prephab: PackedScene
@export var pos_x_offset: float
@export var sub_veiwport: SubViewport
var governed_player: PLAYER

var old_health: Dictionary = {
	"HEALTH": 8,
	"MAX_HEALTH": 8,
	"TEMP_HEALTH": 0
}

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
	for i in range(0, max_health):
		var sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(sprite)
		sprite.global_position.x = global_position.x + (pos_x_offset * (i + 1))
		
		# Sprite is filled (current health)
		if i < current_health:
			# Was it just healed?
			if i >= old_health["HEALTH"]:
				sprite_heal(sprite)
			else:
				sprite_idle(sprite)
		# Sprite is empty (lost health)
		else:
			# Was it just damaged?
			if i < old_health["HEALTH"]:
				sprite_damage(sprite)
			else:
				# Already empty, show empty state
				sprite.play("empty")  # or whatever your empty animation is
		
			
			
	var max_temp_health = governed_player.health_node.max_temp_health
	# Add temp health sprites (positioned after MAX_HEALTH)
	for i in range(max_temp_health):
		var sprite: AnimatedSprite2D = temp_health_sprite_prephab.instantiate()
		add_child(sprite)
		sprite.global_position.x = global_position.x + (pos_x_offset * (max_health + i + 1))
		
		if i < temp_health:
			if i >= old_health["TEMP_HEALTH"]:
				sprite_heal(sprite)
			else:
				sprite_idle(sprite)
		else:
			if i < old_health["TEMP_HEALTH"]:
				sprite_damage(sprite)
			else:
				sprite.play("empty")
			
	
	old_health = GameAutoload.filter_to_base_keys(governed_player.stats, old_health)	
	
func on_death():
	for i: AnimatedSprite2D in get_children():
		if i.animation == "idle":
			sprite_damage(i)
	
		
func sprite_heal(sprite: AnimatedSprite2D):
	sprite.play("health_gain")

func sprite_damage(sprite: AnimatedSprite2D):
	sprite.play("health_loss")
	await sprite.animation_finished
	sprite.play("empty")

func sprite_idle(sprite: AnimatedSprite2D):
	sprite.play("Idle")
	
