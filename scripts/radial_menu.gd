extends Control
class_name RadialMenu

signal option_selected(key: String)
signal menu_closed(hovered_key: String)

# ---------------------------------------------------------------------------
# Appearance
# ---------------------------------------------------------------------------
@export var options: Dictionary = {}
@export var outer_radius: float = 160.0
@export var inner_radius: float = 70.0
@export var slice_color: Color = Color(0.15, 0.15, 0.15, 0.85)
@export var hovered_color: Color = Color(0.35, 0.55, 0.85, 0.95)
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.3)
@export var border_width: float = 2.0
@export var icon_size: float = 48.0
@export var icon_size_hovered: float = 64.0

# ---------------------------------------------------------------------------
# Behaviour
# ---------------------------------------------------------------------------
@export var pointer: Node2D
@export var hover_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_SCROLL
@export var play_hover_sound: bool = true
## Fine-tune if the highlighted slice is consistently offset by a fixed amount.
@export var pointer_angle_offset: float = 0.0

# ---------------------------------------------------------------------------
# Open Animation
# ---------------------------------------------------------------------------
@export_group("Open Animation")

## Duration of the open animation in seconds.
@export var open_duration: float = 0.18

## Easing curve for the open tween.
@export var open_ease: Tween.EaseType = Tween.EASE_OUT

## Transition type for the open tween.
@export var open_trans: Tween.TransitionType = Tween.TRANS_BACK

## Scale the wheel starts from. 0.0 = grows from nothing, 1.0 = no scale effect.
@export var open_start_scale: float = 0.5

## Alpha the wheel starts from. 0.0 = fades in, 1.0 = no fade effect.
@export var open_start_alpha: float = 0.0

## If true, the wheel spins in from open_start_rotation_offset.
@export var open_use_rotation: bool = false

## Radian offset at the start of the open animation (e.g. 0.3 = clockwise pop-in).
@export var open_start_rotation_offset: float = 0.3

# ---------------------------------------------------------------------------
# Close Animation
# ---------------------------------------------------------------------------
@export_group("Close Animation")

## Duration of the close animation in seconds.
@export var close_duration: float = 0.12

## Easing curve for the close tween.
@export var close_ease: Tween.EaseType = Tween.EASE_IN

## Transition type for the close tween.
@export var close_trans: Tween.TransitionType = Tween.TRANS_BACK

## Scale the wheel shrinks to. 0.0 = shrinks to nothing, 1.0 = no scale effect.
@export var close_end_scale: float = 0.5

## Alpha the wheel ends at. 0.0 = fades out, 1.0 = no fade effect.
@export var close_end_alpha: float = 0.0

## If true, the wheel spins out to close_end_rotation_offset.
@export var close_use_rotation: bool = false

## Radian offset the wheel rotates toward on close (e.g. -0.3 = counter-clockwise spin-out).
@export var close_end_rotation_offset: float = -0.3

# ---------------------------------------------------------------------------
# Private state
# ---------------------------------------------------------------------------
var _hovered_index: int = -1
var _option_keys: Array[String] = []
var _is_open: bool = false

var _draw_scale: float = 1.0
var _draw_alpha: float = 1.0
var _draw_rotation: float = 0.0

