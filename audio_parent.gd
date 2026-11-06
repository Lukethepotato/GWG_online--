extends Node2D
# NOTE: if reanrange sound effect types must also update types chosen for button presses in the inspector


@export var SFX_man: SFX_MAN
@export var music_man: AudioStreamPlayer

# User's chosen volumes (0.0 to 1.0)
var chosen_bus_volumes: Dictionary = {}

# Last percentage applied per bus (so effects like pause ducking survive a volume change)
var bus_percents: Dictionary = {}

# Store active tweens to prevent conflicts
var active_tweens: Dictionary = {}

# Track if we've been initialized
var initialized: bool = false

func _ready():
	# Wait one frame to let Godot set up AudioServer from editor values
	await get_tree().process_frame
	
	# Initialize ALL buses to their current AudioServer volumes
	for i in range(AudioServer.bus_count):
		var bus_name = AudioServer.get_bus_name(i)
		var current_db = AudioServer.get_bus_volume_db(i)
		var current_linear = db_to_linear(current_db)
		chosen_bus_volumes[bus_name] = current_linear
	
	initialized = true
	print("AudioBusManager initialized with volumes:")

# ========== VOLUME CONTROL FUNCTIONS ==========

# ONLY function that sets hard values - updates chosen volume
func set_bus_volume_linear(bus_name: String, linear_value: float):
	# Store the chosen volume
	chosen_bus_volumes[bus_name] = linear_value
	
	# Apply it at 100% IMMEDIATELY (force it)
	_apply_bus_volume(bus_name, 1.0)
	
	# Debug log
	MPLogger.print_info("AUDIO: Set " + bus_name + " chosen volume to " + str(linear_value))

# Internal function - applies chosen volume * percentage
func _apply_bus_volume(bus_name: String, percentage: float):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	# Make sure bus is in dictionary
	if bus_name not in chosen_bus_volumes and initialized:
		var current_db = AudioServer.get_bus_volume_db(bus_index)
		chosen_bus_volumes[bus_name] = db_to_linear(current_db)
	
	bus_percents[bus_name] = percentage
	var base_volume = chosen_bus_volumes.get(bus_name, 1.0)
	var final_volume = base_volume * percentage
	
	# FORCE the volume - unmute first, then set
	AudioServer.set_bus_mute(bus_index, false)
	
	if final_volume <= 0.001:
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(0.001))  # Set to near-zero
	else:
		var db_value = linear_to_db(final_volume)
		AudioServer.set_bus_volume_db(bus_index, db_value)
	
	# Debug log for Master
	if bus_name == "Master":
		var actual = db_to_linear(AudioServer.get_bus_volume_db(bus_index))
		MPLogger.print_info("AUDIO: Master - Chosen=" + str(base_volume) + " Percent=" + str(percentage) + " Final=" + str(final_volume) + " Actual=" + str(actual))

# Settings sliders: change the player's chosen volume, then re-apply through
# _apply_bus_volume at the bus's current percentage (keeps pause/load effects intact)
func set_bus_chosen_volume(bus_name: String, linear_value: float):
	chosen_bus_volumes[bus_name] = linear_value
	_apply_bus_volume(bus_name, bus_percents.get(bus_name, 1.0))

# Set volume as percentage of chosen volume (0.0 to 1.0)
func set_bus_volume_percent(bus_name: String, percentage: float):
	_apply_bus_volume(bus_name, percentage)

# Get the final volume (current actual volume)
func get_bus_volume_linear(bus_name: String) -> float:
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return 0.0
	
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	
	var db_value = AudioServer.get_bus_volume_db(bus_index)
	return db_to_linear(db_value)

# Get the chosen base volume (what player set)
func get_bus_chosen_volume(bus_name: String) -> float:
	if bus_name not in chosen_bus_volumes and initialized:
		var bus_index = AudioServer.get_bus_index(bus_name)
		if bus_index != -1:
			var current_db = AudioServer.get_bus_volume_db(bus_index)
			chosen_bus_volumes[bus_name] = db_to_linear(current_db)
	
	return chosen_bus_volumes.get(bus_name, 1.0)
	
func set_master_volume_linear(value: float):
	set_bus_volume_linear("Master", value)
	
# ========== TWEEN VOLUME FUNCTIONS (Now use percentages) ==========

