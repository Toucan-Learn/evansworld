extends Node3D

var save_path = "user://tidewise_save.json"
const SEA = Color("249cb5")
const INK = Color("173c4d")
const CREAM = Color("f6f4e9")
var questions: Dictionary
var rng = RandomNumberGenerator.new()
var coins = 0
var timber = 24
var round_no = 1
var phase = "BUILD"
var remaining = 100.0
var elapsed = 0.0
var wave_height = 5.0
var wave: Node3D
var foam: Array = []
var overview = false
var player: CharacterBody3D
var camera: Camera3D
var blocks: Array = []
var npcs: Array = []
var selected = "Timber"
var build_mode = false
var preview: MeshInstance3D
var target = Vector3.ZERO
var target_valid = false
var ui: CanvasLayer
var hud: Label
var timer_label: Label
var notice: Label
var help_label: Label
var panel: PanelContainer
var content: VBoxContainer
var modal = false
var current_q: Dictionary
var current_category = ""
var answered = false
var survived = false
var yaw = 0.0
var pitch = 0.36
var camera_distance = 12.0
var zoom_target = 12.0
var build_zoom = 32.0
var orbiting = false
var orbit_travel = 0.0
var cached_materials: Dictionary = {}
var npc_tick = 0.0
var breathing = false
var breathe_label: Label
var table = 4
var easy = true
var muted = false
var sound: AudioStreamPlayer
var audio_phase = 0.0
var top_brand: Control
var bottom_panel: Control
var last_ui_width = 0.0

func _ready():
	if "--smoke-test" in OS.get_cmdline_user_args():
		save_path = ProjectSettings.globalize_path("res://../.tidewise-test-save.json")
		if FileAccess.file_exists(save_path): DirAccess.remove_absolute(save_path)
	rng.randomize()
	questions = JSON.parse_string(FileAccess.get_file_as_string("res://data/questions.json"))
	load_game()
	make_world()
	make_ui()
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("smoke_test")
	elif "--preview" not in OS.get_cmdline_user_args():
		show_intro()
	if "--capture" in OS.get_cmdline_user_args(): call_deferred("capture_preview")

func material(c: Color, roughness = 0.8) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c.srgb_to_linear()
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.roughness = roughness
	return m

func box(pos: Vector3, size: Vector3, color: Color, solid = false, parent: Node = self) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	parent.add_child(root)
	root.position = pos
	var mesh = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = material(color)
	root.add_child(mesh)
	if solid:
		var collision = CollisionShape3D.new()
		var bounds = BoxShape3D.new()
		bounds.size = size
		collision.shape = bounds
		root.add_child(collision)
	return root

func sphere(pos: Vector3, radius: float, color: Color, parent: Node = self):
	var mesh = MeshInstance3D.new()
	var shape = SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2
	mesh.mesh = shape
	mesh.material_override = material(color)
	parent.add_child(mesh)
	mesh.position = pos
	return mesh

func sign_text(text: String, pos: Vector3, size = 50):
	var label = Label3D.new()
	label.text = text
	label.position = pos
	label.font_size = size
	label.pixel_size = 0.008
	label.modulate = INK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	return label