var _active_tween: Tween = null

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------
func _ready() -> void:
	pivot_offset = size / 2.0
	hide()
	set_process(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size / 2.0

func _process(_delta: float) -> void:
	if not _is_open:
		return
	_update_hover()
	queue_redraw()

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
func open_menu() -> void:
	_option_keys.clear()
	for key in options.keys():
		_option_keys.append(str(key))
	_hovered_index = -1
	_is_open = true

	_draw_scale   = open_start_scale
	_draw_alpha   = open_start_alpha
	_draw_rotation = open_start_rotation_offset if open_use_rotation else 0.0
	_apply_draw_state()

	show()
	set_process(true)
	queue_redraw()

	_kill_active_tween()
	_active_tween = create_tween().set_parallel(true)
	_active_tween.set_ease(open_ease).set_trans(open_trans)
	_active_tween.tween_method(_set_draw_scale,    open_start_scale, 1.0, open_duration)
	_active_tween.tween_method(_set_draw_alpha,    open_start_alpha, 1.0, open_duration)
	if open_use_rotation:
		_active_tween.tween_method(_set_draw_rotation, open_start_rotation_offset, 0.0, open_duration)

func close_menu() -> void:
	_is_open = false
	set_process(false)
	var hovered_key: String = _get_hovered_key()

	_kill_active_tween()
	_active_tween = create_tween().set_parallel(true)
	_active_tween.set_ease(close_ease).set_trans(close_trans)
	_active_tween.tween_method(_set_draw_scale,    _draw_scale,    close_end_scale,    close_duration)
	_active_tween.tween_method(_set_draw_alpha,    _draw_alpha,    close_end_alpha,    close_duration)
	if close_use_rotation:
		_active_tween.tween_method(_set_draw_rotation, _draw_rotation, close_end_rotation_offset, close_duration)

	# chain() runs AFTER all parallel tweens are done
	_active_tween.chain().tween_callback(func() -> void:
		hide()
		menu_closed.emit(hovered_key)
	)

func confirm_selection() -> void:
	if _hovered_index >= 0 and _hovered_index < _option_keys.size():
		option_selected.emit(_option_keys[_hovered_index])
	close_menu()

func get_hovered_key() -> String:
	return _get_hovered_key()

# ---------------------------------------------------------------------------
# Tween helpers
# ---------------------------------------------------------------------------
func _kill_active_tween() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null

func _set_draw_scale(v: float) -> void:
	_draw_scale = v
	_apply_draw_state()
	queue_redraw()

func _set_draw_alpha(v: float) -> void:
	_draw_alpha = v
	_apply_draw_state()
	queue_redraw()

func _set_draw_rotation(v: float) -> void:
	_draw_rotation = v
	queue_redraw()

func _apply_draw_state() -> void:
	scale      = Vector2(_draw_scale, _draw_scale)  # pivot_offset keeps this centered
	modulate.a = _draw_alpha

# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------
func _get_hovered_key() -> String:
	if _hovered_index >= 0 and _hovered_index < _option_keys.size():
		return _option_keys[_hovered_index]
	return ""

func _update_hover() -> void:
	if pointer == null or _option_keys.is_empty():
		return

	var count: int = _option_keys.size()
	var slice_angle: float = TAU / float(count)

	# Use global_rotation so parent node transforms don't skew the angle
	var raw_angle: float = pointer.global_rotation + PI / 2.0 + slice_angle * 0.5 + pointer_angle_offset
	var angle: float = fposmod(raw_angle, TAU)
	var new_index: int = int(angle / slice_angle) % count

	if new_index != _hovered_index:
		_hovered_index = new_index
		_on_hover_changed()

func _on_hover_changed() -> void:
	if play_hover_sound:
		AudioParent.SFX_man.create_audio(hover_sfx)

# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------
func _draw() -> void:
	if _option_keys.is_empty():
		return
	var center: Vector2 = size / 2.0
	var count: int = _option_keys.size()
	var slice_angle: float = TAU / float(count)

	for i in range(count):
		var start_angle: float = slice_angle * float(i) - PI / 2.0 + _draw_rotation
		var end_angle: float   = start_angle + slice_angle
		var is_hovered: bool   = (i == _hovered_index)

		var fill: Color    = hovered_color if is_hovered else slice_color
		fill.a            *= _draw_alpha
		var b_color: Color = border_color
		b_color.a         *= _draw_alpha

		_draw_donut_slice(center, inner_radius, outer_radius, start_angle, end_angle, fill)
		_draw_slice_borders(center, inner_radius, outer_radius, start_angle, end_angle, b_color)
		_draw_slice_icon(center, i, start_angle, slice_angle, is_hovered)

func _draw_donut_slice(center: Vector2, r_inner: float, r_outer: float,
		angle_from: float, angle_to: float, color: Color) -> void:
	var steps: int = 32
	var pts: PackedVector2Array = PackedVector2Array()
	for s in range(steps + 1):
		var a: float = lerpf(angle_from, angle_to, float(s) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_outer)
	for s in range(steps + 1):
		var a: float = lerpf(angle_to, angle_from, float(s) / float(steps))
		pts.append(center + Vector2(cos(a), sin(a)) * r_inner)
	draw_polygon(pts, PackedColorArray([color]))

func _draw_slice_borders(center: Vector2, r_inner: float, r_outer: float,
		angle_from: float, angle_to: float, b_color: Color) -> void:
	var steps: int = 32
	
	for a in [angle_from, angle_to]:
		var p0: Vector2 = center + Vector2(cos(a), sin(a)) * r_inner
		var p1: Vector2 = center + Vector2(cos(a), sin(a)) * r_outer
		draw_line(p0, p1, b_color, border_width, true)

func _draw_slice_icon(center: Vector2, index: int, start_angle: float,
		slice_angle: float, is_hovered: bool) -> void:
	var key: String = _option_keys[index]
	if not options.has(key):
		return
	var tex: Texture2D = options[key]
	if tex == null:
		return
	var mid_angle: float   = start_angle + slice_angle * 0.5
	var icon_radius: float = (inner_radius + outer_radius) * 0.5
	var icon_pos: Vector2  = center + Vector2(cos(mid_angle), sin(mid_angle)) * icon_radius
	var this_size: float   = icon_size_hovered if is_hovered else icon_size
	var half: float        = this_size * 0.5
	draw_texture_rect(tex, Rect2(icon_pos - Vector2(half, half), Vector2(this_size, this_size)), false)
