extends LineEdit

@export var hover_style: StyleBox

func _ready():
	var normal_style := get_theme_stylebox("normal")
	mouse_entered.connect(func(): add_theme_stylebox_override("normal", hover_style))
	mouse_exited.connect(func(): add_theme_stylebox_override("normal", normal_style))
