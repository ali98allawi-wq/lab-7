extends Node3D
# القصة: وصول اللاعب، لقاء رجل الظل، درس السياقة، وجولة المحلات. بعدها إرجاع السيارة من يشتري سيارته

const Man = preload("res://man.gd")
const GOLD := Color("ffc233")
const TXT := Color("f3f5f7")
const SUB := Color("a9b4c2")
const CAR := {"k": "sedan", "c": "15181b", "p": 1.0, "d": 0.55, "e": 0.92, "b": 1.0, "f": 0.7, "lent": true, "m": {"h": 0, "r": 3, "t": 3, "s": 0, "n": 0}}
const LINES := [
	["", "مدينة جديدة. وبجيبي عشرة آلاف دينار بس.", "sky", 4.6],
	["me", "لازم ألگه شغل اليوم. ما أعرف أحد هنا.", "walk", 4.4],
	["", "", "car", 8.6],
	["abu", "شكلك جديد على هاي المدينة.", "abu", 3.4],
	["me", "اليوم وصلت. وما عندي غير عشرة آلاف.", "me", 3.4],
	["abu", "اني رجل الظل. أحب الي يعتمد على نفسه.", "abu", 3.6],
	["abu", "تعرف تسوق؟ خذ مكاني وخلي أشوفك.", "two", 3.6],
	["me", "يلا، اصعد وياي.", "me", 2.6],
]
const TOUR := [
	["clothes", "روح لمحل الملابس", "أول طقم مجاني: فوگاني وتحتاني وحذاء وشفقة. اختارهم والبسهم."],
	["food", "كل شي بالمطعم", "الأكل يرجع دمك إذا وگعت أو تضاربت."],
	["gas", "عبّي بانزين", "التانكي يكفي 75 كم. إذا خلص توگف السيارة."],
	["wash", "اغسل السيارة", "السيارة النظيفة سعرها أحسن من تبيعها."],
	["fix", "مر على الفيتر حمودي", "الدعمات تتعب السيارة، وهنا تتصلح."],
	["cars", "شوف معارض الحبيبية", "من تجمع فلوس، سيارتك الأولى تشتريها من هنا."],
	["hotel", "شوف الفندق", "تأجر غرفة أسبوع أو تشتريها، وتزيد مواقف سياراتك."],
	["jobs", "روح لمكتب التوصيل", "من هنا تبدي تكسب. اختار أول طلب."],
	["work", "خلّص أول توصيلة", "وصّل الطلب لمكانه وخذ فلوسك."],
]
var game: Node = null
var on: String = ""
var cam_on: bool = false
var i: int = 0
var u: float = 0.0
var act: Man = null
var abu: Man = null
var auto: Node3D = null
var c0 := Vector3.ZERO
var cyaw: float = 0.0
var sub: Label = null
var who: Label = null
var guest: Node3D = null
var ls: int = -1
var held: float = 0.0
var from := Vector3.ZERO
var fast: float = 0.0
var note: PanelContainer = null
var note_k: String = ""
var seen: bool = false
var back_on: bool = false


func busy() -> bool:
	return on != ""


func abu_look() -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = {"b": "m3", "skin": "m2", "hair": "short02", "hc": "17120f", "brow": "eyebrow002", "eye": "brown", "beard": "", "must": false, "face": {}, "top": "male_casualsuit05_top", "topc": "2e3037", "bot": "male_casualsuit04_bot", "botc": "1d1f23", "shoes": "shoes04", "glass": "gl_black", "mask": "17191d"}
	l["g"] = "m"
	return l


func lent() -> Dictionary:
	for q in game.S["cars"]:
		if q.get("lent", false):
			return q
	return {}


# يبدي من آخر مكان وصله
func begin() -> void:
	match int(game.S["tale"]):
		0:
			var pg: RefCounted = game.ui.pg
			game.look()
			pg.wr = game.S["wear"].duplicate(true)
			pg.cart = []
			pg.shown = ""
			pg.cat = "face"
			pg.f_tab = "body"
			pg.f_first = func() -> void: _name()
			pg.wear()
		1:
			lesson()


