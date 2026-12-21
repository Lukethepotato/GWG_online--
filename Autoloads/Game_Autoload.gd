extends Node

var timer
var game_tree_node: GAME
var hitstop_man: HITSTOP_MAN
var player_UI_node: PLAYER_UI
var game_viewport: SubViewport
var y_sort_root: Node2D
var spectate_man: SPECTATE_MAN


var _id_counter = 0

#these should be synced across network, meaing there called from rpc functions
signal game_started(new_map: map_class)
signal player_changed_team()
signal player_removed()
signal player_died(ID: int)
signal player_really_died(ID: int) #when player die with no lives left
signal last_player_died(ID: int)
signal player_shot(ID: int, shooter_ID: int, damage: int,speed: int, position: Vector2)
signal player_meleed(ID: int, persicuter_ID: int, damage: int, pos: Vector2)
signal explosion(owner_ID: int, damage: int, size: float, pos: Vector2)
signal player_damaged(ID:int, damage: int, col_key: String)
signal player_healed(ID:int, heal:int) 
signal player_fell(ID: int, persecutor_ID: int, position: Vector2)
signal bullet_reflected(bullet_speed: float, position: Vector2)
#signal round_end_initiated # called before buffer on last player died
signal round_end(winner_team: int) #emmited after win screen instantiated
signal pre_new_round() # bit prior to new round
signal new_round(new_map: map_class)
signal load_initiated()
signal loaded(scene_path: String) #called once all intsiated but before "end" anim
#if load scene thene returns scene path else returns "PARTS"
signal game_state_changed(new_state, old_state)
signal game_ended(final_rankings: Array[int])
signal spawn_points_set
signal rematch_initiated(keep_perks: bool)

var dead_players: Array[PLAYER]
var alive_players: Array[PLAYER]

var all_loading_screens: Array[LOAD_SCREEN]

# used to determine the damage levels that damage applys effects
@export var damage_lev_thres: Array[int] # index 0 is the nothing thres
@export var all_cards: Array[Card]

@export var debug_cards_overide: Array[Card]
@export var all_maps: Array[map_class]
@export var playlist_exluded: Array[int]

@export var debug_maps: Array[int]

# Game settings (settings everyone in the lobby is effected by)
@export var max_cards_selectable: int = 1 # ignoring free cards (the max amount ignoring free cards)

# map playlist's based on player count
@export var maps_1_3 : Array[map_class]
@export var maps_4_6 : Array[map_class]
@export var maps_7_8 : Array[map_class]

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("copy_net_log"):
		copy_net_log_to_key_board()

# Copies every instance's LaggyPeer net log (user://net_log_<peer id>.csv) to the clipboard.
# On ENet all instances share the same user:// folder, so this grabs everyone's data at once.
func copy_net_log_to_key_board() -> void:
	var text := ""
	var files := DirAccess.get_files_at("user://")
	files.sort()
	for file in files:
		if file.begins_with("net_log_") and file.ends_with(".csv"):
			text += FileAccess.get_file_as_string("user://" + file) + "\n"
	if text == "":
		MpLogger.print_info("GAME_AUTO: no net logs found (is use_laggy_peer on?)")
		return
	DisplayServer.clipboard_set(text)
	MpLogger.print_info("GAME_AUTO: copied net logs to clipboard")

# Animation name <-> int, for sending animations over the network as a small number.
# Uses the player's animation list (alphabetical, library names included like "pistol/fire"),
# so it only matches across peers when every peer's AnimationPlayer has the same animations.
func anim_name_to_int(anim_player: AnimationPlayer, anim_name: String) -> int:
	return Array(anim_player.get_animation_list()).find(anim_name) # -1 if not found ("" = no animation)

func anim_int_to_name(anim_player: AnimationPlayer, anim_id: int) -> String:
	var list := anim_player.get_animation_list()
	if anim_id < 0 or anim_id >= list.size():
		return ""
	return list[anim_id]

func create_timer(duration: float, one_shot: bool = true) -> Timer:
	var timer = Timer.new()
	timer.wait_time = duration
	timer.one_shot = one_shot
	#timer.timeout.connect(callback)
	
	add_child(timer)
	timer.start()
	
	if one_shot:
		timer.timeout.connect(timer.queue_free)
	return timer
	
# Millisecond timer version - takes int milliseconds instead of float seconds
func create_timer_ms(duration_ms: int, one_shot: bool = true) -> Timer:
	var timer = Timer.new()
	timer.wait_time = duration_ms / 1000.0  # Convert milliseconds to seconds
	timer.one_shot = one_shot
	
	add_child(timer)
	timer.start()
	if one_shot:
		timer.timeout.connect(timer.queue_free)
	return timer
	