func make_world():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	var sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("4a91d0")
	sky_material.sky_horizon_color = Color("c6e7f1")
	sky_material.ground_horizon_color = Color("c6e7f1")
	sky_material.ground_bottom_color = Color("4e8fa4")
	sky_material.sun_angle_max = 4.0
	var sky = Sky.new()
	sky.sky_material = sky_material
	env.environment.sky = sky
	env.environment.background_energy_multiplier = 0.8
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color("b8dbe8")
	env.environment.fog_density = 0.002
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d5ecf5")
	env.environment.ambient_light_energy = 0.32
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -30, 0)
	sun.light_energy = 0.7
	sun.light_color = Color("fff0d8")
	sun.directional_shadow_max_distance = 90
	sun.directional_shadow_blend_splits = true
	sun.shadow_enabled = true
	add_child(sun)
	var ocean = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(260,260)
	plane.subdivide_width = 64
	plane.subdivide_depth = 64
	ocean.mesh = plane
	ocean.position.y = -0.75
	var ocean_material = ShaderMaterial.new()
	ocean_material.shader = load("res://scripts/ocean.gdshader")
	ocean.material_override = ocean_material
	add_child(ocean)
	box(Vector3(0,-0.5,0), Vector3(40,1,36), Color("ead9a5"), true)
	var sand = box(Vector3(0,0.02,0), Vector3(37,0.12,32), Color("d6bd87"))
	sand.get_child(0).material_override = surface_material("Sand")
	box(Vector3(0,0.1,3), Vector3(36,0.12,2), Color("e8dcb9"))
	for i in range(3):
		var x = float(i - 1) * 11.0
		var lawn = box(Vector3(x,0.16,-3), Vector3(9,0.2,10), Color("59a94f"))
		lawn.get_child(0).material_override = surface_material("Grass")
		for edge in [-1,1]:
			box(Vector3(x+edge*4.6,0.3,-3),Vector3(0.12,0.3,10),Color("f4efce"))
		sign_text(["MAYA'S BASE","YOUR BASE","LEO'S BASE"][i],Vector3(x,0.7,2.3),34)
	for x in [-17,17]:
		for z in [-12,9,14]:
			make_palm(Vector3(x,0,z))
	for x in [-22,22]:
		box(Vector3(x,0, -24),Vector3(9,2,8),Color("a3b99d"))
		box(Vector3(x,1,-25),Vector3(5,3,5),Color("7e9d8d"))
	for i in range(9):
		var cloud = Vector3(rng.randf_range(-50,50),rng.randf_range(16,25),rng.randf_range(-48,-25))
		sphere(cloud,2.5,Color("eff8ef"))
		sphere(cloud+Vector3(2,0,0),1.8,Color("eff8ef"))
	# A small starter shelter, with an open doorway and climbable steps.
	for x in [-2,0,2]:
		for z in [-6,-4,-2]:
			add_block(Vector3(x,0.7,z),"Timber",false)
	for x in [-2,2]:
		add_block(Vector3(x,2.1,-6),"Timber",false)
		add_block(Vector3(x,2.1,-4),"Timber",false)
	add_block(Vector3(0,2.1,-6),"Timber",false)
	box(Vector3(0,0.3,0),Vector3(2,0.6,2),Color("d8b680"),true)
	for i in range(2):
		var x = [-11.0,11.0][i]
		var home = Vector3(x,0,-4)
		for bx in [-2,0,2]:
			for bz in [-2,0,2]:
				add_block(home+Vector3(bx,0.7,bz),"Stone",false)
		for bx in [-2,2]:
			add_block(home+Vector3(bx,2.1,-2),"Timber",false)
		var npc = character([Color("efb265"),Color("94a6de")][i])
		npc.position = Vector3(x,0.2,3)
		npcs.append({"body":npc,"home":home,"name":["Maya","Leo"][i],"next":0,"safe":false})
		sign_text(["Maya • taking it one step at a time","Leo • ready to practise"][i],Vector3(x,4,1),23)
	player = character(Color("4aab9d"))
	player.position = Vector3(0,0.5,6)
	player.rotation.y = PI
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(18,23,30)
	camera.look_at(Vector3(0,0,-2))
	camera.current = true
	camera.fov = 48
	preview = MeshInstance3D.new()
	var pmesh = BoxMesh.new()
	pmesh.size = Vector3(1.94,1.36,1.94)
	preview.mesh = pmesh
	var pm = material(Color(0.3,0.95,0.75,0.45))
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview.material_override = pm
	add_child(preview)
	preview.visible = false
	wave = Node3D.new()
	add_child(wave)
	make_tsunami()
	wave.visible = true
	wave.position = Vector3(0,-0.5,-27)
	wave.scale.y = wave_height
	# Bright sandy arena boundaries echo the reference's long wave channel.
	box(Vector3(-24,1,-14),Vector3(1.5,4,58),Color("94a49b"))
	box(Vector3(24,1,-14),Vector3(1.5,4,58),Color("94a49b"))
	for x in [-20,20]:
		for z in [-20,-8,4]:
			box(Vector3(x,0.3,z),Vector3(1.7,0.8,2.2),Color("68858c"))
	decorate_island()
	update_camera(1.0)

func make_tsunami():
	var mesh = ArrayMesh.new()
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uvs = PackedVector2Array()
	var indices = PackedInt32Array()
	# Profile curls toward shore at the top; water drops backwards at the rear.
	var profile = [Vector2(-4,0),Vector2(-1,0),Vector2(-0.1,0.12),Vector2(0.05,0.35),Vector2(0.25,0.63),Vector2(0.8,0.84),Vector2(1.45,0.96),Vector2(1.75,1.0),Vector2(1.1,1.07),Vector2(0.0,1.04),Vector2(-1.6,0.85),Vector2(-4,0.0)]
	for x in range(65):
		for j in range(profile.size()):
			var p: Vector2 = profile[j]
			vertices.append(Vector3(-25+x*50.0/64,p.y,p.x))
			normals.append(Vector3(0,0.2,1).normalized())
			uvs.append(Vector2(x/64.0,p.y))
	for x in range(64):
		for j in range(profile.size()-1):
			var a = x*profile.size()+j
			var b = a+profile.size()
			indices.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var water = MeshInstance3D.new()
	water.mesh = mesh
	var shader_material = ShaderMaterial.new()
	shader_material.shader = load("res://scripts/water.gdshader")
	water.material_override = shader_material
	wave.add_child(water)
	for i in range(68):
		var cap = sphere(Vector3(-25+i*0.75,1.03,1.35),0.65,Color("f0fbff"),wave)
		cap.scale = Vector3(1.2,0.11,1.1)
		foam.append(cap)
		if i%2==0:
			var spray = sphere(Vector3(-25+i*0.75,1.1,1.7),0.19,Color("e4faff"),wave)
			spray.scale.y = 0.24

