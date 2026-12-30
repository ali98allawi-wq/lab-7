extends Node3D
# الإجازات: دائرة الإجازات، الامتحان ويه الفاحص، والمحفظة

const Man = preload("res://man.gd")
const Cars = preload("res://cars.gd")
const GOLD := Color("ffc233")
const TXT := Color("f3f5f7")
const SUB := Color("a9b4c2")
# النوع: الاسم، السعر بالألف، سيارة الامتحان، الاسم الإنگليزي، اللون
const KINDS := {
	"car": ["إجازة سيارات", 5, {"k": "sedan", "c": "e6e8ea"}, "CAR", "2f6fd0"],
	"moto": ["إجازة ماطورات", 3, {"k": "tour", "c": "24435f"}, "MOTORCYCLE", "2f9a5a"],
	"big": ["إجازة مركبات كبيرة", 10, {"k": "tipper", "c": "c9851a"}, "HEAVY VEHICLE", "c4552d"],
}
const BIG := ["tipper", "semi"]
const N := 5
var game: Node = null
var k: String = ""
var st: String = ""
var q: Dictionary = {}
var pts: Array = []
var at_n: int = 0
var ex: Man = null
var me2: Man = null
var hits: int = 0
var was_e: float = 1.0
var wait_t: float = 0.0
var home_p := Vector3.ZERO
var home_y: float = 0.0
var door := Vector3.ZERO
var inn := Vector3.ZERO


static func kind_of(v: String) -> String:
	if v == "bike":
		return ""
	if v in BIG:
		return "big"
	return "moto" if Cars.TWO.has(v) else "car"


func has(kd: String) -> bool:
	return kd == "" or game.S["lic"].has(kd)


# يگدر يسوق هالمركبة؟ سيارة المرشد وسيارة الامتحان بدون إجازة
func may(c: Node3D) -> bool:
	var cd: Dictionary = c.get_meta("card") if c.has_meta("card") else {}
	if cd.get("lent", false) or cd.get("exam", false):
		return true
	var kd: String = kind_of(c.kind)
	if has(kd):
		return true
	game.ui.toast("تحتاج %s. دائرة الإجازات على الخريطة" % KINDS[kd][0], true)
	var s: Dictionary = game.nearest_spot("lic", game.here())
	if not s.is_empty() and game.nav.goal.is_empty() and not game.jobs.busy():
		game.nav.go(Vector3(s["p"][0], 0.15, s["p"][1]), "دائرة الإجازات", "key")
	return false


func busy() -> bool:
	return st != ""


# ============ القائمة ============

