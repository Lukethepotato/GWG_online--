extends Node2D

enum SYNCED_GAME_STATE {DORMENT, LOBBY, GAME, SUDDEN_DEATH, END_SCREEN}
@export var active_game_sate: SYNCED_GAME_STATE = SYNCED_GAME_STATE.LOBBY
@export var time_left: float
@export var current_map: map_class

@export var all_map_resources: Array[map_class] #not meant to be changed in code

#meant to put fuctions called from sever here
func _ready() -> void:
	GameAutoload.game_tree_node = self

@rpc("call_local","authority")
func _change_map(new_map: int):
	if current_map != null:
		get_node(current_map.map_name)
	
	var new_map_prephab = all_map_resources[new_map].map_prephab.instantiate()
	add_child(new_map_prephab)
	current_map = all_map_resources[new_map]
