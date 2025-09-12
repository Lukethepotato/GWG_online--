extends Node
enum MULTIPLAYER_NETWORK_TYPE {ENET, STEAM}
var active_network_type: MULTIPLAYER_NETWORK_TYPE = MULTIPLAYER_NETWORK_TYPE.ENET
var peer
var steam_lobby_id
var username: String
var steam_id: int
var app_id: int = 480
#gwgs is 3425600

func _process(delta: float) -> void:
	Steam.run_callbacks()

func _intialize(network_type: MULTIPLAYER_NETWORK_TYPE):
	active_network_type = network_type
	
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer = ENetMultiplayerPeer.new()
			username = str(multiplayer.get_unique_id())
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer = SteamMultiplayerPeer.new()
			OS.set_environment("SteamAppID",str(app_id))
			OS.set_environment("SteamGameID",str(app_id))
			if Steam.steamInit():
				print("Steam initialized successfully with Steam ID: ", Steam.getSteamID())
			
				Steam.lobby_created.connect(_on_lobby_created)
			else:
				print("failed intialize steam")
				#get_tree().quit()
				
			steam_id = Steam.getSteamID()
			username = Steam.getPersonaName()
		
		

func _host():
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_server(25565)
			
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.create_lobby(SteamMultiplayerPeer.LOBBY_TYPE_PUBLIC, 32)
			
	multiplayer.multiplayer_peer = peer
	#this signal for whenever peer connects
	multiplayer.peer_connected.connect(_on_peer_connected)
	
	push_warning("lobby hosted")
		
	
	
func _on_peer_connected(pid: int):
	pass
	
	
func _on_lobby_created(connect, id):

	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			if connect: 
				steam_lobby_id = id
				if $UI/Control/TextEdit.text != "":
					Steam.setLobbyData(steam_lobby_id, "name", $UI/Control/TextEdit.text)
				else:
					Steam.setLobbyData(steam_lobby_id, "name", str(Steam.getPersonaName() + "'s lobby"))
				Steam.setLobbyJoinable(steam_lobby_id, true)
				print(steam_lobby_id)
				
func _join_lobby(id: int):
	
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_client("localHost", 25565)
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.connect_lobby(id)
			
	multiplayer.multiplayer_peer = peer
	push_warning("lobby joined")
	
	
	
	
	
func _open_lobby_list():
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
	
			
		
