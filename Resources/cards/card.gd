extends Resource
class_name Card

@export_group("Card Specific")
@export var card_name: String
@export var card_art: Texture

@export_group("Card Settings")
@export var free = false

@export_group("Card Description")
# The way this will work is that it will loop through all the "stat_mods"
# and it will find the stat label in the array at the same index as the 
# current "stat mod" dictionary and put that string before each of the stats

# EX: Stat Label : Array["Bullet"]
#     stat_mods: Array[Dictioanry] = [{
#	"Damage" : 5 }

# in the actual desc:

# Bullet Damage +5

@export var negitive_stats: Array[String] # if the stat mod dict key is in this array
# will put red rich text effect on it else green
@export var stat_mods: Array[Dictionary] = [{
	"Damage" : "",
	"Spread": "",
	"Speed": "",
	"Fire Points": "",
	"Delay": "",
	"Size": "",
}]

#@export var stackable: bool

@export_multiline var general_desc: String = "this card description aint done blud..."

@export_group("Adds Perks")
@export var bullet_perks: Array[PackedScene]
@export var gun_perks: Array[PackedScene]
@export var passive_perks: Array[PackedScene]

@export_group("Stadium Settings")
@export var stadium: map_class
