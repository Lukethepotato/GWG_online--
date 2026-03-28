extends AudioStreamPlayer2D
class_name AnouncerMan

@export_group("Refrences")
@export var cooldown_timer: Timer
@export var all_voice_lines: Array[AnouncerVoiceLine]

@export_group("Settings")
@export var cooldown_sec: float = 10

var last_played_type: String

signal voice_line_played(voice_line: AnouncerVoiceLine)

func _ready() -> void:
	if !multiplayer.is_server():
		return

	#play_voice_line.connect()
	
func voice_line_funnel(alternative_type: String):
	var all_alternative_lines: Array[AnouncerVoiceLine]
	var chosen_line: AnouncerVoiceLine = all_alternative_lines[randf_range(0, all_alternative_lines.size())]
	var line_index: int = all_voice_lines.find(chosen_line)
	
	if chosen_line.overide == false:
		if !cooldown_timer.is_stopped():
			return
		
		if playing:
			return
			
		if last_played_type == chosen_line.type:
			return
			
	else:
		cooldown_timer.stop()
		stop()
	
	
	play_voice_line.rpc(line_index)
	
	last_played_type = chosen_line.type
	cooldown_timer.start(cooldown_sec)
	
@rpc("authority", "reliable","call_local")
func play_voice_line(line_index: int):
	stream = all_voice_lines[line_index].audio_clip
	play()
		
func get_all_alternative_lines(seek_alternative_type: String) -> Array[AnouncerVoiceLine]:
	var alternative_lines: Array[AnouncerVoiceLine]
	
	for line: AnouncerVoiceLine in all_voice_lines:
		if line.alternative_type == seek_alternative_type:
			alternative_lines.append(line)
			
	return alternative_lines
