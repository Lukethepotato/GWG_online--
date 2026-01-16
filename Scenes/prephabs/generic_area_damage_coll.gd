extends Area2D
class_name GENERIC_AREA_DAMAGE_COLL

@export var stats: Dictionary = {
	"OWNER_PID": -1,
	"PUSH_BACK": 0,
	"PUSH_BACK_LENGTH": 0,
	"DAMAGE": 0,
	"REFLECT_POWER": 0.0,
}

@export var no_re_enter_hits = false
@export var hitbox_rotation_deflection = false

@export var collision_key: String = ""

enum bullet_reaction {NONE, DESTROY, REFLECT}
@export var active_bullet_reaction = bullet_reaction.NONE

func start():
	area_entered.connect(on_area_entered)

func initilze_area_damage_coll(new_stats: Dictionary, _collision_key = "", UID = -1):
	stats = GameAutoload.filter_to_base_keys(new_stats, stats).duplicate()
	collision_key = _collision_key
	if UID != -1:
		stats["UID"] = UID
	
	if stats["REFLECT_POWER"] > 0:
		active_bullet_reaction = bullet_reaction.REFLECT
	
	area_entered.connect(on_area_entered)
	
func set_enable(_set: bool):
	set_deferred("monitoring", _set)
	set_deferred("monitorable", _set)
	
	MpLogger.print_info("GEN_COLL: hitbox: ("+ name +") set to " + str(_set))

func on_area_entered(area: Area2D):
	if GameAutoload.has_sibling_of_type(area, Health):
		if no_re_enter_hits:
			set_enable(false)
			
	if area is Bullet:
			
		handle_bullet_reaction(area)
			
func handle_bullet_reaction(bullet: Bullet):
	match active_bullet_reaction:
		bullet_reaction.NONE:
			pass
			
		bullet_reaction.DESTROY:
			if stats["OWNER_PID"] != -1:
				if stats["OWNER_PID"] == multiplayer.get_unique_id():
					destroy_bullet.rpc(bullet.stats["UID"])
			else:
				if multiplayer.is_server():
					destroy_bullet.rpc(bullet.stats["UID"])
					
			# making sure only one computer sends the message
			
		bullet_reaction.REFLECT:
			var reflect_angle = bullet.rotation + PI
			if hitbox_rotation_deflection:
				reflect_angle = rotation
				
			bullet_reflection.rpc(reflect_angle, bullet.global_position, bullet.stats["UID"], NetworkAutoload.get_network_time())
	
@rpc("any_peer","call_local", "reliable")		
func bullet_reflection(reflect_angle: float, bullet_pos: Vector2, bullet_UID: int, time_stamp: float):
	var bullet:Bullet = GameAutoload.get_object_from_UID(bullet_UID)
	if bullet == null:
		return
	
	bullet.position = bullet_pos
	bullet.rotation = reflect_angle
	
	bullet.stats["SPEED"] *= stats["REFLECT_POWER"]
	bullet.roll_back_bullet_sync(time_stamp)
	
	
	
@rpc("any_peer","call_local","reliable")
func destroy_bullet(bullet_UID: int):
	var bullet: Bullet = GameAutoload.get_object_from_UID(bullet_UID)
	if bullet == null:
		return
	
	bullet._destroy_bullet("",  Vector2.ZERO, stats["UID"])
