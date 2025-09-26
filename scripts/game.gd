extends Node2D

enum SYNCED_GAME_STATE {DORMENT, LOBBY, GAME, SUDDEN_DEATH, END_SCREEN}
@export var active_game_sate: SYNCED_GAME_STATE = SYNCED_GAME_STATE.LOBBY

@export var time_left: float

func _ready() -> void:
	GameAutoload.game_tree_node = self
