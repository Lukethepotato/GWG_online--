extends Node
class_name BULLET_PERK_CONTAINER

var perk_storage: Array[PackedScene]

func ready():
	pass
	
# this just adds the perks to storage
# not meant to count stacks or any of that here
# thats for on bullet TEMP container to do

@rpc("call_local","any_peer","reliable")
func add_perk(PID:int, perk: PackedScene):
	if PID != $"..".owner_stats["PID"]:
		return
	perk_storage.append(perk_storage)
	
func transfer_perks(bullet: Node):
	for perk_scene in perk_storage:
		var new_perk: BULLET_PERK = perk_scene.instantiate()
		
		var new_OFA_type = new_perk.OFA_type
		
		# STACK CHECKING
		for perk_: BULLET_PERK in bullet.get_children():
			if perk_.perk_name == new_perk.perk_name:
				perk_.remove_perk()
				new_perk.stacks += 1
		
		# CHECKING FOR PERKS THAT TAKE UP SAME OFA TYPE TO REMOVE
		for _perk: BULLET_PERK in bullet.get_children():
			if _perk.OFA_type == new_OFA_type && _perk.OFA_type != "":
				_perk.remove_perk()
				
		
		bullet.find_child("Bullet TEMP Perk Container").add_child(new_perk)
	
		
		
