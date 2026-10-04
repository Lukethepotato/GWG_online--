extends CanvasLayer
class_name PLAYER_UI
# this is instantiated in the Game script, specificly the game started func

@export var health_change_overlay: ColorRect

func _ready() -> void:
	GameAutoload.player_UI_node = self
