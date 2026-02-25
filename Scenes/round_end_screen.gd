extends CanvasLayer
class_name round_end_screen

@export var screen_options: Array[Control]

# this is just the timer untill the server sends out the rpc
# not when it actually happens (it waits for a checkpoint)
@export var card_select_timer: float = 4
# the winning teams dictionary

func _ready() -> void:
	for screen in screen_options:
		screen.hide()

#called from rpc so happens on every device
func initailize(team_won: int):
	seed(NetworkAutoload.get_network_time())
	var screen: RoundWinScreenGeneric = screen_options[randf_range(0, screen_options.size())]
	
	screen.initailize(team_won)
	await get_tree().process_frame
	screen.show()
	
	seed(randi())
	
# showing all the players on the winning team
