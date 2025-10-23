extends Node2D
class_name Bullet
@export var bullet_break_effect: PackedScene
var touched_player: bool = false

@export var bullet_stats: Dictionary = {
	"DAMAGE": 0,
	"OWNER_PID": 0,
	"SPEED": 0,
	"TYPE": ""
}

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
			
	GameAutoload.game_tree_node.add_child(break_particles)
	queue_free()

func _fake_destroy_bullet(sender: String):
	#do all fancy visual effects would normaly do 
	_destroy_bullet(sender)


func _on_body_entered(body: Node2D) -> void:
	if  body != PLAYER: 	
		_destroy_bullet("")
	else:
		touched_player = true
		
