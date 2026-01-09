extends Node2D
@export var camera: CAMERA_MAN
@export var hitstop_man: HITSTOP_MAN

#shake controlls
@export_group("Bullet Settings")
@export var bullet_speed_damper: float = 1
@export var bullet_damage_damper: float = 1
@export var shot_player_damper: float = 1

@export_group("fall Settings")
@export var made_player_fall_shake: float

@export_group("Melee Settings")
@export var melee_dam_damper = .5



func _ready() -> void:
	PersonalAutoload.you_shot_player.connect(_you_shot_player)
	PersonalAutoload.your_player_healed.connect(_you_healed)
	GameAutoload.player_fell.connect(_on_player_fell)
	GameAutoload.player_meleed.connect(_you_meleed_player)

func _you_shot_player(shot_PID: int, damage: int, speed: float, pos: Vector2):
	#await GameAutoload.game_tree_node.get_tree().process_frame
	AudioParent.SFX_man.create_2d_audio_at_location(pos, SoundEffect.SOUND_EFFECT_TYPE.HIT_PLAYER)
	var shake_await = GameAutoload.create_timer((NetworkAutoload.get_ping(shot_PID) / 1000 ) * 2 + 0.1,true)
	await shake_await.timeout
	if hitstop_man.is_time_effect_active():
		await hitstop_man.slowmo_finished
	
	var shake_amount: float = (damage/bullet_damage_damper) * (speed/bullet_speed_damper)
	shake_amount = shake_amount / shot_player_damper
		
	#MPLogger.print_info("LOCAL_COOL_OPERATOR: shake baby")
	camera.shake(pos, shake_amount)
	
func _you_meleed_player(victim_pid: int, persicuter_pid: int, damage: int, pos: Vector2):
	if persicuter_pid == multiplayer.get_unique_id():
		AudioParent.SFX_man.create_2d_audio_at_location(pos, SoundEffect.SOUND_EFFECT_TYPE.HIT_PLAYER)
		
		var shake_amount: float = (damage) * (melee_dam_damper)
		shake_amount = shake_amount
			
		#MPLogger.print_info("LOCAL_COOL_OPERATOR: shake baby")
		camera.shake(pos, shake_amount)

func _on_player_fell(victim_PID: int,persecutor_PID: int):
	if persecutor_PID != multiplayer.get_unique_id():
		return
	
	print("made player fall")
	var your_player: PLAYER = GameAutoload.get_player_from_PID(persecutor_PID)
	camera.shake(your_player.global_position, made_player_fall_shake)
	
func _you_healed(heal: int, old_health: int, new_health: int):
	var health_overlay:HEALTH_CHANGE_OVERLAY= GameAutoload.player_UI_node.health_change_overlay
	health_overlay.apply_heal_overlay(heal)
	
	
