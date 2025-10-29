extends Node2D
class_name Bullet

@export var bullet_break_effect: PackedScene
var touched_player: bool = false
@export var max_bounces: int = 0
@export var bounce_speed_multiplier: float = 0.9
@export var bullet_stats: Dictionary = {
	"DAMAGE": 0,
	"OWNER_PID": 0,
	"SPEED": 0,
	"BOUNCES_LEFT": 5
}

var last_collision_normal: Vector2 = Vector2.ZERO
@onready var raycast: RayCast2D = $RayCast2D

func _ready() -> void:
	# Configure the RayCast2D
	raycast.enabled = true
	raycast.collide_with_areas = false
	raycast.collide_with_bodies = true
	raycast.exclude_parent = true

func initailize_bullet(PID: int, speed_set: float, damage_set: int):
	bullet_stats["OWNER_PID"] = PID
	bullet_stats["SPEED"] = speed_set
	bullet_stats["DAMAGE"] = damage_set
	bullet_stats["BOUNCES_LEFT"] = max_bounces
	
	if is_multiplayer_authority():
		pass
		set_network_wide_starting_pos(position, rotation)
		#might wanna do time stamp thing (roll back netcode)

@rpc("any_peer", "call_remote")
func set_network_wide_starting_pos(position_set: Vector2, rotation_set):
	rotation = rotation_set 
	position = position_set

func _physics_process(delta: float) -> void:
	# Update raycast to point forward based on bullet speed
	raycast.target_position = Vector2(bullet_stats["SPEED"] * 1.5, 0)
	raycast.force_raycast_update()
	
	global_position += GameAutoload.rotation_to_direction(rotation) * bullet_stats["SPEED"]

func _destroy_bullet(sender: String):
	var break_particles: bullet_break_particles = bullet_break_effect.instantiate()
	break_particles.global_position = global_position
	match sender:
		"PLAYER":
			break_particles._continue_bullet_momentum(bullet_stats["SPEED"], rotation)
			
	GameAutoload.game_viewport.add_child(break_particles)
	queue_free()

func _fake_destroy_bullet(sender: String):
	_destroy_bullet(sender)

func _bullet_bounce():
	bullet_stats["BOUNCES_LEFT"] -= 1
	
	# Get the current direction vector
	var current_direction = GameAutoload.rotation_to_direction(rotation)
	
	# Use bounce instead of reflect - it handles the normal direction correctly
	var reflected_direction = current_direction.bounce(last_collision_normal)
	
	# Update rotation to match new direction
	rotation = reflected_direction.angle()
	
	# Reduce speed on bounce
	bullet_stats["SPEED"] *= bounce_speed_multiplier
	
	MPLogger.print_info("BULLET: bullet reflect - normal: " + str(last_collision_normal) + " new direction: " + str(reflected_direction))

func _get_collision_normal_raycast(body: Node2D) -> Vector2:
	# Raycast FROM previous position TO current position
	# This catches the exact collision point as the bullet moves
	var space_state = get_world_2d().direct_space_state
	var bullet_direction = GameAutoload.rotation_to_direction(rotation)
	
	# Cast from slightly behind the bullet to slightly ahead
	var ray_start = global_position - bullet_direction * bullet_stats["SPEED"] * 1.5
	var ray_end = global_position + bullet_direction * bullet_stats["SPEED"] * 0.5
	
	var query = PhysicsRayQueryParameters2D.create(ray_start, ray_end)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result:
		MPLogger.print_info("Raycast hit! Normal: " + str(result.normal) + " at position: " + str(result.position))
		# Got the proper collision normal from the exact hit point!
		return result.normal
	
	# Fallback: Shape cast to find the closest collision point
	MPLogger.print_error("Raycast missed, using shape cast fallback")
	var shape_query = PhysicsPointQueryParameters2D.new()
	shape_query.position = global_position
	shape_query.collide_with_bodies = true
	shape_query.collide_with_areas = false
	
	var shape_results = space_state.intersect_point(shape_query, 1)
	
	if shape_results.size() > 0:
		# Calculate normal based on closest point on the collider
		var collider = shape_results[0].collider
		var normal = (global_position - collider.global_position).normalized()
		return normal
	
	# Last resort fallback
	return -bullet_direction

func _on_area_2d_body_entered(body: Node2D) -> void:
	# when hits walls
	if body != PLAYER:
		if bullet_stats["BOUNCES_LEFT"] > 0:
			# Get collision normal from RayCast2D
			if raycast.is_colliding():
				last_collision_normal = raycast.get_collision_normal()
				MPLogger.print_info("RayCast normal: " + str(last_collision_normal) + " at " + str(raycast.get_collision_point()))
			else:
				# Shouldn't happen, but fallback just in case
				MPLogger.print_error("RayCast not colliding, using bullet direction fallback")
				last_collision_normal = -GameAutoload.rotation_to_direction(rotation)
			
			_bullet_bounce()
			queue_redraw()  # Debug visualization
			
			MPLogger.print_info("BULLET BOUNCE at position: " + str(global_position))
		else:
			_destroy_bullet("")
	else:
		touched_player = true

# BONUS: Debug visualization - add this to see the normals
func _draw():
	if last_collision_normal != Vector2.ZERO:
		# Draw the collision normal as a red line
		draw_line(Vector2.ZERO, last_collision_normal * 50, Color.RED, 2.0)
		# Draw the bullet direction as a green line
		var direction = GameAutoload.rotation_to_direction(rotation)
		draw_line(Vector2.ZERO, direction * 50, Color.GREEN, 2.0)
