# CustomTimer.gd
extends RefCounted
class_name CustomTimer

var duration: float
var elapsed: float = 0.0
var is_running: bool = false
var is_paused: bool = false
var repeat: bool = false
var callback: Callable

signal timeout

func _init(timer_duration: float, timer_callback: Callable = Callable(), is_repeating: bool = false):
	duration = timer_duration
	callback = timer_callback
	repeat = is_repeating
	
	if callback.is_valid():
		timeout.connect(callback)

func start():
	elapsed = 0.0
	is_running = true
	is_paused = false

func stop():
	is_running = false
	elapsed = 0.0

func pause():
	is_paused = true

func resume():
	is_paused = false

func update(delta: float):
	if not is_running or is_paused:
		return
	
	elapsed += delta
	if elapsed >= duration:
		timeout.emit()
		
		if repeat:
			elapsed = 0.0
		else:
			is_running = false
