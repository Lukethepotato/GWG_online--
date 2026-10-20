@tool
extends Marker2D
class_name WizardRowStartPoint

@export var direction: Vector2 = Vector2(1,0)
@export var wiz_offset: Vector2 = Vector2(0,0) # how far the wizards are initally offset from the markers pos
@export var individual_wiz_x_offset_range: float= 0 # how much the wizards will individually be randomly shifted this way
