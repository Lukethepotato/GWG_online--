extends Resource
class_name Card

@export_group("Card Specific")
@export var card_name: String
@export var card_type: String = "PASSIVE"

# how likly the card is to be pulled 
# used to make really good cards not show up as much
# shhhh (dont let the player know)

# (0-1) range (0: 0% chance - 1: 100% chance)
@export var internal_rarity: float = 1

@export var card_amps : Dictionary = {
	"FREE": false,
	"GRAIL": {"LEVEL": -1},
	"STACKABLE": true,
	
	#IDEAS:
	# "RANDOMIZED": false,
	# "POSITIVITY": false, # removes negitives
}

# The amps this card cannot receive randomly
# example (stadium should have free) (non stackbles should have grail)
@export var rand_amp_restric: Array[String]


# stuff like the stackable badge and not stackable badge
# not quite sure yet if card amps should have badges
# if they do they would probbaly be added their not here


@export_group("Card Art")
@export var full_card_art: Texture # if not null will just be set to this

@export var back: Texture
@export var mid_icon: Texture
@export var front_overlay: Texture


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
