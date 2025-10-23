extends Node2D
class_name PARTICLE_CLASS

@export var all_CPU_particles: Array[CPUParticles2D]
@export var all_GPU_particles: Array[GPUParticles2D]

func _ready() -> void:
	pass

# Turn on all particles
func turn_on_all_particles():
	for particle in all_CPU_particles:
		particle.emitting = true
		
	for particle in all_GPU_particles:
		particle.emitting = true

# Turn off all particles
func turn_off_all_particles():
	for particle in all_CPU_particles:
		particle.emitting = false
		
	for particle in all_GPU_particles:
		particle.emitting = false

# Restart all particles (useful for one-shot particles)
func restart_all_particles():
	for particle in all_CPU_particles:
		particle.restart()
		
	for particle in all_GPU_particles:
		particle.restart()

# Change particle amount
func set_particle_amount(particle_type: String, amount: int):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.amount = amount
		"GPU":
			for particle in all_GPU_particles:
				particle.amount = amount
		"ALL":
			for particle in all_CPU_particles:
				particle.amount = amount
			for particle in all_GPU_particles:
				particle.amount = amount

# Increase particle amount
func increase_particle_amount(particle_type: String, amount: int):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.amount += amount
		"GPU":
			for particle in all_GPU_particles:
				particle.amount += amount
		"ALL":
			for particle in all_CPU_particles:
				particle.amount += amount
			for particle in all_GPU_particles:
				particle.amount += amount

# Set velocity (initial velocity)
func set_velocity(particle_type: String, min_velocity: float, max_velocity: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.initial_velocity_min = min_velocity
				particle.initial_velocity_max = max_velocity
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min = min_velocity
				particle.process_material.initial_velocity_max = max_velocity
		"ALL":
			for particle in all_CPU_particles:
				particle.initial_velocity_min = min_velocity
				particle.initial_velocity_max = max_velocity
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min = min_velocity
				particle.process_material.initial_velocity_max = max_velocity

# Set direction (angle in degrees)
func set_direction(particle_type: String, direction_degrees: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.direction = Vector2.RIGHT.rotated(deg_to_rad(direction_degrees))
		"GPU":
			for particle in all_GPU_particles:
				# GPU particles use angle, not direction vector
				particle.process_material.angle_min = direction_degrees
				particle.process_material.angle_max = direction_degrees
		"ALL":
			for particle in all_CPU_particles:
				particle.direction = Vector2.RIGHT.rotated(deg_to_rad(direction_degrees))
			for particle in all_GPU_particles:
				particle.process_material.angle_min = direction_degrees
				particle.process_material.angle_max = direction_degrees

# Set direction (angle in degrees)
func set_node_direction( direction_degrees: float):
	rotation = direction_degrees
	

# Set spread (how wide the particle cone is, in degrees)
func set_spread(particle_type: String, spread_degrees: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.spread = spread_degrees
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.spread = spread_degrees
		"ALL":
			for particle in all_CPU_particles:
				particle.spread = spread_degrees
			for particle in all_GPU_particles:
				particle.process_material.spread = spread_degrees

# Set scale
func _set_scale(particle_type: String, min_scale: float, max_scale: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.scale_amount_min = min_scale
				particle.scale_amount_max = max_scale
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.scale_min = min_scale
				particle.process_material.scale_max = max_scale
		"ALL":
			for particle in all_CPU_particles:
				particle.scale_amount_min = min_scale
				particle.scale_amount_max = max_scale
			for particle in all_GPU_particles:
				particle.process_material.scale_min = min_scale
				particle.process_material.scale_max = max_scale

# Multiply scale (useful for gradual increases)
func multiply_scale(particle_type: String, multiplier: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.scale_amount_min *= multiplier
				particle.scale_amount_max *= multiplier
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.scale_min *= multiplier
				particle.process_material.scale_max *= multiplier
		"ALL":
			for particle in all_CPU_particles:
				particle.scale_amount_min *= multiplier
				particle.scale_amount_max *= multiplier
			for particle in all_GPU_particles:
				particle.process_material.scale_min *= multiplier
				particle.process_material.scale_max *= multiplier
				
func set_scale_and_range(new_scale: Vector2):
	scale= new_scale
	
func multiply_scale_and_range(multipler: float):
	scale *= multipler

# Set lifetime
func set_lifetime(particle_type: String, lifetime: float):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.lifetime = lifetime
		"GPU":
			for particle in all_GPU_particles:
				particle.lifetime = lifetime
		"ALL":
			for particle in all_CPU_particles:
				particle.lifetime = lifetime
			for particle in all_GPU_particles:
				particle.lifetime = lifetime

# Set color
func set_color(particle_type: String, color: Color):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				particle.color = color
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.color = color
		"ALL":
			for particle in all_CPU_particles:
				particle.color = color
			for particle in all_GPU_particles:
				particle.process_material.color = color

# Advanced: Apply settings from a dictionary
#func apply_settings(particle_type: String, settings: Dictionary):
	#if settings.has("velocity"):
		#set_velocity(particle_type, settings.velocity.x, settings.velocity.y)
	#if settings.has("direction"):
		#set_direction(particle_type, settings.direction)
	#if settings.has("spread"):
		#set_spread(particle_type, settings.spread)
	#if settings.has("scale"):
		#_set_scale(particle_type, settings.scale.x, settings.scale.y)
	#if settings.has("amount"):
		#set_particle_amount(particle_type, settings.amount)
	#if settings.has("lifetime"):
		#set_lifetime(particle_type, settings.lifetime)
	#if settings.has("color"):
		#set_color(particle_type, settings.color)
	#if settings.has("emitting"):
		#if settings.emitting:
			#turn_on_all_particles()
		#else:
			#turn_off_all_particles()