func menu() -> void:
	var ui: Control = game.ui
	var v: VBoxContainer = ui.open("lic", "دائرة الإجازات", "key", 640.0, Color("3f7be0"))
	var s: VBoxContainer = ui.scroll(v, 10)
	for z in KINDS:
		var d: Array = KINDS[z]
		var own: bool = game.S["lic"].has(z)
		var paid: bool = str(game.S.get("lic_try", "")) == z
		var i: String = {"car": "car", "moto": "ic_bike", "big": "box"}[z]
		ui.item(s, i.trim_prefix("ic_"), d[0], {"car": "صالون وجيب وبيكم وسبورت", "moto": "سكوتر وكل الماطورات", "big": "قلاب وتريلة"}[z], "عندك" if own else ("كمّل الامتحان" if paid else "امتحان  %s" % game.Data.cash(int(d[1]))), func() -> void:
			if paid or game.pay(int(d[1])):
				game.S["lic_try"] = z
				start(z), Color(str(d[4])), not own, ui.GREEN).name = "lic_" + z
	ui.lab(v, "الامتحان: 5 نقاط بالمدينة وتصف السيارة هنا. ثلاث دعمات وينعاد", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	ui.btn(v, "محفظتي", func() -> void: wallet(), ui.BOX2, TXT, "bag", 52.0, 20)


# ============ الامتحان ============

func _look(d: Dictionary) -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = d
	l["g"] = str(d["b"]).left(1)
	return l


func _examiner() -> Dictionary:
	return _look({"b": "m1", "skin": "m1", "hair": "short02", "hc": "5a5652", "brow": "eyebrow002", "eye": "brown", "beard": "stub", "face": {"old": 0.4}, "top": "male_elegantsuit01_top", "topc": "", "bot": "male_elegantsuit01_bot", "botc": "", "shoes": "shoes04", "glass": "spamrakuen_tbm_glasses_frames_01"})


# مكان الباب: جدار البناية گدام الدائرة
func _place() -> void:
	var s: Dictionary = game.nearest_spot("lic", game.here())
	var p := Vector3(s["p"][0], 0.2, s["p"][1])
	game.world.stream(p, true)
	var c: Array = game.nav.curb(p)
	home_p = c[0]
	home_y = c[1]
	inn = (p - home_p) * Vector3(1, 0, 1)
	inn = inn.normalized() if inn.length() > 0.2 else Vector3(-cos(home_y), 0, sin(home_y))
	var h: Dictionary = game.me._ray(p + Vector3(0, 1.2, 0), p + inn * 14.0 + Vector3(0, 1.2, 0), 1)
	door = (h["position"] - inn * 0.45) if not h.is_empty() else p + inn * 4.0
	door.y = 0.15


func _man(l: Dictionary, p: Vector3, to: Vector3) -> Man:
	var m: Man = game.tale._actor(l)
	m.global_position = Vector3(p.x, game._gy(p + Vector3(0, 0.6, 0)), p.z)
	game.tale._face(m, to)
	return m


func start(z: String) -> void:
	k = z
	st = "in"
	game.ui.close()
	game.tale.on = "exam"
	game.nav.stop()
	_place()
	game.ui.dark("", _enter_film)


func _enter_film() -> void:
	var T: Node3D = game.tale
	T.cam_on = true
	game.me.visible = false
	game.life.clear(home_p, 40.0)
	game.life.calm(home_p, 30.0)
	me2 = _man(game.look(), door - inn * 4.6, door)
	var f: Node3D = T._film()
	var sd: Vector3 = inn.cross(Vector3.UP)
	f.play({"me": me2}, [{"len": 3.0, "tick": func(u: float, dt: float) -> void:
		T._step(me2, door + inn * 0.4, 1.7, dt)
		me2.visible = u < 2.75
		game.cam.fov = 46.0
		game.cam.look_at_from_position(door - inn * (7.4 - 0.3 * u) + sd * 2.6 + Vector3(0, 2.0, 0), door + Vector3(0, 1.5, 0))}], func() -> void:
		me2.queue_free()
		me2 = null
		_wait())


# شوية انتظار جوّه
func _wait() -> void:
	game.ui.dark("بعد شوية...", _out_film)
	var v: Tween = create_tween()
	v.tween_interval(0.1)


func _out_film() -> void:
	var T: Node3D = game.tale
	T.cam_on = true
	var two: bool = k == "moto"
	q = {"k": KINDS[k][2]["k"], "c": KINDS[k][2]["c"], "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "exam": true, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	var r: Array = game.free_curb(home_p)
	home_p = r[0]
	home_y = r[1]
	var c: Node3D = game.spawn_car(q, home_p + Vector3(0, 0.2, 0), home_y)
	var sd: Vector3 = inn.cross(Vector3.UP)
	var a: Vector3 = door - inn * 2.0
	me2 = _man(game.look(), a - sd * 0.75, a + sd)
	ex = _man(_examiner(), a + sd * 0.75, a - sd)
	var f: Node3D = T._film()
	f.play({"me": me2, "examiner": ex}, [
		{"say": "ex00", "tick": func(_u: float, _d: float) -> void: T._face(ex, me2.global_position)},
		{"say": "ex01", "act": "say3", "tick": func(u: float, dt: float) -> void:
			# يأشر على السيارة
			T._face(ex, c.global_position, 1.0 - exp(-dt * 5.0))
			T._face(me2, c.global_position, 1.0 - exp(-dt * 5.0)), "cam": "two"},
		{"len": 2.2, "tick": func(u: float, dt: float) -> void:
			T._step(me2, c.global_transform * Vector3(1.6, 0, 0.3), 1.7, dt)
			if not two:
				T._step(ex, c.global_transform * Vector3(-1.7, 0, 0.3), 1.7, dt)
			game.cam.fov = 48.0
			game.cam.look_at_from_position(door - inn * 0.6 + sd * 3.4 + Vector3(0, 2.4, 0), c.global_position + Vector3(0, 0.9, 0))},
	], _drive)


func _shut() -> void:
	var T: Node3D = game.tale
	T.cam_on = false
	if game.ui.win != null:
		game.ui.win.queue_free()
		game.ui.win = null
	game.ui.kind = ""
	game.pad.visible = true


func _drive() -> void:
	_shut()
	if me2 != null:
		me2.queue_free()
		me2 = null
	var c: Node3D = game.ride.own()
	game.car = c
	game.me.visible = false
	game.me.global_position = home_p
	game._drive_on()
	game.cy = home_y
	_course()


func _course() -> void:
	st = "go"
	at_n = 0
	hits = 0
	q["e"] = 1.0
	q["f"] = 1.0
	was_e = 1.0
	pts = []
	var p: Vector3 = home_p
	for i in N:
		var n: Vector3 = game.jobs._road(p, 90.0, 230.0)
		pts.append(n)
		p = n
	pts.append(home_p)
	_aim()


func _aim() -> void:
	var last: bool = at_n >= N
	var ring: Node3D = game.jobs.ring[0]
	ring.visible = true
	ring.global_position = pts[at_n] + Vector3(0, 1.2, 0)
	game.nav.go(pts[at_n], "صف السيارة هنا" if last else "النقطة %d من %d" % [at_n + 1, N], "park" if last else "flag")
	game.nav.goal["keep"] = true
	_note()


func _note() -> void:
	var last: bool = at_n >= N
	game.tale._say("الامتحان", ("صف السيارة داخل الدائرة" if last else "روح للنقطة %d من %d" % [at_n + 1, N]) + ("   الدعمات %d من 3" % hits if hits > 0 else ""), "إلغاء", func() -> void: stop("انلغى الامتحان. تگدر تعيده بدون ما تدفع"))


func step(dt: float) -> void:
	if ex != null and is_instance_valid(ex) and st in ["go", "bad"] and k != "moto" and game.car != null:
		var l: Array = game.car.model.get_meta("seats", [])
		if not l.is_empty():
			ex.visible = true
			ex.vel = 0.0
			ex.seat_in(l[0])
	if st == "bad":
		wait_t -= dt
		if game.car != null:
			game.car.hand = true
		if wait_t <= 0.0:
			st = "back"
			game.ui.dark("", func() -> void:
				var c: Node3D = game.car
				if c == null:
					stop("")
					return
				c.linear_velocity = Vector3.ZERO
				c.angular_velocity = Vector3.ZERO
				c.global_transform = Transform3D(Basis(Vector3.UP, home_y), home_p + Vector3(0, 0.3, 0))
				c.reset_physics_interpolation()
				game.cy = home_y
				_course())
		return
	if st != "go":
		return
	if game.mode != "drive" or game.car == null:
		stop("طلعت من الامتحان. تگدر تعيده بدون ما تدفع")
		return
	var e: float = float(q["e"])
	if e < was_e - 0.012:
		hits += 1
		was_e = e
		if hits >= 3:
			st = "bad"
			wait_t = 4.6
			game.jobs.ring[0].visible = false
			game.nav.stop()
			game.tale._say("الفاحص", str(game.tale.Film.line("ex03").get("t", "")), "", Callable())
			game.tale._film().speak("ex03", ex)
			return
		_note()
	was_e = minf(was_e, e)
	var p: Vector3 = game.car.global_position
	var d: float = Vector2(p.x - pts[at_n].x, p.z - pts[at_n].z).length()
	if at_n < N:
		if d < 6.5:
			at_n += 1
			game.snd.hit("click", 1.3)
			_aim()
	elif d < 3.4 and absf(game.car.v) < 0.5:
		_pass()


func _pass() -> void:
	st = "won"
	game.jobs.ring[0].visible = false
	game.nav.stop()
	game.tale._hush()
	game.ui.dark("", _won_film)


func _drop_car() -> void:
	var c: Node3D = game.ride.own()
	if c != null and c.has_meta("card") and c.get_meta("card").get("exam", false):
		game.fleet.erase(c)
		c.queue_free()
	game.car = null
	game.pad.driving = false
	game.mode = "walk"
	game.S["cur"] = clampi(int(game.S["cur"]), 0, maxi(0, game.S["cars"].size() - 1))


func _won_film() -> void:
	_drop_car()
	var T: Node3D = game.tale
	T.cam_on = true
	var sd: Vector3 = inn.cross(Vector3.UP)
	var a: Vector3 = door - inn * 2.2
	game.put_me(a - sd * 0.7, 0.0)
	game.me.visible = false
	if ex != null:
		ex.queue_free()
	me2 = _man(game.look(), a - sd * 0.7, a + sd)
	ex = _man(_examiner(), a + sd * 0.7, a - sd)
	T._film().play({"me": me2, "examiner": ex}, [{"say": "ex02"}], func() -> void:
		_shut()
		for z in [me2, ex]:
			if z != null and is_instance_valid(z):
				z.queue_free()
		me2 = null
		ex = null
		game.me.visible = true
		game.me.yaw = atan2(-inn.x, -inn.z)
		game.me.rotation.y = game.me.yaw
		st = ""
		T.on = ""
		game.S["lic"][k] = int(game.now_s())
		game.S.erase("lic_try")
		game.snd.hit("level", 1.0)
		game.add_xp(40)
		game.save()
		show_card(k, true))


func stop(why: String) -> void:
	if st == "":
		return
	st = ""
	game.jobs.ring[0].visible = false
	game.nav.stop()
	game.tale._hush()
	game.ui.dark("", func() -> void:
		_drop_car()
		_shut()
		if ex != null and is_instance_valid(ex):
			ex.queue_free()
		ex = null
		game.me.off_board()
		game.me.reset()
		game.me.visible = true
		game.put_me(door - inn * 2.2, atan2(-inn.x, -inn.z))
		game.tale.on = ""
		if why != "":
			game.ui.toast(why))


# ============ صورة الوجه ============

static var face_t: Dictionary = {}


func face(cb: Callable) -> void:
	var key: String = game.look_key()
	if face_t.has(key):
		cb.call(face_t[key])
		return
	var v := SubViewport.new()
	v.own_world_3d = true
	v.size = Vector2i(300, 360)
	v.transparent_bg = false
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color("c9d6e4")
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color("dfe6ee")
	en.ambient_light_energy = 0.75
	we.environment = en
	v.add_child(we)
	var li := DirectionalLight3D.new()
	li.rotation = Vector3(-0.5, 0.5, 0)
	li.light_energy = 0.9
	v.add_child(li)
	var m := Man.new()
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.add_child(m)
	m.setup(game.look(), 0)
	m.ready_up()
	m.state("stop")
	var c := Camera3D.new()
	v.add_child(c)
	c.fov = 22.0
	var y: float = 1.62 if m.g == "m" else 1.52
	c.look_at_from_position(Vector3(0.0, y, 1.55), Vector3(0, y - 0.035, 0))
	c.make_current()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im: Image = v.get_texture().get_image()
	v.queue_free()
	if im == null:
		return
	var t := ImageTexture.create_from_image(im)
	face_t[key] = t
	if cb.is_valid():
		cb.call(t)


# ============ البطاقة ============

# درع المدينة: بنايات وشمس، مو شعار دولة
static func emblem(c: Control, o: Vector2, r: float, a: Color, b: Color) -> void:
	var sh := PackedVector2Array()
	for i in 25:
		var t: float = float(i) / 24.0
		var x: float = lerpf(-1.0, 1.0, t)
		sh.append(o + Vector2(x * r, -r * (0.92 + 0.12 * cos(x * PI))))
	for i in 25:
		var t: float = float(i) / 24.0
		var y: float = lerpf(-0.80, 1.18, t)
		sh.append(o + Vector2(r * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, y - 0.05) / 1.13, 2.2))), r * y))
	for i in 25:
		var t: float = float(i) / 24.0
		var y: float = lerpf(1.18, -0.80, t)
		sh.append(o + Vector2(-r * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, y - 0.05) / 1.13, 2.2))), r * y))
	c.draw_colored_polygon(sh, a)
	var ln := sh.duplicate()
	ln.append(sh[0])
	c.draw_polyline(ln, b, maxf(1.5, r * 0.07), true)
	c.draw_circle(o + Vector2(0, -r * 0.18), r * 0.36, b)
	for q2 in [[-0.62, 0.40, 0.24], [-0.34, 0.78, 0.24], [-0.05, 1.02, 0.26], [0.25, 0.66, 0.22], [0.50, 0.34, 0.2]]:
		var h: float = r * float(q2[1])
		c.draw_rect(Rect2(o + Vector2(r * float(q2[0]), r * 0.62 - h), Vector2(r * float(q2[2]), h)), a.darkened(0.25))
		c.draw_rect(Rect2(o + Vector2(r * float(q2[0]), r * 0.62 - h), Vector2(r * float(q2[2]), h)), b, false, maxf(1.0, r * 0.03))
	c.draw_rect(Rect2(o + Vector2(-r * 0.72, r * 0.62), Vector2(r * 1.44, r * 0.09)), b)


