extends Node2D
class_name CARD_PREPHAB

@export var card_button: CARD_BUTTON
@export var desc_text: RichTextLabel

var card_selection_ref: CARD_SELECTION
var card_resource: Card 
var tween_finished: bool = false

var UID: int

func _ready() -> void:
	card_button.pressed.connect(on_card_selected)

func initialize(_card_resource: Card, target_pos: Vector2, card_selec: CARD_SELECTION, UID_set: int):
	desc_text.text = _card_resource.general_desc
	card_button.icon = _card_resource.card_art
	card_resource = _card_resource
	card_selection_ref = card_selec
	UID = UID_set
	
	name = "card: " + str(UID)
	
	tween_to_pos(target_pos)

func on_card_selected():
	if tween_finished == false:
		return
	
	if card_selection_ref.player_order[0] != multiplayer.get_unique_id():
		return
	# should disable all button stuff if its not your turn to select cards
	
	add_card_perks.rpc(multiplayer.get_unique_id())
	card_selected_network_wide.rpc(multiplayer.get_unique_id(), UID)
	
	
@rpc("call_local","reliable","any_peer")
func add_card_perks(PID: int):
	var tree = GameAutoload.game_tree_node.get_tree()
	var player: PLAYER = GameAutoload.get_player_from_PID(PID, tree)
	var gun: GUN = player.gun_refrence 
	
	var passive_perk_container: PASSIVE_PERK_CONTAINER = player.passive_perk_container
	var gun_perk_container: GUN_PERK_CONTAINER = gun.gun_perk_container
	var bullet_perk_container: BULLET_PERK_CONTAINER = gun.bullet_perk_container
	
	for passive_perk in card_resource.passive_perks:
		passive_perk_container.add_perk(passive_perk)
		
	for gun_perk in card_resource.gun_perks:
		gun_perk_container.add_perk(gun_perk)
		
	for bullet_perk in card_resource.bullet_perks:
		bullet_perk_container.add_perk(bullet_perk)

@rpc("call_local", "reliable","any_peer")		
func card_selected_network_wide(PID:int,selected_UID: int):
	if UID != selected_UID:
		return
	card_selection_ref.player_selected_card.emit(PID)
	var tween = create_tween()
	tween.tween_property(self, "position:y", 500, 0.35)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
		
	await tween.finished
	queue_free()		
	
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
	
