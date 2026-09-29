extends Node2D
## Sways the node left and right around its origin (pivot) using tweens.
## Smaller nodes (lower scale) sway less.

@export var sway_degrees := 6.0 ## Max sway angle for a node at reference_scale
@export var swing_time := 1.6 ## Seconds for one full swing from one side to the other
@export_range(0.0, 1.0) var amount_randomness := 0.3 ## +/- fraction the sway amount is randomized by
@export_range(0.0, 1.0) var speed_randomness := 0.15 ## +/- fraction the swing time is randomized by (keeps cages out of sync)
@export var reference_scale := 1.0 ## Scale that gets the full sway_degrees

var _base_rotation: float


func _ready() -> void:
	_base_rotation = rotation
	var size_factor := absf(scale.x) / reference_scale
	var amount := deg_to_rad(sway_degrees) * size_factor * randf_range(1.0 - amount_randomness, 1.0 + amount_randomness)
	var time := swing_time * randf_range(1.0 - speed_randomness, 1.0 + speed_randomness)
	var dir := 1.0 if randf() < 0.5 else -1.0

	# First half-swing from rest out to one side, in a random direction
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rotation", _base_rotation + amount * dir, time * 0.5)
	t.tween_callback(_start_loop.bind(amount * dir, time))


func _start_loop(amount: float, time: float) -> void:
	var t := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "rotation", _base_rotation - amount, time)
	t.tween_property(self, "rotation", _base_rotation + amount, time)
