# LaggyPeer.gd
# Wraps a real peer (ENet or Steam) and fakes lag + packet loss.
# Turned on with NetworkAutoload.use_laggy_peer; lag/drop are read live from NetworkAutoload.
class_name LaggyPeer
extends MultiplayerPeerExtension

var inner: MultiplayerPeer
var _queue: Array = []  # [release_ms, data, peer, channel, mode]

func _init(p: MultiplayerPeer) -> void:
	inner = p
	inner.peer_connected.connect(func(id): peer_connected.emit(id))
	inner.peer_disconnected.connect(func(id): peer_disconnected.emit(id))

func _poll() -> void:
	inner.poll()
	var now := Time.get_ticks_msec()
	while inner.get_available_packet_count() > 0:
		var peer := inner.get_packet_peer()
		var ch := inner.get_packet_channel()
		var mode := inner.get_packet_mode()
		var data := inner.get_packet()
		# drop only unreliable packets; reliable ones are never really lost
		if mode != TRANSFER_MODE_RELIABLE and randf() * 100.0 < NetworkAutoload.laggy_drop_pct:
			continue
		_queue.append([now + NetworkAutoload.laggy_lag_ms, data, peer, ch, mode])

func _get_available_packet_count() -> int:
	var now := Time.get_ticks_msec()
	var n := 0
	for p in _queue:
		if p[0] > now: break
		n += 1
	return n

func _get_packet_script() -> PackedByteArray: return _queue.pop_front()[1]
func _get_packet_peer() -> int: return _queue[0][2]
func _get_packet_channel() -> int: return _queue[0][3]
func _get_packet_mode() -> TransferMode: return _queue[0][4]

# everything else passes straight through
func _put_packet_script(buf: PackedByteArray) -> Error: return inner.put_packet(buf)
func _get_max_packet_size() -> int: return 1 << 24
func _set_transfer_channel(c: int) -> void: inner.transfer_channel = c
func _get_transfer_channel() -> int: return inner.transfer_channel
func _set_transfer_mode(m: TransferMode) -> void: inner.transfer_mode = m
func _get_transfer_mode() -> TransferMode: return inner.transfer_mode
func _set_target_peer(p: int) -> void: inner.set_target_peer(p)
func _get_unique_id() -> int: return inner.get_unique_id()
func _is_server() -> bool: return inner.get_unique_id() == 1
func _close() -> void: inner.close()
func _disconnect_peer(p: int, force: bool) -> void: inner.disconnect_peer(p, force)
func _set_refuse_new_connections(e: bool) -> void: inner.refuse_new_connections = e
func _is_refusing_new_connections() -> bool: return inner.refuse_new_connections
func _is_server_relay_supported() -> bool: return inner.is_server_relay_supported()
func _get_connection_status() -> ConnectionStatus: return inner.get_connection_status()
