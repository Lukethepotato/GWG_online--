extends Control

@export var health_sprite_prefab: PackedScene

@export var pos_x_offset: float
var governed_player: PLAYER
var last_health: int


signal health_changed(old_health: float, new_health: float)
var in_game = false

func _ready() -> void:
	GameAutoload.new_round.connect(_on_new_round)
	GameAutoload.game_started.connect(_on_new_round)
	var timer = GameAutoload.create_timer(.5, true)
	await timer.timeout
	in_game = true
	governed_player = PersonalAutoload.governed_player
	
func _process(delta: float) -> void:
	if in_game:
		_health_change_check()
	
func _health_change_check():
	var current_health = governed_player.stats["HEALTH"]
	if current_health != last_health:
		health_changed.emit(last_health, current_health)
		
func _on_health_change(old_health: int, new_health: int): 
	get_child(old_health - 1).play("health_loss")
	await get_child(old_health - 1).animation_finished
	
	get_child(old_health - 1).queue_free()
	
func _on_new_round(map: map_class):
	
	for i in get_children():
		i.queue_free()
	
	var timer = GameAutoload.create_timer(.5, true)
	await timer.timeout
	
	MPLogger.print_info("HEALTH_VIEW: " + str(governed_player.stats["HEALTH"]))
	var last_x_pos = self.position.x
	for i in range(0, governed_player.stats["HEALTH"]):
		var health_sprite: AnimatedSprite2D = health_sprite_prefab.instantiate()
		add_child(health_sprite)
		
		health_sprite.position.x = last_x_pos + pos_x_offset
		last_x_pos = health_sprite.position.x
		
		
	
	
