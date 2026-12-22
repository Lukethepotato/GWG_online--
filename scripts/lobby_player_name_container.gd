extends BoxContainer
@export var color_images: Array[Texture2D]
@export var player_template: Panel
@export var image_size: float = 26

signal cage_slide_right

var _template: Panel # clean copy kept out of the tree, used to make new panels

func _ready() -> void:
	_template = player_template.duplicate()
	#update_UI()
	GameAutoload.player_changed_team.connect(player_changed_team)
	GameAutoload.player_removed.connect(update_UI)
	NetworkAutoload.peer_connected.connect(peer_connected)
	PersonalAutoload.player_data_synced.connect(player_data_synced)
	
func player_changed_team():
	MpLogger.print_info("LOBBY_NAME_DISPLAY: received player_changed_team now update UI")
	update_UI()
	
func peer_connected(PID):
	MpLogger.print_info("LOBBY_NAME_DISPLAY: received peer_connected now update UI")
	update_UI()
	
func player_data_synced(PID: int):
	MpLogger.print_info("LOBBY_NAME_DISPLAY: player: " +str(PID)+ " is synced, now update UI")
	update_UI()
	
func update_UI():
	await get_tree().process_frame
	await get_tree().process_frame
	
	MpLogger.print_important("LOBBY_NAME_DISPLAY: - Update_UI Fired! - ")
	
	if NetworkAutoload.peer == null:
		return
	
	# each panel (and its cage) belongs to one player ID; panels are reordered, not recreated,
	# so cages follow their player when teams change and "drop" only plays for new players
	var panels_by_id: Dictionary = {}
	var free_panels: Array = []
	for child in get_children():
		if child.is_queued_for_deletion():
			continue
		var pid: int = child.assigned_pid # 0 = never initiated (peer IDs are never 0)
		if pid == 0 or panels_by_id.has(pid):
			free_panels.append(child)
		else:
			panels_by_id[pid] = child
	
	var slot: int = 0
	var game_tree: GAME = GameAutoload.game_tree_node
	
	for team: Dictionary in game_tree.teams:
		var team_index = team["KEY"]
		var player_ids: Array = team["TEAM_PLAYERS_IDS"]
		var team_color_image: Texture2D = color_images[team_index]
		
		for ID in player_ids:
			if !multiplayer.get_peers().has(ID) && ID != multiplayer.get_unique_id():
				continue
			
			var player: PLAYER = GameAutoload.get_player_from_ID(ID)
			var steam_stats = player.get("steam_stats")
			if steam_stats == null:
				MpLogger.print_error("LOBBY_NAME_DISPLAY (ERROR): player: "+ str(ID) + ", failed to get steam_stats")
				continue
			
			var pannel: PlayerNameTemplate = panels_by_id.get(ID)
			if pannel == null:
				if free_panels.is_empty():
					pannel = _template.duplicate()
					add_child(pannel)
				else:
					pannel = free_panels.pop_front()
				pannel.initiate_player_name_template(ID)
			panels_by_id.erase(ID)
			
			move_child(pannel, slot)
			slot += 1
			
			var text: RichTextLabel = pannel.get_child(0).get_child(0)
			#GameAutoload.set_content(text, team_color_image, player.steam_stats["NAME"], image_size) outline now team color, no need for image
			
			text.text = player.steam_stats["NAME"]
			
			pannel.set_outline_color(team["TEAM_COLOR"])
			
			if multiplayer.is_server() && ID != 1:
				var kick_but: TextureButton = pannel.get_node("kick button")
				kick_but.show()
				
				kick_but.pressed.connect(on_kick_but_pressed.bind(ID))
	
	# panels left over belong to players who left
	for pannel in free_panels + panels_by_id.values():
		pannel.queue_free()
		
func on_kick_but_pressed(PID: int):
	if multiplayer.is_server():
		NetworkAutoload.kick_player(PID)
	

func _exit_tree() -> void:
	if is_instance_valid(_template):
		_template.free()
