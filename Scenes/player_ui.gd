extends CanvasLayer
class_name PLAYER_UI

@export var health_change_overlay: ColorRect

func _ready() -> void:
	GameAutoload.player_UI_node = self
