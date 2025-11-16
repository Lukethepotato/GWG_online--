extends Resource
class_name Card

@export_group("Card Specific")
@export var card_name: String
@export var card_art: Texture

@export_group("Card Description")
# The way this will work is that it will loop through all the "stat_mods"
# and it will find the stat label in the array at the same index as the 
# current "stat mod" dictionary and put that string before each of the stats

# EX: Stat Label : Array["Bullet"]
#     stat_mods: Array[Dictioanry] = [{
#	"Damage" : 5 }

# in the actual desc:

# Bullet Damage +5

@export var stat_labels: Array[String]
@export var stat_mods: Array[Dictionary] = [{
	"Damage": 0,
	"Spread": 0.0,
	"Speed": 0.0,
	"Fire Points": 0,
	"Delay": 0.0,
	"Size": 0,
}]

@export_multiline var general_desc: String = "this card description aint done blud..."

@export_group("Adds Perks")
@export var bullet_perks: Array[PackedScene]
@export var gun_perks: Array[PackedScene]
@export var passive_perks: Array[PackedScene]
