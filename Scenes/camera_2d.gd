# CameraShake2D.gd
extends Camera2D
class_name CAMERA_MAN

var trauma = 0.0
var trauma_power = 2
var decay_rate = 2.0
@export var max_offset = 100.0  # Maximum pixel offset
@export var max_rotation = 10.0  # Maximum rotation in degrees
@export var max_shake_distance = 500.0  # Maximum distance to feel shake

var noise = FastNoiseLite.new()
var noise_index = 0.0
var original_offset = Vector2.ZERO

func _ready():
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.seed = randi()
	noise.frequency = 3.0
	original_offset = offset

func _process(delta):
	if trauma > 0:
		trauma = max(trauma - decay_rate * delta, 0.0)
		apply_shake(delta)
	else:
		# Reset to original
		offset = original_offset
		rotation = 0

func apply_shake(delta):
	noise_index += delta * 50.0
	var amount = pow(trauma, trauma_power)
	
	# Shake offset
	offset.x = original_offset.x + max_offset * amount * noise.get_noise_2d(noise_index, 0)
	offset.y = original_offset.y + max_offset * amount * noise.get_noise_2d(noise_index, 100)
	
	# Shake rotation
	rotation = deg_to_rad(max_rotation * amount * noise.get_noise_2d(noise_index, 200))

# Main function - call this to shake camera
func shake(position: Vector2, shake_amount: float):
	# Calculate distance from camera to position
	var distance = global_position.distance_to(position)
	
	# Calculate falloff based on distance
	var falloff = calculate_falloff(distance)
	
	# Add trauma based on shake amount and distance
	var final_shake = shake_amount * falloff
	add_trauma(final_shake)

func add_trauma(amount: float):
	trauma = clamp(trauma + amount * PersonalAutoload.screen_shake_scale, 0.0, 1.0)

func calculate_falloff(distance: float) -> float:
	#MPLogger.print_info("Calculated falloff of shake origin at, Distance = " + str(distance))
	if distance >= max_shake_distance:
		return 0.0
	
	# Smooth falloff
	var normalized = distance / max_shake_distance
	return 1.0 - (normalized * normalized)
