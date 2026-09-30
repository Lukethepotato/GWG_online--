extends AnimatedSprite2D
class_name PlayerCage

@export var goblin_sprite: AnimatedSprite2D
@export var slide_start_time_vari: float = .5

func _ready() -> void:
	play_on_both("drop")
	await animation_finished
	play_on_both("idle")

# runs when "cage_slide_right" emmits on parent
func cage_slide_right():
	var start_delay: float = randf_range(0, slide_start_time_vari)
	var start_delay_timer: Timer = GameAutoload.create_timer(start_delay)
	await start_delay_timer.timeout
	play_on_both("slide_right")
	await animation_finished
	queue_free()
	

func play_on_both(anim: String):
	play(anim)
	goblin_sprite.play(anim)
	