static func _num(s: String) -> String:
	return "%08d" % (absi(s.hash()) % 100000000)


# مكان ثابت من اليسار. position قبل الاضافة ينقلب بالاجهزة العربية، فنحط الحواف بعد الاضافة
static func _at(c: Control, r: Rect2) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


# بطاقة كاملة. z: id أو نوع الإجازة. w العرض
func card(z: String, w: float) -> Control:
	var ui: Control = game.ui
	var h: float = w * 0.625
	var u: float = w / 640.0
	var c := Control.new()
	c.name = "card_in"
	c.custom_minimum_size = Vector2(w, h)
	c.size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var id: bool = z == "id"
	var hue: Color = Color("7a4a1e") if id else Color(str(KINDS[z][4]))
	var ph := TextureRect.new()
	ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# القياس من اليسار حتى لو لغة الجهاز عربية
	ph.layout_direction = Control.LAYOUT_DIRECTION_LTR
	ph.clip_contents = true
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ph)
	_at(ph, Rect2(Vector2(30, 126) * u, Vector2(158, 190) * u))
	face(func(t: Texture2D) -> void:
		if is_instance_valid(ph):
			ph.texture = t)
	var S: Dictionary = game.S
	var when: String = ""
	if not id and S["lic"].has(z):
		var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(S["lic"][z]) + 10800)
		when = "%04d/%02d/%02d" % [d["year"], d["month"], d["day"]]
	var rows: Array = [["الاسم", "NAME", str(S["name"]) if str(S["name"]) != "" else "لاعب"]]
	if id:
		rows.append_array([["الجنس", "SEX", "أنثى" if str(S["wear"].get("g", "m")) == "f" else "ذكر"], ["المستوى", "LEVEL", str(int(S["lvl"]))], ["المدينة", "CITY", "Akkr"], ["الرقم", "NO.", _num(str(S["pid"]) + "id")]])
	else:
		rows.append_array([["الفئة", "CLASS", str(KINDS[z][3])], ["الإصدار", "ISSUED", when], ["النفاذ", "EXPIRES", "دائمية"], ["الرقم", "NO.", _num(str(S["pid"]) + z)]])
	c.draw.connect(func() -> void:
		var f: Font = ui.font
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("f1f4f8")
		bg.set_corner_radius_all(int(26 * u))
		bg.border_color = hue
		bg.set_border_width_all(int(maxf(2.0, 5 * u)))
		bg.shadow_color = Color(0, 0, 0, 0.35)
		bg.shadow_size = int(10 * u)
		c.draw_style_box(bg, Rect2(0, 0, w, h))
		# خطوط ناعمة مثل ورق الهويات
		for i in 16:
			var pt := PackedVector2Array()
			for x in 41:
				pt.append(Vector2(w * (0.03 + 0.94 * x / 40.0), h * (0.32 + i * 0.041) + sin(x * 0.34 + i * 0.5) * 7.0 * u))
			c.draw_polyline(pt, Color(hue, 0.10), maxf(1.0, 1.4 * u), true)
		var top := StyleBoxFlat.new()
		top.bg_color = hue
		top.corner_radius_top_left = int(26 * u)
		top.corner_radius_top_right = int(26 * u)
		c.draw_style_box(top, Rect2(0, 0, w, 92 * u))
		emblem(c, Vector2(66, 44) * u, 31 * u, Color("17233a"), Color("ffcf4a"))
		var t1: String = "هوية المدينة" if id else "إجازة سوق"
		var t2: String = "AKKR CITY  IDENTITY CARD" if id else "DRIVING LICENSE"
		c.draw_string(f, Vector2(120 * u, 46 * u), t1, HORIZONTAL_ALIGNMENT_RIGHT, w - 150 * u, int(35 * u), Color.WHITE)
		c.draw_string(f, Vector2(120 * u, 76 * u), t2, HORIZONTAL_ALIGNMENT_RIGHT, w - 150 * u, int(20 * u), Color(1, 1, 1, 0.85))
		# درع كبير خفيف بالخلفية
		emblem(c, Vector2(w * 0.62, h * 0.62), 100 * u, Color(hue, 0.05), Color(hue, 0.10))
		var fr := StyleBoxFlat.new()
		fr.bg_color = Color("c9d6e4")
		fr.border_color = Color(hue, 0.8)
		fr.set_border_width_all(int(maxf(1.0, 3 * u)))
		c.draw_style_box(fr, Rect2(Vector2(27, 123) * u, Vector2(164, 196) * u))
		for i in rows.size():
			var y: float = (134 + i * 47) * u
			c.draw_string(f, Vector2(214 * u, y + 24 * u), str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * u), Color("7a8594"))
			c.draw_string(f, Vector2(w - 142 * u, y + 24 * u), str(rows[i][0]), HORIZONTAL_ALIGNMENT_RIGHT, 112 * u, int(20 * u), Color("5a6574"))
			c.draw_string(f, Vector2(290 * u, y + 25 * u), str(rows[i][2]), HORIZONTAL_ALIGNMENT_CENTER, w - 440 * u, int(26 * u), Color("16202c"))
			c.draw_line(Vector2(214 * u, y + 35 * u), Vector2(w - 28 * u, y + 35 * u), Color(hue, 0.25), maxf(1.0, 1.5 * u))
		c.draw_string(f, Vector2(30 * u, 352 * u), str(S["name"]), HORIZONTAL_ALIGNMENT_CENTER, 158 * u, int(22 * u), Color(hue.darkened(0.3), 0.8)))
	return c


