extends Node3D

const SAVE_PATH = "user://hotel.json"
const ROOM_COUNT = 4
const ROOM_X = [-7.5, -2.5, 2.5, 7.5]
const COST = [0, 90, 180, 320]
var cash: int = 0
var unlocked: int = 1
var staff: bool = false
var served: int = 0
var rooms: Array = []
var guests: Array = []
var player: Node3D
var player_limbs: Array = []
var actor_serial: int = 0
var camera: Camera3D
var cash_label: Label
var info_label: Label
var status_label: Label
var room_labels: Array = []
var upgrade_label: Label3D
var staff_label: Label3D
var hud: Control
var joystick: Control
var knob: Control
var stick := Vector2.ZERO
var finger: int = -1
var stick_origin := Vector2.ZERO
var spawn_timer: float = 0.0
var save_timer: float = 0.0
var action_timer: float = 0.0
var action_id: String = ""
var staff_timer: float = 0.0
var clock: float = 0.0

func _ready() -> void:
	load_game()
	build_world()
	build_hud()
	update_hud()
	spawn_guest()
	spawn_guest()

func material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.88
	return m

func box(parent: Node3D, p: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	n.mesh = mesh
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n

func ball(parent: Node3D, p: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	n.mesh = mesh
	n.scale = s
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n

func sign_at(parent: Node3D, p: Vector3, msg: String, tint: Color = Color.WHITE) -> Label3D:
	var n := Label3D.new()
	n.text = msg
	n.font_size = 40
	n.pixel_size = 0.012
	n.outline_size = 9
	n.modulate = tint
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.no_depth_test = true
	parent.add_child(n)
	n.position = p
	return n

func actor(c: Color) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var names := ["character-male-c","character-female-c","character-male-e","character-female-f"]
	var model_name: String = names[actor_serial % names.size()]
	actor_serial += 1
	var asset_path := "res://assets/downloaded/" + model_name + ".glb"
	if ResourceLoader.exists(asset_path):
		var scene = load(asset_path)
		if scene is PackedScene:
			var model: Node3D = scene.instantiate()
			root.add_child(model)
			model.scale = Vector3.ONE * 1.4
			var animation_nodes := model.find_children("*", "AnimationPlayer", true, false)
			if not animation_nodes.is_empty():
				return {"node":root,"limbs":[animation_nodes[0]]}
			return {"node":root,"limbs":[]}
	# Emergency fallback for local editing only.
	ball(root, Vector3(0,1.14,0), Vector3(0.54,0.56,0.54), Color("#efb88e"))
	ball(root, Vector3(0,1.36,-0.035), Vector3(0.55,0.28,0.55), Color("#46342e"))
	box(root, Vector3(0,0.73,0), Vector3(0.49,0.5,0.34), c)
	var limbs: Array = []
	for side in [-1,1]:
		var arm := Node3D.new()
		root.add_child(arm)
		arm.position = Vector3(side*0.31,0.88,0)
		box(arm, Vector3(0,-0.18,0), Vector3(0.16,0.38,0.17), c)
		ball(arm, Vector3(0,-0.39,0), Vector3(0.17,0.17,0.17), Color("#efb88e"))
		var leg := Node3D.new()
		root.add_child(leg)
		leg.position = Vector3(side*0.13,0.48,0)
		box(leg, Vector3(0,-0.18,0), Vector3(0.19,0.36,0.20), Color("#29384c"))
		box(leg, Vector3(0,-0.39,0.055), Vector3(0.21,0.14,0.30), Color("#24303a"))
		limbs.append(arm)
		limbs.append(leg)
	return {"node":root,"limbs":limbs}

func animate(limbs: Array, speed: float, phase: float) -> void:
	if limbs.size() == 1 and limbs[0] is AnimationPlayer:
		var ap: AnimationPlayer = limbs[0]
		var desired := "walk" if speed > 0.06 else "idle"
		var selected := ""
		for clip in ap.get_animation_list():
			var clip_name := String(clip).to_lower()
			if desired in clip_name and "back" not in clip_name and "left" not in clip_name and "right" not in clip_name:
				selected = String(clip)
				break
		if selected != "" and (ap.current_animation != selected or not ap.is_playing()):
			ap.get_animation(selected).loop_mode = Animation.LOOP_LINEAR
			ap.play(selected, 0.15)
		return
	for i in range(limbs.size()):
		var direction: float = 1.0 if i == 0 or i == 3 else -1.0
		limbs[i].rotation.x = sin(phase*9.0)*0.52*speed*direction

func build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#c5e3e8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#f4f6ff")
	e.ambient_light_energy = 0.8
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-25,0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,24,22)
	camera.look_at(Vector3(0,0,0))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 26
	camera.current = true
	box(self, Vector3(0,-0.32,0), Vector3(22,0.6,16), Color("#36566c"))
	box(self, Vector3(0,-0.04,0), Vector3(21,0.16,15), Color("#e4d5bc"))
	for x in range(-10,11,2):
		for z in range(-1,8,2):
			if (x+z)%4 == 1:
				box(self, Vector3(x,0.055,z), Vector3(1.96,0.02,1.96), Color("#d5c6ad"))
	box(self, Vector3(0,0.48,-7.35), Vector3(21,1,0.23), Color("#55798b"))
	for i in range(ROOM_COUNT):
		build_room(i)
	box(self, Vector3(-8,0.5,3.1), Vector3(2.5,1,0.9), Color("#496b7d"))
	box(self, Vector3(-8,1.04,3.1), Vector3(2.65,0.12,1.06), Color("#f7d88b"))
	box(self, Vector3(-8.7,1.2,3.1), Vector3(0.35,0.22,0.26), Color("#273644"))
	sign_at(self,Vector3(-8,2.0,3.1),"RESEPSİYON")
	zone(Vector3(-8,0,1.6),Color("#5caea1"))
	zone(Vector3(8.4,0,3.3),Color("#5996d5"))
	upgrade_label = sign_at(self,Vector3(8.4,1.2,3.3),"ODA AÇ")
	zone(Vector3(8.4,0,6.0),Color("#9e83bf"))
	staff_label = sign_at(self,Vector3(8.4,1.2,6),"PERSONEL")
	sign_at(self,Vector3(-8,0.8,6.8),"GİRİŞ")
	for p in [Vector3(-10,0,6),Vector3(10,0,6),Vector3(-10,0,0),Vector3(10,0,0)]:
		box(self,p+Vector3(0,0.28,0),Vector3(0.65,0.55,0.65),Color("#a46e50"))
		ball(self,p+Vector3(0,0.9,0),Vector3(0.9,1.2,0.9),Color("#51916a"))
	var a := actor(Color("#317cc5"))
	player = a.node
	player_limbs = a.limbs
	player.position = Vector3(-4,0,2)
	if staff:
		make_staff()

func zone(p: Vector3,c: Color) -> void:
	box(self,p+Vector3(0,0.065,0),Vector3(2.05,0.04,1.5),c)

func external_prop(parent: Node3D,p: Vector3, asset: String, factor: float) -> bool:
	var path := "res://assets/downloaded/" + asset + ".glb"
	if not ResourceLoader.exists(path):
		return false
	var res = load(path)
	if res is PackedScene:
		var model: Node3D = res.instantiate()
		parent.add_child(model)
		model.position = p
		model.scale = Vector3.ONE*factor
		return true
	return false

func build_room(i: int) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position.x = ROOM_X[i]
	var tint := Color("#adcfd1") if i%2 == 0 else Color("#d4c6e5")
	box(root,Vector3(0,0.065,-4.1),Vector3(4.75,0.05,6.0),tint)
	box(root,Vector3(-2.43,0.48,-4.15),Vector3(0.13,1.0,6.0),Color("#668594"))
	box(root,Vector3(2.43,0.48,-4.15),Vector3(0.13,1.0,6.0),Color("#668594"))
	box(root,Vector3(-1.77,0.48,-1.1),Vector3(1.35,1,0.15),Color("#668594"))
	box(root,Vector3(1.77,0.48,-1.1),Vector3(1.35,1,0.15),Color("#668594"))
	var furnishings := Node3D.new()
	root.add_child(furnishings)
	if not external_prop(furnishings,Vector3(-0.85,0.1,-5.2),"bed",1.25):
		box(furnishings,Vector3(-0.8,0.3,-5.15),Vector3(1.6,0.45,2.45),Color("#a87c55"))
		box(furnishings,Vector3(-0.8,0.57,-5.15),Vector3(1.52,0.23,2.30),Color("#faf6ec"))
		box(furnishings,Vector3(-0.8,0.72,-4.75),Vector3(1.53,0.10,1.50),Color("#438aa8"))
		box(furnishings,Vector3(-0.8,0.76,-6.0),Vector3(1.28,0.23,0.42),Color("#ffffff"))
		box(furnishings,Vector3(-0.8,0.64,-6.35),Vector3(1.65,0.8,0.12),Color("#916044"))
	if not external_prop(furnishings,Vector3(1.55,0.1,-5.9),"cabinet",1.15):
		box(furnishings,Vector3(1.55,0.45,-5.9),Vector3(0.95,0.9,1.1),Color("#b88f6c"))
	external_prop(furnishings,Vector3(1.55,0.95,-5.9),"lamp",0.8)
	external_prop(furnishings,Vector3(1.45,0.1,-3.65),"chair",1.0)
	zone(Vector3(ROOM_X[i],0,-2.2),Color("#f2e2a5"))
	var label := sign_at(root,Vector3(0,1.5,-2.0),"")
	room_labels.append(label)
	rooms.append({"state":"ready","timer":0.0,"furniture":furnishings})
	furnishings.visible = i < unlocked

func make_staff() -> void:
	var a := actor(Color("#9663bc"))
	a.node.position = Vector3(5.6,0,2.5)
	sign_at(a.node,Vector3(0,1.8,0),"PERSONEL")

func spawn_guest() -> void:
	if guests.size() >= 7:
		return
	var colors := [Color("#cc695a"),Color("#668e62"),Color("#e5ab53"),Color("#856bba")]
	var a := actor(colors[randi()%colors.size()])
	a.node.position = Vector3(-8,0,7)
	guests.append({"node":a.node,"limbs":a.limbs,"state":"queue","room":-1})

func walk(a: Node3D, dest: Vector3, limbs: Array, dt: float) -> bool:
	var diff := dest-a.position
	if diff.length() < 0.1:
		animate(limbs,0,clock)
		return true
	var step := minf(diff.length(),3.1*dt)
	a.position += diff.normalized()*step
	a.rotation.y = atan2(diff.x,diff.z)
	animate(limbs,1,clock)
	return false

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cash_label = ui_label(Vector2(20,12),32)
	status_label = ui_label(Vector2(20,52),18)
	info_label = ui_label(Vector2(20,88),19)
	info_label.text = "Müşterileri karşıla, odaları temizle, otelini büyüt."
	joystick = Panel.new()
	joystick.size = Vector2(116,116)
	joystick.position = Vector2(32,390)
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer := StyleBoxFlat.new()
	outer.bg_color = Color(0.08,0.17,0.25,0.35)
	outer.set_corner_radius_all(58)
	joystick.add_theme_stylebox_override("panel",outer)
	hud.add_child(joystick)
	knob = Panel.new()
	knob.size = Vector2(48,48)
	knob.position = Vector2(34,34)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := StyleBoxFlat.new()
	inner.bg_color = Color(0.9,0.95,1,0.72)
	inner.set_corner_radius_all(24)
	knob.add_theme_stylebox_override("panel",inner)
	joystick.add_child(knob)

func ui_label(p: Vector2,s: int) -> Label:
	var l := Label.new()
	l.position = p
	l.add_theme_font_size_override("font_size",s)
	l.add_theme_color_override("font_color",Color("#ffffff"))
	l.add_theme_color_override("font_outline_color",Color("#203348"))
	l.add_theme_constant_override("outline_size",7)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)
	return l

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.y > get_viewport().get_visible_rect().size.y*0.58 and event.position.x < get_viewport().get_visible_rect().size.x*0.65:
			finger = event.index
			stick_origin = event.position
			joystick.position = stick_origin - Vector2(58,58)
		elif not event.pressed and event.index == finger:
			finger = -1
			stick = Vector2.ZERO
			knob.position = Vector2(34,34)
	elif event is InputEventScreenDrag and event.index == finger:
		stick = ((event.position-stick_origin)/48.0).limit_length(1.0)
		knob.position = Vector2(34,34)+stick*37.0

