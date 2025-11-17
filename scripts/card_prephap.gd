extends Node2D
class_name CARD_PREPHAB

@export var card_button: CARD_BUTTON
@export var desc_text: RichTextLabel
var tween_finished: bool = false

func initialize(card_resource: Card):
	desc_text.text = card_resource.general_desc
	card_button.icon = card_resource.card_art

func tween_to_pos(pos: Vector2):
	
