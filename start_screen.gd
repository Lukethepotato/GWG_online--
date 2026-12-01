extends Node2D
class_name START_SCREEN
signal UI_switch_complete

@export var network_options: Control
@export var general_options: Control
@export var absolute_anim: AnimationPlayer

@export var background: Color

@export var settings_prefab: PackedScene
#when party intiated emmit switch to game scene and play load animation
# until party_started emmits

# how-to-play panel text while a controller is in use (the scene's text is the mouse/keyboard version)
const PAD_CONTROLS_TEXT := "Controls:\n\n[img]res://art/button prompts/controller/rt.png[/img]: shoot\n[img]res://art/button prompts/controller/x.png[/img]: reload\n[img]res://art/button prompts/controller/lt.png[/img]: roll\n[img]res://art/button prompts/controller/rb.png[/img]: punch (with gun) \n(hold)[img]res://art/button prompts/controller/b.png[/img]: emote\n"
@onready var controls_label: RichTextLabel = general_options.get_node("controls/MarginContainer/RichTextLabel")
@onready var kbm_controls_text: String = controls_label.text


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(background))
	NetworkAutoload.party_initiated.connect(on_party_initated)

	absolute_anim.play("start")
	general_options.focus_first_button()
	PersonalAutoload.input_device_changed.connect(_show_controls_for_device)
	_show_controls_for_device()

func _show_controls_for_device():
	controls_label.text = PAD_CONTROLS_TEXT if PersonalAutoload.using_gamepad else kbm_controls_text

	
func on_party_initated():
	get_tree().call_deferred("change_scene_to_file", "res://Scenes/game.tscn")


#any new UI needs a "switch_off_complete" signal thats emmited in "on_switched_off"
#and needs "switch_on_complete" signal thats emited in "on_switched_to"

#"on_switch_off" usually includes hide() and plays "end"
#"on_switch_on" usuallu includes show() and plays "start"

# called from network options
func switch_UI(old_UI = null, new_UI = null):
	
	if old_UI != null:
		old_UI.on_switched_off()
		await old_UI.switch_off_complete
	
	if new_UI != null:
		new_UI.on_switched_to()
		await new_UI.switch_on_complete
	UI_switch_complete.emit()

func set_to_UI_to_general_options():
	switch_UI(null, general_options)
	

func _on_steam_pressed() -> void:
	switch_UI(general_options,network_options)
	network_options._on_steam_pressed()
	#await UI_switch_complete


func _on_enet_pressed() -> void:
	switch_UI(general_options, network_options)
	network_options._on_lan_pressed()
	#await UI_switch_complete


func _on_settings_pressed() -> void:
	var settings: Settings = settings_prefab.instantiate()
	settings.closed.connect(set_to_UI_to_general_options)
	
	switch_UI(general_options, null)
	add_child(settings)


# Hidden quick-play buttons (QuickHost / QuickJoin in general_options). Tick "Visible" in the inspector to use them.
func _on_quick_host_pressed() -> void:
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	network_options._host_pressed()


# Joins the newest open lobby, same as clicking it in the server browser
func _on_quick_join_pressed() -> void:
	NetworkAutoload._open_lobby_list()
	var lobbies: Array = await Steam.lobby_match_list

	var newest_lobby := -1
	var newest_time := -1
	for lobby in lobbies:
		if Steam.getLobbyData(lobby, "name") == "" or Steam.getNumLobbyMembers(lobby) <= 0:
			continue
		var created := int(Steam.getLobbyData(lobby, "created")) # 0 for lobbies without the tag
		if created > newest_time:
			newest_time = created
			newest_lobby = lobby

	if newest_lobby == -1:
		MPLogger.print_error("QUICK_JOIN: no open lobbies to join")
		return
	network_options.lobby_button_pressed(newest_lobby)
