extends Node
enum MULTIPLAYER_NETWORK_TYPE {ENET, STEAM}
var active_network_type: MULTIPLAYER_NETWORK_TYPE = MULTIPLAYER_NETWORK_TYPE.ENET
var peer
var steam_lobby_id
var username: String
var steam_id: int
var app_id: int = 3425600

var lobby_locked: bool = false
var is_monitoring = false
var connection_monitor_timer

var ping_times: Dictionary = {}  # Stores ping times per peer: {peer_id: ping_ms}
var ping_requests: Dictionary = {}  # Tracks outgoing ping requests: {peer_id: timestamp}

var ping_timer: Timer

# Data syncronization
var player_data_bank: Dictionary = {} # Holds all the already joined players data for the newly joined peers

# Time synchronization
var time_offset = 0  # Difference between local and server time
var is_time_synced = false
var sync_samples = []  # Store multiple samples for better accuracy
const SYNC_SAMPLE_COUNT = 5  # Take 5 samples and use the median

var rpc_queue: Array = []
var is_processing: bool = false
var queue_delay: float = 0.05  # Delay between RPC calls

# Heartbeat
var heartbeat_timer: Timer
var client_last_heartbeat: Dictionary = {}  # {peer_id: timestamp}
const HEARTBEAT_INTERVAL = 1.5
const HEARTBEAT_TIMEOUT = 5.0  # If no heartbeat in 5s, consider dead

# Stable Connection Checking
const MAX_WAIT_FOR_STABLE: float = 5.0  # seconds before just sending anyway
const MAX_PING_TO_SEND: int = 500       # ms - above this, wait
const UNSTABLE_CHECK_INTERVAL: float = 0.5  # how often to recheck when waiting

signal party_initiated
signal party_started
signal peer_connected(peer_id: int)
signal final_data_sync(all_player_data: Dictionary, team_stats: Dictionary)
signal time_synced  # New signal for when time sync completes

signal disconection(type: String, peer_id: int)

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
	
			# steamInitEx FIRST
			var init_result = Steam.steamInitEx(app_id, true)
			print(init_result)
	
			# Give Steam a moment to fully boot its interfaces
			await GameAutoload.create_timer(0.5).timeout
	
			# NOW networking utils exists
			Steam.initRelayNetworkAccess()
	
			steam_id = Steam.getSteamID()
			username = Steam.getPersonaName()

func _host():
	match active_network_type:
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_server(25565)
			multiplayer.multiplayer_peer = peer
			
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_PRIVATE, 8)
			Steam.lobby_created.connect(_on_lobby_created)
	
	print("host 1")
	party_initiated.emit()
	
	
	# Server is always synced with itself
	is_time_synced = true
	time_offset = 0
	
	var fake_connection_time = GameAutoload.create_timer(4, true)
	await fake_connection_time.timeout
	
	party_started.emit()
	MPLogger.print_important("NETWORK: Party started emit (Host)")
	
	# time between lobby set up and steam players actually being able to join
	var lobby_display_time = GameAutoload.create_timer(1, true)
	await lobby_display_time.timeout
	
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		change_lobby_type(Steam.LobbyType.LOBBY_TYPE_PUBLIC)
	# could maybe choose lobby type before and set to that here or not
	
	push_warning("lobby hosted")

func change_lobby_type(new_type: Steam.LobbyType) -> void:
	if !multiplayer.is_server():
		return
	# Set the new lobby type
	# Types: Steam.LOBBY_TYPE_PRIVATE, Steam.LOBBY_TYPE_FRIENDS_ONLY, 
	#        Steam.LOBBY_TYPE_PUBLIC, Steam.LOBBY_TYPE_INVISIBLE
	
	var success = Steam.setLobbyType(steam_lobby_id, new_type)
	
	if success:
		MpLogger.print_important("NETWORK: Lobby type changed successfully")
	else:
		MpLogger.print_error("NETWORK: Failed to change lobby type")
		

@rpc("authority", "call_local", "reliable")
func set_lobby_locked(locked: bool):
	lobby_locked = locked
	print("Lobby locked state: ", locked)	
	
