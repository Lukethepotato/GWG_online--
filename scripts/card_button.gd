extends Button
class_name CARD_BUTTON

@export var hover_scale: float = 1.1
@export var hover_color: Color = Color(1.2, 1.2, 1.2)

@export var hover_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_SCROLL
@export var click_sfx: SoundEffect.SOUND_EFFECT_TYPE = SoundEffect.SOUND_EFFECT_TYPE.UI_CLICK

var original_scale: Vector2 = Vector2.ONE
var original_color: Color = Color.WHITE
var hovering = false

var card_selection_ref: CARD_SELECTION
var mouse_pos: Vector2

var mouse_send_timer := 0.0
var SEND_RATE := 1.0 / 25.0 # 25 times a sec

func _ready():
	# connected before the parent card's pressed handler so the click plays
	# before on_card_selected removes us from player_order (last pick had no sound)
	pressed.connect(init_but_press)
	var timer = GameAutoload.create_timer(1)
	await timer.timeout
	# Store original values
	original_scale = scale
	original_color = modulate
	
	# Connect signals to virtual functions
	mouse_entered.connect(init_but_hover)
	mouse_exited.connect(init_but_exit)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(init_but_exit)
	if has_focus(): # got selected during the wait above
		_on_focus_entered()

# Controller selection shows the same hover effect as the mouse
func _on_focus_entered():
	if PersonalAutoload.using_gamepad:
		init_but_hover()

func init_but_press():
	if card_selection_ref == null:
		return
	
	if card_selection_ref.player_order.get(0)!= null:
		if card_selection_ref.player_order[0] == multiplayer.get_unique_id():
			var parent_UID = $"..".UID
			_on_button_pressed.rpc(parent_UID)
			
func init_but_hover():
	if card_selection_ref == null:
		return
	
	
	if card_selection_ref.player_order.get(0)!= null:
		if card_selection_ref.player_order[0] == multiplayer.get_unique_id():
			var parent_UID = $"..".UID
			_on_button_hover.rpc(parent_UID)
	
func init_but_exit():
	if card_selection_ref == null:
		return
	
	if card_selection_ref.player_order.get(0)!= null:
		if card_selection_ref.player_order[0] == multiplayer.get_unique_id():
			var parent_UID = $"..".UID
			_on_button_exit.rpc(parent_UID)

# Virtual function - override in child scripts
@rpc("any_peer","call_local","reliable")
func _on_button_pressed(_UID):
	if $"..".UID != _UID:
		return
	AudioParent.SFX_man.create_audio(click_sfx)

# Virtual function - override in child scripts (has default behavior)\
@rpc("any_peer","call_local")
func _on_button_hover(_UID):
	if $"..".UID != _UID:
		return
	hovering = true
	AudioParent.SFX_man.create_audio(hover_sfx)
	# Default hover effect
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", original_scale * hover_scale, 0.1)
	tween.tween_property(self, "modulate", hover_color, 0.1)

# Virtual function - override in child scripts (has default behavior)
@rpc("any_peer","call_local", "reliable")
func _on_button_exit(_UID):
	# Undo hover effect
	if $"..".UID != _UID:
		return
	hovering = false
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", original_scale, 0.1)
	tween.tween_property(self, "modulate", original_color, 0.1)


func _process(delta):
	if card_selection_ref == null: 
		return 
		
	if card_selection_ref.player_order.is_empty():
		return 
		
	if  card_selection_ref.player_order[0] == multiplayer.get_unique_id() && hovering:
		
		mouse_send_timer += delta
		if mouse_send_timer >= SEND_RATE:
			mouse_send_timer -= SEND_RATE
			# no pointer on a controller, so the card stays flat instead of tilting toward the hidden mouse
			mouse_pos = global_position if PersonalAutoload.using_gamepad else get_global_mouse_position()
			send_mouse_pos.rpc(mouse_pos)
	manage_card_shader()

func manage_card_shader():
	var _mouse_pos: Vector2 = global_position
	if hovering == true:
		_mouse_pos = mouse_pos
	material.set_shader_parameter("mouse_position", _mouse_pos)
	material.set_shader_parameter("sprite_position",global_position)

@rpc("any_peer","call_remote","unreliable")
func send_mouse_pos(_mouse_pos: Vector2):
	mouse_pos = _mouse_pos