func character(color: Color) -> CharacterBody3D:
	var body = CharacterBody3D.new()
	add_child(body)
	var col = CollisionShape3D.new()
	var capsule = CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.7
	col.shape = capsule
	col.position.y = 0.88
	body.add_child(col)
	box(Vector3(0,0.9,0),Vector3(0.8,0.75,0.45),color,false,body)
	box(Vector3(0,1.53,0),Vector3(0.55,0.55,0.55),Color("ffdab5"),false,body)
	box(Vector3(-0.23,0.3,0),Vector3(0.29,0.6,0.36),INK,false,body)
	box(Vector3(0.23,0.3,0),Vector3(0.29,0.6,0.36),INK,false,body)
	for x in [-0.53,0.53]:
		box(Vector3(x,0.9,0),Vector3(0.23,0.7,0.35),color,false,body)
	for x in [-0.12,0.12]:
		box(Vector3(x,1.56,0.283),Vector3(0.065,0.065,0.015),INK,false,body)
	return body

func add_block(pos: Vector3, kind: String, pay = true) -> bool:
	var cost = {"Timber":2,"Stone":4,"Roof":3}[kind]
	if pay and timber < cost:
		toast("Need more materials? Try a learning question.")
		return false
	if pay:
		timber -= cost
	var color = {"Timber":Color("cf9b68"),"Stone":Color("8babb1"),"Roof":Color("d37560")}[kind]
	var b = box(pos,Vector3(1.96,1.4,1.96),color,true)
	b.get_child(0).material_override = surface_material(kind)
	if kind == "Timber":
		for px in [-0.74,0.74]:
			for pz in [-0.74,0.74]:
				var stud = sphere(Vector3(px,0.71,pz),0.055,Color("554b40"),b)
				stud.scale.y = 0.25
	box(Vector3(0,0.48,0),Vector3(2,0.1,2),color.lightened(0.12),false,b)
	blocks.append({"node":b,"kind":kind,"hp":3 if kind == "Stone" else 2})
	return true

func style(bg: Color, border = Color.TRANSPARENT) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = 16
	s.corner_radius_top_right = 16
	s.corner_radius_bottom_left = 16
	s.corner_radius_bottom_right = 16
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.border_color = border
	s.set_border_width_all(1)
	return s

func label(text: String, size = 20, color = INK) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	return l

func button(text: String, action: Callable, parent: Node, primary = false) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 44
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",Color.WHITE if primary else INK)
	b.add_theme_stylebox_override("normal",style(Color("237b76") if primary else Color("e7ecdf")))
	b.add_theme_stylebox_override("hover",style(Color("389c8f") if primary else Color("d4e6d5")))
	b.add_theme_stylebox_override("pressed",style(Color("69b6a2")))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func make_ui():
	ui = CanvasLayer.new()
	add_child(ui)
	var top = PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 20
	top.add_theme_stylebox_override("panel",style(CREAM))
	ui.add_child(top)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",26)
	top.add_child(row)
	var brand = VBoxContainer.new()
	top_brand = brand
	row.add_child(brand)
	brand.add_child(label("T I D E W I S E",28))
	brand.add_child(label("BUILD  /  LEARN  /  BELONG",12,Color("558078")))
	hud = label("",19)
	hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(hud)
	timer_label = label("",20)
	row.add_child(timer_label)
	button("Pause",show_pause,row)
	var bottom = PanelContainer.new()
	bottom_panel = bottom
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24
	bottom.offset_right = -24
	bottom.offset_top = -136
	bottom.offset_bottom = -20
	bottom.add_theme_stylebox_override("panel",style(CREAM))
	ui.add_child(bottom)
	var stack = VBoxContainer.new()
	bottom.add_child(stack)
	var actions = HFlowContainer.new()
	actions.add_theme_constant_override("separation",8)
	stack.add_child(actions)
	button("Blocks  Build [B]",toggle_build,actions,true)
	for kind in ["Timber","Stone","Roof"]:
		var k = kind
		button(kind+" · "+str({"Timber":2,"Stone":4,"Roof":3}[kind]),func(): selected = k; build_mode = true,actions)
	button("Learn  materials",show_learning,actions,true)
	button("× Tables  coins",func(): ask_question("Times tables"),actions)
	button("Shop",show_shop,actions)
	help_label = label("WASD move · Space jump · Right-drag look · Wheel zoom · B build · Esc pause",15)
	stack.add_child(help_label)
	notice = label("Welcome to your island. You have time to practise.",18,Color.WHITE)
	notice.position = Vector2(30,126)
	ui.add_child(notice)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(640,get_viewport().get_visible_rect().size.x-40),0)
	panel.add_theme_stylebox_override("panel",style(CREAM))
	center.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation",12)
	panel.add_child(content)
	panel.hide()

