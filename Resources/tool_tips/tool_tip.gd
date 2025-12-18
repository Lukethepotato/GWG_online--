extends Resource
class_name TOOL_TIP

@export_group("Visual")
@export var icon: Texture

@export_group("Text")
@export var title: String
@export_multiline var description: String

@export_group("Title Effects")
enum BBCodeEffect {
	BOLD = 1,
	ITALIC = 2,
	WAVE = 4,
	TORNADO = 8,
	SHAKE = 16,
	FADE = 32,
	RAINBOW = 64
}
@export_flags("Bold", "Italic", "Wave", "Tornado", "Shake", "Fade", "Rainbow") var title_effects: int = 0
@export var title_color: Color = Color.WHITE
