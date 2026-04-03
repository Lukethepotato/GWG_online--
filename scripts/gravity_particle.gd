extends Node2D
class_name GravityParticle
@export_group("Settings")
@export var velocity := Vector2(100, -50)
@export var z_vel := 150.0
@export var gravity := 400.0
@export var bounce_dampen := 0.5
@export var spin := 10.0
@export var spin_bounce_damp := .5
@export var shrink_per_bounce := 0.8
@export var lifetime := 2.0  # seconds until fully faded
@export var rand_spin_dir: bool = true
@export_group("Refrences")
@export var sprite: Sprite2D
@export var shadow: Sprite2D
@export var bounce_sound: SoundEffect

var z := 0.0
var sprite_scale := Vector2.ONE
var life := 0.0  # counts up

var shadow_base_scale := Vector2.ONE
var particle_index

func intiate_particle(_particle_index: int):
	particle_index = _particle_index
	shadow_base_scale = shadow.scale
	sprite_scale = sprite.scale
	
	if rand_spin_dir:
		spin *= GameAutoload.pick_random_num([-1, 1])

func _physics_process(delta):
	life += delta
	
	if life >= lifetime:
		queue_free()
		return
	
	var fade = 1.0 - (life / lifetime)  # 1 when fresh, 0 when dead
	
	position += velocity * delta
	
	z_vel -= gravity * delta
	z += z_vel * delta
	
	if z <= 0:
		z = 0
		z_vel *= -bounce_dampen
		spin *= -spin_bounce_damp
		velocity *= 0.7
		sprite_scale *= shrink_per_bounce
		
		if bounce_sound != null && z_vel > 10:
			AudioParent.SFX_man.create_2d_audio_at_location(global_position, bounce_sound.type)
		
		if abs(z_vel) < 10:
			z_vel = 0
	
	sprite.position.y = -z
	sprite.rotation += spin * delta
	sprite.scale = sprite_scale
	sprite.modulate.a = fade
	
	var scale_factor = clamp(1.0 - z / 200.0, 0.3, 1.0)
	shadow.scale = shadow_base_scale * scale_factor * sprite_scale
	shadow.modulate.a = clamp(1.0 - z / 200.0, 0.2, 0.8) * fade
	shadow.rotation = sprite.rotation