func clear_panel(title: String, subtitle = ""):
	modal = true
	orbiting = false
	breathing = false
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	panel.show()
	var title_label = label(title,26)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.x = minf(600,get_viewport().get_visible_rect().size.x-80)
	content.add_child(title_label)
	if subtitle != "":
		var sub = label(subtitle,18)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size.x = minf(600,get_viewport().get_visible_rect().size.x-80)
		content.add_child(sub)

func close_panel():
	modal = false
	breathing = false
	panel.hide()

func show_intro():
	clear_panel("Your island. Your next step.","Build a base, practise useful skills, and ride out the tide alongside Maya and Leo.")
	content.add_child(label("01  Learn for materials. Build with a click.\n02  Climb onto your base before the wave.\n03  Survive for coins. Practise tables for extra.",20))
	content.add_child(label("You can pause at any time. Mistakes are part of learning.",16))
	button("Let's build ",close_panel,content,true)
	button("Settings & learning level",show_settings,content)

func show_pause():
	clear_panel("Take your time.","The island timer is paused. Choose what you need.")
	button("Keep playing",close_panel,content,true)
	button("A quiet moment",show_breathe,content)
	button("Settings & learning level",show_settings,content)
	button("Save progress",func(): save_game(); toast("Coins, materials and your base are saved."); close_panel(),content)

func show_settings():
	clear_panel("Make it yours", "All questions allow another try. These settings can change at any time.")
	button("Round length: "+("relaxed (100 sec)" if easy else "standard (65 sec)"),func(): easy = not easy; show_settings(),content)
	button("Times table: "+str(table)+"  · click to change (2–12)",func(): table = table % 12 + 1; if_table(); show_settings(),content)
	button("Sounds: "+("off" if muted else "on"),func(): muted = not muted; show_settings(),content)
	button("Back to island",func(): save_game(); close_panel(),content,true)

func if_table():
	if table < 2:
		table = 2

func show_breathe():
	clear_panel("A quiet moment", "Breathe comfortably if you want to. Or stretch, look away, or have a drink of water. You choose.")
	breathing = true
	breathe_label = label("",26,Color("237b76"))
	content.add_child(breathe_label)
	button("I'm ready to return",close_panel,content,true)

func show_learning():
	clear_panel("A little practice. A stronger base.","Choose a question. Each correct answer earns 8 materials. There is no time limit.")
	for category in ["Regulation","Social stories","Spelling"]:
		var c = category
		button(c+"   +8 materials",func(): ask_question(c),content,true)
	button("Return to building",close_panel,content)

func ask_question(category: String):
	current_category = category
	answered = false
	if category == "Times tables":
		var factor = rng.randi_range(1,12)
		var correct = table * factor
		current_q = {"q":"What is %d × %d?" % [table,factor],"a":[str(correct),str(correct+table),str(maxi(0,correct-table))],"why":"%d groups of %d make %d. %d × %d = %d." % [factor,table,correct,table,factor,correct]}
	else:
		current_q = questions[category].pick_random().duplicate(true)
	clear_panel(category+"  /  "+("+10 coins" if category == "Times tables" else "+8 materials"),current_q.q)
	var options: Array = current_q.a.duplicate()
	options.shuffle()
	for answer in options:
		var a: String = answer
		var b = button(a,func(): check_answer(a),content)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = minf(600,get_viewport().get_visible_rect().size.x-80)
	button("Come back later",close_panel,content)

func check_answer(answer: String):
	if answered:
		return
	if answer != current_q.a[0]:
		toast("Try another choice. There is no rush and no coins lost.")
		return
	answered = true
	if current_category == "Times tables":
		coins += 10
	else:
		timber += 8
	chime()
	save_game()
	clear_panel("Nice thinking!",current_q.why)
	content.add_child(label("+10 coins earned" if current_category == "Times tables" else "+8 building materials earned",22,Color("237b76")))
	button("Another question",func(): ask_question(current_category),content,true)
	button("Back to the island",close_panel,content)

