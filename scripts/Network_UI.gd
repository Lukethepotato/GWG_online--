extends Control
@export_group("Refrences")
@export var anim_player: AnimationPlayer
@export var steam_host_button: Button
@export var lobby_scroll_container: ScrollContainer
@export var lobbies_parent: VBoxContainer

@export var lobby_setting_parent: VBoxContainer

@export_group("Lobby Settings")
@export var name_to_player_char_count: int = 30
@export var player_to_ping_char_count: int = 17

@export var black_pannel: ColorRect 
var fade_tween: Tween

signal switch_off_complete
signal switch_on_complete

signal ready_for_network_call # once the visuals of the load beginging are done the actual network calls can happen

func _ready() -> void:
	fade_tween = create_tween()
	
	steam_host_button.pressed.connect(_host_pressed)
	$Lan/Lobby_choice/local_Host.pressed.connect(_host_pressed)
	lobby_scroll_container.follow_focus = true # controller selection scrolls the lobby list

	Steam.lobby_match_list.connect(on_lobby_match_list)
	Steam.join_requested.connect(_on_lobby_join_requested)

func on_switched_to():
	await get_tree().process_frame
	anim_player.play("start")
	show()
	PersonalAutoload.set_default_focus(steam_host_button if $Steam.visible else $Lan/Lobby_choice/local_Host)
	await anim_player.animation_finished
	switch_on_complete.emit()
	
func on_switched_off():
	await get_tree().process_frame
	anim_player.play("end")
	await anim_player.animation_finished
	hide()
	switch_off_complete.emit()


func _on_back_pressed() -> void:
	$"../../../..".switch_UI(self, $"../general_options")

func _on_lan_pressed() -> void:
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.ENET)
	$Steam.hide()
	$Lan.show()
	#_switch_UI($Server_choice, $Lan)

func _on_steam_pressed():
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	
	_clear_lobby_list()
	NetworkAutoload._open_lobby_list()
	$Steam.show()
	$Lan.hide()
	#_switch_UI($Server_choice, $Steam)

func _host_pressed() -> void:
	await await_ready_for_network_calls()
	_pack_lobby_holdover_settings()
	NetworkAutoload._host()
	set_process_mode(Node.PROCESS_MODE_DISABLED)
	$Lan.hide()
	
func _pack_lobby_holdover_settings():
	if NetworkAutoload.active_network_type != NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
		return
	
	var lobby_name_editor: LineEdit = lobby_setting_parent.get_node("LineEdit")
	var max_player_spinbox: SpinBox = lobby_setting_parent.get_node("SpinBox")
	var public_toggle: CheckBox = lobby_setting_parent.get_node("Public")
	
	NetworkAutoload.lobby_holdover_settings["NAME"] = lobby_name_editor.get_text()
	NetworkAutoload.lobby_holdover_settings["MAX_PLAYERS"] = max_player_spinbox.get_value()
	
	if public_toggle.button_pressed:
		NetworkAutoload.lobby_holdover_settings["TYPE"] = Steam.LobbyType.LOBBY_TYPE_PUBLIC
	else:
		NetworkAutoload.lobby_holdover_settings["TYPE"] = Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY
	

func _on_local_client_pressed() -> void:
	await await_ready_for_network_calls()
	NetworkAutoload._join_lobby(0)
	$Lan.hide()

func on_lobby_match_list(lobbies):
	MPLogger.print_info("UI received " + str(lobbies.size()) + " lobbies")
	
	var fake_but: Button = lobbies_parent.get_child(0) # use this as ref
	
	# Clear old lobby buttons first
	_clear_lobby_list()
	
	for lobby in lobbies:
		var lobby_name: String = Steam.getLobbyData(lobby, "name")
		var ping: int = NetworkAutoload.get_lobby_ping(lobby) 
		if ping == -1:
			ping = 50
		var max_memb_count: int = Steam.getLobbyMemberLimit(lobby)
		var memb_count: int = Steam.getNumLobbyMembers(lobby)
		
		if lobby_name != "" && memb_count > 0:
			
			var but: Button = fake_but.duplicate()
			
			var text_container: HBoxContainer = but.get_node("MarginContainer/HBoxContainer")
			
			var name_text: RichTextLabel = text_container.get_node("Name")
			var players_text: RichTextLabel = text_container.get_node("Players")
			var ping_text: RichTextLabel = text_container.get_node("Ping")
			
			name_text.text = lobby_name
			players_text.text = str(memb_count) + "/" + str(max_memb_count)
			ping_text.text = str(ping) +"m" 
			
			#var fv = FontVariation.new()
			#fv.set_base_font(lobby_list_font)
			#but.add_theme_font_override("font", fv)
			#but.add_theme_font_size_override("font_size", lobby_list_text_size)
			
			but.connect("pressed", lobby_button_pressed.bind(lobby))
			but.show()
			lobbies_parent.add_child(but)

func lobby_button_pressed(lobby_id):
	MPLogger.print_important("NETWORK: lobby button pressed, joing lobby: " + str(lobby_id))
	steam_join_lobby(lobby_id)
	
	_on_refresh_lobbys_pressed()
	AudioParent.SFX_man.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UI_INPORTANT_CLICK)
	$Steam.set_process_mode(Node.PROCESS_MODE_DISABLED)
	
func _on_lobby_join_requested(lobby_id: int, friend_id: int):
	MPLogger.print_important("NETWORK: requested join lobby: " + str(lobby_id))
	
	if Steam.getLobbyData(lobby_id, "version") != NetworkAutoload.game_version:
		MPLogger.print_important("NETWORK: requested faild wrong game version")
		return
	steam_join_lobby(lobby_id)
	
	
func steam_join_lobby(lobby_id: int):
	NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)
	
	var lobby_owner = Steam.getLobbyOwner(lobby_id)
	var updated_lobby: int = await NetworkAutoload.find_lobby_by_owner(lobby_owner)
	var memb_count: int = Steam.getNumLobbyMembers(updated_lobby)
	
	if memb_count <= 0:
		MPLogger.print_error("NETWORK_OPTIONS: tried to enter empty lobby")
		# maybe do an incorrect click sound here
		return
	
	await await_ready_for_network_calls()
	NetworkAutoload._join_lobby(updated_lobby)
	
	
	
func await_ready_for_network_calls() -> void:
	if fade_tween.is_running():
		return
		
	
	black_pannel.modulate.a = 0.0
	black_pannel.show()
	
	fade_tween.tween_property(black_pannel, "modulate:a", 1.0, 0.6).from(0.0)
	
	await fade_tween.finished
	ready_for_network_call.emit()

func _clear_lobby_list():
	for n in lobbies_parent.get_children():
		if n.name == "Fake Button":
			continue
			# this button used as format to create other buttonss
		n.queue_free()

func _on_refresh_lobbys_pressed() -> void:
	_clear_lobby_list()
	NetworkAutoload._open_lobby_list()
