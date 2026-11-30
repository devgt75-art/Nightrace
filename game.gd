extends Node2D

const SAVE := "user://race.cfg"
const CARS := [
	{"name": "آذرخش", "price": 0, "color": Color("00c2ff")},
	{"name": "شعله", "price": 250, "color": Color("ff2a4b")},
	{"name": "طلایی", "price": 600, "color": Color("ffb703")},
	{"name": "سایه", "price": 1200, "color": Color("8b2cff")},
]

var d := {"coins": 0, "unlocked": 1, "car": 0, "owned": [0], "nitro": 0, "shield": 0, "sound": true}
var snd := {}
var buttons: Array = []
var page := "menu"
var sc := Vector2(720, 1280)
var cam := Camera3D.new()
var player: Node3D
var movers: Array = []
var traffic: Array = []
var coins: Array = []
var level := 1
var lives := 1
var dist := 0.0
var gap := 0.0
var energy := 0.0
var boost := 0.0
var safe := 0.0
var shake := 0.0
var target_x := 0.0

func _ready() -> void:
	randomize()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		d.merge(cfg.get_value("g", "data", {}), true)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("070a1f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8090ff")
	env.fog_enabled = true
	env.fog_light_color = Color("2a1250")
	env.fog_density = 0.012
	env.glow_enabled = true
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	add_child(cam)
	build_city()
	set_car()
	add_sound("coin", samples(800, 1600, 0.15, 0.15, false))
	add_sound("crash", samples(0, 0, 0.5, 0.35, true))
	add_sound("boost", samples(150, 900, 0.8, 0.15, false))
	add_sound("engine", samples(55, 55, 1.0, 0.04, false, true), true)
	var music := PackedByteArray()
	for f in [110, 110, 165, 110, 131, 131, 196, 147]:
		music.append_array(samples(f, f, 0.22, 0.06, false))
	add_sound("music", music, true)
	play("music")