func lock_lobby():
	if !multiplayer.is_server():
		return
		
	set_lobby_locked.rpc(true)
	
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
	MpLogger.print_important("NETWORK: Peer " + str(PID) + " connected")
	if multiplayer.is_server():
		client_last_heartbeat[PID] = Time.get_ticks_msec()
		
		# Warm up relay to this peer before sending data
		#if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
			#await get_tree().create_timer(0.5).timeout
		
		var active_game_state = GameAutoload.game_tree_node.active_game_sate
		var teams = GameAutoload.game_tree_node.teams
		var all_player_data = server_get_all_player_data()
		
		MpLogger.print_important("NETWORK: server sending on join data to player: " + str(PID) + ", lobby_locked: " + str(lobby_locked) + ", current_state: " + str(active_game_state) + ", teams: "+ str(teams))
		MpLogger.print_important("NETWORK: server also sending all player data: " + str(all_player_data))
		
		sync_data_on_join.rpc_id(PID, lobby_locked, active_game_state, teams, all_player_data)
	
	if lobby_locked:
		multiplayer.multiplayer_peer.disconnect_peer(PID)
		return
	
	peer_connected.emit(PID)
	
func server_get_all_player_data() -> Dictionary:
	if !multiplayer.is_server():
		return {}
	
	var all_player_data: Dictionary = {}
	
	var tree = GameAutoload.game_tree_node.get_tree()
	
	for player: PLAYER in tree.get_nodes_in_group("player_nodes"):
		# Establishing PLAYER dictionary within all_player_data dict (intial key as ID/PID of player)
		var player_id:int = player.stats["ID"]
		
		all_player_data[str(player_id)] = {}
		
		# Puting Stats && Steam_Stats dictionary's inside PLAYER dictionary
		# And just inputing any other data nescary
		var player_stats: Dictionary = player.stats
		var steam_stats: Dictionary = player.steam_stats
		var team_key_ref: int = player.team_key_refrence
		
		all_player_data[str(player_id)]["STATS"] = player_stats
		all_player_data[str(player_id)]["STEAM_STATS"] = steam_stats
		all_player_data[str(player_id)]["TEAM_KEY"] = team_key_ref
		
		
	return all_player_data
		

func _on_peer_disconected(peer_id: int):
	client_last_heartbeat.erase(peer_id)
	disconection.emit("PEER", peer_id)
	if multiplayer.is_server():
		MPLogger.print_important("NETWORK:  -> I'm the server, client " + str(peer_id) + " disconnected")
	else:
		MPLogger.print_important("NETWORK:  -> I'm a client, another client " + str(peer_id) + " left")

func _on_server_disconected():
	MPLogger.print_important("NETWORK: Server disconnected (crash/close/network)")
	disconection.emit("SERVER")


func start_connection_monitoring():
	if is_monitoring:
		return
	
	is_monitoring = true
	connection_monitor_timer = GameAutoload.create_timer(2, false)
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
	if not multiplayer.has_multiplayer_peer():
		disconection.emit("SELF")
		return
	
	var peer_state = multiplayer.multiplayer_peer.get_connection_status()
	
	match peer_state:
		MultiplayerPeer.CONNECTION_DISCONNECTED:
			MPLogger.print_important("NETWORK: Connection status: DISCONNECTED - I lost connection")
			disconection.emit("SELF", null)
			
		MultiplayerPeer.CONNECTION_CONNECTING:
			print("NETWORK: Still connecting...")
			
		MultiplayerPeer.CONNECTION_CONNECTED:
			pass

func cleanup_network():
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconected)
	if multiplayer.server_disconnected.is_connected(_on_server_disconected):
		multiplayer.server_disconnected.disconnect(_on_server_disconected)
	
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
		
	stop_connection_monitoring()
	PersonalAutoload.governed_player = null
	PersonalAutoload.is_all_data_synced = false
	PersonalAutoload.is_network_data_synced = false
	PersonalAutoload.player_amount_synced = 0
	PersonalAutoload.players_spawned = 0
	GameAutoload.dead_players.clear()
	GameAutoload.alive_players.clear()
	player_data_bank.clear()
	# Reset time sync
	is_time_synced = false
	time_offset = 0
	sync_samples.clear()
	
	#Steam Stuff
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		Steam.leaveLobby(steam_lobby_id)
	steam_lobby_id = 0
	
	# Reset heartbeat
	client_last_heartbeat.clear()
	if heartbeat_timer:
		heartbeat_timer.stop()
		heartbeat_timer = null
	
	peer = null
	lobby_locked = false

@rpc("authority", "reliable", "call_remote")
func sync_data_on_join(_lobby_lock: bool, _current_state, _teams, all_player_data: Dictionary):
	if GameAutoload.game_tree_node == null:
		await GameAutoload.loaded
	
	MpLogger.print_important("NETWORK: client received on join data from server, _lobby_lock: " + str(_lobby_lock) + ", _current_state: " + str(_current_state) + ", _teams: " + str(_teams))
	MpLogger.print_important("NETWORK: and recieved all_player_data: " + str(all_player_data))
	lobby_locked = _lobby_lock
	GameAutoload.game_tree_node.change_game_state(_current_state)
	GameAutoload.game_tree_node.teams = _teams
	player_data_bank = all_player_data
	
	PersonalAutoload.network_data_synced.emit()
	
	# Start time synchronization after initial data sync
	if not multiplayer.is_server():
		sync_samples.clear()
		_perform_time_sync()

