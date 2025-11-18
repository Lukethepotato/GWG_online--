extends CanvasLayer
class_name CARD_SELECTION

@export var card_prephab: PackedScene

@export_group("Card Positioning")
@export var start_pos: Vector2
@export var x_sep: float

var player_order: Array[int]
var players_complete: int = 0
signal player_selected_card(PID: int)

func _ready() -> void:
	#var game_tree = GameAutoload.game_tree_node
	#game_tree.change_game_state(GAME.SYNCED_GAME_STATE.CARD_SELECTION)
	
	#this done in Game script 
	
	
	player_selected_card.connect(on_player_selected_card)
	#emmited from prephab
	
@rpc("authority","call_local","reliable")
func summon_cards(seed: int):
	var player_amount = get_tree().get_nodes_in_group("player_nodes")
	
	var index: int = 0
	for player in player_amount:
		# here you would draw a rand card from their remaing deck
		var card_resource = get_random_card(seed + index)
		
		var card: CARD_PREPHAB = card_prephab.instantiate()
		$SubViewportContainer/SubViewport/Control.add_child(card)
		
		var target_pos_x = start_pos.x + (x_sep * index)
		var target_pos = Vector2(target_pos_x,  start_pos.y)
		card.initialize(card_resource, target_pos, self, (seed + index))
		
		index += 1
		
func get_random_card(seed: int) -> Card:
	# Set the seed for deterministic randomness
	seed(seed)
	
	var random_index = randf_range(0, GameAutoload.all_cards.size())
	var card_resource = GameAutoload.all_cards[random_index]
	# here you would draw a rand card from their remaing deck 
	
	randomize()
	
	return card_resource
	
func on_player_selected_card(PID: int):
	players_complete += 1
