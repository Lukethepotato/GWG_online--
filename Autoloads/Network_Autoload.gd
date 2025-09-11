extends Node
enum MULTIPLAYER_NETWORK_TYPE {ENET, STEAM}
var active_network_type: MULTIPLAYER_NETWORK_TYPE = MULTIPLAYER_NETWORK_TYPE.ENET
var peer

func _process(delta: float) -> void:
	Steam.run_callbacks()

func _intialize(network_type: MULTIPLAYER_NETWORK_TYPE):
	active_network_type = network_type
	
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		peer = ENetMultiplayerPeer.new()
		multiplayer.multiplayer_peer = peer
		
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		peer = SteamMultiplayerPeer.new()
		multiplayer.multiplayer_peer = peer
		OS.set_environment("SteamAppID",str(3425600))
		OS.set_environment("SteamGameID",str(3425600))
		
		

func _host():
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		peer.create_server(25565)
		
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		peer.create_lobby(SteamMultiplayerPeer.LOBBY_TYPE_PUBLIC, 32)
	
		
		
func _join_lobby(id: int):
	
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.ENET:
		peer.create_client("localHost", 25565)
		
	if active_network_type == MULTIPLAYER_NETWORK_TYPE.STEAM:
		peer.connect_lobby(id)
		