func _on_lobby_created(result: int, lobby_id: int):
	match active_network_type:
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			if result == Steam.Result.RESULT_OK:
				peer.host_with_lobby(lobby_id)
				multiplayer.multiplayer_peer = peer
				Steam.setLobbyData(lobby_id, "name", str(Steam.getPersonaName() + "'s lobby"))
				Steam.setLobbyJoinable(lobby_id, true)
				
				var lobby_name = Steam.getLobbyData(lobby_id, "name")
				var num_members = Steam.getNumLobbyMembers(lobby_id)
				steam_lobby_id = lobby_id
		
	
func _join_lobby(id: int):
	match active_network_type:
		MULTIPLAYER_NETWORK_TYPE.ENET:
			peer.create_client("localHost", 25565)
		
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			Steam.joinLobby(id)
			Steam.lobby_joined.connect(_on_lobby_joined)
			steam_lobby_id = id
	
	MPLogger.print_important("NETWORK: lobby joined 1")
	party_initiated.emit()
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		multiplayer.multiplayer_peer = peer
		await multiplayer.connected_to_server
		party_started.emit()
		MPLogger.print_important("NETWORK: Party started emit (Peer)")

func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int):
	MPLogger.print_important("NETWORK: lobby joined 2")
	match active_network_type:
		MULTIPLAYER_NETWORK_TYPE.STEAM:
			peer.connect_to_lobby(lobby_id)
			multiplayer.multiplayer_peer = peer
			await multiplayer.connected_to_server 
			party_started.emit()
			MPLogger.print_important("NETWORK: Party started emit (Peer)")
		

func _on_party_started():
	multiplayer.server_disconnected.connect(_on_server_disconected)
	multiplayer.peer_disconnected.connect(_on_peer_disconected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	start_connection_monitoring()
	start_heartbeat()

func _open_lobby_list():
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
	
# USAGE:
# var owner_id: int = 76561198012345678  # replace with actual Steam ID
# var lobby_id = await find_lobby_by_owner(owner_id)
func find_lobby_by_owner(owner_steam_id: int) -> int:
	# Request a fresh list of lobbies
	_open_lobby_list()
	
	# Wait for the lobby list to come back
	var result = await Steam.lobby_match_list
	var lobbies: Array = result
	
	for lobby_id in lobbies:
		var lobby_owner: int = Steam.getLobbyOwner(lobby_id)
		if lobby_owner == owner_steam_id:
			return lobby_id
	
	return -1

func _on_got_disconected():
	cleanup_network()

# ============================================
# TIME SYNCHRONIZATION
# ============================================

# Perform multiple time sync samples for accuracy
func _perform_time_sync():
	for i in range(SYNC_SAMPLE_COUNT):
		var local_time = Time.get_ticks_msec()
		request_server_time.rpc_id(1, local_time)
		await get_tree().create_timer(0.1).timeout  # Small delay between samples
	
	# After all samples collected, calculate final offset
	await get_tree().create_timer(0.5).timeout  # Wait for all responses
	_finalize_time_sync()

@rpc("any_peer", "reliable")
func request_server_time(client_sent_time: int):
	var server_time = Time.get_ticks_msec()
	var sender_id = multiplayer.get_remote_sender_id()
	receive_server_time.rpc_id(sender_id, server_time, client_sent_time)

@rpc("authority", "reliable")
func receive_server_time(server_time: int, client_sent_time: int):
	var current_time = Time.get_ticks_msec()
	var round_trip = current_time - client_sent_time
	var latency = round_trip / 2
	
	# Calculate offset for this sample
	var sample_offset = (server_time + latency) - current_time
	sync_samples.append(sample_offset)
	
	print("Time sync sample %d: offset=%d, latency=%d" % [sync_samples.size(), sample_offset, latency])

func _finalize_time_sync():
	if sync_samples.is_empty():
		push_error("No time sync samples received!")
		return
	
	# Use median offset to avoid outliers from lag spikes
	sync_samples.sort()
	var median_index = sync_samples.size() / 2
	time_offset = sync_samples[median_index]
	
	is_time_synced = true
	print("Time synchronized! Final offset: %d ms" % time_offset)
	time_synced.emit()

# Get synchronized network time
func get_network_time() -> int:
	return Time.get_ticks_msec() + time_offset

# Check if time is synced (useful for clients)
func is_time_synchronized() -> bool:
	return is_time_synced

# ============================================
# PING MEASUREMENT
# ============================================

func measure_ping(target_peer_id: int):
	if not multiplayer.has_multiplayer_peer():
		push_error("No multiplayer peer available")
		return
	
	ping_requests[target_peer_id] = Time.get_ticks_msec()
	request_ping.rpc_id(target_peer_id, multiplayer.get_unique_id())

@rpc("any_peer", "call_remote")
func request_ping(requester_id: int):
	respond_ping.rpc_id(requester_id, multiplayer.get_unique_id())

@rpc("any_peer", "call_remote")
func respond_ping(responder_id: int):
	if responder_id in ping_requests:
		var current_time = Time.get_ticks_msec()
		var ping_ms = current_time - ping_requests[responder_id]
		
		ping_times[responder_id] = ping_ms
		ping_requests.erase(responder_id)

func get_ping(peer_id: int) -> int:
	return ping_times.get(peer_id, -1)

func get_all_pings() -> Dictionary:
	return ping_times.duplicate()
	
func get_highest_ping() -> int:
	var all_pings: Dictionary = get_all_pings()
	var bsf: int = 0
	for PID in all_pings:
		if all_pings[PID] > bsf:
			bsf = all_pings[PID]
	return bsf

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

# ============================================
# HEARTBEAT
# ============================================

func start_heartbeat():
	heartbeat_timer = GameAutoload.create_timer(HEARTBEAT_INTERVAL, false)
	heartbeat_timer.timeout.connect(_on_heartbeat_tick)

func _on_heartbeat_tick():
	if not multiplayer.has_multiplayer_peer():
		return
	if not multiplayer.is_server():
		# Clients send heartbeat to server
		send_heartbeat.rpc_id(1)
	else:
		# Server checks all clients for timeout
		_check_client_heartbeats()

@rpc("any_peer", "reliable")
func send_heartbeat():
	var sender = multiplayer.get_remote_sender_id()
	client_last_heartbeat[sender] = Time.get_ticks_msec()

func _check_client_heartbeats():
	var now = Time.get_ticks_msec()
	for peer_id in client_last_heartbeat.keys():
		var elapsed = (now - client_last_heartbeat[peer_id]) / 1000.0
		if elapsed > HEARTBEAT_TIMEOUT:
			push_warning("Peer %d timed out (no heartbeat for %.1fs)" % [peer_id, elapsed])
			client_last_heartbeat.erase(peer_id)
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)
			# _on_peer_disconected will fire naturally from here

