extends CanvasLayer
class_name CARD_SELECTION

@export var card_prephab: PackedScene
@export var animation_player: AnimationPlayer
@export var display_text: RichTextLabel

@export_group("Card Positioning")
@export var start_pos: Vector2
@export var x_sep: float

@export var cards_pulled_per_player: int = 3
var player_order: Array
var players_complete: int = 0
signal player_selected_card(PID: int)
signal player_order_set

func _ready() -> void:
	#var game_tree = GameAutoload.game_tree_node
	#game_tree.change_game_state(GAME.SYNCED_GAME_STATE.CARD_SELECTION)
	
	#this done in Game script 
	
	
	player_selected_card.connect(on_player_selected_card)
	display_text.hide()
	#emmited from prephab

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
	
	summon_cards.rpc(randi() % 1000)
	

@rpc("authority","call_local","reliable")	
func selection_initialize():	
	animation_player.play("intro")
	await animation_player.animation_finished
	
	

#@rpc("call_local","authority","reliable")
#func set_player_order():
	#MPLogger.print_info("CARD_SELECTION: set player order")
	#var game_tree: GAME = GameAutoload.game_tree_node
	#
	##goes from best to worst (first to last)
	#var team_standings: Array[int] = game_tree.team_stats["STANDINGS"].duplicate()
	##now this will go from worst to best
	#team_standings.reverse()
	#
	#for team in team_standings:
		#for PID in game_tree.teams[team]["TEAM_PLAYERS_PIDS"]:
			#player_order.append(PID)
		#
	## making it so winner doesnt get to choose
	#player_order.remove_at(player_order.size()-1)

# only done on server and sent to all clients
func initiate_set_player_order():
	CheckpointAutoload.create_checkpoint("SELECTION_ORDER_SET", -1)
	
	MPLogger.print_info("CARD_SELECTION: started setting player order")
	var round_index = GameAutoload.game_tree_node.round_stats.size() -1
	var round_stats = GameAutoload.game_tree_node.round_stats[round_index].duplicate()
	
	var winning_team_index = round_stats["WINNING_TEAM"]
	
	var player_death_order = round_stats["PLAYER_DEATH_ORDER"].duplicate()
	var game_tree = GameAutoload.game_tree_node
	
	var player_order_set: Array = player_death_order
	
	for i in range(0,player_order_set.size()):
		var PID = player_order_set[i]
		var player: PLAYER = GameAutoload.get_player_from_PID(PID)
		var team_id = player.team_key_refrence
		
		if team_id == winning_team_index:
			player_order_set.remove_at(i)
			i -= 1
			
	receive_player_order.rpc(player_order_set)
			
	
	

@rpc("authority","call_local","reliable")
func receive_player_order(player_order_set: Array):
	CheckpointAutoload.i_reached("SELECTION_ORDER_SET")
	player_order = player_order_set
	
	display_text.show()
	set_display_text(player_order[0])
	
@rpc("authority","call_local","reliable")
func summon_cards(seed: int):
	var index: int = 0
	for PID in player_order:
		for i in range(0,cards_pulled_per_player):
			# here you would draw a rand card from their remaing deck
			
			var card_resource = get_random_card(seed + index)
			
			var card: CARD_PREPHAB = card_prephab.instantiate()
			$SubViewportContainer/SubViewport/Control.add_child(card)
			
			var card_count = cards_pulled_per_player * player_order.size()
			var target_pos_x = start_pos.x + (x_sep / card_count) * index
			var target_pos = Vector2(target_pos_x,  start_pos.y)
			card.initialize(card_resource, target_pos, self, (seed + index))
			
			index += 1
	
	