# input the timestamp of when the rpc was sent from the sender
# and a length of the timer that will be subtracted from
func create_synced_timer(timestamp: float, timer_length: float) -> Timer:
	var current_time = NetworkAutoload.get_network_time()
	var packet_receive_time = (current_time - timestamp) /1000
	
	var time_to_wait = timer_length - packet_receive_time
	# Ensure we don't have negative wait times
	if packet_receive_time < .1:
		time_to_wait = timer_length
	
	MPLogger.print_info("GAME_AUTO: Creating synced timer with %d ms wait" % time_to_wait)
	return create_timer(time_to_wait)


#meant to only be called and received from server
func get_random_map_index() -> int:
	var new_map_int = randf_range(0, all_maps.size() -1)
	return new_map_int
	
func get_player_from_ID(search_ID: int) -> PLAYER:
	var tree = GameAutoload.game_tree_node.get_tree()
	
	for i in tree.get_nodes_in_group("player_nodes"):
		var player: PLAYER = i
		if i.stats["ID"] == search_ID:
			return i
				
	return null
	
func get_object_from_UID(search_UID: int) -> Node:
	# Start searching from the root node
	var root = game_tree_node.get_tree().root
	return _search_node_for_UID(root, search_UID)

# Recursive helper function to search through all children
func _search_node_for_UID(node: Node, search_UID: int) -> Node:
	# Check if current node has the UID
	if node.get("stats") != null:
		if node.stats.get("UID") != null:
			if node.stats["UID"] == search_UID:
				return node
	
	# Search all children recursively
	for child in node.get_children():
		var result = _search_node_for_UID(child, search_UID)
		if result != null:
			return result
	
	return null

	
func get_direction_key(direction: Vector2) -> String:
	if direction.length() < 0.1:
		return "IDLE"
	
	# Get angle in degrees (0 = right, 90 = down, 180 = left, 270 = up)
	var angle = direction.angle()
	var degrees = rad_to_deg(angle)
	
	# Normalize to 0-360
	if degrees < 0:
		degrees += 360
	
	# Determine direction (with 22.5 degree tolerance for 8 directions)
	if degrees >= 337.5 or degrees < 22.5:
		return "RIGHT"
	elif degrees >= 22.5 and degrees < 67.5:
		return "R_DOWN"
	elif degrees >= 67.5 and degrees < 112.5:
		return "DOWN"
	elif degrees >= 112.5 and degrees < 157.5:
		return "L_DOWN"
	elif degrees >= 157.5 and degrees < 202.5:
		return "LEFT"
	elif degrees >= 202.5 and degrees < 247.5:
		return "L_UP"
	elif degrees >= 247.5 and degrees < 292.5:
		return "UP"
	else:  # 292.5 to 337.5
		return "R_UP"


# jeremy I did NOT USE AI for this
#I swear

func rotation_to_direction(rot: float) -> Vector2:
	return Vector2(cos(rot), sin(rot))

#returns all the indexs of an array in an array
func get_indices(array: Array) -> Array[int]:
	var indices: Array[int] = []
	for i in range(array.size()):
		indices.append(i)
	return indices

func shuffle_array(array: Array) -> Array:
	var shuffled = array.duplicate()
	var n = shuffled.size()
	
	for i in range(n - 1, 0, -1):
		var j = randi() % (i + 1)
		var temp = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = temp
	
	return shuffled
	
func remove_occurrences(main_array: Array, items_to_remove: Array) -> Array:
	var result = main_array.duplicate()
	
	for item in items_to_remove:
		while result.has(item):
			result.erase(item)
	
	return result
	
# checks if arrays are equal, returns true even if diffrent order
func arrays_equal(array1: Array, array2: Array) -> bool:
	# Different sizes = can't be equal
	if array1.size() != array2.size():
		return false
	
	# Check if every item in array1 exists in array2 with same count
	for item in array1:
		if array1.count(item) != array2.count(item):
			return false
	
	return true
	
func get_global_positions(nodes: Array) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for node in nodes:
		positions.append(node.global_position)
	return positions
	

func generate_unique_id(_time_stamp: float = -1) -> int:
	#_id_counter += 1
	#commented this out cuz do it in OBJECT_UID_SETTER
	var time_stamp
	if _time_stamp == -1:
		time_stamp = Time.get_ticks_msec()
	else:
		time_stamp = _time_stamp
		
	seed(time_stamp)
	# Combine timestamp with counter
	return (time_stamp * 10000 - randi() % 200)
	
	seed(randi())

