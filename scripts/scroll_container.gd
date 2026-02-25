extends ScrollContainer

var scroll_speed = 50.0 # Adjust the speed as needed

func _process(delta):
	# Get the current horizontal scroll value
	var current_scroll = get_h_scroll_bar().value
	# Increase the scroll value by speed * delta
	get_h_scroll_bar().value = current_scroll + scroll_speed * delta

	# Optional: Loop the text once it reaches the end
	# You would need to check if you reached the max_value 
	# and reset to 0, likely by duplicating your text in the Label.
	if get_h_scroll_bar().value >= get_h_scroll_bar().max_value:
		get_h_scroll_bar().value = 0 
