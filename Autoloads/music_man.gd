extends AudioStreamPlayer

@onready var music: AudioStreamPlaybackInteractive = self.get_stream_playback()

var playlist_state: Dictionary = {
	"CLIP_NAME": "",
	"PLAYBACK_POSITION": 0.0,
}


func _ready() -> void:
	
	GameAutoload.game_state_changed.connect(_on_game_state_change)
	GameAutoload.loaded.connect(_on_loaded)

	
func _on_game_state_change(new_state, old_state):
	MPLogger.print_info("MUSIC_MAN: game state changed")
	match new_state:
		GAME.SYNCED_GAME_STATE.LOBBY:
			music.switch_to_clip_by_name("lobby")
			
		GAME.SYNCED_GAME_STATE.GAME:
			if old_state == GAME.SYNCED_GAME_STATE.LOBBY:
				manual_playlist_shuffle()
			music.switch_to_clip_by_name("game_playlist")
		
					
		GAME.SYNCED_GAME_STATE.ROUND_END:
			pass
					
		GAME.SYNCED_GAME_STATE.CARD_SELECTION:
			pass
			
		GAME.SYNCED_GAME_STATE.END_SCREEN:
			MPLogger.print_info("MUSIC_MAN: End screen play")
			music.switch_to_clip_by_name("end_screen")
			
		GAME.SYNCED_GAME_STATE.END_SCREEN_QUIT:
			pass
func _on_loaded(scene_path: String):
	match scene_path:
		"PARTS":
			pass
		"res://Scenes/start_screen.tscn":
			music.switch_to_clip_by_name("start_screen")
			
func _save_playlist_state():
	playlist_state["CLIP_NAME"] = stream.get_clip_name(get_stream_playback().get_current_clip_index())
	playlist_state["PLAYBACK_POSITION"] = music.get_playback_position()
				
#func _load_playlist_state():
	#var playlist: AudioStreamPlaylist = get_current_stream()
	#playlist.
	
func manual_playlist_shuffle():
	var interactive_stream = self.stream as AudioStreamInteractive
	var playlist: AudioStreamPlaylist = interactive_stream.get_clip_stream(1)
	
	if not playlist:
		push_error("MUSIC: Could not find playlist stream")
		return
	
	# Get all streams from the playlist
	var streams: Array = []
	for i in range(playlist.get_stream_count()):
		streams.append(playlist.get_list_stream(i))
	
	# Shuffle using GameAutoload function
	var shuffled_streams = GameAutoload.shuffle_array(streams)
	
	# Clear the playlist
	#for i in range(playlist.get_stream_count() - 1, -1, -1):
		#playlist.remove_stream(i)
	
	# Add shuffled streams back
	for i in range(0,shuffled_streams.size()):
		var stream = shuffled_streams[i]
		playlist.set_list_stream(i, stream)
		
	
	MPLogger.print_info("MUSIC: Playlist shuffled with " + str(shuffled_streams.size()) + " songs")
	
	
