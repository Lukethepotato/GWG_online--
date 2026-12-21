extends CanvasLayer
class_name CARD_SELECTION

@export var card_prephab: PackedScene
@export var animation_player: AnimationPlayer
@export var display_text: RichTextLabel
@export var cards_left_text: RichTextLabel
@export var cards_container: Control
# where the cards are put once their selected
@export var outside_container: Node

@export_group("Card Settings")
@export var start_pos: Vector2
@export var x_sep: float
@export var based_pulled_per_player: int = 3
@export var FFA_divider: int = 2 # how much "cards_pulled_per_player" is divided by if in FFA

@export_group("Rand Amp Settings")
@export var rand_amp_chances: Dictionary = {
	"FREE": 7.5,
	"GRAIL": 0.0,
}
@export var max_grail_lev: int = 3

var player_order: Array
var players_complete: int = 0
var selected_card_num: Dictionary

signal player_selected_card(ID: int, card_index: int, card_amps: Dictionary)
signal player_order_set

func _ready() -> void:
	player_selected_card.connect(on_player_selected_card)
	display_text.hide()
	hide()
	await get_tree().process_frame
	show()
	
	if GameAutoload.game_tree_node.active_pause_state == GAME.PAUSE_STATE.PAUSED:
		GameAutoload.game_tree_node.pause_screen_ref.resume_pressed()
		
	var tree = GameAutoload.game_tree_node.get_tree()
	for player: PLAYER in tree.get_nodes_in_group("player_nodes"):
		var player_id: int = player.stats["ID"]
		selected_card_num[player_id] = 0
	
	#var game_tree = GameAutoload.game_tree_node
	#game_tree.change_game_state(GAME.SYNCED_GAME_STATE.CARD_SELECTION)
	
	#this done in Game script 
	
	
	#emmited from prephab
func _process(delta: float) -> void:
	pass
	#if player_order.size() > 0 && player_order[0] == multiplayer.get_unique_id():
		#if GameAutoload.game_tree_node.active_pause_state == GAME.PAUSE_STATE.PAUSED:
			#GameAutoload.game_tree_node.pause_screen_ref.resume_pressed()
# called after everyone spawn selection screen
# called only on server
func server_selection_initilialize():
	selection_initialize.rpc()
	initiate_set_player_order()		
	var success = await CheckpointAutoload.wait_for_all_players("SELECTION_ORDER_SET", 15.0)
	
	if success:
		MpLogger.print_important("CARD_SELECTION: card order set checkpoint reached")
				
	else:
		MpLogger.print_important("CARD_SELECTION: card order set checkpoint timedout ):")
	
	summon_cards.rpc(randi())
	

@rpc("authority","call_local","reliable")	
func selection_initialize():	
	animation_player.play("intro")
	await animation_player.animation_finished
	animation_player.play("loop")
	
	
# only done on server and sent to all clients
func initiate_set_player_order():
	CheckpointAutoload.create_checkpoint("SELECTION_ORDER_SET", -1)
	
	MPLogger.print_info("CARD_SELECTION: started setting player order")
	var round_index = GameAutoload.game_tree_node.round_stats.size() -1
	var round_stats = GameAutoload.game_tree_node.round_stats[round_index].duplicate(true)
	
	var winning_team_index = round_stats["WINNING_TEAM"]
	
	var player_death_order = round_stats["PLAYER_DEATH_ORDER"].duplicate()
	var game_tree = GameAutoload.game_tree_node
	
	var player_order_set: Array = player_death_order.duplicate()
	
	var i = 0
	while i < player_order_set.size():
		var ID = player_order_set[i]
		var player: PLAYER = GameAutoload.get_player_from_ID(ID)
		var team_id = player.team_key_refrence
		
		if team_id == winning_team_index:
			player_order_set.remove_at(i)
			continue
			
		i += 1
			
	receive_player_order.rpc(player_order_set)
			
	
@rpc("authority","call_local","reliable")
func receive_player_order(player_order_set: Array):
	CheckpointAutoload.i_reached("SELECTION_ORDER_SET")
	player_order = player_order_set
	
	display_text.show()
	set_display_text(player_order[0])
	
	
