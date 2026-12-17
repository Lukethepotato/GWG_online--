extends Node

var governed_player: PLAYER

signal your_player_shot(damage: int, position: Vector2)
signal your_player_damaged(damage: int, old_health: int, new_health: int, old_temp_health: int, new_temp_health: int)
signal your_player_healed(heal: int, old_health: int, new_health: int)
signal your_player_temp_healed(heal: int, old_temp_health: int, new_temp_health:int)
signal your_player_really_died()
signal you_shot_player(victim_ID: int, damage: int,speed: int, position: Vector2)
signal your_player_spawned()
signal network_data_synced() #emmits when data sync rpc in network manager happens
signal player_data_synced(PID:int) #emmited when player data synced an the PID of the player who was synced
signal all_data_synced()
signal team_data_refreshed()
signal i_got_disconected



signal non_mouse_input()
## Emitted when the player switches between mouse/keyboard and a controller
signal input_device_changed()

var player_amount_synced: int = 0
var players_spawned: int = 0
var is_network_data_synced: bool = false
var is_all_data_synced:bool = false

# player set from "Game Play" Box in settings:
var screen_shake_scale: int = 1 # 0 to 1

## True while the player is on a controller, flips back on any mouse/keyboard input
var using_gamepad: bool = false
## How far ahead of the player the right stick aims (sets camera lead and aim cone length)
var gamepad_aim_reach: float = 150.0
var _aim_dir: Vector2 = Vector2.RIGHT
## What a controller selects on the current menu (see set_default_focus)
var _last_focus: Control

func _ready() -> void:
	network_data_synced.connect(on_network_data_synced)
	player_data_synced.connect(on_player_data_synced)	
	NetworkAutoload.peer_connected.connect(on_peer_connected)
	
func on_player_data_synced(PID):
	player_amount_synced += 1
	MpLogger.print_info("PERSONAL: player: " +str(PID) +", has been synced")
	check_if_all_data_synced()
	
func on_player_spawned():
	players_spawned += 1
	check_if_all_data_synced()
	
func on_peer_connected(PID: int):
	check_if_all_data_synced()

func on_network_data_synced():
	is_network_data_synced = true
	MPLogger.print_info("PERSONAL: network data has synced")
	check_if_all_data_synced()
	
func check_if_all_data_synced():
	if is_all_data_synced:
		return
	
	if multiplayer.is_server():
		is_network_data_synced = true
		# if your the server (first in the server) than the data is synced
	
	# +1 on the players synced because we dont need to sync the governed player
	var all_players_synced: bool = (player_amount_synced +1) == players_spawned and players_spawned == (get_peer_count() +1)
	
	if all_players_synced && is_network_data_synced:
		all_data_synced.emit()
		is_all_data_synced = true
		MpLogger.print_info("All data SYNCED!! EMIT, player_amount_synced: " + str(player_amount_synced) + ", players_spawned: " + str(players_spawned) + ", peers connected: " + str(get_peer_count()) + ", network data synced?: "+ str(is_network_data_synced))
	else:
		MpLogger.print_info("Checked if all data synced, failed, player_amount_synced: " + str(player_amount_synced) + ", players_spawned: " + str(players_spawned) + ", peers connected: " + str(get_peer_count()) + ", network data synced?: "+ str(is_network_data_synced))
		
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("copy_log"):  # change to whatever key you want
		copy_log_to_clipboard()
		
	if event.is_action_pressed("copy_net_log"):
		copy_net_log_to_key_board()

	_track_input_device(event)

	if event is InputEventMouseMotion:
		return
	non_mouse_input.emit()

#region Controller support
func _track_input_device(event: InputEvent) -> void:
	var from_pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	# tiny/zero mouse motion is ignored so a resting mouse can't take control back
	var from_kbm: bool = event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 2.0)

	if from_pad and not using_gamepad:
		using_gamepad = true
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		input_device_changed.emit()
	elif from_kbm and using_gamepad:
		# drop the controller selection so it doesn't stay highlighted next to the mouse hover
		var focused := _focus_owner()
		if focused:
			_last_focus = focused
			focused.release_focus()
		using_gamepad = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		input_device_changed.emit()

	# nothing selected yet (menu opened on mouse, or after using the mouse): first press selects instead of moving
	if using_gamepad and _focus_owner() == null and is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree():
		for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"]:
			if event.is_action_pressed(action):
				_last_focus.grab_focus()
				get_viewport().set_input_as_handled()
				return

## Menus call this when they open: controller players get `control` selected right away,
## mouse players get it on their first controller press
func set_default_focus(control: Control) -> void:
	_last_focus = control
	if using_gamepad:
		control.grab_focus()

# menus live inside SubViewports, so ask the viewport the current menu is in
func _focus_owner() -> Control:
	if not is_instance_valid(_last_focus) or not _last_focus.is_inside_tree():
		return null
	return _last_focus.get_viewport().gui_get_focus_owner()

## Where the local player aims: the mouse, or `gamepad_aim_reach` px from `from` along the right stick
func get_aim_position(from: Vector2, mouse_pos: Vector2) -> Vector2:
	if not using_gamepad:
		return mouse_pos
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > 0.5: # past half tilt, so the stick springing back to center can't flip the aim
		_aim_dir = stick.normalized()
	return from + _aim_dir * gamepad_aim_reach
#endregion

func copy_log_to_clipboard():
	var file = FileAccess.open("user://logs/godot.log", FileAccess.READ)
	if file:
		MpLogger.print_info("PERSONAL: copied log file to clipboard")
		var content = file.get_as_text()
		file.close()
		DisplayServer.clipboard_set(content)
	else:
		MpLogger.print_info("PERSONAL: Could not open log file")
		
# Copies every instance's LaggyPeer net log (user://net_log_<peer id>.csv) to the clipboard.
# On ENet all instances share the same user:// folder, so this grabs everyone's data at once.
func copy_net_log_to_key_board() -> void:
	var text := ""
	var files := DirAccess.get_files_at("user://")
	files.sort()
	for file in files:
		if file.begins_with("net_log_") and file.ends_with(".csv"):
			text += FileAccess.get_file_as_string("user://" + file) + "\n"
	if text == "":
		MpLogger.print_info("GAME_AUTO: no net logs found (is use_laggy_peer on?)")
		return
	DisplayServer.clipboard_set(text)
	MpLogger.print_info("GAME_AUTO: copied net logs to clipboard")

	
# including yourself
func get_peer_count() -> int:
	return multiplayer.get_peers().size()
	

func gracefull_disconect():
	var loading_screen:LOAD_SCREEN = preload("res://Scenes/loading_screen.tscn").instantiate()
	GameAutoload.game_tree_node.add_child(loading_screen)
	loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn")
	
	if multiplayer.is_server():
		multiplayer.multiplayer_peer.close()
	else:
		multiplayer.multiplayer_peer.disconnect_peer(1)
	NetworkAutoload.cleanup_network()
	
	#await GameAutoload.loaded
	#
	#if multiplayer.is_server():
		#multiplayer.multiplayer_peer.close()
	#else:
		#multiplayer.multiplayer_peer.disconnect_peer(1)
	#NetworkAutoload.cleanup_network()
		
