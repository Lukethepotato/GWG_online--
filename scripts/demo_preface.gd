extends PanelContainer

func _ready() -> void:
	$MarginContainer/RichTextLabel.meta_clicked.connect(on_link_clicked)
	
func on_link_clicked(meta):
	OS.shell_open(meta)
