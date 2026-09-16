extends Area2D
class_name GENERIC_AREA_DAMAGE_COLL

# Make sure in editor if starts as "moniturable" starts on layer 1 else starts on 0

@export var stats: Dictionary = {
	"OWNER_ID": -1,
	"PUSH_BACK": 0,
	"PUSH_BACK_LENGTH": 0,
	"DAMAGE": 0,
	"REFLECT_POWER": 0.0,
	"HEAL": false
}

@export var no_re_enter_hits = false
@export var gun_rotation_deflection = false
@export var base_life_time_reflect_req: float = 500

@export var collision_key: String = ""

enum bullet_reaction {NONE, DESTROY, REFLECT}
@export var active_bullet_reaction = bullet_reaction.NONE

@export var start_enable = true # decides whether it starts enabled or not

var enabled = true

func start():
	set_enable(start_enable)
	area_entered.connect(_on_area_entered)

func initilze_area_damage_coll(new_stats: Dictionary, _collision_key = "", UID = -1):
	MpLogger.print_info("GEN_COLL: gun stats has reflect power: " + str(new_stats["REFLECT_POWER"]))
	stats = GameAutoload.filter_to_base_keys(new_stats, stats).duplicate()
	MpLogger.print_info("GEN_COLL: filtered reflect power: " + str(stats["REFLECT_POWER"]))
	collision_key = _collision_key
	if UID != -1:
		stats["UID"] = UID
	
	if stats["REFLECT_POWER"] > 0:
		MpLogger.print_info("GEN_DAM_COLL: set to reflect ")
		active_bullet_reaction = bullet_reaction.REFLECT
	
func set_enable(_set: bool):
	monitorable = _set
	monitoring = _set
	
	enabled = _set
	
	# so raycasts dont detect it
	if _set:
		collision_layer = 1
	else:
		collision_layer = 0
	
	MpLogger.print_info("GEN_COLL: hitbox: ("+ name +") set to " + str(_set))

func _on_area_entered(area: Area2D):
	# MUST USE EDITOR SIGNAL CONECTING
	if GameAutoload.has_sibling_of_type(area, Health):
		if no_re_enter_hits:
			set_enable(false)
			
	if area is Bullet:
			
		handle_bullet_reaction(area)
			
func handle_bullet_reaction(bullet: Bullet):
	MpLogger.print_info("GEN_COLL: handling bullet reaction, active bullet reaction: " + str(active_bullet_reaction))
	match active_bullet_reaction:
		bullet_reaction.NONE:
			pass
			
		bullet_reaction.DESTROY:
			if stats["OWNER_ID"] != -1:
				if stats["OWNER_ID"] == multiplayer.get_unique_id():
					destroy_bullet.rpc(bullet.stats["UID"])
			else:
				if multiplayer.is_server():
					destroy_bullet.rpc(bullet.stats["UID"])
					
			# making sure only one computer sends the message
			
		bullet_reaction.REFLECT:
			if stats["OWNER_ID"] != -1:
				var life_time_req = base_life_time_reflect_req/ bullet.stats["SPEED"]
				
				if stats["OWNER_ID"] == multiplayer.get_unique_id() && bullet.stats["LIFE_TIME"] > life_time_req:	
					var reflect_angle = bullet.rotation + PI
					if gun_rotation_deflection:
						var owner_ref: PLAYER = PersonalAutoload.governed_player
						var gun_ref: GUN = owner_ref.gun_refrence
						reflect_angle = gun_ref.rotation
					
					bullet_reflection.rpc(reflect_angle, bullet.global_position, bullet.stats["UID"], NetworkAutoload.get_network_time())
	
@rpc("any_peer","call_local", "reliable")		
func bullet_reflection(reflect_angle: float, bullet_pos: Vector2, bullet_UID: int, time_stamp: float):
	var bullet:Bullet = GameAutoload.get_object_from_UID(bullet_UID)
	if bullet == null:
		return
	
	bullet.position = bullet_pos
	bullet.rotation = reflect_angle
	
	MpLogger.print_info("GEN_COLL: bullet reflection with reflection power: " + str(stats["REFLECT_POWER"]))
	
	bullet.stats["SPEED"] *= stats["REFLECT_POWER"]
	bullet.stats["DAMAGE"] *= (stats["REFLECT_POWER"] / 2)
	
	bullet.roll_back_bullet_sync(time_stamp)
	
	GameAutoload.bullet_reflected.emit(bullet.stats["SPEED"], bullet.global_position)
	
	
	
@rpc("any_peer","call_local","reliable")
func destroy_bullet(bullet_UID: int):
	MpLogger.print_info("GEN_DAM_COLL: dam collider destroyed bullet")
	var bullet: Bullet = GameAutoload.get_object_from_UID(bullet_UID)
	if bullet == null:
		return
	
	if stats.get("UID") == null:
		return
	bullet._destroy_bullet("",  Vector2.ZERO, stats["UID"])
