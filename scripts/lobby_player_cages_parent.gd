extends Control

func _ready() -> void:
	NetworkAutoload.peer_connected.connect(peer_connected)
	
func peer_connected(PID: int):
	# need to spawn cage
	pass