func _process(dt: float) -> void:
	clock += dt
	var direction := stick
	if finger == -1:
		direction = Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"))).limit_length(1.0)
	if direction.length() > 0.06:
		player.position += Vector3(direction.x,0,direction.y)*5.7*dt
		player.position.x = clampf(player.position.x,-9.8,9.8)
		player.position.z = clampf(player.position.z,-6.9,6.9)
		player.rotation.y = atan2(direction.x,direction.y)
	animate(player_limbs,direction.length(),clock)
	spawn_timer += dt
	if spawn_timer >= 7:
		spawn_timer = 0
		spawn_guest()
	var queue_idx := 0
	for g in guests.duplicate():
		if g.state == "queue":
			walk(g.node,Vector3(-8,0,minf(6.9,4.25+queue_idx*0.7)),g.limbs,dt)
			queue_idx += 1
		elif g.state == "enter":
			if walk(g.node,Vector3(ROOM_X[g.room],0,-3.5),g.limbs,dt):
				g.state = "stay"
				g.node.visible = false
				rooms[g.room].state = "occupied"
				rooms[g.room].timer = 10.0
		elif g.state == "leave":
			if walk(g.node,Vector3(-8,0,7.0),g.limbs,dt):
				g.node.queue_free()
				guests.erase(g)
	for i in range(unlocked):
		if rooms[i].state == "occupied":
			rooms[i].timer -= dt
			if rooms[i].timer <= 0:
				rooms[i].state = "dirty"
				for g in guests:
					if g.room == i and g.state == "stay":
						g.state = "leave"
						g.node.visible = true
						break
	var target := ""
	var hint := "Sol alt joystick ile yürü. İşlem alanında bekle."
	if near(Vector3(-8,0,1.6),1.5):
		target = "desk"
		hint = "Müşteri kaydı yapılıyor..."
	for i in range(unlocked):
		if rooms[i].state == "dirty" and near(Vector3(ROOM_X[i],0,-2.2),1.4):
			target = "clean"+str(i)
			hint = "Oda temizleniyor..."
	if near(Vector3(8.4,0,3.3),1.4):
		target = "upgrade"
		hint = "Yeni oda satın al"
	if near(Vector3(8.4,0,6),1.4):
		target = "staff"
		hint = "Personel işe al"
	if target != action_id:
		action_id = target
		action_timer = 0.0
	if target != "":
		action_timer += dt
		if action_timer >= 1.5:
			action_timer = 0
			do_action(target)
		hint += "  %d%%" % int(action_timer/1.5*100)
	info_label.text = hint
	if staff:
		staff_timer += dt
		if staff_timer >= 5:
			staff_timer = 0
			var cleaned := false
			for i in range(unlocked):
				if rooms[i].state == "dirty":
					rooms[i].state = "ready"
					cleaned = true
					break
			if not cleaned:
				check_in()
	update_hud()
	save_timer += dt
	if save_timer >= 5:
		save_timer = 0
		save_game()

