extends Node2D

@export var SFX_man: SFX_MAN
@export var music_man: AudioStreamPlayer

# Store active tweens to prevent conflicts
var active_tweens: Dictionary = {}

# ========== VOLUME CONTROL FUNCTIONS ==========

# Set volume for any bus (in dB)
#func set_bus_volume(bus_name: String, volume_db: float):
	#var bus_index = AudioServer.get_bus_index(bus_name)
	#if bus_index == -1:
		#push_error("Bus not found: ", bus_name)
		#return
	#AudioServer.set_bus_volume_db(bus_index, volume_db)

# Set volume from 0-1 linear scale (easier for sliders)
func set_bus_volume_linear(bus_name: String, linear_value: float):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	if linear_value <= 0.001:
		AudioServer.set_bus_mute(bus_index, true)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		var db_value = linear_to_db(linear_value)
		AudioServer.set_bus_volume_db(bus_index, db_value)

# Get volume as 0-1 linear
func get_bus_volume_linear(bus_name: String) -> float:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return 0.0
	
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	
	var db_value = AudioServer.get_bus_volume_db(bus_index)
	return db_to_linear(db_value)
	
func set_master_volume_linear(value: float):
	set_bus_volume_linear("Master", value)
	
# ========== TWEEN VOLUME FUNCTIONS ==========

# Tween bus volume (in dB)
#func tween_bus_volume(bus_name: String, target_db: float, duration: float = 1.0):
	#var bus_index = AudioServer.get_bus_index(bus_name)
	#if bus_index == -1:
		#push_error("Bus not found: ", bus_name)
		#return
	#
	## Cancel existing tween for this bus
	#if bus_name in active_tweens and is_instance_valid(active_tweens[bus_name]):
		#active_tweens[bus_name].kill()
	#
	#var current_db = AudioServer.get_bus_volume_db(bus_index)
	#var tween = create_tween()
	#tween.tween_method(
		#func(value): AudioServer.set_bus_volume_db(bus_index, value),
		#current_db,
		#target_db,
		#duration
	#)
	#
	#active_tweens[bus_name] = tween

# Tween bus volume (linear 0-1)
func tween_bus_volume_linear(bus_name: String, target_linear: float, duration: float = 1.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	# Cancel existing tween
	if bus_name in active_tweens and is_instance_valid(active_tweens[bus_name]):
		active_tweens[bus_name].kill()
	
	var current_linear = get_bus_volume_linear(bus_name)
	var tween = create_tween()
	tween.tween_method(
		func(value): set_bus_volume_linear(bus_name, value),
		current_linear,
		target_linear,
		duration
	)
	
	active_tweens[bus_name] = tween
	
# Fade out bus
func fade_out_bus(bus_name: String, duration: float = 1.0):
	tween_bus_volume_linear(bus_name, 0.0, duration)

# Fade in bus
func fade_in_bus(bus_name: String, target_volume: float = 1.0, duration: float = 1.0):
	tween_bus_volume_linear(bus_name, target_volume, duration)

	
# ========== MUTE FUNCTIONS ==========

# Mute/unmute any bus
func set_bus_mute(bus_name: String, muted: bool):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	AudioServer.set_bus_mute(bus_index, muted)

func is_bus_muted(bus_name: String) -> bool:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return false
	return AudioServer.is_bus_mute(bus_index)
	
func set_mute_all_busses(mute: bool):
	for i in range(0,AudioServer.get_bus_count()):
		AudioServer.set_bus_mute(i, mute)

func toggle_bus_mute(bus_name: String):
	set_bus_mute(bus_name, !is_bus_muted(bus_name))
	

	

# ========== AUDIO EFFECTS FUNCTIONS ==========

# Add effect to bus
func add_bus_effect(bus_name: String, effect: AudioEffect, position: int = -1):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	AudioServer.add_bus_effect(bus_index, effect, position)
	print("Added effect to bus: ", bus_name)

# Remove effect from bus by index
func remove_bus_effect(bus_name: String, effect_index: int):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	AudioServer.remove_bus_effect(bus_index, effect_index)
	print("Removed effect ", effect_index, " from bus: ", bus_name)

# Remove all instances of a specific effect type from bus
func remove_bus_effect_by_type(bus_name: String, effect_type: AudioEffect):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var removed_count = 0
	var effect_count = AudioServer.get_bus_effect_count(bus_index)
	
	# Loop backwards to avoid index shifting issues when removing
	for i in range(effect_count - 1, -1, -1):
		var existing_effect = AudioServer.get_bus_effect(bus_index, i)
		
		# Check if the effect is the same type
		if existing_effect.get_class() == effect_type.get_class():
			AudioServer.remove_bus_effect(bus_index, i)
			removed_count += 1
	#
	#if removed_count > 0:
		#print("Removed ", removed_count, " instance(s) of ", effect_type.get_class(), " from bus: ", bus_name)
	#else:
		#print("No instances of ", effect_type)

# Remove all effects from bus
func clear_bus_effects(bus_name: String):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var effect_count = AudioServer.get_bus_effect_count(bus_index)
	for i in range(effect_count - 1, -1, -1):
		AudioServer.remove_bus_effect(bus_index, i)
	
	print("Cleared all effects from bus: ", bus_name)
	
func clear_all_bus_effects():
	for bus_name in get_all_buses():
		clear_bus_effects(bus_name)
	


# Enable/disable specific effect
func set_bus_effect_enabled(bus_name: String, effect_index: int, enabled: bool):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, enabled)

