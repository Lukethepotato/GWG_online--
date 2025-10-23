extends Control

@export var player_refrence: PLAYER
@export var name_text: RichTextLabel


func _ready() -> void:
	var timer = GameAutoload.create_timer(.3,true)
		
	await timer.timeout
	name_text.text = player_refrence.steam_stats["NAME"]
	
	
