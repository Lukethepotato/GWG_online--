extends Node2D
class_name HITSTOP_MAN

# Hitstop/Slow-mo variables
var slowmo_timer: Timer
var is_slowmo_active = false
var original_time_scale = 1.0
signal slowmo_finished

func _ready() -> void:
	
	# Setup slow-mo timer
	slowmo_timer = Timer.new()
	slowmo_timer.one_shot = true
	slowmo_timer.timeout.connect(_on_slowmo_end)
	slowmo_timer.process_mode = Node.PROCESS_MODE_ALWAYS  # ← Fix: Always process
	add_child(slowmo_timer)
	
# ========== HITSTOP FUNCTIONS ==========

# Slow down time
func start_slowmo(duration: float, time_scale: float = 0.3, slow_sound: bool = false):
	if is_slowmo_active:
		slowmo_timer.stop()  # Reset timer if already active
	if slow_sound:
		AudioParent.apply_slowmo_effect()
	is_slowmo_active = true
	Engine.time_scale = time_scale
	
	slowmo_timer.wait_time = duration * time_scale
	slowmo_timer.start()

func _on_slowmo_end():
	slowmo_finished.emit()
	is_slowmo_active = false
	Engine.time_scale = original_time_scale
	AudioParent.remove_slowmo_effect()
	

# Stop slow-mo early
func stop_slowmo():
	if is_slowmo_active:
		slowmo_timer.stop()
		_on_slowmo_end()

# Smooth slow-mo transition
func start_slowmo_smooth(duration: float, target_scale: float = 0.3, transition_time: float = 0.2):
	is_slowmo_active = true
	
	# Tween to slow motion
	var tween = create_tween()
	tween.tween_property(Engine, "time_scale", target_scale, transition_time)
	
	# Wait for duration
	await get_tree().create_timer(duration * target_scale, true, false, true).timeout
	
	# Tween back to normal
	var tween_back = create_tween()
	tween_back.tween_property(Engine, "time_scale", original_time_scale, transition_time)
	tween_back.finished.connect(func(): is_slowmo_active = false)

# ========== COMBO FUNCTIONS ==========

# Hitstop then slow-mo (good for big hits)
func hitstop_then_slowmo(hitstop_duration: float = 0.1, slowmo_duration: float = 0.5, slowmo_scale: float = 0.5, slow_sound: bool = false):
	start_slowmo( hitstop_duration, .001, false)
	await slowmo_timer.timeout
	start_slowmo(slowmo_duration, slowmo_scale, slow_sound)
	
# === PRESETS ===

# Quick impact effect (short hitstop)
func quick_impact(intensity: float = 1.0):
	start_slowmo( intensity, .001)

# Heavy impact (longer hitstop + slow-mo)
func heavy_impact():
	hitstop_then_slowmo(0.15, 0.8, 0.4)

# Critical hit effect (dramatic)
func critical_impact():
	hitstop_then_slowmo(0.2, 1.5, 0.2, true)
	

# ========== UTILITY FUNCTIONS ==========

# Check if any time effect is active
func is_time_effect_active() -> bool:
	return is_slowmo_active

# Get current effective time scale
func get_current_time_scale() -> float:
	return Engine.time_scale

# Reset all time effects immediately
func reset_time_effects():
	if slowmo_timer:
		slowmo_timer.stop()
	
	is_slowmo_active = false
	Engine.time_scale = original_time_scale