func show_shop():
	clear_panel("Island supply shop", "Spend your survival and times-table coins on extra building supplies.")
	button("12 materials  /  20 coins",func():
		if coins >= 20:
			coins -= 20
			timber += 12
			save_game()
			toast("12 materials delivered.")
		else:
			toast("You need 20 coins. Practise tables or survive a wave.")
	,content,true)
	button("Back",close_panel,content)

func toggle_build():
	build_mode = not build_mode
	toast("Build: click to place. Hold right mouse to orbit. Scroll to zoom. Right-click to reclaim." if build_mode else "Explore mode: climb your base before the wave.")

func toast(message: String):
	notice.text = message

func _input(event):
	if event is InputEventMouseMotion and orbiting and not modal:
		orbit_travel += event.relative.length()
		orbit_camera(event.relative)
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and not event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT and orbiting and orbit_travel < 5 and build_mode and not modal and phase == "BUILD":
			reclaim_block()
		orbiting = false

func orbit_camera(motion: Vector2):
	yaw -= motion.x * 0.005
	pitch = clampf(pitch + motion.y * 0.004, -0.15, 1.25)

func zoom_camera(direction: float):
	if build_mode or overview:
		build_zoom = clampf(build_zoom * pow(1.14,direction),10.0,48.0)
	else:
		zoom_target = clampf(zoom_target * pow(1.14,direction),3.0,28.0)

func reclaim_block():
	var hit = mouse_hit()
	if hit and abs(hit.position.x) < 4.7:
		for b in blocks.duplicate():
			if b.node == hit.collider:
				blocks.erase(b)
				b.node.queue_free()
				timber += 1
				save_game()

func _unhandled_input(event):
	if event is InputEventMouseButton and not modal and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and not build_mode):
			orbiting = true
			orbit_travel = 0.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom_camera(-1)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom_camera(1)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if modal: close_panel()
			else: show_pause()
		if not modal and event.keycode == KEY_V: overview = not overview
		if not modal and event.keycode == KEY_B: toggle_build()
		if not modal and event.keycode == KEY_L: show_learning()
	if modal or phase != "BUILD":
		return
	if event is InputEventMouseButton and event.pressed and build_mode:
		if event.button_index == MOUSE_BUTTON_LEFT and target_valid:
			if add_block(target,selected): save_game()

func mouse_hit() -> Dictionary:
	var mouse = get_viewport().get_mouse_position()
	var origin = camera.project_ray_origin(mouse)
	var query = PhysicsRayQueryParameters3D.create(origin,origin+camera.project_ray_normal(mouse)*180)
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)

func update_preview():
	target_valid = false
	preview.visible = false
	if not build_mode or modal or phase != "BUILD": return
	var hit = mouse_hit()
	if hit.is_empty(): return
	var p: Vector3 = hit.position + hit.normal * 0.1
	target = Vector3(round(p.x/2)*2, floor(maxf(p.y,0)/1.4)*1.4+0.7, round(p.z/2)*2)
	if abs(target.x) > 4 or target.z < -8 or target.z > 0 or target.y > 10: return
	if Vector2(target.x-player.position.x,target.z-player.position.z).length() < 0.9 and abs(target.y-player.position.y-0.8)<1.6: return
	for b in blocks:
		if b.node.position.distance_to(target) < 0.2: return
	# Blocks must be grounded or directly supported; no floating shelters.
	if target.y > 1:
		var supported = false
		for b in blocks:
			if b.node.position.distance_to(target-Vector3(0,1.4,0)) < 0.2: supported = true
		if not supported: return
	target_valid = true
	preview.position = target
	preview.visible = true

