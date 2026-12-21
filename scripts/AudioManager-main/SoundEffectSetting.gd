class_name SoundEffect 
extends Resource

# NOTE: if reanrange sound effect types must also update types chosen for button presses in the inspector

enum SOUND_EFFECT_TYPE {
	
	PISTOL_FIRE, SHOTGUN_FIRE, SNIPER_FIRE, SMG_FIRE, RPG_FIRE,
	
	AUTOMATIC, CHARGE, RELEASE, RELOAD,
	
	BULLET_DAMAGE_BOOST, BULLET_DAMAGE_BOUNCE, BULLET_BOUNCE,
	
	HIT_PLAYER, KILL, DAMAGED, HEALED,
	
	STEPS, ROLL,
	
	EXPLOSION,
	
	UI_CLICK, UI_SCROLL, UI_QUESTION_CLICK, UI_INPORTANT_CLICK, UI_REVERSE_CLICK,
	
	KNIFE_STAB, KNIFE_SWING, KNIFE_JAB,
	
	PUNCH,
	
	SWORD_CHARGE, SWORD_SWING,
	
	WOOD_HURT,
	
	WOOD_DEATH,
	
	WOOD_BOUNCE,
	
	CARD_AMP_HIT,
}

# Add bus enum for dropdown selection
enum AUDIO_BUS {
	MASTER,
	MUSIC,
	SFX,
	UI,
	ANOUNCERS,
	MUSIC_RAYTRACED_REVERB,
	SFX_RAYTRACED_REVERB,
	RAYTRACED_AMBIENT,
	
}

@export_range(0, 30) var limit: int = 5
@export var type: SOUND_EFFECT_TYPE
@export var sound_effect: AudioStream


# Use enum for easy selection in inspector
@export var audio_bus: AUDIO_BUS = AUDIO_BUS.SFX  # ← Better option

@export_range(-40, 20) var volume: float = 0
@export_range(0.0, 4.0, 0.01) var pitch_scale: float = 1.0
@export_range(0.0, 1.0, 0.01) var pitch_randomness: float = 0.0

var audio_count: int = 0

func change_audio_count(amount: int) -> void:
	audio_count = max(0, audio_count + amount)

func has_open_limit() -> bool:
	return audio_count < limit

func on_audio_finished() -> void:
	change_audio_count(-1)

# Convert enum to bus name
func get_bus_name() -> String:
	match audio_bus:
		AUDIO_BUS.MASTER: return "Master"
		AUDIO_BUS.MUSIC: return "Music"
		AUDIO_BUS.SFX: return "SFX"
		AUDIO_BUS.UI: return "UI"
		AUDIO_BUS.ANOUNCERS: return "Anouncers"
		AUDIO_BUS.SFX_RAYTRACED_REVERB: return "SFX_RaytracedReverb"
		AUDIO_BUS.MUSIC_RAYTRACED_REVERB: return "Music_RaytracedReverb"
		AUDIO_BUS.RAYTRACED_AMBIENT: return "RaytracedAmbient"
		_: return "Master"
