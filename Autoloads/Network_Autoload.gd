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

var ping_times: Dictionary = {}  # Stores ping times per peer: {peer_id: ping_ms}
var ping_requests: Dictionary = {}  # Tracks outgoing ping requests: {peer_id: timestamp}

#not meant to edit here
var ping_timer: Timer


var rpc_queue: Array = []
var is_processing: bool = false
var queue_delay: float = 0.05  # Delay between RPC calls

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
			
			multiplayer.peer_connected
			
			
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
	#MPLogger.print_important("NETWORK_AUT: Peer " + str(peer_id)+ " left")
	disconection.emit("PEER",peer_id)
	if multiplayer.is_server():
		MPLogger.print_important("  -> I'm the server, client "+  str(peer_id)+ " disconnected")
	else:
		MPLogger.print_important("  -> I'm a client, another client "+ str(peer_id) + " left")
	
#

func _on_server_disconected():
	# Fires on clients for ANY server disconnect reason
	MPLogger.print_important("Server disconnected (crash/close/network)")
	disconection.emit("SERVER")
	#PersonalAutoload.i_got_disconected.emit()
	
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
			MPLogger.print_important("Connection status: DISCONNECTED - I lost connection")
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
			
	
	MPLogger.print_important("NETWORK_AUT: lobby joined 1")
	party_initiated.emit()
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		multiplayer.multiplayer_peer = peer
		await multiplayer.connected_to_server
		party_started.emit()
	
func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	MPLogger.print_important("NETWORK_AUT: lobby joined 2")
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
	
	
	
	

func measure_ping(target_peer_id: int):
	if not multiplayer.has_multiplayer_peer():
		push_error("No multiplayer peer available")
		return
	
	# Record when we sent the ping
	ping_requests[target_peer_id] = Time.get_ticks_msec()
	
	# Send ping request to target peer
	request_ping.rpc_id(target_peer_id, multiplayer.get_unique_id())

# The target peer receives this and responds immediately
@rpc("any_peer", "call_remote")
func request_ping(requester_id: int):
	# Send pong back to the requester
	respond_ping.rpc_id(requester_id, multiplayer.get_unique_id())

# The original requester receives the pong and calculates ping
@rpc("any_peer", "call_remote")
func respond_ping(responder_id: int):
	if responder_id in ping_requests:
		# Calculate round-trip time
		var current_time = Time.get_ticks_msec()
		var ping_ms = current_time - ping_requests[responder_id]
		
		# Store the ping time
		ping_times[responder_id] = ping_ms
		
		# Clean up the request
		ping_requests.erase(responder_id)
		
		#print("Ping to peer %d: %d ms" % [responder_id, ping_ms])

# Get the last measured ping to a peer
func get_ping(peer_id: int) -> int:
	return ping_times.get(peer_id, -1)  # Returns -1 if no ping data

# Get all ping times
func get_all_pings() -> Dictionary:
	return ping_times.duplicate()
	
func get_highest_ping() -> int:
	var all_pings: Dictionary = get_all_pings()
	var bsf: int = 0
	for PID in all_pings:
		if all_pings[PID] > bsf:
			bsf = all_pings[PID]
	return bsf

# Continuously measure ping to all connected peers
#started in game script
func start_continuous_ping(interval: float = 2.0):
	ping_timer = GameAutoload.create_timer(interval, false)
	ping_timer.timeout.connect(_on_ping_timer_timeout)

func _on_ping_timer_timeout():
	if multiplayer.has_multiplayer_peer():
		var peers = multiplayer.get_peers()
		for peer_id in peers:
			measure_ping(peer_id)
	else:
		ping_timer.stop()

func queue_rpc(target: Node, method: String, args: Array = []):
	rpc_queue.append({
		"target": target,
		"method": method,
		"args": args
	})
	
	if not is_processing:
		process_queue()

# Queue an RPC to specific peer
func queue_rpc_id(peer_id: int, target: Node, method: String, args: Array = []):
	rpc_queue.append({
		"peer_id": peer_id,
		"target": target,
		"method": method,
		"args": args
	})
	
	if not is_processing:
		process_queue()

func process_queue():
	if rpc_queue.is_empty():
		is_processing = false
		return
	
	is_processing = true
	var rpc_data = rpc_queue.pop_front()
	
	# Check if target still exists
	if not is_instance_valid(rpc_data.target):
		process_queue()  # Skip to next
		return
	
	# Call the RPC
	if "peer_id" in rpc_data:
		# RPC to specific peer
		rpc_data.target.rpc_id(rpc_data.peer_id, rpc_data.method, rpc_data.args)
	else:
		# RPC to all peers
		rpc_data.target.rpc(rpc_data.method, rpc_data.args)
	
	# Wait before processing next
	await get_tree().create_timer(queue_delay).timeout
	process_queue()

# Optional: Clear queue
func clear_queue():
	rpc_queue.clear()
	is_processing = false

# Optional: Get queue size
func get_queue_size() -> int:
	return rpc_queue.size()
	
# === USAGE EXAMPLE ===

#func on_card_selected():
	#if tween_finished == false:
		#return
	#
	#if card_selection_ref.player_order[0] != multiplayer.get_unique_id():
		#return
	#
	## Queue the RPCs instead of calling directly
	#NetworkAutoload.queue_rpc(self, "add_card_perks", [multiplayer.get_unique_id()])
	#NetworkAutoload.queue_rpc(self, "card_selected_network_wide", [multiplayer.get_unique_id(), UID])
