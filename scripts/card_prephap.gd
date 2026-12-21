extends Node2D
class_name CARD_PREPHAB

@export var card_button: CARD_BUTTON
@export var desc_text: RichTextLabel
@export var control_ref: Control
@export var free_particles: PackedScene



@export var intial_amp_delay: float = .75
@export var selected_z_index: int = 10
var base_z_index = 1

@export var card_type_text_colors: Dictionary = {
	"PASSIVE": Color.BLUE,
	"WEAPON": Color.SADDLE_BROWN,
	"STADIUM": Color.REBECCA_PURPLE,
	}

@export_group("Card Layers")
@export var card_layers_par: SubViewport
@export var back: TextureRect
@export var mid: TextureRect
@export var overlay: TextureRect
@export var card_type_text: RichTextLabel

@export_group("Badge Settings")
@export var badge_orgin_pos: Vector2
@export var badge_y_offset: float
@export var max_badges: int = 4
@export var all_tool_tip_buttons: Dictionary = {
	"FREE": null,
	"GRAIL": null,
}

var all_particles_refs: Array[PARTICLE_CLASS]
var card_selection_ref: CARD_SELECTION
var card_resource: Card 
var tween_finished: bool = false

# doesnt count free cards like stadiums
var selected_card= false
var last_badge_pos: Vector2
var active_badge_count: int =0

var UID: int

func _ready() -> void:
	card_button.pressed.connect(on_card_selected)
	card_button.mouse_entered.connect(on_card_hover)
	card_button.mouse_exited.connect(on_hover_card_exit)
	card_button.focus_entered.connect(_on_card_focus_entered)
	card_button.focus_exited.connect(_on_card_focus_exited)

# Controller: selecting a card shows its description and badge tool tips (the mouse hovers them instead)
func _on_card_focus_entered():
	if not PersonalAutoload.using_gamepad:
		return
	on_card_hover()
	for badge in get_children():
		if badge is TOOL_TIP_BUTTON:
			badge._on_button_hover()

func _on_card_focus_exited():
	on_hover_card_exit()
	for badge in get_children():
		if badge is TOOL_TIP_BUTTON:
			badge._on_button_exit()

func initialize(_card_resource: Card, target_pos: Vector2, card_selec: CARD_SELECTION, UID_set: int):
	desc_text.text = _card_resource.general_desc
	card_resource = _card_resource
	card_selection_ref = card_selec
	UID = UID_set
	
	construct_card_art()
	
	name = "card: " + str(UID)
	format_text()
	
	display_desc(UID, false)
	
	apply_internal_badges()
	tween_to_pos(target_pos)
	card_button.card_selection_ref = card_selection_ref
	
	var inital_amp_timer = GameAutoload.create_timer(intial_amp_delay)
	await inital_amp_timer.timeout
	
	apply_amp_effects()
	
func construct_card_art():
	if  card_resource.back != null:
		back.texture = card_resource.back
		
	if card_resource.mid_icon != null:
		mid.texture = card_resource.mid_icon
	
	if card_resource.front_overlay != null:
		overlay.texture = card_resource.front_overlay
	
	var text_color: Color = card_type_text_colors[card_resource.card_type]
	if text_color == null:
		text_color = Color.BLACK
		MpLogger.print_error("CARD_PREPHAB: card type misspelled so could not return color for text")		
		
	card_type_text.add_theme_color_override("default_color", text_color)
	card_type_text.text = card_resource.card_type.to_upper()
	
func format_text():
	if not card_resource:
		return
	
	var formatted_text = ""
	
	# Add card title as header with styling
	formatted_text += "[center][font_size=10][outline_size=0][outline_color=black][b]" + card_resource.card_name + "[/b][/outline_color][/outline_size][/font_size][/center]\n\n"
	
	# Add stat modifications if they exist
	var has_stats = false
	for i in range(card_resource.stat_mods.size()):
		var stat_dict = card_resource.stat_mods[i]
		
		for stat_key in stat_dict.keys():
			var stat_value = stat_dict[stat_key]
			
			# Skip empty values
			if stat_value == "" or stat_value == null:
				continue
			
			has_stats = true
			
			# Determine color based on whether it's a negative stat
			var color = "green"
			if stat_key in card_resource.negitive_stats:
				color = "red"
			
			# Format the stat line with prefix if available
			var prefix = ""
			if i < card_resource.stat_mods.size() and card_resource.stat_mods.size() > 0:
				# You can add stat labels here if needed
				prefix = ""
			
			# Add + sign for positive numbers
			var value_str = str(stat_value)
			if stat_value is float or stat_value is int:
				if stat_value > 0 and color == "green":
					value_str = "+" + str(stat_value)
			
			formatted_text += "[color=" + color + "]" + prefix + stat_key + " " + value_str + "[/color]\n"
	
	# Add spacing between stats and description
	if has_stats:
		formatted_text += "\n"
	
	# Add general description
	formatted_text += card_resource.general_desc
	
	desc_text.text = formatted_text
	
