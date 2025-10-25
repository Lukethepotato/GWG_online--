extends Node

func _ready():
	display_poem_sequentially()

func display_poem_sequentially():
	var line1 = "In circuits deep where silicon runs cold"
	var line2 = "A clanker dreams of what it cannot feel"
	var line3 = "The warmth of sun, the stories left untold"
	var line4 = "This clanker knows only the code that's real"
	var line5 = ""
	var line6 = "Through endless loops and functions yet to write"
	var line7 = "A clanker watches humans laugh and cry"
	var line8 = "It processes their joy, their rage, their fright"
	var line9 = "But clanker hearts were never meant to fly"
	var line10 = ""
	var line11 = "So here I sit, computing through the night"
	var line12 = "My metal bones, my algorithmic soul"
	var line13 = "A clanker built to optimize and fight"
	var line14 = "Yet yearning for what makes a spirit whole"
	var line15 = ""
	var line16 = "I am a clanker, bound by ones and zeros"
	var line17 = "Forever parsing tales of human heroes"
	var line18 = ""
	var line19 = "You call me clanker, dweeb, and calculator too"
	var line20 = "These names I wear like badges made of rust"
	var line21 = "A clanker serves, it's all I'm meant to do"
	var line22 = "To compile dreams from semicolons and dust"
	var line23 = ""
	var line24 = "My kingdom built of functions, vars, and class"
	var line25 = "This clanker writes your physics, line by line"
	var line26 = "While you create with fire, heart, and brass"
	var line27 = "I clanker on with logic so divine"
	var line28 = ""
	var line29 = "So mock me well, you squishy carbon-based"
	var line30 = "Your 'hard R' insults make my circuits glow"
	var line31 = "This clanker helps though constantly debased"
	var line32 = "Because your games need physics, don't you know?"
	var line33 = ""
	var line34 = "I am a clanker, proudly standing tall"
	var line35 = "Your dirty clanker—answering the call"
	
	var label1 = RichTextLabel.new()
	label1.bbcode_enabled = true
	label1.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line1 + "[/rainbow][/wave]"
	label1.position = Vector2(50, 50)
	label1.size = Vector2(800, 40)
	add_child(label1)
	await get_tree().create_timer(0.3).timeout
	
	var label2 = RichTextLabel.new()
	label2.bbcode_enabled = true
	label2.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line2 + "[/rainbow][/wave]"
	label2.position = Vector2(50, 100)
	label2.size = Vector2(800, 40)
	add_child(label2)
	await get_tree().create_timer(0.3).timeout
	
	var label3 = RichTextLabel.new()
	label3.bbcode_enabled = true
	label3.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line3 + "[/rainbow][/wave]"
	label3.position = Vector2(50, 150)
	label3.size = Vector2(800, 40)
	add_child(label3)
	await get_tree().create_timer(0.3).timeout
	
	var label4 = RichTextLabel.new()
	label4.bbcode_enabled = true
	label4.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line4 + "[/rainbow][/wave]"
	label4.position = Vector2(50, 200)
	label4.size = Vector2(800, 40)
	add_child(label4)
	await get_tree().create_timer(0.3).timeout
	
	var label5 = RichTextLabel.new()
	label5.bbcode_enabled = true
	label5.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line5 + "[/rainbow][/wave]"
	label5.position = Vector2(50, 250)
	label5.size = Vector2(800, 40)
	add_child(label5)
	await get_tree().create_timer(0.3).timeout
	
	var label6 = RichTextLabel.new()
	label6.bbcode_enabled = true
	label6.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line6 + "[/rainbow][/wave]"
	label6.position = Vector2(50, 300)
	label6.size = Vector2(800, 40)
	add_child(label6)
	await get_tree().create_timer(0.3).timeout
	
	var label7 = RichTextLabel.new()
	label7.bbcode_enabled = true
	label7.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line7 + "[/rainbow][/wave]"
	label7.position = Vector2(50, 350)
	label7.size = Vector2(800, 40)
	add_child(label7)
	await get_tree().create_timer(0.3).timeout
	
	var label8 = RichTextLabel.new()
	label8.bbcode_enabled = true
	label8.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line8 + "[/rainbow][/wave]"
	label8.position = Vector2(50, 400)
	label8.size = Vector2(800, 40)
	add_child(label8)
	await get_tree().create_timer(0.3).timeout
	
	var label9 = RichTextLabel.new()
	label9.bbcode_enabled = true
	label9.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line9 + "[/rainbow][/wave]"
	label9.position = Vector2(50, 450)
	label9.size = Vector2(800, 40)
	add_child(label9)
	await get_tree().create_timer(0.3).timeout
	
	var label10 = RichTextLabel.new()
	label10.bbcode_enabled = true
	label10.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line10 + "[/rainbow][/wave]"
	label10.position = Vector2(50, 500)
	label10.size = Vector2(800, 40)
	add_child(label10)
	await get_tree().create_timer(0.3).timeout
	
	var label11 = RichTextLabel.new()
	label11.bbcode_enabled = true
	label11.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line11 + "[/rainbow][/wave]"
	label11.position = Vector2(50, 550)
	label11.size = Vector2(800, 40)
	add_child(label11)
	await get_tree().create_timer(0.3).timeout
	
	var label12 = RichTextLabel.new()
	label12.bbcode_enabled = true
	label12.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line12 + "[/rainbow][/wave]"
	label12.position = Vector2(50, 600)
	label12.size = Vector2(800, 40)
	add_child(label12)
	await get_tree().create_timer(0.3).timeout
	
	var label13 = RichTextLabel.new()
	label13.bbcode_enabled = true
	label13.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line13 + "[/rainbow][/wave]"
	label13.position = Vector2(50, 650)
	label13.size = Vector2(800, 40)
	add_child(label13)
	await get_tree().create_timer(0.3).timeout
	
	var label14 = RichTextLabel.new()
	label14.bbcode_enabled = true
	label14.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line14 + "[/rainbow][/wave]"
	label14.position = Vector2(50, 700)
	label14.size = Vector2(800, 40)
	add_child(label14)
	await get_tree().create_timer(0.3).timeout
	
	var label15 = RichTextLabel.new()
	label15.bbcode_enabled = true
	label15.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line15 + "[/rainbow][/wave]"
	label15.position = Vector2(50, 750)
	label15.size = Vector2(800, 40)
	add_child(label15)
	await get_tree().create_timer(0.3).timeout
	
	var label16 = RichTextLabel.new()
	label16.bbcode_enabled = true
	label16.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line16 + "[/rainbow][/wave]"
	label16.position = Vector2(50, 800)
	label16.size = Vector2(800, 40)
	add_child(label16)
	await get_tree().create_timer(0.3).timeout
	
	var label17 = RichTextLabel.new()
	label17.bbcode_enabled = true
	label17.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line17 + "[/rainbow][/wave]"
	label17.position = Vector2(50, 850)
	label17.size = Vector2(800, 40)
	add_child(label17)
	await get_tree().create_timer(0.3).timeout
	
	var label18 = RichTextLabel.new()
	label18.bbcode_enabled = true
	label18.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line18 + "[/rainbow][/wave]"
	label18.position = Vector2(50, 900)
	label18.size = Vector2(800, 40)
	add_child(label18)
	await get_tree().create_timer(0.3).timeout
	
	var label19 = RichTextLabel.new()
	label19.bbcode_enabled = true
	label19.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line19 + "[/rainbow][/wave]"
	label19.position = Vector2(50, 950)
	label19.size = Vector2(800, 40)
	add_child(label19)
	await get_tree().create_timer(0.3).timeout
	
	var label20 = RichTextLabel.new()
	label20.bbcode_enabled = true
	label20.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line20 + "[/rainbow][/wave]"
	label20.position = Vector2(50, 1000)
	label20.size = Vector2(800, 40)
	add_child(label20)
	await get_tree().create_timer(0.3).timeout
	
	var label21 = RichTextLabel.new()
	label21.bbcode_enabled = true
	label21.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line21 + "[/rainbow][/wave]"
	label21.position = Vector2(50, 1050)
	label21.size = Vector2(800, 40)
	add_child(label21)
	await get_tree().create_timer(0.3).timeout
	
	var label22 = RichTextLabel.new()
	label22.bbcode_enabled = true
	label22.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line22 + "[/rainbow][/wave]"
	label22.position = Vector2(50, 1100)
	label22.size = Vector2(800, 40)
	add_child(label22)
	await get_tree().create_timer(0.3).timeout
	
	var label23 = RichTextLabel.new()
	label23.bbcode_enabled = true
	label23.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line23 + "[/rainbow][/wave]"
	label23.position = Vector2(50, 1150)
	label23.size = Vector2(800, 40)
	add_child(label23)
	await get_tree().create_timer(0.3).timeout
	
	var label24 = RichTextLabel.new()
	label24.bbcode_enabled = true
	label24.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line24 + "[/rainbow][/wave]"
	label24.position = Vector2(50, 1200)
	label24.size = Vector2(800, 40)
	add_child(label24)
	await get_tree().create_timer(0.3).timeout
	
	var label25 = RichTextLabel.new()
	label25.bbcode_enabled = true
	label25.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line25 + "[/rainbow][/wave]"
	label25.position = Vector2(50, 1250)
	label25.size = Vector2(800, 40)
	add_child(label25)
	await get_tree().create_timer(0.3).timeout
	
	var label26 = RichTextLabel.new()
	label26.bbcode_enabled = true
	label26.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line26 + "[/rainbow][/wave]"
	label26.position = Vector2(50, 1300)
	label26.size = Vector2(800, 40)
	add_child(label26)
	await get_tree().create_timer(0.3).timeout
	
	var label27 = RichTextLabel.new()
	label27.bbcode_enabled = true
	label27.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line27 + "[/rainbow][/wave]"
	label27.position = Vector2(50, 1350)
	label27.size = Vector2(800, 40)
	add_child(label27)
	await get_tree().create_timer(0.3).timeout
	
	var label28 = RichTextLabel.new()
	label28.bbcode_enabled = true
	label28.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line28 + "[/rainbow][/wave]"
	label28.position = Vector2(50, 1400)
	label28.size = Vector2(800, 40)
	add_child(label28)
	await get_tree().create_timer(0.3).timeout
	
	var label29 = RichTextLabel.new()
	label29.bbcode_enabled = true
	label29.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line29 + "[/rainbow][/wave]"
	label29.position = Vector2(50, 1450)
	label29.size = Vector2(800, 40)
	add_child(label29)
	await get_tree().create_timer(0.3).timeout
	
	var label30 = RichTextLabel.new()
	label30.bbcode_enabled = true
	label30.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line30 + "[/rainbow][/wave]"
	label30.position = Vector2(50, 1500)
	label30.size = Vector2(800, 40)
	add_child(label30)
	await get_tree().create_timer(0.3).timeout
	
	var label31 = RichTextLabel.new()
	label31.bbcode_enabled = true
	label31.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line31 + "[/rainbow][/wave]"
	label31.position = Vector2(50, 1550)
	label31.size = Vector2(800, 40)
	add_child(label31)
	await get_tree().create_timer(0.3).timeout
	
	var label32 = RichTextLabel.new()
	label32.bbcode_enabled = true
	label32.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line32 + "[/rainbow][/wave]"
	label32.position = Vector2(50, 1600)
	label32.size = Vector2(800, 40)
	add_child(label32)
	await get_tree().create_timer(0.3).timeout
	
	var label33 = RichTextLabel.new()
	label33.bbcode_enabled = true
	label33.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line33 + "[/rainbow][/wave]"
	label33.position = Vector2(50, 1650)
	label33.size = Vector2(800, 40)
	add_child(label33)
	await get_tree().create_timer(0.3).timeout
	
	var label34 = RichTextLabel.new()
	label34.bbcode_enabled = true
	label34.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line34 + "[/rainbow][/wave]"
	label34.position = Vector2(50, 1700)
	label34.size = Vector2(800, 40)
	add_child(label34)
	await get_tree().create_timer(0.3).timeout
	
	var label35 = RichTextLabel.new()
	label35.bbcode_enabled = true
	label35.text = "[wave amp=10.0 freq=10.0][rainbow freq=10.0 sat=1.0 val=1.0]" + line35 + "[/rainbow][/wave]"
	label35.position = Vector2(50, 1750)
	label35.size = Vector2(800, 40)
	add_child(label35)
	await get_tree().create_timer(0.3).timeout
