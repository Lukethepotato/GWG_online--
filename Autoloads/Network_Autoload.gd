extends Node
enum MULTIPLAYER_NETWORK_TYPE {ENET, STEAM}
var active_network_type: MULTIPLAYER_NETWORK_TYPE = MULTIPLAYER_NETWORK_TYPE.ENET
var peer
var steam_lobby_id
var username: String
var steam_id: int
var app_id: int = 480

var lobby_locked: bool = false

signal party_started #emmits if you join a lobby or host one
signal peer_connected(peer_id: int)
signal peer_disconected(peer_id:int)
signal server_disconected() #only emmited on clients
signal i_got_disconected() #only emmited on local computer when you disconeted
#gwgs is 3425600


func _intialize(network_type: MULTIPLAYER_NETWORK_TYPE):
	active_network_type = network_type
	
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer = ENetMultiplayerPeer.new()
			username = str(multiplayer.get_unique_id())
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer = SteamMultiplayerPeer.new()
			OS.set_environment("SteamApPID",str(app_id))
			OS.set_environment("SteamGameID",str(app_id))
			if Steam.steamInit():
				print("Steam initialized successfully with Steam ID: ", Steam.getSteamID())
		# Additional setup as needed
			else:
				print("Failed to initialize Steam")
				#get_tree().quit()
				
			steam_id = Steam.getSteamID()
			username = Steam.getPersonaName()
		
		

func _host():
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_server(25565)
			
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.create_lobby(SteamMultiplayerPeer.LOBBY_TYPE_PUBLIC, 32)
			peer.lobby_created.connect(_on_lobby_created)
			
	multiplayer.multiplayer_peer = peer
	#this signal for whenever peer connects
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconected)
	#server disconnected cant be called from server
	
	party_started.emit()
	
	push_warning("lobby hosted")
	
	
@rpc("authority", "call_local", "reliable")
func set_lobby_locked(locked: bool):
	lobby_locked = locked
	print("Lobby locked state: ", locked)	
	
func lock_lobby():
	if !multiplayer.is_server():
		return
		
	set_lobby_locked.rpc(true)

	
	# For Steam
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		Steam.setLobbyJoinable(steam_lobby_id, false)
		Steam.setLobbyData(steam_lobby_id, "locked", "true")
	
	print("Lobby is now locked")

func unlock_lobby():
	if !multiplayer.is_server():
		return
		
	set_lobby_locked.rpc(false)
	
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		Steam.setLobbyJoinable(steam_lobby_id, true)
		Steam.setLobbyData(steam_lobby_id, "locked", "false")
	
		print("Lobby is now open")

	
func _on_peer_connected(PID: int):
	
	if multiplayer.is_server():
		var active_game_state = GameAutoload.game_tree_node.active_game_sate
		var teams = GameAutoload.game_tree_node.teams
		
		sync_data_on_join.rpc_id(PID, lobby_locked, active_game_state, teams)
	
	if lobby_locked:	
		print("Rejecting player - lobby locked")
		multiplayer.multiplayer_peer.disconnect_peer(PID)
		return
	
	peer_connected.emit(PID)
	#print(str(multiplayer.get_unique_id()) + " on that comp palyer joined")
#called on client join 
#meant to sync miscolanois values on join that otherwise wouldn't
@rpc("authority","reliable","call_remote")
func sync_data_on_join(_lobby_lock: bool, _current_state, _teams):
	lobby_locked = _lobby_lock
	GameAutoload.game_tree_node.change_game_state(_current_state)
	GameAutoload.game_tree_node.teams = _teams
	PersonalAutoload.network_data_synced.emit()
	
func on_peer_disconected(PID: int):
	pass
	
	
func _on_lobby_created(connect, id):
	print(steam_lobby_id)
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			if connect: 
				steam_lobby_id = id
				Steam.setLobbyData(steam_lobby_id, "name", str(Steam.getPersonaName() + "'s lobby"))
				Steam.setLobbyJoinable(steam_lobby_id, true)
				
func _join_lobby(id: int):
	
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_client("localHost", 25565)
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.connect_lobby(id)
			
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	push_warning("lobby joined")
	party_started.emit()
	
	
	
func start_disconected_check_timer():
	var connection_check_time = GameAutoload.create_timer(2,false)
	connection_check_time.timeout.connect(check_connection)
	
func check_connection():
	#if not multiplayer.has_multiplayer_peer():
		#i_got_disconected.emit()
		#return
		
	var peer_state = multiplayer.multiplayer_peer.get_connection_status()
	match peer_state:
		MultiplayerPeer.CONNECTION_DISCONNECTED:
			print("Connection lost")
			i_got_disconected.emit()
		MultiplayerPeer.CONNECTION_CONNECTING:
			print("Still connecting...")
		MultiplayerPeer.CONNECTION_CONNECTED:
			pass  # All good
			
func graceful_disconnect():
	# Tell others you're leaving
	announce_disconnect.rpc()
	var time = GameAutoload.create_timer(.1,true)
	await time.timeout
	multiplayer.multiplayer_peer.close()

@rpc("any_peer", "call_remote", "reliable")
func announce_disconnect():
	print("Peer ", multiplayer.get_remote_sender_id(), " announced they're leaving")
	
func _open_lobby_list():
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
	
			
		
