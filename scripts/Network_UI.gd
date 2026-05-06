extends Control
@export var lobby_list_font = preload("res://Fonts/pixel_3/pixel.ttf")
@export var lobby_list_text_size: int
@export var black_pannel: ColorRect 

signal switch_off_complete
signal switch_on_complete

signal ready_for_network_call # once the visuals of the load beginging are done the actual network calls can happen

func _ready() -> void:
	$Steam/Lobby_choice/Host.pressed.connect(_host_pressed)
	$Lan/Lobby_choice/local_Host.pressed.connect(_host_pressed)

func on_switched_to():
	await get_tree().process_frame
	$AnimationPlayer.play("start")
	show()
	await $AnimationPlayer.animation_finished
	switch_on_complete.emit()
	
func on_switched_off():
	await get_tree().process_frame
	$AnimationPlayer.play("end")
	await $AnimationPlayer.animation_finished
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
	
	# Only connect the lobby match list signal once
	if !Steam.lobby_match_list.is_connected(on_lobby_match_list):
		Steam.lobby_match_list.connect(on_lobby_match_list)
	
	# Remove this - it's already connected in NetworkAutoload._host()
	# Steam.lobby_created.connect(NetworkAutoload._on_lobby_created)
	
	# Clear any existing lobbies and request new list
	_clear_lobby_list()
	NetworkAutoload._open_lobby_list()
	$Steam.show()
	$Lan.hide()
	#_switch_UI($Server_choice, $Steam)

func _host_pressed() -> void:
	await await_ready_for_network_calls()
	NetworkAutoload._host()
	$Steam.hide()
	$Lan.hide()

func _on_local_client_pressed() -> void:
	await await_ready_for_network_calls()
	NetworkAutoload._join_lobby(0)
	$Lan.hide()

func on_lobby_match_list(lobbies):
	MPLogger.print_info("UI received " + str(lobbies.size()) + " lobbies")
	
	# Clear old lobby buttons first
	_clear_lobby_list()
	
	for lobby in lobbies:
		var lobby_name = Steam.getLobbyData(lobby, "name")
		if lobby_name != "":
			var memb_count = Steam.getNumLobbyMembers(lobby)
			
			if memb_count <= 0:
				continue
			
			var but = Button.new()
			but.set_text(lobby_name + " players: " + str(memb_count))
			but.set_size(Vector2(10, 5))
			
			var fv = FontVariation.new()
			fv.set_base_font(lobby_list_font)
			but.add_theme_font_override("font", fv)
			but.add_theme_font_size_override("font_size", lobby_list_text_size)
			
			but.connect("pressed", lobby_button_pressed.bind(lobby))
			$Steam/Lobbies/VBoxContainer.add_child(but)

func lobby_button_pressed(lobby):
	
	var lobby_owner: int = Steam.getLobbyOwner(lobby)
	var updated_lobby: int = await NetworkAutoload.find_lobby_by_owner(lobby_owner)
	var memb_count: int = Steam.getNumLobbyMembers(updated_lobby)
	
	if memb_count <= 0:
		MPLogger.print_error("NETWORK_OPTIONS: tried to enter empty lobby")
		_on_refresh_lobbys_pressed()
		# maybe do an incorrect click sound here
		return
	
	# make a return here if your already joing a diffrent lobby
	# maybe already in await ready for network calls
	
	AudioParent.SFX_man.create_audio(SoundEffect.SOUND_EFFECT_TYPE.UI_INPORTANT_CLICK)
	$Steam.hide()
	
	await await_ready_for_network_calls()
	NetworkAutoload._join_lobby(lobby)
	
func _on_lobby_join_requested(lobby_id: int, friend_id: int):
	MPLogger.print_important("NETWORK: requested join lobby: " + str(lobby_id))
	if NetworkAutoload.active_network_type != NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM:
		await NetworkAutoload._intialize(NetworkAutoload.MULTIPLAYER_NETWORK_TYPE.STEAM)

	var memb_count: int = Steam.getNumLobbyMembers(lobby_id)
	
	if memb_count <= 0:
		MPLogger.print_error("NETWORK_OPTIONS: tried to enter empty lobby")
		_on_refresh_lobbys_pressed()
		# maybe do an incorrect click sound here
		return
		
	# make a return here if your already joing a diffrent lobby
	# maybe already in await ready for network calls
	
	await await_ready_for_network_calls()
	NetworkAutoload._join_lobby(lobby_id)
	
	
func await_ready_for_network_calls() -> void:
	black_pannel.modulate.a = 0.0
	black_pannel.show()
	
	var tween = create_tween()
	tween.tween_property(black_pannel, "modulate:a", 1.0, 0.5).from(0.0)
	
	await tween.finished
	ready_for_network_call.emit()

func _clear_lobby_list():
	for n in $Steam/Lobbies/VBoxContainer.get_children():
		n.queue_free()

func _on_refresh_lobbys_pressed() -> void:
	_clear_lobby_list()
	NetworkAutoload._open_lobby_list()
