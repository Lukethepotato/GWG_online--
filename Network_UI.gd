extends Control

func _switch_UI(old_UI: Node, new_UI: Node):
	old_UI.hide()
	new_UI.show()

func _on_lan_pressed() -> void:
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET)
	_switch_UI($Server_choice, $Lan)

func _on_steam_pressed():
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	_switch_UI($Server_choice, $Steam)
	
	



func _on_local_host_pressed() -> void:
	pass