#@rpc("call_local","authority","reliable")
#func set_player_order(round_stats: Dictionary):	
	#MPLogger.print_info("CARD_SELECTION: started setting player order")
	#
	#var player_death_order = round_stats["PLAYER_DEATH_ORDER"].duplicate()
	#var game_tree = GameAutoload.game_tree_node
	#
	## Safety check
	#if player_death_order.is_empty():
		#MPLogger.print_error("CARD_SELECTION: player_death_order is empty!")
		#player_order = []
		#player_order_set.emit()
		#return
	#
	## Get the winning team
	#var winning_team_index = round_stats["WINNING_TEAM"]
	#var winning_team: Dictionary = game_tree.teams[winning_team_index]
	#var winning_team_pids = winning_team["TEAM_PLAYERS_PIDS"]
	#
	## Build the final order with teammates grouped together
	#var final_order: Array = []
	#var processed_pids: Array = []
	#
	#for PID in player_death_order:
		## Skip if already processed
		#if processed_pids.has(PID):
			#continue
			#
		#var player: PLAYER = GameAutoload.get_player_from_PID(PID)
		#if player == null:
			#MPLogger.print_error("CARD_SELECTION: Could not find player for PID: " + str(PID))
			#continue
			#
		#var team_index: int = player.team_key_refrence
		#var team: Dictionary = game_tree.teams[team_index]
		#var team_pids = team["TEAM_PLAYERS_PIDS"]
		#
		## Skip if this player is on the winning team
		#if team_index == winning_team_index:
			#processed_pids.append(PID)
			#continue
		#
		## Add this player
		#final_order.append(PID)
		#processed_pids.append(PID)
		#
		## Add all teammates who died after this player, in death order
		#for teamate_PID in team_pids:
			#if teamate_PID == PID:
				#continue
			#if processed_pids.has(teamate_PID):
				#continue
			#if player_death_order.has(teamate_PID):
				#final_order.append(teamate_PID)
				#processed_pids.append(teamate_PID)
	#
	## Safety check before setting
	#if final_order.is_empty():
		#MPLogger.print_error("CARD_SELECTION: final_order is empty! All players may be on winning team.")
	#
	#player_order = final_order
	#
	#MPLogger.print_info("CARD_SELECTION: order has been set to: " + str(player_order))
	#MPLogger.print_info("CARD_SELECTION: order has been sent now emmit signal")
	#
	#var timer = GameAutoload.create_timer(.01, true)
	#await timer.timeout
	#player_order_set.emit()
	
func get_random_card(seed: int) -> Card:
	# Set the seed for deterministic randomness
	seed(seed)
	
	var card_deck: Array[Card] = GameAutoload.all_cards.duplicate()
	var discard_pile: Array[Card] = GameAutoload.game_tree_node.discard_pile
	
	# used all cards reset discard pile
	if GameAutoload.arrays_equal(card_deck, discard_pile):
		discard_pile.clear()
		# clears the discard_pile in GAME as well since not duplicate
		
	var remaining_deck: Array[Card] = GameAutoload.remove_occurrences(card_deck, discard_pile)
	
	
	if GameAutoload.debug_cards_overide.is_empty() == false:
		card_deck =  GameAutoload.debug_cards_overide.duplicate()
	
	var random_index = randf_range(0, remaining_deck.size())
	var card_resource: Card = remaining_deck[random_index].duplicate()
	discard_pile.append(card_resource)
	# here you would draw a rand card from their remaing deck 
	
	randomize()
	
	return card_resource
	
func set_display_text(PID:int):
	if PID != multiplayer.get_unique_id():
		display_text.text = get_player_net_name(PID) + " is choosing"	
	else:
		display_text.text = "YOU are choosing"
	
func get_player_net_name(PID: int) -> String:
	var player: PLAYER = GameAutoload.get_player_from_PID(PID)
	
	var net_name = player.steam_stats["NAME"]
	return net_name
func on_player_selected_card(PID: int):
	
	
	player_order.remove_at(0)
	players_complete += 1
	
	if player_order.size() > 0:
		set_display_text(player_order[0])
		
	var winning_team_index = GameAutoload.game_tree_node.team_stats["STANDINGS"][0]
	var wining_team: Dictionary = GameAutoload.game_tree_node.teams[winning_team_index]
	var wining_team_size: int = wining_team["TEAM_PLAYERS_PIDS"].size()
	
	# the amount of players that need to select a card
	var players_to_complete: int = get_tree().get_nodes_in_group("player_nodes").size() - wining_team_size
	if players_complete == players_to_complete:
		if multiplayer.is_server():
			exit_selection.rpc()
		
@rpc("authority","call_local","reliable")
func exit_selection():
	var synced_timer_delay: float = 1000
	var synced_timer = GameAutoload.create_synced_timer(NetworkAutoload.get_network_time() + synced_timer_delay)
	await synced_timer.timeout
	
	animation_player.play("exit")
	if multiplayer.is_server():
		GameAutoload.game_tree_node.start_new_round.rpc()
		
	await animation_player.animation_finished
	
	var queue_timer = GameAutoload.create_timer(.2,true)
	await queue_timer.timeout
	
	queue_free()
