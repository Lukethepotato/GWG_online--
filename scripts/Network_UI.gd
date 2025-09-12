extends Control
@export var global_synced_prephab = preload("res://Scenes/Global_Synced.tscn")
var current_network_chosen

func _ready() -> void:
	$Steam/Lobby_choice/Host.pressed.connect(_host_pressed)
	$Lan/Lobby_choice/local_Host.pressed.connect(_host_pressed)

func _switch_UI(old_UI: Node, new_UI: Node):
	old_UI.hide()
	new_UI.show()

func _on_lan_pressed() -> void:
	current_network_chosen = NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET
	#NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET)
	_switch_UI($Server_choice, $Lan)

func _on_steam_pressed():
	current_network_chosen = NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM
	#NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	NetworkAutoload._open_lobby_list()
	Steam.lobby_match_list.connect(on_lobby_match_list)
	_switch_UI($Server_choice, $Steam)
	#NetworkAutoload.peer.lobby_created.connect(_on_lobby_created)
	
	#gets pid of curennt computer
	



func _host_pressed() -> void:
	NetworkAutoload._intialize(current_network_chosen)
	NetworkAutoload._host()
	var global_node = global_synced_prephab.instantiate()	
	get_tree().current_scene.add_child(global_node)
	$"../MultiplayerSpawner".spawn(multiplayer.get_unique_id())
	$Steam.hide()
	$Lan.hide()


func _on_local_client_pressed() -> void:
	NetworkAutoload._intialize(current_network_chosen)
	#dont need to put any real number cuz that for steam lobby joining
	NetworkAutoload._join_lobby(0)
	$Lan.hide()



func on_lobby_match_list(lobbies):
	for lobby in lobbies:
		var lobby_name =Steam.getLobbyData(lobby,"name")
		if lobby_name != "":
			var memb_count =Steam.getNumLobbyMembers(lobby)
			
			var but = Button.new()
			but.set_text(lobby_name + " player count = " + str(memb_count))
			but.set_size(Vector2(100,5))
			but.connect("pressed", Callable(self, "_join_lobby").bind(lobby))
			
			$Steam/Lobbies/VBoxContainer.add_child(but)
