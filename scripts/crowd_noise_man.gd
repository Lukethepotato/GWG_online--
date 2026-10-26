extends Node2D
class_name CrowdNoiseMan

@export var crowd_bed_player: AudioStreamPlayer
@export var clapping_player: AudioStreamPlayer

@export_group("tween setting")
@export var crowd_bed_base_vol: float
@export var crowd_bed_high_vol: float
@export var clapping_vol: float
@export var base_time: float
@export var time_add_range: float
@export var high_hold_time: float

func _ready() -> void:
	crowd_bed_player.set_volume_db(crowd_bed_base_vol)
	clapping_player.set_volume_db(-80)
	
	GameAutoload.player_really_died.connect(on_player_killed)
	
func on_player_killed(id: int):
	crowd_bed_player.play()
	var crowd_tween_time_up: float = base_time + randf_range(0, time_add_range)
	tween_volume(crowd_bed_player, crowd_bed_high_vol, crowd_tween_time_up)
	
	var clap_tween_time_up: float = base_time - randf_range(0, time_add_range)
	tween_volume(clapping_player, clapping_vol, clap_tween_time_up)
	
	await GameAutoload.create_timer(high_hold_time + randf_range(0, time_add_range))
	
	var crowd_tween_time_down: float = base_time + randf_range(0, time_add_range)
	tween_volume(crowd_bed_player, crowd_bed_base_vol, crowd_tween_time_down)
	
	var clap_tween_time_down: float = base_time + randf_range(0, time_add_range)
	tween_volume(clapping_player, -80.0, clap_tween_time_down)
	
func on_pre_round_end():
	pass

func tween_volume(player: Node, goal_db: float, time: float):
	# Stop any fade already running on this player so two fades don't fight
	#if player.has_meta("vol_tween"):
		#player.get_meta("vol_tween").kill()
	player.tween_property("set_volume_db", goal_db, time)
	#player.set_meta("vol_tween", t)
	
	
