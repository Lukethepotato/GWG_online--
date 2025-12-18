extends Node2D
class_name PARTICLE_CLASS

@export var all_CPU_particles: Array[CPUParticles2D]
@export var all_GPU_particles: Array[GPUParticles2D]
@export var destroy_when_all_particles_finished = true
@export var animation_player_ref: AnimationPlayer = null

var gracefully_removing = false
signal all_particles_finished

func _ready() -> void:
	play_start_anim()
	
func play_start_anim():
	if animation_player_ref != null:
		if animation_player_ref.has_animation("Start"):
			animation_player_ref.play("Start")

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

# call on parent before quefreeing it if you want
# the particles to remain a tad longer
func remove_particles_gracefully(set_z_index: int = -100):
	gracefully_removing = true
	if set_z_index != -100:
		z_index = set_z_index
	var old_glob_pos = global_position
	var old_glob_rot = global_rotation
	var old_glob_scale = global_scale
	
	var new_parent = find_subviewport_parent()
	if new_parent is SubViewport:
		reparent(new_parent, true)
	else:
		MpLogger.print_error("PARTICLE_CLASS: cant find veiwport parent")
		
	global_position = old_glob_pos
	global_rotation = old_glob_rot
	global_scale = old_glob_scale
	
	turn_off_all_particles()
	
	var destroy_timer = GameAutoload.create_timer(10)
	await destroy_timer.timeout
	
	queue_free()

func find_subviewport_parent() -> Node:
	var current = get_parent()
	while current:
		if current is SubViewport:
			return current
		current = current.get_parent()
	# If no SubViewport found, fallback to root
	return get_tree().root

# Restart all particles (useful for one-shot particles)
func restart_all_particles():
	for particle in all_CPU_particles:
		particle.restart()
		
	for particle in all_GPU_particles:
		particle.restart()

# Wait for all particles to finish and emit signal
func await_all_particles_finished():
	if gracefully_removing:
		return
	var max_lifetime: float = 0.0
	
	# Check CPU particles for longest lifetime
	for particle in all_CPU_particles:
		if particle.lifetime > max_lifetime:
			max_lifetime = particle.lifetime
	
	# Check GPU particles for longest lifetime
	for particle in all_GPU_particles:
		if particle.lifetime > max_lifetime:
			max_lifetime = particle.lifetime
	
	# Wait for the longest lifetime to finish
	if max_lifetime > 0:
		await get_tree().create_timer(max_lifetime).timeout

	if gracefully_removing:
		return
	
	# Emit signal when all particles are done
	all_particles_finished.emit()
	
	if destroy_when_all_particles_finished:
		queue_free()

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
func increase_particle_amount(particle_type: String, amount: int, excluded_cpu: Array[CPUParticles2D]):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.amount += amount
		"GPU":
			for particle in all_GPU_particles:
				particle.amount += amount
		"ALL":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.amount += amount
			for particle in all_GPU_particles:
				particle.amount += amount

# Set velocity (initial velocity)
func set_velocity(particle_type: String, min_velocity: float, max_velocity: float, excluded_cpu: Array[CPUParticles2D]):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.initial_velocity_min = min_velocity
				particle.initial_velocity_max = max_velocity
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min = min_velocity
				particle.process_material.initial_velocity_max = max_velocity
		"ALL":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.initial_velocity_min = min_velocity
				particle.initial_velocity_max = max_velocity
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min = min_velocity
				particle.process_material.initial_velocity_max = max_velocity

func mult_velocity(particle_type: String, mult: float, excluded_cpu: Array[CPUParticles2D] ):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.initial_velocity_min *= mult
				particle.initial_velocity_max *= mult
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min *= mult
				particle.process_material.initial_velocity_max *= mult
		"ALL":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.initial_velocity_min *= mult
				particle.initial_velocity_max *= mult
			for particle in all_GPU_particles:
				particle.process_material.initial_velocity_min *= mult
				particle.process_material.initial_velocity_max *= mult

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
func set_node_direction(direction_degrees: float):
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
func multiply_scale(particle_type: String, multiplier: float, excluded_cpu: Array[CPUParticles2D] = [] ):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.scale_amount_min *= multiplier
				particle.scale_amount_max *= multiplier
		"GPU":
			for particle in all_GPU_particles:
				particle.process_material.scale_min *= multiplier
				particle.process_material.scale_max *= multiplier
		"ALL":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				particle.scale_amount_min *= multiplier
				particle.scale_amount_max *= multiplier
			for particle in all_GPU_particles:
				particle.process_material.scale_min *= multiplier
				particle.process_material.scale_max *= multiplier

# Multiply all points on the scale amount curve
func multiply_scale_curve(particle_type: String, multiplier: float, excluded_cpu: Array[CPUParticles2D] = []):
	match particle_type:
		"CPU":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				multiply_cpu_scale_curve(particle, multiplier)
		"GPU":
			for particle in all_GPU_particles:
				multiply_gpu_scale_curve(particle, multiplier)
		"ALL":
			for particle in all_CPU_particles:
				if excluded_cpu.has(particle):
					continue
				multiply_cpu_scale_curve(particle, multiplier)
			for particle in all_GPU_particles:
				multiply_gpu_scale_curve(particle, multiplier)

# Helper function to multiply CPU particle scale curve
func multiply_cpu_scale_curve(particle: CPUParticles2D, multiplier: float):
	if particle.scale_amount_curve == null:
		return
	
	var curve = particle.scale_amount_curve
	var point_count = curve.get_point_count()
	
	for i in range(point_count):
		var point_position = curve.get_point_position(i)
		# Multiply the Y value (the scale amount)
		curve.set_point_value(i, point_position.y * multiplier)

# Helper function to multiply GPU particle scale curve
func multiply_gpu_scale_curve(particle: GPUParticles2D, multiplier: float):
	if particle.process_material == null:
		return

	var material = particle.process_material
	
	# GPU particles use scale_curve in ParticleProcessMaterial
	if material.scale_curve == null:
		return
	
	var curve = material.scale_curve
	var point_count = curve.get_point_count()
	
	for i in range(point_count):
		var point_position = curve.get_point_position(i)
		# Multiply the Y value (the scale amount)
		curve.set_point_value(i, point_position.y * multiplier)
				
func set_scale_and_range(new_scale: Vector2):
	scale = new_scale
	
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