# ============================================
# RPC QUEUE
# ============================================

func queue_rpc(target: Node, method: String, args: Array = []):
	rpc_queue.append({
		"target": target,
		"method": method,
		"args": args
	})
	
	if not is_processing:
		process_queue()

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

	# Wait until connection is stable before sending
	await _wait_for_stable_connection()

	var rpc_data = rpc_queue.pop_front()
	
	if not is_instance_valid(rpc_data.target):
		process_queue()
		return
	
	if "peer_id" in rpc_data:
		var full_args = [rpc_data.peer_id, rpc_data.method] + rpc_data.args
		rpc_data.target.callv("rpc_id", full_args)
	else:
		var full_args = [rpc_data.method] + rpc_data.args
		rpc_data.target.callv("rpc", full_args)
	
	await get_tree().create_timer(queue_delay).timeout
	process_queue()
	
func _wait_for_stable_connection() -> void:
	var wait_start = Time.get_ticks_msec()
	
	while true:
		# Check if we've waited too long, just send it
		var elapsed = (Time.get_ticks_msec() - wait_start) / 1000.0
		if elapsed >= MAX_WAIT_FOR_STABLE:
			MPLogger.print_info("NETWORK: Max wait time reached, sending anyway...")
			break
		
		if not multiplayer.has_multiplayer_peer():
			MPLogger.print_info("NETWORK: No peer, waiting...")
			await get_tree().create_timer(UNSTABLE_CHECK_INTERVAL).timeout
			continue
		
		var status = multiplayer.multiplayer_peer.get_connection_status()
		if status != MultiplayerPeer.CONNECTION_CONNECTED:
			MPLogger.print_info("NETWORK: Not connected yet, waiting...")
			await get_tree().create_timer(UNSTABLE_CHECK_INTERVAL).timeout
			continue
		
		var highest = get_highest_ping()
		if highest != -1 and highest > MAX_PING_TO_SEND:
			MPLogger.print_info("NETWORK: Ping too high (%d ms), waiting..." % highest)
			await get_tree().create_timer(UNSTABLE_CHECK_INTERVAL).timeout
			continue
		
		break

func clear_queue():
	rpc_queue.clear()
	is_processing = false

func get_queue_size() -> int:
	return rpc_queue.size()
