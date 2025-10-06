extends CanvasLayer
@export var client_control: Control
@export var server_control: Control

var is_readied_up: bool = false
var game_started:bool = false

#network wide stuff
var players_readied_up: int

func _ready() -> void:
	$all_visible/ready_up.pressed.connect(_on_ready_up_pressed)
	$only_server/start_game.pressed.connect(_on_start_game_pressed)
	if !multiplayer.is_server():
		server_control.queue_free()

func initailize():
	pass


func _on_option_button_item_selected(index: int) -> void:
	PersonalAutoload.governed_player._change_team.rpc(multiplayer.get_unique_id(),str(GameAutoload.game_tree_node.teams[index]))


func _on_ready_up_pressed():
	is_readied_up = true
	player_readied_up.rpc()
	
@rpc("any_peer","call_local")
func player_readied_up():
	players_readied_up += 1
	

func _on_start_game_pressed():
	if players_readied_up >= GameAutoload.game_tree_node.get_nodes_in_group("player_nodes").size() && game_started == false:
		server_started_game.rpc()
		game_started = true
	
@rpc("authority","call_local")
func server_started_game():
	NetworkAutoload.lock_lobby()
	pass
