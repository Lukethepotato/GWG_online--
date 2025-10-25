extends Control

@export var health_sprite_prefab: PackedScene

@export var pos_x_offset: float
var governed_player: PLAYER
var last_health: int


signal health_changed(old_health: float, new_health: float)
var in_game = false

func _ready() -> void:
	governed_player = PersonalAutoload.governed_player
	#able to do this since this instaniated on game start
	_on_new_round(null)
	GameAutoload.new_round.connect(_on_new_round)
	health_changed.connect(_on_health_change)
	
func _process(delta: float) -> void:
	_health_change_check()
	
func _health_change_check():
	var current_health = governed_player.stats["HEALTH"]
	if current_health != last_health:
		health_changed.emit(last_health, current_health)
	last_health = current_health
		
func _on_health_change(old_health: int, new_health: int): 
	var damage = old_health - new_health
	for i in range(0, damage):
		get_child(i).play("health_loss")

	await get_child(0).animation_finished
	for i in range(damage):
		get_child(i).queue_free()
	
func _on_new_round(map):
	governed_player = PersonalAutoload.governed_player
	for i in get_children():
		i.queue_free()
		

	var timer = GameAutoload.create_timer(.5, true)
	await timer.timeout
	
	var last_x_pos = self.global_position.x
	for i in range(0, governed_player.stats["HEALTH"]):
		var health_sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(health_sprite)
		
		health_sprite.play("Idle")
		health_sprite.global_position.x = last_x_pos + pos_x_offset
		last_x_pos = health_sprite.global_position.x
		
		
	
	