func find_threshold_index(input_value: float, thresholds: Array) -> int:
	# Handle edge cases
	if thresholds.is_empty():
		return -1
	if input_value < thresholds[0]:
		return 0
	if input_value >= thresholds[-1]:
		return thresholds.size() - 1
	
	# Binary search for efficiency with large arrays
	var left = 0
	var right = thresholds.size() - 1
	
	while left < right:
		var mid = (left + right) / 2
		if thresholds[mid] <= input_value:
			left = mid + 1
		else:
			right = mid
	
	return left
	
#  usage example: 
 #var damage_thresholds = [10.0, 25.0, 50.0, 100.0, 200.0]
	#
	#print(find_threshold_index(5.0, damage_thresholds))    # 0 (less than 10)
	#print(find_threshold_index(15.0, damage_thresholds))   # 1 (between 10-25)
	#print(find_threshold_index(75.0, damage_thresholds))   # 3 (between 50-100)
	#print(find_threshold_index(250.0, damage_thresholds))  # 4 (greater than 200)
		
	
static func get_enum_name(enum_dict: Dictionary, value: int) -> String:
	var keys = enum_dict.keys()
	if value >= 0 and value < keys.size():
		return keys[value]
	return "UNKNOWN_ENUM_VALUE(%d)" % value
	
func find_closest_player(target_pos: Vector2, alive_only: bool = true) -> PLAYER:
	var closest_player: PLAYER = null
	var closest_distance: float = INF
	
	var players_to_check = alive_players if alive_only else game_tree_node.get_tree().get_nodes_in_group("player_nodes")
	
	for player in players_to_check:
		if player == null:
			return
		var distance = target_pos.distance_to(player.global_position)
		
		if distance < closest_distance:
			closest_distance = distance
			closest_player = player
	
	return closest_player
	
	
	
# the way the "rich_text_ref" works is its a rich text in the scene, 
# that way you can just set what ever settings you want for the 
# text in scene than it just duplicates it and duplicates it here
func display_teams_player_names(team_dict: Dictionary, rich_text_ref: RichTextLabel, player_names_parent: Node):
	var player_IDs = team_dict["TEAM_PLAYERS_IDS"]

	var index = 0
	for ID: int in player_IDs:
		var player: PLAYER = GameAutoload.get_player_from_ID(ID)
		
		# Duplicate creates a copy of the node
		var name_text: RichTextLabel
		
		if index == 0:
			name_text = rich_text_ref
		else:
			name_text = rich_text_ref.duplicate()
			
		var player_name = player.steam_stats["NAME"]
		name_text.text = player_name
		
		player_names_parent.add_child(name_text)
		
		index += 1
	
func filter_to_base_keys(new_dict: Dictionary, base_dict: Dictionary) -> Dictionary:
	"""
	Returns a new dictionary containing only keys from new_dict that exist in base_dict.
	
	Args:
		new_dict: Dictionary to filter
		base_dict: Dictionary whose keys define what to keep
	
	Returns:
		Dictionary with only keys that exist in base_dict
	"""
	var filtered_dict = {}
	
	for key in new_dict.keys():
		if base_dict.has(key):
			filtered_dict[key] = new_dict[key]
	
	return filtered_dict

# returns incoming_dict without any keys that appear in judgment_array
func remove_judged_keys(incoming_dict: Dictionary, judgment_array: Array) -> Dictionary:
	var result = incoming_dict.duplicate()
	for key in judgment_array:
		result.erase(key)
	return result
	
func has_sibling_of_type(node: Node, type) -> bool:
	if not node.get_parent():
		return false
	
	for sibling in node.get_parent().get_children():
		if sibling != node and is_instance_of(sibling, type):
			return true
	
	return false
	
func replace_merge_dictionaries(base_dict: Dictionary, override_dict: Dictionary) -> Dictionary:
	# Create a copy of the base dictionary to avoid modifying the original
	var result = base_dict.duplicate()
	
	# Iterate through the override dictionary
	for key in override_dict.keys():
		# Replace or add the key-value pair from override_dict
		result[key] = override_dict[key]
	
	return result
	
func get_random_position_in_radius(parent_position: Vector2, radius: float) -> Vector2:
	# Generate random angle in radians
	var angle = randf() * TAU  # TAU is 2*PI (full circle)
	
	# Generate random distance from center (0 to radius)
	var distance = randf() * radius
	
	# Convert polar coordinates to cartesian and add to parent position
	var offset = Vector2(cos(angle), sin(angle)) * distance
	
	return parent_position + offset
	