func _name() -> void:
	var ui: Control = game.ui
	var v: VBoxContainer = ui.open("name", "شنو اسمك؟", "user", 600.0, GOLD, func() -> void: pass)
	var x: Node = ui.win.find_child("close", true, false)
	if x != null:
		x.visible = false
	var e := LineEdit.new()
	e.name = "nick"
	e.placeholder_text = "اكتب اسمك باللعبة"
	e.max_length = 14
	e.text = str(game.S["name"])
	e.custom_minimum_size.y = 66
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 28)
	v.add_child(e)
	ui.lab(v, "يطلع فوگ راسك وبالدردشة. تگدر تغيره من الإعدادات", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	ui.btn(v, "يلا", func() -> void:
		var n: String = game.Online.clean(e.text, 14)
		if n.length() < 2:
			ui.toast("اكتب اسم من حرفين أو أكثر", true)
			return
		game.S["name"] = n
		game.save()
		ui.dark("", cut), GOLD, Color("0e1217"), "check", 66.0, 26).name = "ok"


# ============ المشهد ============

func _w(x: float, z: float) -> Vector3:
	# x: للرصيف، z: لگدام السيارة
	var f := Vector3(sin(cyaw), 0, cos(cyaw))
	var o := Vector3(-cos(cyaw), 0, sin(cyaw))
	return c0 + f * z + o * x


# نختار مكان بالرصيف ما بي شجرة ولا عمود، حتى المشهد يبين كامل
func _clear_spot() -> void:
	var f := Vector3(sin(cyaw), 0, cos(cyaw))
	var a: Vector3 = c0
	var best: float = -1.0
	var to: Vector3 = c0
	for k in [0.0, 5.0, -5.0, 10.0, -10.0, 15.0, -15.0, 20.0, -20.0]:
		var r: Array = game.nav.curb(a + f * k)
		if absf(angle_difference(r[1], cyaw)) > 0.05 or absf(r[0].y - a.y) > 0.3:
			continue
		c0 = r[0]
		var m := Vector2(_w(2.4, 2.6).x, _w(2.4, 2.6).z)
		var near: float = 99.0
		for q in game.world.J["trees"]:
			near = minf(near, m.distance_to(Vector2(q[1], q[2])))
		for q in game.world.J["lamps"]:
			near = minf(near, m.distance_to(Vector2(q[0], q[1])))
		if near > best + 0.3:
			best = near
			to = r[0]
		if near > 6.0:
			break
	c0 = to


func _actor(l: Dictionary) -> Man:
	var m := Man.new()
	m.lite = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	m.sync = false
	m.setup(l, 0)
	m.ready_up()
	return m


func _put(m: Man, x: float, z: float, to: Vector3) -> void:
	var p: Vector3 = _w(x, z)
	var h: Dictionary = game.me._ray(p + Vector3(0, 3, 0), p - Vector3(0, 3, 0), 1)
	p.y = h["position"].y if not h.is_empty() else c0.y
	m.global_position = p
	var d: Vector3 = to - p
	m.yaw = atan2(d.x, d.z)
	m.rotation.y = m.yaw


func cut() -> void:
	on = "cut"
	cam_on = true
	i = 0
	u = 0.0
	var c: Array = game.free_curb(game.home())
	c0 = c[0]
	cyaw = c[1]
	_clear_spot()
	game.world.hour = 17.3
	game.me.visible = false
	act = _actor(game.look())
	abu = _actor(abu_look())
	abu.visible = false
	auto = game.cars.make_player({"k": CAR["k"], "c": CAR["c"], "e": 0.92, "b": 1.0, "p": 1.0, "d": 0.7, "f": 0.0, "m": CAR["m"]}, abu_look(), 0)
	add_child(auto)
	auto.visible = false
	# الشاشة: شريطين سود، كلام، وتخطي
	var ui: Control = game.ui
	var w: Control = ui.gate._win("cut")
	for z in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if z == 0 else 1.0
		b.anchor_bottom = b.anchor_top
		b.offset_top = 0.0 if z == 0 else -112.0
		b.offset_bottom = 78.0 if z == 0 else 0.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(b)
	var t := Button.new()
	t.name = "next"
	t.flat = true
	t.focus_mode = Control.FOCUS_NONE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for z in ["normal", "hover", "pressed"]:
		t.add_theme_stylebox_override(z, StyleBoxEmpty.new())
	t.pressed.connect(func() -> void:
		if u > 0.7:
			_line(i + 1))
	w.add_child(t)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(ui.gate._at(v, 0.5, 1, Rect2(-520, -108, 1040, 104)))
	who = ui.lab(v, "", 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	sub = ui.lab(v, "", 29, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var s: Button = ui.gate._at(ui.gate._glass(w, func() -> void: ui.dark("", lesson)), 0, 0, Rect2(34, 12, 150, 54))
	s.name = "skip"
	ui.lab(ui.gate._row(s), "تخطي", 22)
	_line(0)


func _line(n: int) -> void:
	if on != "cut":
		return
	i = n
	u = 0.0
	if i >= LINES.size():
		i = LINES.size() - 1
		u = -99.0
		game.ui.dark("", lesson)
		return
	var l: Array = LINES[i]
	who.text = {"me": str(game.S["name"]), "abu": "رجل الظل"}.get(l[0], "")
	who.visible = l[0] != ""
	sub.text = l[1]
	match str(l[2]):
		"car":
			auto.visible = true
			auto.global_transform = Transform3D(Basis(Vector3.UP, cyaw), _w(0.0, -60.0))
			ev = 0
			zc = -60.0
		"abu", "me", "two":
			auto.visible = true
			if act.mode != "walk":
				act.reset()
			game.snd.level("engine", 0.0)
			auto.global_transform = Transform3D(Basis(Vector3.UP, cyaw), c0)
			auto.get_meta("hull").rotation.x = 0.0
			auto.get_meta("driver").visible = false
			game.cars.roll(auto, 0.0, 0.0, 0.0, true)
			abu.visible = true
			_put(act, 2.9, 0.9, _w(2.2, -0.35))
			_put(abu, 1.75, -0.65, act.global_position)
			act.yaw = atan2(abu.global_position.x - act.global_position.x, abu.global_position.z - act.global_position.z)
			act.rotation.y = act.yaw
			act.state("stop")
			abu.state("stop")
			if l[2] == "two" and i == 6:
				abu.act("shake1") if false else abu.state("stop")


func camera(dt: float) -> void:
	if on != "cut":
		return
	u += dt
	var l: Array = LINES[i]
	var cam: Camera3D = game.cam
	var k: float = clampf(u / float(l[3]), 0.0, 1.0)
	var e: float = k * k * (3.0 - 2.0 * k)
	var up := Vector3.UP
	match str(l[2]):
		"sky":
			var a: Vector3 = _w(-16.0, -78.0) + up * 58.0
			var b: Vector3 = _w(-4.0, -30.0) + up * 9.0
			cam.fov = 50.0
			act.visible = true
			_walk(-10.0 + u * 0.3)
			cam.look_at_from_position(a.lerp(b, e), _w(2.0, 12.0) + up * lerpf(14.0, 2.0, e))
		"walk":
			_walk(-8.0 + u * 1.35)
			var p: Vector3 = act.global_position
			cam.fov = 40.0
			cam.look_at_from_position(p + (_w(0.9, 3.0 - 0.5 * e) - c0) + up * 1.35, p + up * 1.38)
		"car":
			_rush(dt)
		"abu":
			var h: Vector3 = abu.global_position + up * 1.56
			var d: Vector3 = (act.global_position - abu.global_position).normalized()
			var r: Vector3 = d.cross(up)
			cam.fov = 33.0
			cam.look_at_from_position(h + d * (1.75 - 0.18 * e) + r * 0.62, h + r * 0.10 - up * 0.04)
		"me":
			var h2: Vector3 = act.global_position + up * (1.55 if act.g == "m" else 1.45)
			var d2: Vector3 = (abu.global_position - act.global_position).normalized()
			var r2: Vector3 = d2.cross(up)
			cam.fov = 33.0
			cam.look_at_from_position(h2 + d2 * (1.70 - 0.15 * e) - r2 * 0.62, h2 - r2 * 0.10 - up * 0.04)
		_:
			cam.fov = 40.0
			cam.look_at_from_position(_w(5.6 - 0.5 * e, 2.9) + up * 1.5, _w(1.7, -0.1) + up * 1.05)
	if u > float(l[3]):
		_line(i + 1)


var spin: float = 0.0
# مشهد الوصول: شنو صار لحد هسه، ومكان السيارة على الشارع
var ev: int = 0
var zc: float = 0.0
var lay: Array = []
const V0 := 25.0
const T0 := 1.55
const T1 := 1.60


# رجل الظل يجي مسرع، يدوس بريك، ويوگف يم اللاعب بالضبط. اللاعب يلتفت وينصدم ويوگع ويگوم
func _rush(dt: float) -> void:
	var cam: Camera3D = game.cam
	var up := Vector3.UP
	var stop: float = V0 * T1 / 2.0
	var v: float = V0
	if u < T0:
		zc = -stop - V0 * (T0 - u)
	else:
		var q: float = clampf((u - T0) / T1, 0.0, 1.0)
		zc = -stop + stop * (1.0 - pow(1.0 - q, 2.0))
		v = V0 * (1.0 - q)
	var br: bool = u >= T0 and v > 0.05
	auto.global_transform = Transform3D(Basis(up, cyaw), _w(0.0, zc))
	# التايرات تقفل بالبريك وما تدور، ومقدمة السيارة تنزل
	spin = fposmod(spin + (0.0 if br else v) * dt / 0.36, TAU)
	game.cars.roll(auto, spin, 0.0, v, true)
	game.cars.lights(auto, 2.0, 1.0 if br or v < 0.05 else 0.0)
	var hull: Node3D = auto.get_meta("hull")
	hull.rotation.x = lerpf(hull.rotation.x, 0.035 if br else 0.0, 1.0 - exp(-dt * (9.0 if br else 5.0)))
	game.snd.level("engine", 0.0 if v < 0.05 else (0.75 if not br else 0.3), 1.9 if not br else 0.9)
	if br:
		for x in [0.78, -0.78]:
			for z in [1.45, -1.40]:
				var p: Vector3 = _w(x, zc + z) + up * 0.02
				if z < 0.0:
					for h in 1:
						game.sm_t = -1.0
						game._puff(p + Vector3(randf_range(-0.2, 0.2), 0.05 * h, randf_range(-0.3, 0.3)), auto.global_basis.z * v * 0.6, 15.0)
				var k: int = (0 if x > 0.0 else 1) + (0 if z > 0.0 else 2)
				while lay.size() < 4:
					lay.append(Vector3.INF)
				if lay[k] != Vector3.INF and p.distance_to(lay[k]) < 3.0:
					game.lay_mark(lay[k], p, 0.75)
				lay[k] = p
	else:
		lay = []
	# الأحداث
	if ev == 0 and u > 0.05:
		ev = 1
		game.snd.level("engine", 1.0, 1.9)
	if ev == 1 and u >= T0:
		ev = 2
		game.snd.hit("skid1", 1.0, 1.3)
	if ev == 2 and u >= T0 + 0.95:
		ev = 3
		act.vel = 0.0
		act.ouch(act.global_position - auto.global_position, 1.0)
	if ev == 3 and u >= T0 + 1.30:
		ev = 4
		var d: Vector3 = _w(1.0, 0.55) - c0
		act.knock(d.normalized() * 1.2)
		game.snd.hit("land", 0.9, 0.9)
	if ev < 2:
		_walk(-0.4 + u * 1.35)
	elif ev < 4:
		if ev == 2:
			act.vel = move_toward(act.vel, 0.0, dt * 6.0)
			act.state("stop")
		var to: Vector3 = auto.global_position - act.global_position
		act.yaw = lerp_angle(act.yaw, atan2(to.x, to.z), 1.0 - exp(-dt * 9.0))
		act.rotation.y = act.yaw
	elif act.mode == "rag":
		act._rag_step()
	elif act.mode == "fall":
		act._fall_step(dt)
	else:
		# گام: يباوع على السيارة
		var to2: Vector3 = auto.global_position - act.global_position
		act.yaw = lerp_angle(act.yaw, atan2(to2.x, to2.z), 1.0 - exp(-dt * 5.0))
		act.rotation.y = act.yaw
		act.state("stop")
	# الكاميرا: گدام اللاعب والسيارة جاية من وراه، بعدها جانب البريك، بعدها الوگعة
	if u < T0 + 0.25:
		cam.fov = 38.0
		var p: Vector3 = act.global_position
		cam.look_at_from_position(_w(1.1, 6.6) + up * 1.25, p.lerp(auto.global_position, 0.35) * Vector3(1, 0, 1) + up * (c0.y + 1.15))
	elif u < T0 + 1.75:
		cam.fov = 46.0
		var sh: float = 0.02 * v / V0
		cam.look_at_from_position(_w(-3.6, 5.6) + up * 0.55 + Vector3(randf_range(-sh, sh), randf_range(-sh, sh), 0), _w(1.1, lerpf(zc + 1.0, 1.4, 0.55)) + up * 0.95)
	else:
		cam.fov = 40.0
		var e: float = smoothstep(T0 + 1.75, 8.6, u)
		cam.look_at_from_position(_w(-1.3, 7.2 - 0.9 * e) + up * (1.7 - 0.25 * e), _w(2.6, 2.2) + up * (0.45 + 0.45 * e))


func _walk(z: float) -> void:
	_put(act, 3.0, z, _w(3.0, z + 5.0))
	act.vel = 1.35
	act.gait = 0
	act.state("walk")


func _clean() -> void:
	for n in [act, abu, auto]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	act = null
	abu = null
	auto = null
	cam_on = false
	game.sky_now()


# ============ درس السياقة ============
# الزر، شنو يگول رجل الظل
const LESSON := [
	["gas", "هذي الدواسة الكبيرة هي البانزين. ادعسها وامشي."],
	["right", "حلو. هسه استدير يمين."],
	["left", "وهسه يسار."],
	["hand", "امشي شوية، وبعدها جر الهاندبريك. يوگفك بسرعة."],
	["brake", "البريك: اضغطه والسيارة واگفة، وترجع ليورا."],
	["horn", "وآخر شي الهورن. نبّه الي گدامك."],
]


func lesson() -> void:
	_clean()
	if on == "lesson":
		return
	on = "lesson"
	game.ui.win = null if game.ui.win == null else game.ui.win
	if game.ui.win != null:
		game.ui.win.queue_free()
		game.ui.win = null
	game.ui.kind = ""
	game.S["tale"] = 1
	if lent().is_empty():
		game.S["cars"].append(CAR.duplicate(true))
	var q: Dictionary = lent()
	if c0 == Vector3.ZERO:
		var c: Array = game.free_curb(game.home())
		c0 = c[0]
		cyaw = c[1]
	game.life.clear(c0, 80.0)
	var car: Node3D = game.spawn_car(q, c0 + Vector3(0, 0.12, 0), cyaw)
	game.S["cur"] = game.S["cars"].find(q)
	game.me.visible = false
	game.me.global_position = c0
	game.car = car
	game.pad.visible = true
	game.pad.room = false
	game._drive_on()
	game.cy = cyaw
	guest = _rider(car.model)
	ls = -1
	_next()
	game.save()


# رجل الظل بالكرسي الي يمه
func _rider(m: Node3D) -> Node3D:
	var C: RefCounted = game.cars
	var d: Dictionary = game.Cars.DATA["sedan"]
	var s := Vector3(-float(d["seat"][0]), float(d["seat"][1]), float(d["seat"][2]))
	var fl: float = d["floor"]
	var ft: Array = C._fit("sedan", false, d["rec"])
	s.y -= float(ft[0])
	var n: Node3D = C._rider(abu_look(), s, [], [Vector3(s.x + 0.12, fl, s.z + 0.74), Vector3(s.x - 0.12, fl, s.z + 0.76)], ft[2])
	m.get_meta("hull").add_child(n)
	C._sit_at(n, s, ft[1])
	n.state("sit")
	return n


func _next() -> void:
	ls += 1
	held = 0.0
	fast = 0.0
	from = game.car.global_position
	if ls >= LESSON.size():
		_lesson_end()
		return
	var k: String = LESSON[ls][0]
	var l: Array = []
	for z in ls + 1:
		l.append(LESSON[z][0])
	if ls == 3 or ls == 4:
		l.append("gas")
	game.pad.only = l + ["menu"]
	game.pad.point = k
	game.pad.queue_redraw()
	game.snd.hit("click", 0.7)
	_say("رجل الظل", LESSON[ls][1], "تخطي الدرس", _lesson_end)


func _lesson_end() -> void:
	if on != "lesson":
		return
	on = "after"
	game.pad.only = []
	game.pad.point = ""
	game.S["money"] = int(game.S["money"]) + 10
	game.S["tale"] = 2
	game.snd.hit("cash", 1.0)
	game.ui.big(game.Data.full(10) + " دينار", "من رجل الظل")
	_say("رجل الظل", "تسوق زين. هاي 10 آلاف، وسيارتي وياك مؤقتاً لحد ما تشتري سيارتك.", "", Callable())
	game.save()
	await get_tree().create_timer(5.0).timeout
	game.ui.dark("", func() -> void:
		if guest != null and is_instance_valid(guest):
			guest.queue_free()
		guest = null
		on = "")


# ============ الجولة ============

func step(dt: float) -> void:
	if game.ui.cbox != null:
		game.ui.cbox.visible = on == "" and not bool(game.S["set"].get("hush", false))
	if on == "lesson":
		_teach(dt)
		return
	if on != "":
		return
	var s: int = int(game.S["tale"])
	if s >= 2 and s - 2 < TOUR.size():
		_tour(s - 2)
	elif note != null and not back_on:
		_hush()
	_give_back()


func _teach(dt: float) -> void:
	var c: Node3D = game.car
	if c == null or game.mode != "drive":
		return
	var h: Dictionary = game.pad.held
	var k: String = LESSON[ls][0]
	fast = maxf(fast, absf(c.v))
	var done: bool = false
	match k:
		"gas":
			done = c.global_position.distance_to(from) > 13.0
			# داعس وما يمشي: شي گدامه سد الطريق
			held = held + dt if absf(c.v) < 0.4 and (h.has("gas") or float(game.bot.get("gas", 0.0)) > 0.3) else 0.0
			if held > 1.5:
				held = 0.0
				game.life.clear(c.global_position, 40.0)
		"left", "right":
			var w: float = game.pad.steer
			if h.has(k) or (w > 0.4 if k == "right" else w < -0.4) or game.bot.get("teach", "") == k:
				held += dt
			done = held > 0.7
		"hand":
			if h.has("hand") or game.bot.has("hand"):
				held += dt
			done = held > 0.35 and absf(c.v) < 1.2
		"brake":
			done = c.v < -1.4
		"horn":
			done = held > 0.0
	if done:
		_next()


# الهورن انضغط
func honk() -> void:
	if on == "lesson" and LESSON[ls][0] == "horn":
		held = 1.0


func _tour(n: int) -> void:
	var q: Array = TOUR[n]
	var k: String = q[0]
	if note_k != k:
		note_k = k
		seen = false
		_say(q[1], q[2], "تخطي", func() -> void: _done(n, false))
	if note != null:
		note.visible = not game.ui.busy()
	if k == "work":
		if int(game.S["jobs"]) > 0:
			_done(n, true)
		return
	if game.ui.kind == {"clothes": "wear", "food": "goods", "jobs": "work"}.get(k, k) or game.ui.win != null and game.spot_in >= 0 and str(game.world.J["spot"][game.spot_in]["k"]) == k:
		seen = true
		return
	if seen and not game.ui.busy():
		seen = false
		if k == "clothes" and bool(game.S["free"]):
			game.ui.toast("ما أخذت طقمك المجاني بعد. ادخل الدائرة مرة ثانية")
			return
		if k == "jobs" and not game.jobs.busy():
			game.ui.toast("ادخل الدائرة واختار شغل")
			return
		_done(n, true)
		return
	if game.nav.goal.is_empty() and not game.jobs.busy():
		var s: Dictionary = game.nearest_spot(k, game.here())
		if not s.is_empty():
			var d: Array = game.Data.SHOPS[k]
			game.nav.go(Vector3(s["p"][0], 0.15, s["p"][1]), d[0], d[1])
			game.nav.goal["keep"] = true


func _done(n: int, ok: bool) -> void:
	game.S["tale"] = n + 3
	if TOUR[n][0] != "work" and not game.jobs.busy():
		game.nav.stop()
	if TOUR[n][0] == "clothes" and not ok:
		game.S["free"] = false
	if n + 1 >= TOUR.size():
		game.S["tale"] = -1
		_hush()
		game.gems(2, "خلصت البداية")
		game.earn(40, 40, "هدية البداية")
		game.ui.big("المدينة صارت إلك", "اشتغل، اجمع، واشتري سيارتك الأولى")
	elif ok and TOUR[n][0] != "jobs":
		game.earn(12, 10, "من رجل الظل")
	game.save()


# ============ إرجاع السيارة ============

func _give_back() -> void:
	var q: Dictionary = lent()
	var own: bool = game.S["cars"].any(func(z: Dictionary) -> bool: return not z.get("lent", false))
	if q.is_empty() or not own:
		return
	if note_k != "back":
		note_k = "back"
		back_on = true
		_say("رجّع سيارة رجل الظل", "استدعيها من «سياراتي» مجاناً، وودّيها للمكان الي تلاقيتوا بي.", "", Callable())
	if note != null:
		note.visible = not game.ui.busy()
	var c: Array = game.nav.curb(game.home())
	# أول شي السهم على السيارة نفسها، وبعد ما يصعد على مكان اللقاء
	if game.mode == "walk" and game.nav.goal.is_empty() and not game.jobs.busy():
		var lc: Node3D = game.ride.own()
		if lc != null and lc.get_meta("card") == q:
			game.nav.go(lc.global_position, "سيارة رجل الظل", "car")
			game.nav.goal["keep"] = true
	if game.mode == "drive" and game.card() == q:
		if str(game.nav.goal.get("i", "")) == "car":
			game.nav.stop()
		if game.nav.goal.is_empty():
			game.nav.go(c[0], "رجل الظل", "user")
			game.nav.goal["keep"] = true
		if game.car.global_position.distance_to(c[0]) < 9.0 and absf(game.car.v) < 1.5 and not game.ui.busy():
			on = "back"
			game.nav.stop()
			game.ui.dark("", _thanks)


func _thanks() -> void:
	var q: Dictionary = lent()
	var c: Node3D = game.car
	c0 = c.global_position
	var f: Vector3 = c.global_basis.z
	cyaw = atan2(f.x, f.z)
	game.S["cars"].erase(q)
	c.remove_meta("card")
	c.on = false
	c.hand = true
	game.pad.driving = false
	game.car = null
	game.mode = "walk"
	game.S["cur"] = 0
	var p: Vector3 = _w(2.4, 0.8)
	game.put_me(p, cyaw)
	abu = _actor(abu_look())
	_put(abu, 2.3, -0.9, p)
	game.me.yaw = atan2(abu.global_position.x - p.x, abu.global_position.z - p.z)
	game.me.rotation.y = game.me.yaw
	game.cy = game.me.yaw + 0.5
	_say("رجل الظل", "وفيت بكلمتك، وصار عندك سيارتك. من أحتاجك أعرف وين ألگاك.", "", Callable())
	game.S["money"] = int(game.S["money"]) + 100
	game.snd.hit("cash", 1.0)
	game.ui.big(game.Data.full(100) + " دينار", "من رجل الظل")
	game.save()
	await get_tree().create_timer(6.0).timeout
	game.ui.dark("", func() -> void:
		game.fleet.erase(c)
		c.queue_free()
		_clean()
		_hush()
		back_on = false
		on = "")


# ============ كلامه على الشاشة ============

func _say(a: String, b: String, skip: String, cb: Callable) -> void:
	_hush()
	var ui: Control = game.ui
	note = PanelContainer.new()
	note.name = "note"
	note.add_theme_stylebox_override("panel", ui.sb(Color(0.05, 0.06, 0.08, 0.74), 12, Color(GOLD, 0.55), 10))
	note.layout_direction = Control.LAYOUT_DIRECTION_RTL
	game.pad.add_child(ui.gate._at(note, 0, 0, Rect2(26, 258, 430, 84)))
	var r: HBoxContainer = ui.row(note, 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v: VBoxContainer = ui.col(r, 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.lab(v, a, 21, GOLD)
	var l: Label = ui.lab(v, b, 18, TXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 270
	if skip != "":
		var x: Button = ui.btn(r, skip, cb, Color(1, 1, 1, 0.12), SUB, "", 44.0, 16)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size.x = 104
		x.name = "skip"


func _hush() -> void:
	if note != null and is_instance_valid(note):
		note.queue_free()
	note = null
