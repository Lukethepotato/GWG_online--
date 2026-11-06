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


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(background))
	NetworkAutoload.party_initiated.connect(on_party_initated)
	
	absolute_anim.play("start")
	
	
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
	
	
