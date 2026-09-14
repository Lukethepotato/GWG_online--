extends VBoxContainer
@export var color_images: Array[Texture2D]
@export var player_template: Panel
@export var image_size: float = 26

var firstTiem = true

func _ready() -> void:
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
	
	var children = get_children()
	for i in range(1, children.size()):  # Start at index 1 to skip first
		children[i].queue_free()
		
	var player_index: int = 0
	
	var last_pannel: Panel 
	var game_tree: GAME = GameAutoload.game_tree_node
	
	for team: Dictionary in game_tree.teams:
		
		var team_index = team["KEY"]
		var player_ids: Array = team["TEAM_PLAYERS_IDS"]
		var color_key: String = team["COLOR_KEY"]
		var team_color_image: Texture2D = color_images[team_index]
		
		for ID in player_ids:
			if !multiplayer.get_peers().has(ID) && ID != multiplayer.get_unique_id():
				continue
				
			var pannel: Panel
			var player: PLAYER = GameAutoload.get_player_from_ID(ID)
			var steam_stats = player.get("steam_stats")
			if steam_stats == null:
				MpLogger.print_error("LOBBY_NAME_DISPLAY (ERROR): player: "+ str(ID) + ", failed to get steam_stats")
				player_index += 1
				continue
				
			var player_name: String = player.steam_stats["NAME"]
			if last_pannel == null:
				pannel = player_template
			else:
				pannel = last_pannel.duplicate()
				add_child(pannel)
				
			var text: RichTextLabel = pannel.get_child(0).get_child(0)
			
			GameAutoload.set_content(text, team_color_image, player_name, image_size)
			last_pannel = pannel
			player_index += 1	
				