func _physics_process(delta):
	if not is_instance_valid(player): return
	responsive_ui()
	hud.text = " %d coins    Blocks %d materials\nRound %d   •   %s selected" % [coins,timber,round_no,selected]
	timer_label.text = "%s  %02d:%02d\nNext tide: %.1fm" % [phase,int(maxf(remaining,0))/60,int(maxf(remaining,0))%60,wave_height]
	if modal:
		if breathing:
			breathe_label.text = "Slow down…  ○" if fmod(Time.get_ticks_msec()/1000.0,8)<4 else "Let your shoulders soften…  ◯"
		return
	elapsed += delta
	remaining -= delta
	var direction = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): direction.z -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): direction.z += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): direction.x += 1
	if Input.is_physical_key_pressed(KEY_Q): yaw += delta
	if Input.is_physical_key_pressed(KEY_E): yaw -= delta
	direction = direction.rotated(Vector3.UP,yaw).normalized()
	player.velocity.x = direction.x*6
	player.velocity.z = direction.z*6
	player.velocity.y -= 22*delta
	if Input.is_physical_key_pressed(KEY_SPACE) and player.is_on_floor(): player.velocity.y = 9.0
	player.move_and_slide()
	if direction.length()>0.1: player.rotation.y = atan2(direction.x,direction.z)
	if player.position.y < -4: player.position = Vector3(0,1,5)
	player.position.x = clampf(player.position.x,-19,19)
	player.position.z = clampf(player.position.z,-17,17)
	update_camera(delta)
	for i in range(foam.size()):
		foam[i].position.y = 1.03+sin(elapsed*2.5+i*0.8)*0.025
	if phase == "BUILD":
		wave.position = Vector3(0,-0.5,-27)
		wave.scale.y = wave_height
	update_preview()
	update_npcs(delta)
	if phase == "BUILD" and remaining <= 0: start_wave()
	elif phase == "WAVE":
		var progress = clampf(1.0-remaining/12.0,0,1)
		wave.position = Vector3(0,-0.5,lerpf(-28,25,progress))
		wave.scale.y = wave_height
		if absf(wave.position.z-player.position.z) < 2.2 and player.position.y < wave_height:
			survived = false
			player.position = Vector3(0,1,14)
			toast("The tide reached you. You are safe on shore. Try a taller base next round.")
		if remaining <= 0: end_wave()
	help_label.text = ("BUILD: click to place · Right-drag: look · Wheel: zoom · Right-click: reclaim" if build_mode else "WASD move · Space jump · Hold right mouse: look · Wheel: zoom · B build · Esc pause")

func update_npcs(delta):
	npc_tick += delta
	for i in range(npcs.size()):
		var n: Dictionary = npcs[i]
		var body: CharacterBody3D = n.body
		var goal: Vector3 = n.home + Vector3(sin(elapsed*0.4+i)*3,0,5)
		if phase == "WAVE" or remaining < 12:
			goal = n.home
		var d = goal-body.position
		d.y = 0
		body.velocity.x = d.normalized().x*2.5 if d.length()>0.7 else 0.0
		body.velocity.z = d.normalized().z*2.5 if d.length()>0.7 else 0.0
		body.velocity.y -= 22*delta
		if body.is_on_floor() and ((remaining<12 or phase=="WAVE") and body.position.y<3): body.velocity.y = 9
		body.move_and_slide()
		if d.length()>0.7: body.rotation.y = atan2(d.x,d.z)
		if body.position.y < -3: body.position = n.home+Vector3(0,4,0)
	if npc_tick > 9 and phase == "BUILD":
		npc_tick = 0
		for n in npcs:
			var step = int(n.next)%6
			var p: Vector3 = n.home+Vector3((step%3-1)*2,2.1+floor(step/3)*1.4,0)
			var occupied = false
			for b in blocks:
				if b.node.position.distance_to(p)<0.2: occupied = true
			if not occupied: add_block(p,"Stone",false)
			n.next += 1

func start_wave():
	phase = "WAVE"
	remaining = 12
	survived = true
	wave.visible = true
	build_mode = false
	toast("Tide incoming! Climb above %.1f metres. You can pause whenever you need." % wave_height)
	chime()

func end_wave():
	wave.position = Vector3(0,-0.5,-27)
	var earned = 25 if survived else 5
	coins += earned
	# Damage low blocks after each tide. Stone lasts one additional round.
	var removed = 0
	for b in blocks.duplicate():
		if b.node.position.y < wave_height:
			b.hp -= 1
			if b.hp <= 0:
				blocks.erase(b)
				b.node.queue_free()
				removed += 1
	# Remove unsupported pieces from the bottom upwards.
	var falling = true
	while falling:
		falling = false
		for b in blocks.duplicate():
			if b.node.position.y < 1: continue
			var supported = false
			for lower in blocks:
				if lower.node.position.distance_to(b.node.position-Vector3(0,1.4,0))<0.2: supported = true
			if not supported:
				blocks.erase(b)
				b.node.queue_free()
				removed += 1
				falling = true
	clear_panel("You rode out the tide!" if survived else "A fresh start awaits.","+%d coins • %d blocks washed away. Repair your base and try another idea." % [earned,removed])
	button("Next round ",close_panel,content,true)
	button("Practise times tables for bonus coins",func(): ask_question("Times tables"),content)
	round_no += 1
	wave_height = minf(9.5,5.0+(round_no-1)*0.55)
	phase = "BUILD"
	remaining = 100 if easy else 65
	timber += 4
	save_game()

func save_game():
	var saved_blocks: Array = []
	for b in blocks:
		if absf(b.node.position.x)<5:
			var p: Vector3 = b.node.position
			saved_blocks.append({"p":[p.x,p.y,p.z],"kind":b.kind,"hp":b.hp})
	var data = {"coins":coins,"timber":timber,"round":round_no,"table":table,"easy":easy,"muted":muted,"blocks":saved_blocks}
	var f = FileAccess.open(save_path,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(data))
	else: push_error("Could not save progress: " + save_path)

