extends Node2D
class_name CrowdNoiseMan

@export var crowd_bed_player: AudioStreamPlayer
@export var clapping_player: AudioStreamPlayer

@export_group("tween setting")
@export var crowd_bed_base_vol: float
@export var crowd_bed_high_vol: float
@export var clapping_vol: float
@export var base_time: float
@export var down_base_time: float = 2
@export var time_add_range: float
@export var high_hold_time: float



func _ready() -> void:
	crowd_bed_player.set_volume_db(crowd_bed_base_vol)
	clapping_player.set_volume_db(-80)
	
	GameAutoload.player_really_died.connect(on_player_killed)
	# either one or the other emmits, so need to worry about overlapping tweens
	GameAutoload.round_end.connect(on_round_end.unbind(1))
	GameAutoload.game_ended.connect(on_round_end.unbind(1))
	
func on_player_killed(id: int):
	
	if not crowd_bed_player.playing:
		crowd_bed_player.play()
	if not clapping_player.playing:
		clapping_player.play()
	var crowd_tween_time_up: float = base_time + randf_range(0, time_add_range)
	tween_volume(crowd_bed_player, crowd_bed_high_vol, crowd_tween_time_up)
	
	var clap_tween_time_up: float = maxf(base_time - randf_range(0, time_add_range), 0.05)
	tween_volume(clapping_player, clapping_vol, clap_tween_time_up)
	
	await GameAutoload.create_timer(high_hold_time + randf_range(0, time_add_range)).timeout
	
	if GameAutoload.game_tree_node.active_game_sate == GAME.SYNCED_GAME_STATE.PRE_ROUND_END:
		return
	
	var crowd_tween_time_down: float = down_base_time + randf_range(0, time_add_range)
	tween_volume(crowd_bed_player, crowd_bed_base_vol, crowd_tween_time_down)
	
	var clap_tween_time_down: float = down_base_time + randf_range(0, time_add_range)
	tween_volume(clapping_player, -80.0, clap_tween_time_down)
	
func on_round_end():
	var round_end_tween_down_time: float = 3
	
	tween_volume(crowd_bed_player, -80, round_end_tween_down_time)
	tween_volume(clapping_player, -80.0, round_end_tween_down_time)

func tween_volume(player: AudioStreamPlayer, goal_db: float, time: float):
	# Stop any fade already running on this player so two fades don't fight
	if player.has_meta("vol_tween"):
		var old: Tween = player.get_meta("vol_tween")
		if old and old.is_valid():
			old.kill()
	var t := player.create_tween()
	t.tween_property(player, "volume_db", goal_db, time)
	player.set_meta("vol_tween", t)
