extends Panel
class_name PlayerNameTemplate

@export var lobby: CanvasLayer
@export var cage: AnimatedSprite2D
@export var ready_box: CheckBox # might not always be a check box, could be a sprite that switchs frames

var assigned_pid: int

func initiate_player_name_template(_assigned_pid: int):
	assigned_pid = _assigned_pid
	ready_box.button_pressed = false # panel may be reused from another player
	check_if_player_readied_before_join()
	
	# panels can be re-initiated, so only connect once
	var game_tree = GameAutoload.game_tree_node
	if !game_tree.vote_added.is_connected(vote_added):
		game_tree.vote_added.connect(vote_added)
	if !game_tree.vote_removed.is_connected(vote_removed):
		game_tree.vote_removed.connect(vote_removed)
	
func check_if_player_readied_before_join():
	if GameAutoload.game_tree_node.votes["LOBBY_READY"]["PLAYER_IDS"].has(assigned_pid):
		vote_added("LOBBY_READY" ,assigned_pid)
		

func vote_added(key: String, PID: int):
	if key != "LOBBY_READY":
		return
	
	if PID == assigned_pid:
		ready_box.button_pressed = true

func vote_removed(key: String, PID: int):
	if key != "LOBBY_READY":
		return
	
	if PID == assigned_pid:
		ready_box.button_pressed = false
