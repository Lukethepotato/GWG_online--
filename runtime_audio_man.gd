extends Node2D


func _ready() -> void:
	GameAutoload.game_state_changed.connect(_on_game_state_change)
	GameAutoload.load_initiated.connect(_on_load_initiated)
	GameAutoload.loaded.connect(_on_loaded)
	GameAutoload.new_round.connect(_on_new_round)
	
	
func _on_game_state_change(new_state, old_state):
	match new_state:
		GAME.SYNCED_GAME_STATE.LOBBY:
			pass
			
		GAME.SYNCED_GAME_STATE.GAME:
			if old_state == GAME.SYNCED_GAME_STATE.LOBBY:
				pass
		
					
		GAME.SYNCED_GAME_STATE.ROUND_END:
			pass
					
		GAME.SYNCED_GAME_STATE.CARD_SELECTION:
			pass
			
		GAME.SYNCED_GAME_STATE.END_SCREEN:
			pass

func _on_new_round(map_index: int):
	#apply effects based on map
	#make sure after load
	pass
			
func _on_load_initiated():
	AudioParent.apply_load_effect()
		
func _on_loaded(scene_path: String):
	AudioParent.remove_load_effect()
	var timer = GameAutoload.create_timer(1, true)
	await timer.timeout
	AudioParent.reset_all_audio()
	match scene_path:
		"PARTS":
			pass
		"res://Scenes/start_screen.tscn":
			pass
			#music.switch_to_clip_by_name("start_screen")
			