func near(p: Vector3,r: float) -> bool:
	return player.position.distance_to(p) < r

func check_in() -> void:
	var free := -1
	for i in range(unlocked):
		if rooms[i].state == "ready":
			free = i
			break
	if free < 0:
		return
	for g in guests:
		if g.state == "queue":
			g.state = "enter"
			g.room = free
			rooms[free].state = "reserved"
			cash += 35 + free*5
			served += 1
			save_game()
			return

func do_action(id: String) -> void:
	if id == "desk":
		check_in()
	elif id.begins_with("clean"):
		var i := int(id.substr(5))
		if rooms[i].state == "dirty":
			rooms[i].state = "ready"
	elif id == "upgrade" and unlocked < ROOM_COUNT:
		var price: int = COST[unlocked]
		if cash >= price:
			cash -= price
			rooms[unlocked].furniture.visible = true
			unlocked += 1
	elif id == "staff" and not staff and cash >= 150:
		cash -= 150
		staff = true
		make_staff()
	save_game()

func update_hud() -> void:
	cash_label.text = "$ %d" % cash
	status_label.text = "Oda %d/%d    Müşteri %d    Personel %d" % [unlocked,ROOM_COUNT,served,int(staff)]
	for i in range(ROOM_COUNT):
		var label: Label3D = room_labels[i]
		var msg := ""
		var color := Color.WHITE
		if i >= unlocked:
			msg = "KİLİTLİ"
			color = Color("#a9adb4")
		else:
			match rooms[i].state:
				"ready":
					msg = "HAZIR"
					color = Color("#a4ffba")
				"reserved":
					msg = "AYRILDI"
				"occupied":
					msg = "DOLU %ds" % ceili(rooms[i].timer)
					color = Color("#b8e3ff")
				"dirty":
					msg = "TEMİZLE"
					color = Color("#ffb570")
		label.text = "ODA %d • %s" % [i+1,msg]
		label.modulate = color
	upgrade_label.text = "ODA AÇ $%d" % COST[unlocked] if unlocked < ROOM_COUNT else "TÜM ODALAR AÇIK"
	staff_label.text = "PERSONEL AKTİF" if staff else "PERSONEL $150"

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"cash":cash,"unlocked":unlocked,"staff":staff,"served":served}))

func load_game() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH,FileAccess.READ)
		if f:
			var data = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				cash = maxi(0,int(data.get("cash",0)))
				unlocked = clampi(int(data.get("unlocked",1)),1,ROOM_COUNT)
				staff = bool(data.get("staff",false))
				served = maxi(0,int(data.get("served",0)))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
