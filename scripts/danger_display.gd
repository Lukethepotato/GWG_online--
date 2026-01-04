extends Node2D

# How transparency works:
# - Near fall_collider = more transparent (dangerous area)
# - Far from ANTI_fall_collider = more transparent (outside safe zone)

@export var max_distance_fall: float = 300.0  # Max distance to check for fall colliders
@export var max_distance_anti_fall: float = 400.0  # Max distance for anti-fall safety
@export var min_alpha: float = 0.3  # Most transparent
@export var max_alpha: float = 1.0  # Fully opaque
@export var danger_curve_power: float = 2.0  # Higher = faster change when close (try 2-4)
@export var debug_mode: bool = true  # Enable to see debug prints

var spectate_man: SPECTATE_MAN
var current_alpha: float = 1.0

func _ready() -> void:
	spectate_man = GameAutoload.spectate_man
	modulate.a = max_alpha

func _process(delta: float) -> void:
	# Determine which player to track
	var target_player: PLAYER = null
	
	if spectate_man.current_spectate_state == SPECTATE_MAN.SPECTATION_STATE.SPECTATE:
		target_player = spectate_man.currently_spectating
		if debug_mode:
			print("=== SPECTATING MODE ===")
	else:
		target_player = PersonalAutoload.governed_player
		if debug_mode:
			print("=== GOVERNED PLAYER MODE ===")
	
	# Validate player
	if target_player == null or not is_instance_valid(target_player):
		if debug_mode:
			print("ERROR: No valid target player!")
		_set_transparency(max_alpha)
		return
	
	var player_pos = target_player.global_position
	
	if debug_mode:
		print("Target player pos: ", player_pos)
	
	# Calculate danger from fall colliders (closer = more transparent)
	var fall_danger = _calculate_fall_danger(player_pos)
	
	# Calculate safety from anti-fall colliders (farther = more transparent)
	var anti_fall_danger = _calculate_anti_fall_danger(player_pos)
	
	if debug_mode:
		print("Fall danger: %.3f | Anti-fall danger: %.3f" % [fall_danger, anti_fall_danger])
	
	# Combine both dangers (take the worse of the two)
	var combined_danger = max(fall_danger, anti_fall_danger)
	
	# Convert danger (0-1) to alpha (min_alpha to max_alpha)
	# Higher danger = LOWER alpha (more transparent)
	var target_alpha = lerp(max_alpha, min_alpha, 1.0 - combined_danger)
	
	if debug_mode:
		print("Combined danger: %.3f | Target alpha: %.3f | Current alpha: %.3f" % [combined_danger, target_alpha, current_alpha])
		print("---")
	
	_set_transparency(target_alpha)

func _calculate_fall_danger(player_pos: Vector2) -> float:
	var fall_colliders = get_tree().get_nodes_in_group("fall_collider")
	
	if debug_mode:
		print("  Found %d fall_collider nodes" % fall_colliders.size())
	
	if fall_colliders.is_empty():
		return 0.0
	
	var closest_distance = INF
	var closest_collider = null
	
	for collider in fall_colliders:
		if not is_instance_valid(collider):
			continue
		
		var distance = player_pos.distance_to(collider.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_collider = collider
	
	if debug_mode:
		if closest_collider:
			print("  Closest fall_collider: %s at distance %.1f" % [closest_collider.name, closest_distance])
		else:
			print("  No valid fall_colliders found")
	
	# If no valid colliders found
	if closest_distance == INF:
		return 0.0
	
	# Normalize: 0 distance = 1.0 danger, max_distance = 0.0 danger
	var normalized_danger = 1.0 - clamp(closest_distance / max_distance_fall, 0.0, 1.0)
	
	# Apply curve to make change faster when close
	normalized_danger = pow(normalized_danger, danger_curve_power)
	
	return normalized_danger

func _calculate_anti_fall_danger(player_pos: Vector2) -> float:
	var anti_fall_colliders = get_tree().get_nodes_in_group("ANTI_fall_collider")
	
	if debug_mode:
		print("  Found %d ANTI_fall_collider nodes" % anti_fall_colliders.size())
	
	if anti_fall_colliders.is_empty():
		return 0.0
	
	var closest_distance = INF
	var closest_collider = null
	
	for collider in anti_fall_colliders:
		if not is_instance_valid(collider):
			continue
		
		var distance = player_pos.distance_to(collider.global_position)
		if distance < closest_distance:
			closest_distance = distance
			closest_collider = collider
	
	if debug_mode:
		if closest_collider:
			print("  Closest ANTI_fall_collider: %s at distance %.1f" % [closest_collider.name, closest_distance])
		else:
			print("  No valid ANTI_fall_colliders found")
	
	# If no valid colliders found
	if closest_distance == INF:
		return 0.0
	
	# Normalize: 0 distance = 0.0 danger (safe), max_distance = 1.0 danger
	var normalized_danger = clamp(closest_distance / max_distance_anti_fall, 0.0, 1.0)
	
	# Apply curve to make change faster when far
	normalized_danger = pow(normalized_danger, danger_curve_power)
	
	return normalized_danger

func _set_transparency(target_alpha: float) -> void:
	# Smooth transition for visual comfort
	current_alpha = lerp(current_alpha, target_alpha, 0.1)
	modulate.a = current_alpha