# Tween bus volume as percentage of chosen volume
func tween_bus_volume_percent(bus_name: String, target_percentage: float, duration: float = 1.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	# Cancel existing tween
	if bus_name in active_tweens and is_instance_valid(active_tweens[bus_name]):
		active_tweens[bus_name].kill()
	
	# Get chosen volume - initialize if needed
	if bus_name not in chosen_bus_volumes and initialized:
		var current_db = AudioServer.get_bus_volume_db(bus_index)
		chosen_bus_volumes[bus_name] = db_to_linear(current_db)
	
	var chosen = chosen_bus_volumes.get(bus_name, 1.0)
	
	# If chosen volume is zero, don't tween
	if chosen <= 0.001:
		MPLogger.print_info("AUDIO: Cannot tween " + bus_name + " - chosen volume is zero")
		# Set to muted state
		_apply_bus_volume(bus_name, 0.0)
		return
	
	var current_actual = get_bus_volume_linear(bus_name)
	var current_percentage = current_actual / chosen
	
	var tween = create_tween()
	tween.tween_method(
		func(value): set_bus_volume_percent(bus_name, value),
		current_percentage,
		target_percentage,
		duration
	)
	
	active_tweens[bus_name] = tween
	
# Fade out bus (to percentage of chosen volume)
func fade_out_bus(bus_name: String, target_percentage: float = 0.0, duration: float = 1.0):
	tween_bus_volume_percent(bus_name, target_percentage, duration)

# Fade in bus (to percentage of chosen volume, default 100%)
func fade_in_bus(bus_name: String, target_percentage: float = 1.0, duration: float = 1.0):
	tween_bus_volume_percent(bus_name, target_percentage, duration)

	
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
	for i in range(0, AudioServer.get_bus_count()):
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
	var unclearables = ["Music_RaytracedReverb", "SFX_RaytracedReverb", "RaytracedAmbient"]
	for bus_name in get_all_buses():
		if unclearables.has(bus_name):
			continue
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

# (Keeping all the effect functions the same - they're fine)
# Add reverb effect (or tween existing one)
func add_reverb(bus_name: String, room_size: float = 0.8, damping: float = 0.5, wet: float = 0.5, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var reverb: AudioEffectReverb = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectReverb:
			reverb = effect
			effect_index = i
			break
	
	if reverb == null:
		reverb = AudioEffectReverb.new()
		add_bus_effect(bus_name, reverb)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(reverb, "room_size", room_size, tween_duration)
		tween.tween_property(reverb, "damping", damping, tween_duration)
		tween.tween_property(reverb, "wet", wet, tween_duration)
		tween.tween_property(reverb, "dry", 1.0 - wet, tween_duration)
	else:
		reverb.room_size = room_size
		reverb.damping = damping
		reverb.wet = wet
		reverb.dry = 1.0 - wet

func add_lowpass_filter(bus_name: String, cutoff_hz: float = 500.0, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var lowpass: AudioEffectLowPassFilter = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectLowPassFilter:
			lowpass = effect
			effect_index = i
			break
	
	if lowpass == null:
		lowpass = AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = 20000.0 if tween_duration > 0.0 else cutoff_hz
		add_bus_effect(bus_name, lowpass)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(lowpass, "cutoff_hz", cutoff_hz, tween_duration)
	else:
		lowpass.cutoff_hz = cutoff_hz

func add_highpass_filter(bus_name: String, cutoff_hz: float = 100.0, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var highpass: AudioEffectHighPassFilter = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectHighPassFilter:
			highpass = effect
			effect_index = i
			break
	
	if highpass == null:
		highpass = AudioEffectHighPassFilter.new()
		highpass.cutoff_hz = 20.0 if tween_duration > 0.0 else cutoff_hz
		add_bus_effect(bus_name, highpass)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(highpass, "cutoff_hz", cutoff_hz, tween_duration)
	else:
		highpass.cutoff_hz = cutoff_hz

func add_distortion(bus_name: String, drive: float = 0.5, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var distortion: AudioEffectDistortion = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectDistortion:
			distortion = effect
			effect_index = i
			break
	
	if distortion == null:
		distortion = AudioEffectDistortion.new()
		distortion.drive = 0.0 if tween_duration > 0.0 else drive
		add_bus_effect(bus_name, distortion)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(distortion, "drive", drive, tween_duration)
	else:
		distortion.drive = drive

func add_echo(bus_name: String, delay_ms: float = 500.0, feedback: float = 0.5, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var delay: AudioEffectDelay = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectDelay:
			delay = effect
			effect_index = i
			break
	
	if delay == null:
		delay = AudioEffectDelay.new()
		delay.tap1_active = true
		delay.tap1_delay_ms = delay_ms
		delay.tap1_level_db = -80.0 if tween_duration > 0.0 else linear_to_db(feedback)
		add_bus_effect(bus_name, delay)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	delay.tap1_active = true
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(delay, "tap1_level_db", linear_to_db(feedback), tween_duration)
	else:
		delay.tap1_delay_ms = delay_ms
		delay.tap1_level_db = linear_to_db(feedback)

func add_chorus(bus_name: String, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var chorus: AudioEffectChorus = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectChorus:
			chorus = effect
			effect_index = i
			break
	
	if chorus == null:
		chorus = AudioEffectChorus.new()
		chorus.voice_count = 2
		chorus.dry = 1.0 if tween_duration > 0.0 else 0.5
		add_bus_effect(bus_name, chorus)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.tween_property(chorus, "dry", 0.5, tween_duration)
	else:
		chorus.dry = 0.5

func add_phaser(bus_name: String, range_min: float = 440.0, range_max: float = 1600.0, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var phaser: AudioEffectPhaser = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectPhaser:
			phaser = effect
			effect_index = i
			break
	
	if phaser == null:
		phaser = AudioEffectPhaser.new()
		if tween_duration > 0.0:
			phaser.range_min_hz = 1000.0
			phaser.range_max_hz = 1000.0
		else:
			phaser.range_min_hz = range_min
			phaser.range_max_hz = range_max
		add_bus_effect(bus_name, phaser)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(phaser, "range_min_hz", range_min, tween_duration)
		tween.tween_property(phaser, "range_max_hz", range_max, tween_duration)
	else:
		phaser.range_min_hz = range_min
		phaser.range_max_hz = range_max

func add_compressor(bus_name: String, threshold: float = -20.0, ratio: float = 4.0, tween_duration: float = 0.0):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		push_error("Bus not found: ", bus_name)
		return
	
	var compressor: AudioEffectCompressor = null
	var effect_index = -1
	for i in range(AudioServer.get_bus_effect_count(bus_index)):
		var effect = AudioServer.get_bus_effect(bus_index, i)
		if effect is AudioEffectCompressor:
			compressor = effect
			effect_index = i
			break
	
	if compressor == null:
		compressor = AudioEffectCompressor.new()
		if tween_duration > 0.0:
			compressor.threshold = 0.0
			compressor.ratio = 1.0
		else:
			compressor.threshold = threshold
			compressor.ratio = ratio
		add_bus_effect(bus_name, compressor)
		effect_index = AudioServer.get_bus_effect_count(bus_index) - 1
	
	AudioServer.set_bus_effect_enabled(bus_index, effect_index, true)
	
	if tween_duration > 0.0:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(compressor, "threshold", threshold, tween_duration)
		tween.tween_property(compressor, "ratio", ratio, tween_duration)
	else:
		compressor.threshold = threshold
		compressor.ratio = ratio
	

# ========== PRESET SCENARIOS ==========

func apply_pause_effect():
	tween_bus_volume_percent("SFX", 0.3, 0.2)
	tween_bus_volume_percent("Music", 0.5, 0.2)
	add_lowpass_filter("Master", 1000.0, 0.2)

func remove_pause_effect():
	tween_bus_volume_percent("SFX", 1.0, 0.2)
	tween_bus_volume_percent("Music", 1.0, 0.2)
	remove_bus_effect_by_type("Master", AudioEffectLowPassFilter.new())
	
func apply_load_effect():
	fade_out_bus("SFX", 0, 1)
	fade_out_bus("Music", 0.75, 1)
	add_lowpass_filter("Master", 1000, 1)

func remove_load_effect():
	fade_in_bus("SFX", 1.0, 1)
	fade_in_bus("Music", 1.0, 1)
	
	# Tween filter to transparent, THEN remove it
	add_lowpass_filter("Master", 20000.0, 1)  # Fade filter away
	
	var timer = GameAutoload.create_timer(1.1)
	await timer.timeout

	remove_bus_effect_by_type("Master", AudioEffectLowPassFilter.new())

func apply_slowmo_effect():
	add_lowpass_filter("Master", 800.0)
	set_bus_volume_percent("Master", 0.6)

func remove_slowmo_effect():
	remove_bus_effect_by_type("Master", AudioEffectFilter.new())
	set_bus_volume_percent("Master", 1.0)
	
# ========== UTILITY FUNCTIONS ==========

func get_all_buses() -> Array[String]:
	var buses: Array[String] = []
	for i in range(AudioServer.bus_count):
		buses.append(AudioServer.get_bus_name(i))
	return buses

func bus_exists(bus_name: String) -> bool:
	return AudioServer.get_bus_index(bus_name) != -1

func reset_all_audio():
	clear_all_bus_effects()
	
	for bus_name in get_all_buses():
		set_bus_volume_percent(bus_name, 1.0)
	
	set_mute_all_busses(false)

func print_audio_state():
	print("=== Audio State ===")
	for bus_name in get_all_buses():
		var chosen = get_bus_chosen_volume(bus_name)
		var actual = get_bus_volume_linear(bus_name)
		var percentage = (actual / chosen * 100.0) if chosen > 0 else 0.0
		var muted = is_bus_muted(bus_name)
		var effect_count = get_bus_effect_count(bus_name)
		print("%s: Chosen=%.2f, Actual=%.2f (%.0f%%), Muted=%s, Effects=%d" % [bus_name, chosen, actual, percentage, muted, effect_count])
