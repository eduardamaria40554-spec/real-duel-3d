extends Node3D
var cam: Camera3D
var third = false
var lp = [8000,8000]
var monsters = [null,null]
var powers = [0,0]
var hand = []
var names = ["Dragão Branco","Mago Negro","Dragão Rubro","Guardião"]
var atk = [3000,2500,2400,1800]
var label: Label
var loglabel: Label
var cards: HBoxContainer
var busy = false
var summoned = false
var attacked = false
var rng = RandomNumberGenerator.new()
func mesh(shape: Mesh, pos: Vector3, tint: Color, parent: Node3D = self) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.mesh = shape
	var mat = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.35
	mat.roughness = 0.4
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func box(size: Vector3, pos: Vector3, tint: Color, parent: Node3D = self):
	var s = BoxMesh.new()
	s.size = size
	return mesh(s,pos,tint,parent)
func ball(size: Vector3, pos: Vector3, tint: Color, parent: Node3D):
	var s = SphereMesh.new()
	var m = mesh(s,pos,tint,parent)
	m.scale = size
	return m
func _ready():
	rng.randomize()
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#101b32")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a4c8ff")
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var light = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55,-30,0)
	light.shadow_enabled = true
	add_child(light)
	box(Vector3(24,0.5,30),Vector3(0,-0.3,0),Color("#26344b"))
	for z in [-4,4]:
		for x in range(-2,3):
			box(Vector3(1.7,0.08,2.4),Vector3(x*2,0.02,z),Color("#277e9e"))
	for i in range(16):
		var a = i*TAU/16
		box(Vector3(1,7,1),Vector3(cos(a)*11,3.5,sin(a)*14),Color("#344d72"))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	view()
	var ui = CanvasLayer.new()
	add_child(ui)
	var root = VBoxContainer.new()
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",30)
	root.add_child(label)
	loglabel = Label.new()
	loglabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loglabel.add_theme_font_size_override("font_size",22)
	root.add_child(loglabel)
	var space = Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(space)
	cards = HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(cards)
	var bar = HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bar)
	button(bar,"Câmera",toggle)
	button(bar,"Atacar",attack)
	button(bar,"Fim do turno",end_turn)
	button(bar,"Novo duelo",reset)
	reset()
func button(parent: Control, title: String, action: Callable):
	var b = Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(160,65)
	b.add_theme_font_size_override("font_size",22)
	parent.add_child(b)
	b.pressed.connect(action)
func view():
	cam.position = Vector3(0,5.8,12) if third else Vector3(0,2.4,8.5)
	cam.look_at(Vector3(0,1.8,-3))
func toggle():
	third = not third
	view()
func reset():
	if busy: return
	for i in range(2):
		clear_monster(i)
	lp = [8000,8000]
	hand.clear()
	for i in range(5): hand.append(rng.randi_range(0,3))
	summoned = false
	attacked = false
	refresh("Seu turno • selecione uma carta")
func refresh(msg: String):
	label.text = "VOCÊ  %d PV                 RIVAL  %d PV" % [lp[0],lp[1]]
	loglabel.text = msg
	for c in cards.get_children():
		cards.remove_child(c)
		c.queue_free()
	for i in range(hand.size()):
		var n = hand[i]
		button(cards,"%s\nATK %d" % [names[n],atk[n]],summon.bind(i))
func clear_monster(side: int):
	if is_instance_valid(monsters[side]): monsters[side].queue_free()
	monsters[side] = null
	powers[side] = 0
func spawn(side: int,n: int):
	clear_monster(side)
	var model = Node3D.new()
	add_child(model)
	model.position = Vector3(0,0,3 if side == 0 else -5)
	if side == 0: model.rotation.y = PI
	monsters[side] = model
	powers[side] = atk[n]
	var color = [Color("#bde9ff"),Color("#9262e8"),Color("#d85147"),Color("#e4bb66")][n]
	ball(Vector3(1.5,2,1),Vector3(0,2,0),color,model)
	ball(Vector3(0.85,0.9,1),Vector3(0,3.7,0.2),color,model)
	for d in [-1,1]:
		ball(Vector3(0.22,0.2,0.2),Vector3(d*0.25,3.8,0.65),Color("#ffad36"),model)
		ball(Vector3(0.45,1.6,0.55),Vector3(d*0.55,0.9,0),color,model)
		var wing = box(Vector3(2.6,0.15,1.5),Vector3(d*1.6,2.7,-0.1),color,model)
		wing.rotation.z = d*0.45
	model.scale = Vector3.ONE*0.01
	create_tween().tween_property(model,"scale",Vector3.ONE,0.55)
func summon(i: int):
	if busy or summoned or lp.min() <= 0: return
	var n = hand.pop_at(i)
	spawn(0,n)
	summoned = true
	refresh("Invocação: "+names[n])
func battle(side: int):
	var other = 1-side
	if powers[side] == 0: return
	var model = monsters[side]
	var p = model.position
	var tween = create_tween()
	tween.tween_property(model,"position",p+Vector3(0,0,-2 if side==0 else 2),0.25)
	tween.tween_property(model,"position",p,0.3)
	await tween.finished
	var diff = powers[side]-powers[other]
	if powers[other] == 0:
		lp[other] = maxi(0,lp[other]-powers[side])
	elif diff >= 0:
		lp[other] = maxi(0,lp[other]-diff)
		clear_monster(other)
		if diff == 0: clear_monster(side)
	else:
		lp[side] = maxi(0,lp[side]+diff)
		clear_monster(side)
func result_text(msg: String):
	if lp[0] == 0: refresh("Derrota • inicie outro duelo")
	elif lp[1] == 0: refresh("Vitória!")
	else: refresh(msg)
func attack():
	if busy or attacked or powers[0]==0 or lp.min()<=0: return
	busy = true
	attacked = true
	await battle(0)
	busy = false
	result_text("Ataque concluído")
func end_turn():
	if busy or lp.min()<=0: return
	busy = true
	refresh("Turno do rival")
	await get_tree().create_timer(0.7).timeout
	var n = rng.randi_range(0,3)
	if atk[n] > powers[1]: spawn(1,n)
	await get_tree().create_timer(0.7).timeout
	if powers[1] >= powers[0]: await battle(1)
	hand.append(rng.randi_range(0,3))
	summoned = false
	attacked = false
	busy = false
	result_text("Seu turno • compre e invoque")