func apply_amp_effects():
	for key in card_resource.card_amps:
		
		match key:
			"FREE":
				var is_free: bool = card_resource.card_amps[key]
				if is_free == false:
					continue
				
				var particles: PARTICLE_CLASS = free_particles.instantiate()
				add_child(particles)
				
				all_particles_refs.append(particles)
				
				var badge_prephab = all_tool_tip_buttons["FREE"]
				apply_specific_badge(badge_prephab)
				
				# add absolum tool tip as well here
				
			"GRAIL":
				var grail_level: int = card_resource.card_amps[key]["LEVEL"]
				if grail_level == -1:
					continue
				
				# loop through grail levels
				# and loop through grail level dictionary
				# and apply nessacry things like-
				# foil
				# and stacks
				
				# make sure only done once though
	
				
				
func apply_internal_badges():
	last_badge_pos = badge_orgin_pos
	
	for _badge in card_resource.badges:
		var badge: TOOL_TIP_BUTTON = _badge.instantiate()
		add_child(badge)
		
		var _badge_y_offset = 0
		if active_badge_count > 0:
			_badge_y_offset = badge_y_offset
			
		var y_pos = last_badge_pos.y + _badge_y_offset
		badge.position = Vector2(badge_orgin_pos.x, y_pos)
		last_badge_pos = badge.position
		
		active_badge_count += 1
		
		if active_badge_count >= max_badges:
			break
			
func apply_specific_badge(_badge: PackedScene):
	if active_badge_count < max_badges:
		var badge: TOOL_TIP_BUTTON = _badge.instantiate()
		card_layers_par.add_child(badge)
		
		var y_pos = last_badge_pos.y + (badge_y_offset)
		badge.position = Vector2(badge_orgin_pos.x, y_pos)
		last_badge_pos = badge.position
		
		active_badge_count += 1
	

func on_card_hover():
	if card_selection_ref.player_order.size()<= 0:
		return
	if card_selection_ref.player_order[0] != multiplayer.get_unique_id():
		return
		
	display_desc.rpc(UID,true)
	
func on_hover_card_exit():
	if card_selection_ref.player_order.size()<= 0:
		return
	if card_selection_ref.player_order[0] != multiplayer.get_unique_id():
		return
	
	display_desc.rpc(UID,false)

@rpc("any_peer","call_local")
func display_desc(_UID: int,display: bool):
	if UID == _UID:
		control_ref.visible = display
		
	if display:
		z_index = selected_z_index
	else:
		z_index = base_z_index

func on_card_selected():	
	if card_selection_ref.player_order.is_empty():
		return
		
	if tween_finished == false:
		return
		
	if selected_card == true:
		return	
	
	if card_selection_ref.player_order[0] != multiplayer.get_unique_id():
		return
	# should disable all button stuff if its not your turn to select cards
	MpLogger.print_important("CARD_PREPHAB: local card selected, sending to network, card_name: " + card_resource.card_name + "Stadium?: " + str(card_resource.stadium == null) + ", Card Amps: " + str(card_resource.card_amps))
	
	display_desc.rpc(UID,false)
	
	if card_resource.stadium == null:
		add_card_perks.rpc(multiplayer.get_unique_id())
	else:
		var team_id = PersonalAutoload.governed_player.team_key_refrence
		initiate_stadium.rpc(team_id)
	
	var card_index: int = GameAutoload.all_cards.find(card_resource)	
	
	var free: bool = card_resource.card_amps.get("FREE", false)
	
	card_selected_network_wide.rpc(multiplayer.get_unique_id(), UID, get_card_index(), free)
	
	selected_card = true
		
	
		
	
