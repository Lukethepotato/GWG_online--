extends CharacterBody2D
class_name GenericObject

@export_group("Refrences")
@export var sprite_ref: AnimatedSprite2D
@export var anim_ref: AnimationPlayer
@export var bounce_ref: BOUNCE_CONTROLL
@export var health_node: Health

@export_group("Prephabs")
@export var death_puppet: PackedScene
@export var death_explo_particle: PackedScene = preload("res://Scenes/prephabs/Object Death Explo Particles/BASE_OBJECT_DEATH_PARTICLE_EXPLO.tscn")
@export var death_gravity_particles: Array = [ 
	{
		"SCENE": preload("res://Scenes/prephabs/Gravity Particles/BASE_GRAVITY_PARTICLE.tscn"),
		"VELOCITY": Vector2(0, 0),
		"VELOC_SPREAD": Vector2(40, 30),
		"AMOUNT": 5,
	}
]

@export_group("Object Crucial Vars")
@export var collision_key: String = ""
@export var stats: Dictionary = {}
	#"ID": 5,
	#"TEMP_HEALTH": 0,
	#"HEALTH": 50,
	#"DEAD": false,

@export var second_hand_stats: Dictionary = {
	"ELECTRICITY": null,
	"EXPLOS": {"DAMAGE": 3, "DELAY": .5, "DUPLICATION": 1, "PUSH_BACK": 275, "PUSH_BACK_LENGTH": .75, "SIZE": 1.15},
	"FIRE": null,
	"HEALING": {"MULT": 1}, 
	"WATER": null,
}
@export var defense: Dictionary = {
	"EXPLOSION": 0,
	"MELEE": 0,
	"BULLET": 0,
	"WATER": 0,
	"ELECTRICITY": 0,
	"FIRE": 0,
}

@export var physics_settings: Dictionary = {
	"WEIGHT": 1.0
}

@export_group("Settings")
@export var no_effects_death_sources: Array[String]
@export var particle_spawn_offset: Vector2 = Vector2(0, -16)
@export var dam_particle_veloc_mult: float = .5 # how much the damage of kill was converts to the particles velocity
@export var dam_particle_spread_mult: float = .5

var UIDS_health_effected: Array[int]
var is_player = false

func _ready():
	stats = stats.duplicate(true)
	second_hand_stats = second_hand_stats.duplicate(true)
	defense = defense.duplicate(true)
	physics_settings = physics_settings.duplicate(true)
	
	health_node.object_died.connect(on_death)
	print(str(stats["HEALTH"]))
	#health_node.can_damage = true
	
func _physics_process(delta: float) -> void:
	# need to put any other direction and movent here
	update_velocity(delta)
	move_and_slide()
	
func update_velocity(delta: float):
	# need to put any other direction and movent here
	var velocity_set: Vector2 = Vector2.ZERO
	if bounce_ref != null:
		velocity_set += bounce_ref.bounce_velocity
		
	velocity = velocity_set

func on_death(damage: int, source: String):
	if stats["DEAD"]:
		return	
		
	if !no_effects_death_sources.has(source):
		
		if death_puppet != null:
			death_puppet.instantiate()		
			
		elif anim_ref.has_animation("death"):
			anim_ref.play("death")
			await anim_ref.animation_finished
			
		if death_explo_particle != null:
			var particle: PARTICLE_CLASS = death_explo_particle.instantiate()
			particle.global_position = global_position + particle_spawn_offset
			GameAutoload.y_sort_root.add_child(particle)
			
			particle.turn_on_all_particles()
			
		if death_gravity_particles.is_empty() == false:
			for particle_dict in death_gravity_particles:
				
				var mod_dict = get_modified_particle_dict(particle_dict, damage).duplicate(true)
				# also need to make "obj_center" var vector 2 so this is instantiate at the obj center
				GameAutoload.emmit_gravity_particles(mod_dict["SCENE"], mod_dict["AMOUNT"], global_position + particle_spawn_offset, mod_dict["VELOCITY"], mod_dict["VELOC_SPREAD"], mod_dict["Z_VELOC_SPREAD"])			
			
	call_deferred("queue_free")
	
	
func get_modified_particle_dict(particle_dict: Dictionary, damage: int) -> Dictionary:
	var mod_dict = particle_dict.duplicate(true)
	
	mod_dict["VELOCITY"] = mod_dict["VELOCITY"] + (health_node.get_last_damage_source_dir() * (damage * dam_particle_veloc_mult))
	mod_dict["VELOC_SPREAD"] = mod_dict["VELOC_SPREAD"] / max(damage * dam_particle_veloc_mult, 1)

	return mod_dict
	