@rpc("authority","call_local","reliable")
func summon_cards(seed: int):
	if animation_player.current_animation == "intro":
		await animation_player.animation_finished
	var index: int = 0
	var cards_pulled_per_player = get_cards_pulled_per_player()
	for ID in player_order:
		for i in range(0,cards_pulled_per_player):
			# here you would draw a rand card from their remaing deck
			
			var card_resource = get_random_card(seed + index)
			
			var card: CARD_PREPHAB = card_prephab.instantiate()
			cards_container.add_child(card)
			
			var card_count = cards_pulled_per_player * player_order.size()
			var target_pos_x = start_pos.x + (x_sep / card_count) * index
			var target_pos = Vector2(target_pos_x,  start_pos.y)
			var rand_card_amp: Dictionary = roll_for_ramdom_card_amps(seed + index, card_resource)
			
			card.initialize(card_resource, target_pos, self, (seed + index), rand_card_amp)

			index += 1
			
	update_card_counter()
	_focus_first_card()
	
func roll_for_ramdom_card_amps(seed: int, card_resource: Card) -> Dictionary:
	seed(seed)
	
	var rand_amps_return: Dictionary
	
	for amp_key in rand_amp_chances:
		if card_resource.rand_amp_restric.has(amp_key):
			continue
		
		var roll = randf_range(0, 100)
		
		if amp_key != "GRAIL":
			if roll <= rand_amp_chances[amp_key]:
				rand_amps_return[amp_key] = true
		else:
			var lev_made_to: int = -1
			for i: int in max_grail_lev:
				if roll <= rand_amp_chances[amp_key]:
					lev_made_to += 1
					
			if lev_made_to > -1:
				rand_amps_return[amp_key]["LEVEL"] = lev_made_to
	
	return rand_amps_return
	

# Controller: select the first card for whoever is picking now
func _focus_first_card():
	if player_order.is_empty() or player_order[0] != multiplayer.get_unique_id() or cards_container.get_child_count() == 0:
		return
		
	# cards overlap, so Godot's automatic left/right skips cards; link them in order
	var cards = cards_container.get_children()
	for i in cards.size():
		var button: Button = cards[i].card_button
		button.focus_neighbor_left = button.get_path_to(cards[i - 1].card_button)
		button.focus_neighbor_right = button.get_path_to(cards[(i + 1) % cards.size()].card_button)
		
	PersonalAutoload.set_default_focus(cards_container.get_child(0).card_button)

func get_cards_pulled_per_player() -> int:
	var tree = GameAutoload.game_tree_node.get_tree()
	var player_amount = tree.get_nodes_in_group("player_nodes").size()
	
	var amount: int = ceili(float(based_pulled_per_player) / float(player_amount))
	
	# stopping FFA from getting to many cards
	
	if GameAutoload.is_FFA() && GameAutoload.get_player_count() != 2:
		amount /= FFA_divider
	
	if amount < 1:
		amount = 1
	
	return amount +1
	
	
func get_random_card(seed: int) -> Card:
	# Set the seed for deterministic randomness
	seed(seed)
	var card_deck: Array[Card] = GameAutoload.all_cards.duplicate()
	
	if GameAutoload.debug_cards_overide.is_empty() == false:
		card_deck = GameAutoload.debug_cards_overide.duplicate()
		
	var discard_pile: Array[Card] = GameAutoload.game_tree_node.discard_pile
	
	# used all cards reset discard pile
	if card_deck.size() <= discard_pile.size():
		discard_pile.clear()
		MpLogger.print_important("CARD_SELECTION: Discard pile cleared")
		# clears the discard_pile in GAME as well since not duplicate
	
	# duplicate cuz we might want to roll 
	# for card amps and change the cardswd
	var remaining_deck: Array[Card] = get_remaining_deck(card_deck, discard_pile).duplicate()
	
	var random_index = randf_range(0, remaining_deck.size())
	var card_resource: Card = remaining_deck[random_index].duplicate()
	
	var keep_chance = card_resource.internal_rarity
	var roll = randf_range(0, 1)
	
	
	if roll > keep_chance:
		discard_pile.append(card_resource)
		var card_name = card_resource.card_name
		
		MpLogger.print_important("CARD_SELECTION: card: ("+ card_name+ ") failed keep roll" )
		return get_random_card(seed +1)
		
	discard_pile.append(card_resource)
	# here you would draw a rand card from their remaing deck 
	
	randomize()
	
	return card_resource

