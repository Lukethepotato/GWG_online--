extends AnimatedSprite2D
@export var copy: AnimatedSprite2D

func _process(delta: float) -> void:
	if copy == null:
		MpLogger.print_error("You baka you forgot to put the copy refrence")
	
	
	animation = copy.animation
	frame = copy.frame
	play()
	
	
