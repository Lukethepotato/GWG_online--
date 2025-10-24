extends Control

func _ready() -> void:
	var timer = GameAutoload.create_timer(3, true)
	await timer.timeout
	$name.text = $"..".steam_stats["NAME"]
	
