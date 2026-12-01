extends PanelContainer
# Hidden quick Steam Host/Join panel. Off by default: tick "Visible" in the inspector to enable.
# Does nothing while hidden.

@export var network_options: Control


func _on_host_pressed() -> void:
	if not is_visible_in_tree():
		return
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	network_options._host_pressed()


# Joins the newest open lobby, same as clicking it in the server browser
func _on_join_pressed() -> void:
	if not is_visible_in_tree():
		return
	NetworkAutoload._open_lobby_list()
	var lobbies: Array = await Steam.lobby_match_list

	var newest_lobby := -1
	var newest_time := -1
	for lobby in lobbies:
		if Steam.getLobbyData(lobby, "name") == "" or Steam.getNumLobbyMembers(lobby) <= 0:
			continue
		var created := int(Steam.getLobbyData(lobby, "created")) # 0 for lobbies without the tag
		if created > newest_time:
			newest_time = created
			newest_lobby = lobby

	if newest_lobby == -1:
		MPLogger.print_error("QUICK_PLAY: no open lobbies to join")
		return
	network_options.lobby_button_pressed(newest_lobby)