func is_in_range(value, min_val, max_val) -> bool:
	return value >= min_val and value <= max_val
	
func emmit_gravity_particles(particle_scene: PackedScene, amount: float, starting_pos: Vector2, velocity: Vector2, velocity_spread: Vector2 = Vector2.ZERO, z_veloc_spread: float = 0, seed_set: float = -1):
	if seed_set != -1:
		seed(seed_set)
		
	for i in range(0, amount):
		var particle: GravityParticle = particle_scene.instantiate()
		particle.intiate_particle(i)
		
		particle.position = starting_pos
		
		var x_vel = velocity.x + randf_range(-velocity_spread.x, velocity_spread.x)
		var y_vel = velocity.y + randf_range(-velocity_spread.y, velocity_spread.y)
		var z_vel = particle.z_vel + randf_range(-z_veloc_spread, z_veloc_spread)
		
		particle.velocity = Vector2(x_vel, y_vel)  # eject to the left
		particle.z_vel = z_vel
		
		game_tree_node.active_map_node.add_child(particle)
		
	seed(randi())

func set_content(text: RichTextLabel, image: Texture2D, message: String, image_size: float = 32) -> void:
	var rtl: RichTextLabel = text
	rtl.bbcode_enabled = true
	rtl.clear()
	
	# Add image
	var texture = image
	if texture:
		rtl.add_image(texture, image_size, image_size)  # width, height optional
	
	# Add a space then text
	rtl.add_text("  " + message)			
	
func get_random_color_from_gradient(tex: GradientTexture2D) -> Color:
	var img: Image = tex.get_image()
	var x := randi() % img.get_width()
	var y := randi() % img.get_height()
	return img.get_pixel(x, y)
	
func pick_random_num(numbers: Array) -> int:
	return numbers[randi() % numbers.size()]
	
func get_root_parent() -> Node:
	var current: Node = self
	while current.get_parent() != null:
		current = current.get_parent()
	return current
	
func end_all_loading_screens():
	for i: LOAD_SCREEN in all_loading_screens:
		i.load_end()

# checks if any of the strings in array contain any slice of text		
func contains_any(text: String, list: Array[String]) -> bool:
	for s in list:
		if text.contains(s):
			return true
	return false
	
func is_FFA() -> bool:
	for team: Dictionary in game_tree_node.teams:
		var team_player_ids = team["TEAM_PLAYERS_IDS"]
		
		if team_player_ids.size() > 1:
			return false
	
	return true
	
func get_player_count() -> int:
	var total: int = 0
	for team: Dictionary in game_tree_node.teams:
		total += team["TEAM_PLAYERS_IDS"].size()
	
	return total
	
	
func test_raycast(excluded_list: Array[RID], start_position, target_position, coll_mask: int = 1) -> CollisionObject2D:
	var test_query = PhysicsRayQueryParameters2D.create(start_position, target_position)
	var space_state = game_tree_node.get_world_2d().direct_space_state
	
	test_query.exclude = excluded_list
	test_query.collide_with_areas = true	
	test_query.collide_with_bodies = true
	test_query.hit_from_inside = true 
	test_query.collision_mask = coll_mask
	
	var result = space_state.intersect_ray(test_query)
	
	if result:
		var hit_object = result.collider
		return result.collider
	else: 
		return null
		
func await_signal_with_value(target: Object, signal_name: String, expected_value) -> Variant:
	while true:
		var result = await target[signal_name]
		var check = result if not result is Array else result[0]
		if check == expected_value:
			return result
	return null
	
## Awaits [signal_name] on [target] with a [timeout].
## Returns true if the signal fired, false if timed out.
func await_signal_timeout(target: Object, signal_name: String, timeout: float) -> bool:
	var timed_out := false
	var completed := false

	# Set up a timer to flag timeout
	create_timer(timeout).timeout.connect(func(): timed_out = true)

	# Set up a one-shot connection to flag completion
	target.connect(signal_name, func(_a=null,_b=null,_c=null): completed = true, CONNECT_ONE_SHOT)

	# Spin until one of them fires
	while not completed and not timed_out:
		await get_tree().process_frame

	return completed
	
@rpc("any_peer", "call_local", "reliable")
func network_emit_signal(signal_name: String, args: Array = []) -> void:
	# Emit the signal locally with the provided arguments
	if has_signal(signal_name):
		callv("emit_signal", [signal_name] + args)
	else:
		push_error("Signal '%s' does not exist on this node" % signal_name)
	
	


				
	
	
