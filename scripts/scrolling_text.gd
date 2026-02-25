extends Node

@export var scroll_speed: float = 150.0

var label_a: RichTextLabel
var label_b: RichTextLabel
var screen_width: float
var initailized = false

func initailize():
	label_a = $RichTextLabel
	label_b = label_a.duplicate()
	label_a.get_parent().add_child(label_b)
	
	screen_width = get_viewport().get_visible_rect().size.x
	
	# B starts directly behind A (to the left)
	label_b.position.x = label_a.position.x - label_a.size.x
	initailized = true

func _process(delta):
	if initailized == false:
		return
		
	label_a.position.x += scroll_speed * delta
	label_b.position.x += scroll_speed * delta
	
	# When A fully exits the right edge, jump it behind B (to the left)
	if label_a.position.x > screen_width:
		label_a.position.x = label_b.position.x - label_b.size.x
	
	# When B fully exits the right edge, jump it behind A (to the left)
	if label_b.position.x > screen_width:
		label_b.position.x = label_a.position.x - label_a.size.x
