extends Control

@export var health_sprite_prefab: PackedScene

@export var pos_x_offset: float
var governed_player: PLAYER
var last_health: int

var in_game = false

func _ready() -> void:
	governed_player = PersonalAutoload.governed_player
	#able to do this since this instaniated on game start
	_on_new_round(null)
	GameAutoload.new_round.connect(_on_new_round)
	PersonalAutoload.your_health_changed.connect(_on_health_change)

		
func _on_health_change(damage, old_health,new_health): 
	
	var min_health_loss_sprite = get_child_count() - damage
	var max_health_loss_sprite = get_child_count() -1
	
	for i in range(new_health  ,old_health):
		get_child(i).play("health_loss")

	await get_child(new_health ).animation_finished
	for i in range(new_health, old_health):
		if get_child(i) != null:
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
		
		
	
	
