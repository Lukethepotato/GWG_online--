extends Node2D
class_name Bullet
@export var bullet_break_effect: PackedScene
var touched_player: bool = false

#not sure how I will set this in game but probbaly not like this
@export var max_bounces: int = 0
@export var bounce_speed_multiplier: float = 0.9

@export var bullet_stats: Dictionary = {
	"DAMAGE": 0,
	"OWNER_PID": 0,
	"SPEED": 0,
	"BOUNCES_LEFT": 5
	
}

var last_collision_normal: Vector2 = Vector2.ZERO

func _ready() -> void:
	pass
	#var bullet_viewport = SubViewport.new()
	#bullet_viewport.transparent_bg = true
	#add_child(bullet_viewport)
#
## Render viewport on top
	#var viewport_display = Sprite2D.new()
	#viewport_display.texture = bullet_viewport.get_texture()
	#viewport_display.z_index = 9999
	#add_child(viewport_display)


func initailize_bullet(PID: int, speed_set: float, damage_set: int):
	bullet_stats["OWNER_PID"] = PID
	bullet_stats["SPEED"] = speed_set
	bullet_stats["DAMAGE"] = damage_set
	bullet_stats["BOUNCES_LEFT"] = max_bounces
	
	if is_multiplayer_authority():
		pass
		set_network_wide_starting_pos(position, rotation)
	
@rpc("any_peer", "call_remote")
func set_network_wide_starting_pos(position_set: Vector2, rotation_set):
	rotation = rotation_set
	position = position_set
	

func _physics_process(delta: float) -> void:
	global_position += transform.x * bullet_stats["SPEED"]


func _destroy_bullet(sender: String):
	var break_particles: bullet_break_particles = bullet_break_effect.instantiate()
	break_particles.global_position = global_position
	match sender:
		"PLAYER":
			break_particles._continue_bullet_momentum(bullet_stats["SPEED"], rotation)
			
	GameAutoload.game_viewport.add_child(break_particles)
	queue_free()

func _fake_destroy_bullet(sender: String):
	#do all fancy visual effects would normaly do 
	_destroy_bullet(sender)

func _bullet_bounce():
	# Decrease bounce counter
	bullet_stats["BOUNCES_LEFT"] -= 1
	
	# Get the current direction vector
	var current_direction = transform.x
	
	# Calculate the reflected direction using the collision normal
	# Formula: reflected = incident - 2 * (incident · normal) * normal
	var reflected_direction = current_direction.reflect(last_collision_normal)
	
	# Update rotation to match new direction
	rotation = reflected_direction.angle()
	
	# Reduce speed slightly on bounce (optional, makes it feel more realistic)
	bullet_stats["SPEED"] *= bounce_speed_multiplier
	MPLogger.print_info("BULLET: bullet reflect")

func _on_body_entered(body: Node2D) -> void:
	# Get collision information from the Area2D or CollisionShape2D
	# You'll need to get the collision normal from the body
	

	# Fallback: Calculate normal based on body position
	var direction_to_body = (body.global_position - global_position).normalized()
	last_collision_normal = -direction_to_body
	
	# when hits walls
	if  body != PLAYER: 	
		if bullet_stats["BOUNCES_LEFT"] > 0:
			_bullet_bounce()
			bullet_stats["BOUNCES_LEFT"] = 0
			MPLogger.print_info("BULLET BOUNCE")
		else:
			_destroy_bullet("")
	else:
		touched_player = true
		