func load_game():
	if not FileAccess.file_exists(save_path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary: return
	coins = int(data.get("coins",0))
	timber = int(data.get("timber",24))
	round_no = int(data.get("round",1))
	table = int(data.get("table",4))
	easy = bool(data.get("easy",true))
	muted = bool(data.get("muted",false))
	remaining = 100 if easy else 65
	wave_height = minf(9.5,5.0+(round_no-1)*0.55)
	if data.has("blocks"): call_deferred("restore_blocks",data.blocks)

func restore_blocks(saved: Array):
	for b in blocks.duplicate():
		if absf(b.node.position.x)<5:
			blocks.erase(b)
			b.node.queue_free()
	for b in saved:
		if b.kind not in ["Timber","Stone","Roof"]: continue
		add_block(Vector3(b.p[0],b.p[1],b.p[2]),b.kind,false)
		blocks[-1].hp = int(b.get("hp",2))

func chime():
	if muted: return
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var bytes = PackedByteArray()
	bytes.resize(6600)
	for i in range(3300):
		var sample = int(sin(float(i)/22050.0*TAU*660)*0.12*(1-float(i)/3300)*32767)
		bytes.encode_s16(i*2,sample)
	stream.data = bytes
	var audio = AudioStreamPlayer.new()
	audio.stream = stream
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func smoke_test():
	close_panel()
	var old_yaw = yaw
	orbit_camera(Vector2(80,5000))
	assert(yaw != old_yaw and is_equal_approx(pitch,1.25))
	orbit_camera(Vector2(0,-10000))
	assert(is_equal_approx(pitch,-0.15))
	for i in range(100): zoom_camera(-1)
	assert(is_equal_approx(zoom_target,3.0))
	for i in range(100): zoom_camera(1)
	assert(is_equal_approx(zoom_target,28.0))
	build_mode = true
	zoom_camera(-1)
	assert(build_zoom < 32 and is_equal_approx(zoom_target,28.0))
	build_mode = false
	pitch = 0.36
	yaw = 0.0
	zoom_target = 12.0
	var obstacle = box(player.position+Vector3(0,2.4,3),Vector3(6,6,1),Color.GRAY,true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	update_camera(1.0)
	assert(camera.position.distance_to(player.position+Vector3(0,1.45,0)) < 8.0)
	obstacle.queue_free()
	var initial = timber
	assert(add_block(Vector3(4,0.7,0),"Stone"))
	assert(timber == initial-4)
	ask_question("Regulation")
	check_answer(current_q.a[1])
	assert(not answered)
	check_answer(current_q.a[0])
	assert(timber == initial+4)
	var before = coins
	ask_question("Times tables")
	check_answer(current_q.a[0])
	assert(coins == before+10)
	close_panel()
	start_wave()
	assert(phase == "WAVE")
	end_wave()
	assert(coins == before+35)
	assert(round_no >= 2)
	save_game()
	assert(FileAccess.file_exists(save_path))
	var stored = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	assert(int(stored.coins) == coins)
	var saved_count = blocks.filter(func(b): return absf(b.node.position.x)<5).size()
	assert(stored.blocks.size() == saved_count)
	var previous = coins
	start_wave()
	survived = false
	end_wave()
	assert(coins == previous + 5)
	var clock = remaining
	show_pause()
	_physics_process(1.0)
	assert(remaining == clock)
	close_panel()
	print("SMOKE PASS: orbit yaw/pitch, zoom clamps, separate build zoom, camera collision, building costs, retries, learning rewards, tables rewards, survival rewards, round transition, save")
	DirAccess.remove_absolute(save_path)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()

func capture_preview():
	close_panel()
	if "--capture-wave" in OS.get_cmdline_user_args():
		start_wave()
		remaining = 8.5
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../Tidewise-preview.png")

func update_camera(delta = 0.016):
	var focus = player.position + Vector3(0,1.45,0)
	var orbit_pitch = pitch
	var desired_distance = zoom_target
	if build_mode or overview:
		focus = Vector3(0,1.8,-3)
		orbit_pitch = clampf(pitch+0.35,0.35,1.3)
		desired_distance = build_zoom
	camera_distance = lerpf(camera_distance,desired_distance,minf(1.0,delta*12))
	var offset = Vector3(0,sin(orbit_pitch),cos(orbit_pitch)).rotated(Vector3.UP,yaw)*camera_distance
	var desired_position = focus+offset
	# Keep the view outside walls instead of clipping through a house.
	var query = PhysicsRayQueryParameters3D.create(focus,desired_position)
	query.exclude = [player.get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		desired_position = hit.position + hit.normal*0.25
	if desired_position.distance_to(focus) < 0.3:
		desired_position = focus+offset.normalized()*0.3
	camera.position = desired_position
	camera.look_at(focus)
	camera.fov = 65 if not (build_mode or overview) else 52

func responsive_ui():
	var width = get_viewport().get_visible_rect().size.x
	if width == last_ui_width: return
	last_ui_width = width
	top_brand.visible = width > 1000
	hud.add_theme_font_size_override("font_size",16 if width < 800 else 19)
	timer_label.add_theme_font_size_override("font_size",16 if width < 800 else 20)
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.custom_minimum_size.x = width-60
	notice.size.x = width-60
	bottom_panel.offset_top = -220 if width < 800 else -170 if width < 1100 else -136
	panel.custom_minimum_size.x = minf(640,width-40)
	for child in content.get_children():
		if child is Label or child is Button:
			child.custom_minimum_size.x = minf(600,width-80)
			if child is Label: child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func surface_material(kind: String) -> ShaderMaterial:
	if cached_materials.has(kind): return cached_materials[kind]
	var m = ShaderMaterial.new()
	m.shader = load("res://scripts/surface.gdshader")
	var colors = {"Timber":Color("ba8959"),"Stone":Color("8da1ab"),"Roof":Color("b85546"),"Sand":Color("e8ce98"),"Grass":Color("64a25a")}
	m.set_shader_parameter("base_color",colors[kind].srgb_to_linear())
	m.set_shader_parameter("surface_kind",["Timber","Stone","Roof","Sand","Grass"].find(kind))
	cached_materials[kind] = m
	return m

func make_palm(pos: Vector3):
	var palm = Node3D.new()
	add_child(palm)
	palm.position = pos
	var trunk = MeshInstance3D.new()
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.35
	trunk_mesh.height = 4.4
	trunk_mesh.radial_segments = 10
	trunk.mesh = trunk_mesh
	trunk.material_override = material(Color("94704f"))
	trunk.position = Vector3(0.2,2.2,0)
	trunk.rotation.z = -0.1
	palm.add_child(trunk)
	for i in range(8):
		var leaf = MeshInstance3D.new()
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(6):
			var t = j/6.0
			var t2 = (j+1)/6.0
			var a = Vector3(-sin(t*PI)*0.55, sin(t*PI)*0.3-t*t*1.3,t*3.0)
			var b = Vector3(sin(t*PI)*0.55,a.y,a.z)
			var c = Vector3(-sin(t2*PI)*0.55,sin(t2*PI)*0.3-t2*t2*1.3,t2*3.0)
			var d = Vector3(sin(t2*PI)*0.55,c.y,c.z)
			for v in [a,c,b,b,c,d]: st.add_vertex(v)
		st.generate_normals()
		leaf.mesh = st.commit()
		var lm = material(Color("3a805b") if i%2 == 0 else Color("59975f"))
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaf.material_override = lm
		leaf.position = Vector3(0.4,4.35,0)
		leaf.rotation.y = i*TAU/8
		palm.add_child(leaf)
	for i in range(3): sphere(Vector3(0.2+i*0.15,4.0,0.2),0.16,Color("6d5139"),palm)

func decorate_island():
	# Basalt coastal rocks and a stepped distant coastline frame the arena.
	for i in range(24):
		var side = -1 if i%2 == 0 else 1
		var rock = sphere(Vector3(side*(20.5+float(i%3)),0.2,-22+i*1.9),0.8,Color("778d8b"))
		rock.scale = Vector3(1.1,0.65+(i%3)*0.25,1.3)
	for x in [-42,37]:
		var hill = sphere(Vector3(x,-1,-64),12,Color("6c9485"))
		hill.scale = Vector3(1.6,0.55,1)
	for x in [-5.2,5.2]:
		box(Vector3(x,1.1,3.2),Vector3(0.12,2.2,0.12),Color("61716b"))
		box(Vector3(x,2.3,3.2),Vector3(0.5,0.55,0.5),Color("efd6a3"))
		box(Vector3(x,2.65,3.2),Vector3(0.65,0.12,0.65),Color("596e6b"))
	# Beach boardwalk with visible planks.
	for i in range(18):
		box(Vector3(-17+i*2,0.17,3),Vector3(1.92,0.1,1.8),Color("bcaa88"))
	# A small pennant helps you find the player's plot from any camera angle.
	box(Vector3(4.5,2,-8),Vector3(0.12,4,0.12),Color("e6e8df"))
	box(Vector3(3.7,3.5,-8),Vector3(1.5,0.8,0.06),Color("389e9c"))