# البطاقة كبيرة بنص الشاشة
func show_card(z: String, fresh: bool = false) -> void:
	var ui: Control = game.ui
	var v: VBoxContainer = ui.open("card", "هوية المدينة" if z == "id" else str(KINDS[z][0]), "key", 720.0, GOLD, Callable() if fresh else wallet)
	var b := CenterContainer.new()
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(b)
	b.add_child(card(z, 640.0))
	if fresh:
		ui.lab(v, {"car": "تگدر تسوق السيارات الصغيرة بس. الماطورات والشاحنات إلها إجازة لوحدها", "moto": "تگدر تسوق السكوتر والماطورات. السيارات إلها إجازة لوحدها", "big": "تگدر تسوق القلاب والتريلة"}.get(z, ""), 20, TXT, HORIZONTAL_ALIGNMENT_CENTER)
		ui.lab(v, "تلگاها بالمحفظة: القائمة، المستندات", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ المحفظة ============

func wallet() -> void:
	var ui: Control = game.ui
	var v: VBoxContainer = ui.open("wallet", "المستندات", "bag", 0.0, Color("c98a4a"), func() -> void: ui.menu())
	var b := CenterContainer.new()
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(b)
	var w := Control.new()
	w.layout_direction = Control.LAYOUT_DIRECTION_LTR
	w.custom_minimum_size = Vector2(980, 460)
	b.add_child(w)
	w.draw.connect(func() -> void:
		for z in 2:
			var r := Rect2(z * 496, 0, 484, 460)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("6b3d1f")
			sb.set_corner_radius_all(18)
			sb.border_color = Color("4a2813")
			sb.set_border_width_all(4)
			sb.shadow_color = Color(0, 0, 0, 0.5)
			sb.shadow_size = 14
			w.draw_style_box(sb, r)
			# حبيبات الجلد
			var rg := RandomNumberGenerator.new()
			rg.seed = 5 + z
			for i in 420:
				var p := r.position + Vector2(rg.randf_range(10, r.size.x - 10), rg.randf_range(10, r.size.y - 10))
				w.draw_circle(p, rg.randf_range(0.8, 2.0), Color(0.23, 0.11, 0.04, 0.16) if rg.randf() < 0.6 else Color(0.85, 0.55, 0.32, 0.10))
			# خياطة
			var g := r.grow(-14)
			for s in [[g.position, Vector2(g.end.x, g.position.y)], [Vector2(g.end.x, g.position.y), g.end], [g.end, Vector2(g.position.x, g.end.y)], [Vector2(g.position.x, g.end.y), g.position]]:
				w.draw_dashed_line(s[0], s[1], Color("d9a26a"), 2.5, 9.0)
		w.draw_rect(Rect2(483, 14, 14, 432), Color(0.12, 0.06, 0.02, 0.6)))
	var l: Array = [["id", "الهوية", true]]
	for z in KINDS:
		l.append([z, KINDS[z][0], game.S["lic"].has(z)])
	for i in l.size():
		var o := Vector2(38 + (i / 2) * 496, 34 + (i % 2) * 206)
		var pk := Button.new()
		pk.name = "doc_" + str(l[i][0])
		pk.layout_direction = Control.LAYOUT_DIRECTION_LTR
		pk.focus_mode = Control.FOCUS_NONE
		pk.clip_contents = true
		for s in ["normal", "hover", "pressed", "disabled"]:
			pk.add_theme_stylebox_override(s, ui.sb(Color("3b200f"), 12, Color("2b160a"), 0))
		w.add_child(pk)
		_at(pk, Rect2(o, Vector2(408, 192)))
		var on: bool = l[i][2]
		if on:
			var c: Control = card(l[i][0], 360.0)
			pk.add_child(c)
			_at(c, Rect2(Vector2(24, 14), c.custom_minimum_size))
		# شفة الجيب
		var lip := Panel.new()
		lip.layout_direction = Control.LAYOUT_DIRECTION_LTR
		lip.add_theme_stylebox_override("panel", ui.sb(Color("7d4a27"), 8, Color("d9a26a"), 0))
		lip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pk.add_child(lip)
		_at(lip, Rect2(0, 140, 408, 52))
		var t: Label = ui.lab(lip, str(l[i][1]) if on else str(l[i][1]) + "   (فارغ)", 21, Color("ffe6c4") if on else Color(1, 0.9, 0.77, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var z: String = l[i][0]
		pk.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			if on:
				show_card(z)
			else:
				ui.toast("هذي الإجازة تاخذها من دائرة الإجازات"))
