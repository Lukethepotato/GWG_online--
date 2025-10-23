extends Control

func _ready() -> void:
	await PersonalAutoload.all_data_synced
	$name.text = $"..".steam_stats["NAME"]