func mat(color: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func part(parent: Node, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	parent.add_child(m)
	return m

func box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	return part(parent, mesh, pos)

func disc(parent: Node, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.material = material
	return part(parent, mesh, pos)

func build_city() -> void:
	box(self, Vector3(60, 0.1, 240), Vector3(0, -0.2, -100), mat(Color("0b0d1a")))
	box(self, Vector3(8.4, 0.1, 240), Vector3(0, -0.1, -100), mat(Color("1b1e2b")))
	box(self, Vector3(0.15, 0.3, 240), Vector3(-4.2, 0.1, -100), mat(Color("ff2bd6"), true))
	box(self, Vector3(0.15, 0.3, 240), Vector3(4.2, 0.1, -100), mat(Color("00f0ff"), true))
	var neon := [mat(Color("ff2bd6"), true), mat(Color("00f0ff"), true), mat(Color("ffd166"), true)]
	var wall := mat(Color("151a38"))
	for i in 20:
		for x: float in [-1.2, 1.2]:
			movers.append(box(self, Vector3(0.12, 0.02, 3), Vector3(x, 0, -i * 10.0), mat(Color.WHITE, true)))
		for side: float in [-1.0, 1.0]:
			var h := randf_range(5.0, 18.0)
			var b := box(self, Vector3(4, h, 7), Vector3(side * randf_range(8.0, 11.0), h / 2, -i * 10.0), wall)
			var light: Material = neon.pick_random()
			for k in range(1, int(h / 2.2)):
				box(b, Vector3(4.06, 0.15, 7.06), Vector3(0, k * 2.2 - h / 2, 0), light)
			movers.append(b)

func make_car(color: Color) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	var paint := mat(color)
	paint.metallic = 0.5
	paint.roughness = 0.25
	box(car, Vector3(1.8, 0.45, 3.8), Vector3(0, 0.55, 0), paint)
	box(car, Vector3(1.5, 0.5, 1.7), Vector3(0, 1.0, 0.25), mat(Color("0a1226")))
	box(car, Vector3(1.4, 0.08, 1.0), Vector3(0, 1.28, 0.35), paint)
	box(car, Vector3(1.9, 0.1, 0.4), Vector3(0, 1.0, 1.75), paint)
	box(car, Vector3(1.9, 0.06, 3.4), Vector3(0, 0.28, 0), mat(color, true))
	for x: float in [-0.6, 0.6]:
		box(car, Vector3(0.4, 0.15, 0.1), Vector3(x, 0.6, -1.92), mat(Color.WHITE, true))
		box(car, Vector3(0.5, 0.12, 0.1), Vector3(x, 0.65, 1.92), mat(Color.RED, true))
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.25, 1.25]:
			var wheel := disc(car, 0.42, 0.35, Vector3(x, 0.42, z), mat(Color("050505")))
			wheel.rotation_degrees.z = 90
	return car

func set_car() -> void:
	if player:
		player.queue_free()
	player = make_car(CARS[d.car].color)

func samples(f0: float, f1: float, dur: float, vol: float, noise: bool, flat := false) -> PackedByteArray:
	var n := int(22050 * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		phase += lerpf(f0, f1, k) / 22050.0
		var v := randf_range(-1, 1) if noise else fmod(phase, 1.0) * 2.0 - 1.0
		var fade := 1.0 if flat else 1.0 - k
		data.encode_s16(i * 2, int(v * vol * fade * 32767))
	return data

func add_sound(key: String, data: PackedByteArray, loop := false) -> void:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 22050
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	snd[key] = p

func play(key: String) -> void:
	if d.sound:
		snd[key].play()

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("g", "data", d)
	cfg.save(SAVE)

func clear() -> void:
	for o in traffic:
		o.n.queue_free()
	for c in coins:
		c.queue_free()
	traffic.clear()
	coins.clear()

func goal() -> float:
	return 500.0 + level * 200.0

func start(n: int) -> void:
	clear()
	level = n
	page = "play"
	lives = 1 + d.shield
	dist = 0.0
	gap = 20.0
	energy = 0.5
	boost = 0.0
	safe = 1.0
	target_x = 0.0
	player.position = Vector3.ZERO
	player.rotation = Vector3.ZERO

func _input(e: InputEvent) -> void:
	if e is InputEventScreenDrag and page == "play":
		target_x = clampf(target_x + e.relative.x * 0.016, -2.8, 2.8)
	elif e is InputEventScreenTouch and e.pressed:
		for b in buttons:
			if b.r.has_point(e.position):
				tap(b.id)
				break

func tap(id: String) -> void:
	var n := int(id.substr(1))
	match id:
		"menu", "levels", "garage":
			clear()
			page = id
		"pause":
			page = id
		"resume":
			page = "play"
		"retry":
			start(level)
		"next":
			start(mini(level + 1, 10))
		"boost":
			if energy >= 1.0:
				energy = 0.0
				boost = 3.0
				play("boost")
		"sound":
			d.sound = not d.sound
			if d.sound:
				play("music")
			else:
				snd["music"].stop()
		"nitro", "shield":
			var price: int = 150 * (d[id] + 1)
			if d[id] < 3 and d.coins >= price:
				d.coins -= price
				d[id] += 1
				play("coin")
		_:
			if id.begins_with("L") and n <= d.unlocked:
				start(n)
			elif id.begins_with("C"):
				if not d.owned.has(n) and d.coins >= CARS[n].price:
					d.coins -= CARS[n].price
					d.owned.append(n)
				if d.owned.has(n):
					d.car = n
					set_car()
	save()

func scroll(move: float) -> void:
	for m: Node3D in movers:
		m.position.z += move
		if m.position.z > 15:
			m.position.z -= 200

func _process(delta: float) -> void:
	sc = get_viewport_rect().size
	shake = maxf(shake - delta * 2, 0)
	if page == "play":
		update(delta)
		if not snd["engine"].playing:
			play("engine")
		snd["engine"].pitch_scale = 1.8 if boost > 0 else 1.0 + level * 0.05
	else:
		snd["engine"].stop()
		if page in ["menu", "garage"]:
			scroll(6 * delta)
			player.rotation.y += delta * 0.8
	var showroom := page in ["menu", "garage"]
	cam.position = Vector3(player.position.x * 0.5 + randf_range(-shake, shake) * 0.3, 4.2, 8.2)
	cam.rotation_degrees.x = -28 if showroom else -10
	cam.fov = lerpf(cam.fov, 90.0 if boost > 0 and page == "play" else 75.0, delta * 5)
	queue_redraw()

func hit() -> void:
	shake = 1.0
	play("crash")
	Input.vibrate_handheld(200)

func update(delta: float) -> void:
	var speed := (26.0 + level * 2.5) * (1.7 if boost > 0 else 1.0)
	var move := speed * delta
	dist += move
	boost -= delta
	safe -= delta
	energy = minf(energy + delta * (0.04 + d.nitro * 0.02), 1.0)
	var old := player.position.x
	player.position.x = lerpf(old, target_x, minf(delta * (9.0 + d.car * 2), 1.0))
	player.rotation.y = clampf((old - player.position.x) * 1.5, -0.3, 0.3)
	scroll(move)
	gap -= move
	if gap <= 0 and dist < goal() - 60:
		var lane := randi() % 3
		var car := make_car(Color.from_hsv(randf(), 0.4, 0.6))
		car.position = Vector3((lane - 1) * 2.4, 0, -130)
		traffic.append({"n": car, "passed": false})
		if randf() < 0.5:
			var other := (lane + 1 + randi() % 2) % 3
			var c := disc(self, 0.45, 0.15, Vector3((other - 1) * 2.4, 0.9, -130), mat(Color("ffd23f"), true))
			c.rotation_degrees.x = 90
			coins.append(c)
		gap = maxf(30.0 - level * 1.6, 14.0)
	for i in range(traffic.size() - 1, -1, -1):
		var n: Node3D = traffic[i].n
		n.position.z += move * 0.8
		var dx := absf(n.position.x - player.position.x)
		var crashed := dx < 1.7 and absf(n.position.z) < 3.7 and (boost > 0 or safe <= 0)
		if crashed:
			hit()
			if boost <= 0:
				lives -= 1
				safe = 1.5
				if lives <= 0:
					page = "lose"
		elif not traffic[i].passed and n.position.z > 2:
			traffic[i].passed = true
			if dx < 2.6:
				energy = minf(energy + 0.15, 1.0)
		if crashed or n.position.z > 12:
			n.queue_free()
			traffic.remove_at(i)
	for i in range(coins.size() - 1, -1, -1):
		var c: Node3D = coins[i]
		c.position.z += move * 0.8
		c.rotation.y += delta * 5
		var taken := absf(c.position.x - player.position.x) < 1.4 and absf(c.position.z) < 2.5
		if taken:
			d.coins += 5
			play("coin")
		if taken or c.position.z > 12:
			c.queue_free()
			coins.remove_at(i)
	if page == "play" and dist >= goal():
		page = "win"
		d.coins += 50 * level
		d.unlocked = maxi(d.unlocked, mini(level + 1, 10))
	if page != "play":
		save()

func label(text: String, p: Vector2, size: int, color := Color.WHITE) -> void:
	var at := p + Vector2(-340, size * 0.35)
	draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 680, size, 8, Color.BLACK)
	draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 680, size, color)

func btn(id: String, text: String, y: float, color := Color("3a2bd4"), x := -1.0, w := 500.0) -> void:
	var r := Rect2(sc.x / 2 - w / 2 if x < 0 else x, y, w, 100)
	draw_rect(r, Color(color, 0.85))
	draw_rect(r, Color("00f0ff"), false, 3)
	label(text, r.get_center(), 30)
	buttons.append({"id": id, "r": r})

func _draw() -> void:
	buttons.clear()
	var mid := sc.x / 2
	if page == "menu":
		label("مسابقه‌ی شبانه", Vector2(mid, 150), 72, Color("00f0ff"))
		label("سکه: %d" % d.coins, Vector2(mid, 250), 36, Color.GOLD)
		btn("levels", "شروع مسابقه", 830, Color("d4145a"))
		btn("garage", "گاراژ", 960)
		btn("sound", "صدا: روشن" if d.sound else "صدا: خاموش", 1090)
	elif page == "levels":
		draw_rect(Rect2(Vector2.ZERO, sc), Color(0, 0, 0, 0.75))
		label("انتخاب مرحله", Vector2(mid, 110), 56)
		for i in 10:
			var open: bool = i < d.unlocked
			btn("L%d" % (i + 1), "مرحله %d" % (i + 1) if open else "قفل", 210 + (i / 2) * 140, Color("3a2bd4") if open else Color("333333"), mid - 290 + (i % 2) * 310, 270)
		btn("menu", "بازگشت", 1080)
	elif page == "garage":
		label("گاراژ", Vector2(mid, 90), 56)
		label("سکه: %d" % d.coins, Vector2(mid, 180), 36, Color.GOLD)
		for i in 4:
			var state: String = "%d سکه" % CARS[i].price
			if d.owned.has(i):
				state = "انتخاب شده" if d.car == i else "انتخاب"
			btn("C%d" % i, "%s: %s" % [CARS[i].name, state], 720 + (i / 2) * 115, CARS[i].color.darkened(0.6), mid - 310 + (i % 2) * 320, 300)
		for i in 2:
			var key: String = ["nitro", "shield"][i]
			var price: String = "کامل" if d[key] >= 3 else "%d سکه" % (150 * (d[key] + 1))
			btn(key, "%s %d/3 - %s" % [["شارژ نیترو", "سپر"][i], d[key], price], 950 + i * 115, Color("0f766e"), -1.0, 620)
		btn("menu", "بازگشت", 1180)
	else:
		label("مرحله %d   جان: %d   سکه: %d" % [level, lives, d.coins], Vector2(mid, 170), 32)
		draw_rect(Rect2(60, 210, sc.x - 120, 14), Color(1, 1, 1, 0.2))
		draw_rect(Rect2(60, 210, (sc.x - 120) * minf(dist / goal(), 1.0), 14), Color("00f0ff"))
		if page == "play":
			btn("pause", "II", 40, Color("222244"), sc.x - 120, 90)
			btn("boost", "نیترو %d٪" % int(energy * 100), sc.y - 140, Color("d4145a") if energy >= 1.0 else Color("333355"), sc.x - 250, 220)
			return
		draw_rect(Rect2(Vector2.ZERO, sc), Color(0, 0, 0, 0.7))
		var title: String = {"pause": "توقف", "win": "برنده شدی!", "lose": "تصادف کردی!"}[page]
		label(title, Vector2(mid, 450), 72, Color.GOLD)
		if page == "pause":
			btn("resume", "ادامه", 650)
		elif page == "win" and level < 10:
			btn("next", "مرحله بعد", 650)
		else:
			btn("retry", "دوباره", 650)
		btn("menu", "منو", 800)
