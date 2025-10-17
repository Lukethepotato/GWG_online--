extends Node
enum MULTIPLAYER_NETWORK_TYPE {ENET, STEAM}
var active_network_type: MULTIPLAYER_NETWORK_TYPE = MULTIPLAYER_NETWORK_TYPE.ENET
var peer
var steam_lobby_id
var username: String
var steam_id: int
var app_id: int = 3425600

var lobby_locked: bool = false
var is_monitoring =false
var connection_monitor_timer

signal party_initiated #emmits if you press join or press host 
signal party_started #emmits if you connect to a lobby or host one
signal peer_connected(peer_id: int)

signal disconection(type: String, peer_id: int)
#determining if you disconected is in GAME script
# types 
# "PEER"
# "SERVER"
# "SELF" #when you check connection and found u disconected 

#gwgs is 3425600

func _ready() -> void:
	party_started.connect(_on_party_started)
	PersonalAutoload.i_got_disconected.connect(_on_got_disconected)

func _intialize(network_type: MULTIPLAYER_NETWORK_TYPE):
	active_network_type = network_type
	
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer = ENetMultiplayerPeer.new()
			username = str(multiplayer.get_unique_id())
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer = SteamMultiplayerPeer.new()
			Steam.initRelayNetworkAccess()
			print(Steam.steamInitEx(app_id, true))
				
			steam_id = Steam.getSteamID()
			username = Steam.getPersonaName()

		
		

func _host():
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_server(25565)
			multiplayer.multiplayer_peer = peer
			
			
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_PUBLIC, 8)
			#peer.(SteamMultiplayerPeer.LOBBY_TYPE_PUBLIC, 32)
			Steam.lobby_created.connect(_on_lobby_created)

	print("host 1")
	#this signal for whenever peer connects
	party_initiated.emit()
	var fake_connection_time = GameAutoload.create_timer(1,true)
	await fake_connection_time.timeout
	party_started.emit()
	#add time imbetween for fake loading screen idunno
	
	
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
	print("[ALL] Peer " + str(PID)+  " joined")
	if multiplayer.is_server():
		var active_game_state = GameAutoload.game_tree_node.active_game_sate
		var teams = GameAutoload.game_tree_node.teams
		
		sync_data_on_join.rpc_id(PID, lobby_locked, active_game_state, teams)
	
	if lobby_locked:	
		print("Rejecting player: " + str(PID) +"- lobby locked")
		multiplayer.multiplayer_peer.disconnect_peer(PID)
		return
	
	peer_connected.emit(PID)

# Fires on ALL peers EXCEPT the one leaving
func _on_peer_disconected(peer_id: int):
	print("[OTHERS] Peer ", peer_id, " left")
	disconection.emit("PEER",peer_id)
	if multiplayer.is_server():
		print("  -> I'm the server, client ", peer_id, " disconnected")
	else:
		print("  -> I'm a client, another client ", peer_id, " left")
	
#called on server and calls notify network in this
#func gracefull_server_shutting_down():
	#if multiplayer.is_server():
		#print("server disconnecting gracefully")
		## Notify server we're leaving
		#notify_network_leaving.rpc()
		#
		## Give time for RPC to send
		#GameAutoload.game_tree_node.remove_all_players.rpc()
		#await get_tree().create_timer(0.5).timeout
		#
	## Clean up and disconnect
		#
		##if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM and steam_lobby_id:
			##Steam.close
		#cleanup_network()
		#var loading_screen_prephab = preload("res://Scenes/loading_screen.tscn")
		#var loading_screen:LOAD_SCREEN = loading_screen_prephab.instantiate()
		#loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn")
		#GameAutoload.game_tree_node.add_child(loading_screen)
#
#@rpc("authority", "call_remote", "reliable")
#func notify_network_server_shutdown():
	#print("Server announced it's shutting down")
	#disconection.emit("SERVER", null)

func _on_server_disconected():
	# Fires on clients for ANY server disconnect reason
	print("Server disconnected (crash/close/network)")
	disconection.emit("SERVER")
	#PersonalAutoload.i_got_disconected.emit()

#supposed to only call on client leaving
#func graceful_client_disconnect():
	#if !multiplayer.is_server():
		#print("Client disconnecting gracefully")
		## Notify server we're leaving
		#
		#if MultiplayerPeer.CONNECTION_CONNECTED:
			#notify_network_leaving.rpc()
		#
		## Give time for RPC to send
		##await get_tree().create_timer(0.5).timeout
		#
	## Clean up and disconnect
		#
		#if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM and steam_lobby_id:
			#Steam.leaveLobby(steam_lobby_id)
		#cleanup_network()
		#var loading_screen_prephab = preload("res://Scenes/loading_screen.tscn")
		#var loading_screen:LOAD_SCREEN = loading_screen_prephab.instantiate()
		#loading_screen.initalize_scene_load("res://Scenes/start_screen.tscn")
		#GameAutoload.game_tree_node.add_child(loading_screen)
		#
	

