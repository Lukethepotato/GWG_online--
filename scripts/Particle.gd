extends Node
class_name PARTICLE_CLASS
@export var all_CPU_particles: Array[CPUParticles2D]
@export var all_GPU_particles: Array[GPUParticles2D]

func _ready() -> void:
	pass
		
func _turn_on_all_particles():
	
	for i in all_CPU_particles:
		var particle_node: CPUParticles2D = i
		particle_node.emitting = true
		
	for i in all_GPU_particles:
		var particle_node: GPUParticles2D = i
		particle_node.emitting = true
		
func _increase_particle_amount(particle_type: String, amount: int):
	match particle_type:
		"CPU":
			for i in all_CPU_particles:
				var particle_node: CPUParticles2D = i
				particle_node.amount += amount
		"GPU":
			pass
			
	
		
func kill():
	pass
