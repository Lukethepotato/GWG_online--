extends Node2D
class_name Bullet

@export var bullet_break_effect: PackedScene
var touched_player: bool = false
@export var max_bounces: int = 0
@export var bounce_speed_multiplier: float = 0.9
#changing this will technilly do nothing since all these stats
#set by spawn stat getter and initilize
@export var stats: Dictionary = {
	"UID": 0,
	"OWNER_PID": 0,
	
	"DAMAGE": 0,
	"SPEED": 0,
	"SPEED_CHANGE": 0,
	"PUSH_BACK": 0.0,
	
	"BOUNCES_LEFT": 0
}

#nothing here since its just set from spawn stat getter
@export var OFA_stats: Dictionary = {}

@export var spawn_stat_getter: BULLET_SPAWN_STAT_GETTER
@export var bullet_TEMP_con_ref: BULLET_TEMP_PERK_CONTAINER
@export var object_UID_set_ref: OBJECT_UID_SETTER

var last_collision_normal: Vector2 = Vector2.ZERO
@onready var raycast: RayCast2D = $RayCast2D
signal perks_transfered
signal bullet_initailized
signal bullet_bounced
signal bullet_break

func _ready() -> void:
	# Configure the RayCast2D
	raycast.enabled = true
	raycast.collide_with_areas = false
	raycast.collide_with_bodies = true
	raycast.exclude_parent = true
	
	
	

func initailize_bullet(PID: int, speed_set: float, damage_set: int):
	# necisarry delay for bullet perks to transfer
	stats = spawn_stat_getter.get_spawn_base_stats()
	OFA_stats = spawn_stat_getter.get_one_for_all_stats()
	
	
	stats["OWNER_PID"] = PID
	stats["SPEED"] += speed_set
	stats["DAMAGE"] += damage_set 
	stats["BOUNCES_LEFT"] = stats["MAX_BOUNCES"]
	#might wanna do time stamp thing (roll back netcode)
	if multiplayer.get_unique_id() == PID:
		object_UID_set_ref.set_object_UID.rpc(GameAutoload.generate_unique_id())
	
	if multiplayer.get_unique_id() != PID:
		await object_UID_set_ref.object_UID_set
	#MpLogger.print_info("BULLET: bullet inilized")
	name = name + str(stats["UID"])
	
	
	bullet_TEMP_con_ref._on_stats_set()


func _physics_process(delta: float) -> void:
	# Update raycast to point forward based on bullet speed
	raycast.target_position = Vector2(stats["SPEED"] * 1.5  * delta, 0)
	raycast.force_raycast_update() 
	
	# Check for collision BEFORE moving
	if raycast.is_colliding(): 
		var collider = raycast.get_collider() 
		
		# Check if it's a wall (not a player)
		if collider and not collider is PLAYER:
			
			if collider is GROUND_COLLIDER:
				return
				
			last_collision_normal = raycast.get_collision_normal()
			
			if stats["BOUNCES_LEFT"] > 0:
				_bullet_bounce()
				#queue_redraw() #debuging, shows normals
			else:
				#MPLogger.print_info("BULLET_DESTROY")
				_destroy_bullet("")
				return
	
	# Move bullet
	stats["SPEED"] += (stats["SPEED_CHANGE"] * delta)
	# never change global position (outside of this)
	# just change speed and rotation
	global_position += GameAutoload.rotation_to_direction(rotation) * stats["SPEED"] * delta

func _destroy_bullet(sender: String):
	bullet_break.emit()
	await get_tree().process_frame
	
	var break_particles: bullet_break_particles = bullet_break_effect.instantiate()
	break_particles.global_position = global_position
	match sender:
		"PLAYER":
			break_particles._continue_bullet_momentum(stats["SPEED"], rotation)
			
	GameAutoload.game_viewport.add_child(break_particles)
	queue_free()

func _fake_destroy_bullet(sender: String):
	_destroy_bullet(sender)

func _bullet_bounce():
	stats["BOUNCES_LEFT"] -= 1
	
	# Get the current direction vector
	var current_direction = GameAutoload.rotation_to_direction(rotation)
	
	# Use bounce instead of reflect - it handles the normal direction correctly
	var reflected_direction = current_direction.bounce(last_collision_normal)
	
	# Update rotation to match new direction
	rotation = reflected_direction.angle()
	
	# Reduce speed on bounce
	stats["SPEED"] *= bounce_speed_multiplier
	
	#MPLogger.print_info("BULLET: bullet reflect - normal: " + str(last_collision_normal) + " new direction: " + str(reflected_direction))
	bullet_bounced.emit()

func _on_body_entered(body: Node2D) -> void:
	# Handle player hits
	if body is PLAYER:
		# Let player handle the bullet collision
		pass

# BONUS: Debug visualization - add this to see the normals
func _draw():
	if last_collision_normal != Vector2.ZERO:
		# Draw the collision normal as a red line
		draw_line(Vector2.ZERO, last_collision_normal * 50, Color.RED, 2.0)
		# Draw the bullet direction as a green line
		var direction = GameAutoload.rotation_to_direction(rotation)
		draw_line(Vector2.ZERO, direction * 50, Color.GREEN, 2.0)