# Get effect count
func get_bus_effect_count(bus_name: String) -> int:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return 0
	return AudioServer.get_bus_effect_count(bus_index)


# ========== PRESET EFFECT FUNCTIONS ==========

# Add reverb effect
func add_reverb(bus_name: String, room_size: float = 0.8, damping: float = 0.5, wet: float = 0.5):
	var reverb = AudioEffectReverb.new()
	reverb.room_size = room_size
	reverb.damping = damping
	reverb.wet = wet
	reverb.dry = 1.0 - wet
	add_bus_effect(bus_name, reverb)

# Add low-pass filter (muffled sound)
func add_lowpass_filter(bus_name: String, cutoff_hz: float = 500.0):
	var lowpass = AudioEffectLowPassFilter.new()
	lowpass.cutoff_hz = cutoff_hz
	add_bus_effect(bus_name, lowpass)

# Add high-pass filter
func add_highpass_filter(bus_name: String, cutoff_hz: float = 100.0):
	var highpass = AudioEffectHighPassFilter.new()
	highpass.cutoff_hz = cutoff_hz
	add_bus_effect(bus_name, highpass)

# Add distortion
func add_distortion(bus_name: String, drive: float = 0.5):
	var distortion = AudioEffectDistortion.new()
	distortion.drive = drive
	add_bus_effect(bus_name, distortion)

# Add echo/delay
func add_echo(bus_name: String, delay_ms: float = 500.0, feedback: float = 0.5):
	var delay = AudioEffectDelay.new()
	delay.tap1_delay_ms = delay_ms
	delay.tap1_level_db = linear_to_db(feedback)
	delay.tap1_active = true
	add_bus_effect(bus_name, delay)

# Add chorus (underwater effect)
func add_chorus(bus_name: String):
	var chorus = AudioEffectChorus.new()
	chorus.voice_count = 2
	chorus.dry = 0.5
	add_bus_effect(bus_name, chorus)

# Add phaser
func add_phaser(bus_name: String, range_min: float = 440.0, range_max: float = 1600.0):
	var phaser = AudioEffectPhaser.new()
	phaser.range_min_hz = range_min
	phaser.range_max_hz = range_max
	add_bus_effect(bus_name, phaser)

# Add compressor (dynamic range control)
func add_compressor(bus_name: String, threshold: float = -20.0, ratio: float = 4.0):
	var compressor = AudioEffectCompressor.new()
	compressor.threshold = threshold
	compressor.ratio = ratio
	add_bus_effect(bus_name, compressor)
	

# ========== PRESET SCENARIOS ==========

# Pause menu effect (muffle game audio)
func apply_pause_effect():
	tween_bus_volume_linear("SFX", 0.3, 0.2)
	tween_bus_volume_linear("Music", 0.5, 0.2)
	add_lowpass_filter("Master", 1000.0)

# Remove pause effect
func remove_pause_effect():
	tween_bus_volume_linear("SFX", 1.0, 0.2)
	tween_bus_volume_linear("Music", 0.8, 0.2)
	clear_bus_effects("Master")

# Slow-motion effect
func apply_slowmo_effect():
	add_lowpass_filter("Master", 800.0)
	set_master_volume_linear(0.6)

func remove_slowmo_effect():
	remove_bus_effect_by_type("Master", AudioEffectFilter.new())
	set_master_volume_linear(1.0)
	
# ========== UTILITY FUNCTIONS ==========

# Get list of all buses
func get_all_buses() -> Array[String]:
	var buses: Array[String] = []
	for i in range(AudioServer.bus_count):
		buses.append(AudioServer.get_bus_name(i))
	return buses

# Check if bus exists
func bus_exists(bus_name: String) -> bool:
	return AudioServer.get_bus_index(bus_name) != -1

# Reset all audio to defaults
func reset_all_audio():
	# Clear all effects
	clear_all_bus_effects()
	
	# Reset volumes
	set_master_volume_linear(1.0)
	set_bus_volume_linear("SFX", 1.0)
	set_bus_volume_linear("UI", 1.0)
	set_bus_volume_linear("Anouncers", 1.0)
	set_bus_volume_linear("Music", 1.0)
	set_bus_volume_linear("Music_RaytracedReverb", 1.0)
	set_bus_volume_linear("SFX_RaytracedReverb", 1.0)
	set_bus_volume_linear("RaytracedAmbient", 1.0)
	
	# Unmute everything
	set_mute_all_busses(false)
	

# Print current audio state (debug)
func print_audio_state():
	print("=== Audio State ===")
	for bus_name in get_all_buses():
		var volume_linear = get_bus_volume_linear(bus_name)
		var muted = is_bus_muted(bus_name)
		var effect_count = get_bus_effect_count(bus_name)
		print("%s: Volume=%.2f, Muted=%s, Effects=%d" % [bus_name, volume_linear, muted, effect_count])
