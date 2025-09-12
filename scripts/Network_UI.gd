extends Control

func _ready() -> void:
	$Steam/Lobby_choice/Host.pressed.connect(_host_pressed)
	$Lan/Lobby_choice/local_Host.pressed.connect(_host_pressed)

func _switch_UI(old_UI: Node, new_UI: Node):
	old_UI.hide()
	new_UI.show()

func _on_lan_pressed() -> void:
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET)
	_switch_UI($Server_choice, $Lan)

func _on_steam_pressed():
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	_switch_UI($Server_choice, $Steam)
	
	#gets pid of curennt computer
	



func _host_pressed() -> void:
	NetworkAutoload._host()
	$"../MultiplayerSpawner".spawn(multiplayer.get_unique_id())
	


func _on_local_client_pressed() -> void:
	#dont need to put any real number cuz that for steam lobby joining
	NetworkAutoload._join_lobby(0)