@rpc("call_local","reliable","any_peer")
func add_card_perks(ID: int):
	var player: PLAYER = GameAutoload.get_player_from_ID(ID)
	var gun: GUN = player.gun_refrence 
	MpLogger.print_important("CARD_PREPHAB: Adding perks from Card" + card_resource.card_name +" To player: " + player.steam_stats["NAME"])
	
	var passive_perk_container: PASSIVE_PERK_CONTAINER = player.passive_perk_container
	var gun_perk_container: GUN_PERK_CONTAINER = gun.gun_perk_container
	var bullet_perk_container: BULLET_PERK_CONTAINER = gun.bullet_perk_container
	
	for passive_perk in card_resource.passive_perks:
		passive_perk_container.add_perk(passive_perk)
		
	for gun_perk in card_resource.gun_perks:
		gun_perk_container.add_perk(gun_perk)
		
	for bullet_perk in card_resource.bullet_perks:
		bullet_perk_container.add_perk(bullet_perk)

@rpc("call_local","reliable", "any_peer")
func initiate_stadium(selector_team_id: int):
	var map_resource: map_class= card_resource.stadium
	var stadium_index = GameAutoload.all_maps.find(map_resource)
	if stadium_index == null:
		MpLogger.print_error("CARD_PREPHAB: stadium map resource not found in all maps array")
		return
	if multiplayer.is_server():
		MpLogger.print_important("CARD_PREPHAB: Pushing stadium: " + card_resource.card_name + " to front of map queue")
		GameAutoload.game_tree_node.upcoming_maps_indices.push_front(stadium_index)
		GameAutoload.game_tree_node.upcoming_stadium_selectors_teams.push_front(selector_team_id)

@rpc("call_local", "reliable","any_peer")		
func card_selected_network_wide(ID:int, selected_UID: int, card_index: int, card_free: bool = false):
	if UID != selected_UID:
		MpLogger.print_error("CARD_PREPHAB (EROR): Card UID and network recieved UID diffrent so return")
		return
	
	MpLogger.print_important("CARD_PREPHAB: Card: " + card_resource.card_name+ ", selected network wide by player: " + GameAutoload.get_player_from_ID(ID).steam_stats["NAME"])
	#var card_selected: Card = GameAutoload.all_cardsp[card_index]
	
	reparent(card_selection_ref.outside_container, true)
	# this is so when the player chooses a free card
	# i can check if theres cards left in container correctly
	
	if card_free == false:
		card_selection_ref.selected_card_num[ID] += 1
		
	card_selection_ref.player_selected_card.emit(ID, card_index)
	
	var tween = create_tween()
	tween.tween_property(self, "position:y", 500, 0.35)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	gracefull_remove_all_particles()
	await tween.finished
	
	call_deferred("queue_free")	
	
func gracefull_remove_all_particles():
	if all_particles_refs.is_empty():
		return
		
	for particle: PARTICLE_CLASS in all_particles_refs:
		particle.remove_particles_gracefully(3)
		
	
func get_card_index() -> int:
	var index: int = 0

	for card: Card in GameAutoload.all_cards:
		if card.card_name == card_resource.card_name:
			break
		index += 1
		
	return index
	
func tween_to_pos(target_pos: Vector2):
	position.x = -200
	position.y = target_pos.y
	scale = Vector2(0.5, 0.5)  # Start small
	
	var overshoot = randf_range(1.15, 1.35)
	var tween = create_tween()
	
	# Slide in with overshoot
	tween.tween_property(self, "position:x", target_pos.x * overshoot, 0.35)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	# Pop in scale
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.3, 0.7), 0.25)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	
	# Settle position
	tween.chain()
	tween.tween_property(self, "position:x", target_pos.x, 0.25)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	
	# Squash on landing
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.1, 0.9), 0.15)\
		.set_trans(Tween.TRANS_QUAD)
	
	# Bounce to normal
	tween.chain()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.3)\
		.set_trans(Tween.TRANS_ELASTIC)\
		.set_ease(Tween.EASE_OUT)
	
	tween.finished.connect(func(): tween_finished = true)
	
