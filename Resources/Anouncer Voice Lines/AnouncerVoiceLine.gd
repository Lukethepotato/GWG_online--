extends Resource
class_name AnouncerVoiceLine

#var name: String
@export var audio_clip: AudioStream
@export var type: String
@export var alternative_type: String
@export var speaker_times: Dictionary
@export var overide: bool = false # if true, will ignore all return conditions in the funnel
