extends Control
@export var global_synced_prephab = preload("res://Scenes/Global_Synced.tscn")
@export var lobby_list_font = preload("res://Fonts/pixel_3/pixel.ttf")
@export var lobby_list_text_size: int
#var current_network_chosen

func _ready() -> void:
	$Steam/Lobby_choice/Host.pressed.connect(_host_pressed)
	$Lan/Lobby_choice/local_Host.pressed.connect(_host_pressed)
	
	OS.set_environment("SteamAppID",str(NetworkAutoload.app_id))
	OS.set_environment("SteamGameID",str(NetworkAutoload.app_id))
	Steam.steamInitEx()
	print("Steam initialized successfully with Steam ID: ", Steam.getSteamID())

		# Connect Steam signals
		

func _process(delta: float) -> void:
	Steam.run_callbacks()
	
	
func _switch_UI(old_UI: Node, new_UI: Node):
	old_UI.hide()
	new_UI.show()

func _on_lan_pressed() -> void:
	#current_network_chosen = NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET)
	_switch_UI($Server_choice, $Lan)

func _on_steam_pressed():
	#current_network_chosen = NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	Steam.lobby_match_list.connect(on_lobby_match_list)
	Steam.lobby_data_update.connect(_on_refresh_lobbys_pressed)
	Steam.lobby_created.connect(NetworkAutoload._on_lobby_created)
	
	NetworkAutoload._open_lobby_list()
	_switch_UI($Server_choice, $Steam)



func _host_pressed() -> void:
	NetworkAutoload._host()
	var global_node = global_synced_prephab.instantiate()	
	get_tree().current_scene.add_child(global_node)
	$"../MultiplayerSpawner".spawn(multiplayer.get_unique_id())
	$Steam.hide()
	$Lan.hide()


func _on_local_client_pressed() -> void:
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
			but.set_size(Vector2(10,5))
			
			var fv = FontVariation.new()
			fv.set_base_font(lobby_list_font)

			but.add_theme_font_override("font", fv)
			but.add_theme_font_size_override("font_size", lobby_list_text_size)
			
			but.connect("pressed", Callable(NetworkAutoload, "_join_lobby").bind(lobby))
			but.connect("pressed", lobby_button_pressed)
			$Steam/Lobbies/VBoxContainer.add_child(but)
			
	
func lobby_button_pressed():
	$Steam.hide()
			
			

			
			
func _on_refresh_lobbys_pressed() -> void:
	if $Steam/Lobbies/VBoxContainer.get_child_count() > 0:
		for n in $Steam/Lobbies/VBoxContainer.get_children():
			n.queue_free()
	NetworkAutoload._open_lobby_list()