func get_remaining_deck(main_array: Array[Card], items_to_remove: Array) -> Array:
	var result = main_array.duplicate()
	
	# Count how many of each card name to remove
	var remove_counts: Dictionary = {}
	for card in items_to_remove:
		if card is Card:
			var name = card.card_name
			remove_counts[name] = remove_counts.get(name, 0) + 1
	
	# Remove the exact number of each card
	var i = 0
	while i < result.size():
		var card = result[i]
		if card is Card:
			var name = card.card_name
			if remove_counts.has(name) and remove_counts[name] > 0:
				result.remove_at(i)
				remove_counts[name] -= 1
				continue  # Don't increment i since we removed an element
		i += 1
	
	return result
	
func set_display_text(ID:int):
	if ID != multiplayer.get_unique_id():
		display_text.text = get_player_net_name(ID) + " is choosing"	
	else:
		display_text.text = "YOU are choosing"
	
func get_player_net_name(ID: int) -> String:
	var player: PLAYER = GameAutoload.get_player_from_ID(ID)
	
	var net_name = player.steam_stats["NAME"]
	return net_name
	
func on_player_selected_card(ID: int, card_index: int, card_amps: Dictionary):
	MpLogger.print_important("CARD_SELECTION: player:" + str(ID) + " card selected num = " + str(selected_card_num[ID]))
	
	var card_chosen: Card = GameAutoload.all_cards[card_index]
	var card_name: String = card_chosen.card_name
	
	if card_amps["FREE"]:
		MpLogger.print_important("CARD_SELECTION: player: "+ str(ID)+ " selected a FREE card!")
	
	if !(card_amps["FREE"] || selected_card_num[ID] < GameAutoload.max_cards_selectable):
		player_order.remove_at(0)
		players_complete += 1
		
	# Card Selection Counter Code:	
	update_card_counter()
			
	if player_order.size() > 0:
		set_display_text(player_order[0])
		_focus_first_card()

	var winning_team_index = GameAutoload.game_tree_node.team_stats["STANDINGS"][0]
	var wining_team: Dictionary = GameAutoload.game_tree_node.teams[winning_team_index]
	var wining_team_size: int = wining_team["TEAM_PLAYERS_IDS"].size()
	
	# the amount of players that need to select a card
	var players_to_complete: int = get_tree().get_nodes_in_group("player_nodes").size() - wining_team_size
	if players_complete == players_to_complete || cards_container.get_child_count() <= 0:
		if multiplayer.is_server():
			exit_selection.rpc(NetworkAutoload.get_network_time())
			
func update_card_counter():
	var player_selecting = player_order.get(0)
	
	if player_selecting != null:
		var cards_left: int = GameAutoload.max_cards_selectable - selected_card_num[player_selecting]
		
		if cards_left == 1:
			cards_left_text.text = "[wave amp=25.0 freq=6.0 connected=1]Select " + str(cards_left) + " more card"
		else:
			cards_left_text.text = "[wave amp=25.0 freq=6.0 connected=1]Select " + str(cards_left) + " more cards"
		
@rpc("authority","call_local","reliable")
func exit_selection(time_stamp: float):
	var synced_timer_length: float = 1
	var synced_timer = GameAutoload.create_synced_timer(time_stamp, synced_timer_length)
	await synced_timer.timeout
	
	animation_player.play("exit")
	if multiplayer.is_server():
		var _time_stamp = NetworkAutoload.get_network_time()
		GameAutoload.game_tree_node.start_new_round.rpc(_time_stamp)
		
	await animation_player.animation_finished
	
	var queue_timer = GameAutoload.create_timer(.2,true)
	await queue_timer.timeout
	
	queue_free()
