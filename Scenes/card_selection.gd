extends CanvasLayer
class_name CARD_SELECTION

@export var card_prephab: PackedScene

@export_group("Card Positioning")
@export var start_pos: Vector2
@export var x_sep: float

func _ready() -> void:
	var game_tree = GameAutoload.game_tree_node
	game_tree.change_game_state(GAME.SYNCED_GAME_STATE.CARD_SELECTION)
	
	
func summon_cards():
	var player_amount = GameAutoload.game_tree_node.get_nodes_in_group("player_nodes")
	
	var index: int = 0
	for player in player_amount:
		# here you would draw a rand card from their remaing deck
		var rand_num = randf_range(0, GameAutoload.all_cards.size())
		var card_resource = GameAutoload.all_cards[rand_num]
		
		var card: CARD_PREPHAB = card_prephab.instantiate()
		$SubViewportContainer/SubViewport.add_child(card)
		
		var target_pos_x = start_pos.x + (x_sep * index)
		var target_pos = Vector2(target_pos_x,  start_pos.y)
		card.initialize(card_resource, target_pos)
		
		index += 1