##recieved from client leaving and called on all devices
#@rpc("any_peer", "call_remote", "reliable")
#func notify_network_leaving():
	#var peer_id = multiplayer.get_remote_sender_id()
	#disconection.emit("PEER", peer_id)
	#print("Client ", peer_id, " is leaving gracefully")
	## Server can handle cleanup here if needed\
	#
	#multiplayer.multiplayer_peer.disconnect_peer(peer_id, true)
	##the true makes it so the peer disconected isnt emmited
	##that way we dont have 2 disconection.emit("PEER", peer_id) emitting
	#
	#
	#print("Graceful disconnect complete")
	
	
func start_connection_monitoring():
	if is_monitoring:
		return
	
	is_monitoring = true
	connection_monitor_timer = GameAutoload.create_timer(2,false)
	connection_monitor_timer.timeout.connect(_check_my_connection)
	
func stop_connection_monitoring():
	if not is_monitoring:
		print("Connection monitoring already stopped")
		return
	
	print("Stopping connection monitoring...")
	is_monitoring = false
	
	if connection_monitor_timer:
		connection_monitor_timer.stop()
		
	connection_monitor_timer = null
	
	
func _check_my_connection():
	# Check if peer still exists
	if not multiplayer.has_multiplayer_peer():
		print("No multiplayer peer - I disconnected")
		disconection.emit("SELF")
		return
	
	# Check connection status
	var peer_state = multiplayer.multiplayer_peer.get_connection_status()
	
	match peer_state:
		MultiplayerPeer.CONNECTION_DISCONNECTED:
			print("Connection status: DISCONNECTED - I lost connection")
			disconection.emit("SELF", null)
			
		MultiplayerPeer.CONNECTION_CONNECTING:
			print("Still connecting...")
			
		MultiplayerPeer.CONNECTION_CONNECTED:
			# All good, still connected
			pass


func cleanup_network():
	
	# Disconnect signals
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconected)
	if multiplayer.server_disconnected.is_connected(_on_server_disconected):
		multiplayer.server_disconnected.disconnect(_on_server_disconected)
	
	# Close connection
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
		
	stop_connection_monitoring()
	PersonalAutoload.is_network_data_synced =false
	PersonalAutoload.player_amount_synced = 0
	GameAutoload.dead_players.clear()
	GameAutoload.alive_players.clear()
	
	
	peer = null
	lobby_locked = false

#called on client join 
#meant to sync miscolanois values on join that otherwise wouldn't
@rpc("authority","reliable","call_remote")
func sync_data_on_join(_lobby_lock: bool, _current_state, _teams):
	lobby_locked = _lobby_lock
	GameAutoload.game_tree_node.change_game_state(_current_state)
	GameAutoload.game_tree_node.teams = _teams
	PersonalAutoload.network_data_synced.emit()
	
func _on_lobby_created(result: int, lobby_id:int):
	
	match active_network_type:
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			if result ==Steam.Result.RESULT_OK:
				print("host 2")
				peer.host_with_lobby(lobby_id)
				multiplayer.multiplayer_peer = peer
				# Set lobby data
				Steam.setLobbyData(lobby_id, "name", str(Steam.getPersonaName() + "'s lobby"))
				#Steam.setLobbyData(steam_lobby_id, "game", "your_game_name")  # Add this
				Steam.setLobbyJoinable(lobby_id, true)
				
				# Verify the lobby was created
				var lobby_name = Steam.getLobbyData(lobby_id, "name")
				var num_members = Steam.getNumLobbyMembers(lobby_id)
				steam_lobby_id = lobby_id
				
				#fake load time for server


				
func _join_lobby(id: int):
	print("lobby join 1")
	match active_network_type:
		
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_client("localHost", 25565)
			#multiplayer.multiplayer_peer = peer
			#await multiplayer.connected_to_server 
			#party_started.emit()
			
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			Steam.joinLobby(id)
			Steam.lobby_joined.connect(_on_lobby_joined)
			steam_lobby_id = id
			
	
	push_warning("lobby joined")
	party_initiated.emit()
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		multiplayer.multiplayer_peer = peer
		await multiplayer.connected_to_server
		party_started.emit()
	
func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	print("lobby join 2")
	match active_network_type:

		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.connect_to_lobby(lobby_id)
			multiplayer.multiplayer_peer = peer
			await multiplayer.connected_to_server 
			party_started.emit()
	
func _on_party_started():
	multiplayer.server_disconnected.connect(_on_server_disconected)
	multiplayer.peer_disconnected.connect(_on_peer_disconected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	start_connection_monitoring()

func _open_lobby_list():
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
	
func _on_got_disconected():
	cleanup_network()
	
			
		
