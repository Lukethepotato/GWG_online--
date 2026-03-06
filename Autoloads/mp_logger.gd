class_name MPLogger extends Node
enum Severity {INFO, SUCCESS, IMPORTANT, WARNING, ERROR}
static var multiplayer_id: String = "Unassigned"
static var multiplayer_username: String = "Unassigned"

static func set_multiplayer_id(new_id: int) -> void:
	multiplayer_id = str(new_id)

static func set_multiplayer_username(new_username: String) -> void:
	multiplayer_username = new_username

static func _get_network_time_prefix() -> String:
	if NetworkAutoload.is_time_synchronized():
		return "[color=gray]T+" + str(NetworkAutoload.get_network_time()) + "ms[/color] "
	return ""

static func print_info(message: String) -> void:
	log_message(message, Severity.INFO)
	
static func print_player_info(unique_id: int, message: String, local_exclusive: bool):
	if local_exclusive && int(str(multiplayer_id)) != unique_id:
		return
	log_message(message, Severity.INFO)

static func print_important(message: String) -> void:
	log_message(message, Severity.IMPORTANT)

static func print_success(message: String) -> void:
	log_message(message, Severity.SUCCESS)

static func print_error(message: String) -> void:
	log_message(message, Severity.ERROR)

static func log_message(message: String, severity: Severity) -> void:
	var time_prefix: String = _get_network_time_prefix()
	var peer_prefix: String = "[color=Cyan]" + multiplayer_username + " " + multiplayer_id + " -> [/color]"
	var formatted_message: String = time_prefix + peer_prefix + message
	match severity:
		Severity.INFO:
			print_rich("[color=white]" + formatted_message + "[/color]")
		Severity.IMPORTANT:
			print_rich("[color=gold]" + formatted_message + "[/color]")
		Severity.SUCCESS:
			print_rich("[color=green]" + formatted_message + "[/color]")
		Severity.ERROR:
			print_rich("[color=red]" + formatted_message + "[/color]")
