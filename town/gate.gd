extends RefCounted
# شاشات البداية: صورة البداية، الحساب، قاعة اللاعب (اللوبي)، والإعدادات

const Data = preload("res://goods.gd")
const Man = preload("res://man.gd")
const INK := Color("12161c")
const TXT := Color("f3f5f7")
const SUB := Color("a9b4c2")
const GOLD := Color("ffc233")
const GREEN := Color("2fbf71")
const RED := Color("e5484d")
const LITE := Color("c3cdea")
const DARKT := Color("2b3340")
const STEEL := Color("3b4652")
# مكان المشهد: [النقطة، اتجاه الكاميرا منها]
var ui: Control = null
var game: Node = null
var root: Node3D = null
var crew: Array = []
var ride: Node3D = null
var mine: Man = null
var at := Vector3.ZERO
var ang: float = 0.0
var view: String = "title"
var shown: String = ""
var a: float = 0.0
var k: float = 0.0


# ============ المشهد: ناس وسيارة والمدينة وراهم ============

func _spot(x: float, z: float) -> Vector3:
	var p: Vector3 = at + Basis(Vector3.UP, ang) * Vector3(x, 0, z)
	var h: Dictionary = game.me._ray(p + Vector3(0, 6, 0), p - Vector3(0, 6, 0), 1)
	p.y = h["position"].y if not h.is_empty() else at.y
	return p


func _person(l: Dictionary, x: float, z: float, yw: float, pose: String = "") -> Man:
	var m := Man.new()
	m.lite = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(m)
	m.setup(l, 0)
	m.ready_up()
	m.global_position = _spot(x, z)
	m.yaw = ang + yw
	m.rotation.y = m.yaw
	m.state("stop" if pose == "" else pose)
	return m


func scene(v: String) -> void:
	view = v
	k = 0.0
	if root == null:
		root = Node3D.new()
		game.add_child(root)
		var c: Array = game.nav.curb(game.home())
		ang = c[1] + PI
		# على الساحة يم الرصيف، والشارع والعمارات وراهم
		at = c[0] + Vector3(cos(ang), 0, -sin(ang)) * 5.4
		game.world.stream(at, true)
		at = _spot(0, 0)
		var F: GDScript = load("res://folk.gd")
		var g := func(w: Dictionary) -> Dictionary:
			var l: Dictionary = game.look()
			l["mh"] = w
			l["g"] = str(w["b"]).left(1)
			return l
		crew.append(_person(g.call({"b": "f0", "skin": "f1", "hair": "long01", "hc": "17120f", "brow": "eyebrow008", "eye": "brown", "face": {}, "top": "abaya", "hat": "hijab", "hatc": "17181b", "shoes": "shoes04"}), -1.15, -0.35, 0.45))
		crew.append(_person(g.call({"b": "m2", "skin": "m2", "hair": "short02", "hc": "17120f", "brow": "eyebrow002", "eye": "brown", "beard": "full", "face": {}, "top": "male_casualsuit05_top", "topc": "23252a", "bot": "male_casualsuit04_bot", "shoes": "shoes01"}), 1.10, -0.30, 0.30))
		crew.append(_person(g.call({"b": "m3", "skin": "m1", "hair": "short01", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "full", "face": {}, "top": "dish", "topc": "f2f2ee", "hat": "shem_r", "shoes": "shoes04"}), 2.15, -1.0, 0.0))
		F.ok()
		# ضوا ناعم من جهة الكاميرا حتى الوجوه تبين
		var li := OmniLight3D.new()
		li.light_color = Color("ffe2bd")
		li.light_energy = 1.5
		li.omni_range = 9.0
		li.omni_attenuation = 0.8
		li.light_specular = 0.2
		root.add_child(li)
		li.global_position = at + Basis(Vector3.UP, ang) * Vector3(0.6, 2.3, 4.2)
	for m in crew:
		m.visible = v == "title"
	_me()


# لاعبك وسيارتك الحالية
func _me() -> void:
	var S: Dictionary = game.S
	var c: Dictionary = S["cars"][clampi(int(S["cur"]), 0, S["cars"].size() - 1)] if not S["cars"].is_empty() else {"k": "sedan", "c": "24435f", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	var key: String = str(S["wear"]) + str(c.get("k")) + str(c.get("c")) + str(c.get("m")) + view
	if key == shown:
		return
	shown = key
	if mine != null:
		mine.queue_free()
	if ride != null:
		ride.queue_free()
	mine = _person(game.look(), 0.0 if view == "title" else -0.15, 0.45, 0.55 if view == "title" else 0.45)
	ride = game.cars.make_player({"k": c["k"], "c": c["c"], "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": c["m"]}, game.look(), 0 if int(S["set"]["q"]) > 0 else 1)
	ride.get_meta("driver").visible = false
	root.add_child(ride)
	var x: float = -2.6 if view == "title" else 1.85
	ride.global_position = _spot(x, -2.4 if view == "title" else -1.9)
	ride.rotation.y = ang + (0.85 if view == "title" else -0.50)


func clear() -> void:
	if root != null:
		root.queue_free()
	root = null
	crew = []
	mine = null
	ride = null
	shown = ""


func step(dt: float) -> void:
	if root == null:
		return
	a += dt
	k = minf(1.0, k + dt * 0.8)
	game.world.stream(at)
	var e: float = 1.0 - pow(1.0 - k, 3.0)
	var b := Basis(Vector3.UP, ang)
	var sw: float = sin(a * 0.25)
	var c: Vector3
	var t: Vector3
	if view == "title":
		c = Vector3(0.10 + sw * 0.16, 1.32, 4.5 + 0.5 * (1.0 - e))
		t = Vector3(0.05, 1.42, 0)
		game.cam.fov = 38.0
	else:
		c = Vector3(0.1 + sw * 0.15, 1.40, 5.9 + 1.0 * (1.0 - e))
		t = Vector3(0.45, 0.98, -0.4)
		game.cam.fov = 40.0
	game.cam.look_at_from_position(at + b * c, at + b * t)


# ============ قطع ============

func _win(kind: String) -> Control:
	if ui.win != null:
		ui.win.queue_free()
	ui.bar = null
	ui.kind = kind
	game.pad.visible = false
	var w := Control.new()
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.layout_direction = Control.LAYOUT_DIRECTION_LTR
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(w)
	ui.move_child(w, 0)
	ui.win = w
	return w


func _at(n: Control, ax: float, ay: float, r: Rect2) -> Control:
	n.anchor_left = ax
	n.anchor_right = ax
	n.anchor_top = ay
	n.anchor_bottom = ay
	n.offset_left = r.position.x
	n.offset_top = r.position.y
	n.offset_right = r.end.x
	n.offset_bottom = r.end.y
	return n


func _glass(p: Node, cb: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", ui.sb(Color(0.16, 0.18, 0.22, 0.52), 8, Color(1, 1, 1, 0.30), 6))
	b.add_theme_stylebox_override("hover", ui.sb(Color(0.16, 0.18, 0.22, 0.52), 8, Color(1, 1, 1, 0.30), 6))
	b.add_theme_stylebox_override("pressed", ui.sb(Color(0.45, 0.48, 0.55, 0.6), 8, Color(1, 1, 1, 0.6), 6))
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		cb.call())
	p.add_child(b)
	return b


func _row(b: Control, gap: int = 12) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 12
	r.offset_right = -12
	r.add_theme_constant_override("separation", gap)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(r)
	return r


func _shade(w: Control, from: Vector2, to: Vector2, k0: float) -> void:
	var g := TextureRect.new()
	var gr := GradientTexture2D.new()
	gr.fill_from = from
	gr.fill_to = to
	var gd := Gradient.new()
	gd.colors = PackedColorArray([Color(0.03, 0.04, 0.06, k0), Color(0.03, 0.04, 0.06, 0.0)])
	gr.gradient = gd
	g.texture = gr
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(g)


func _name() -> String:
	return str(game.S["name"]) if str(game.S["name"]) != "" else "لاعب جديد"


# فوگ على اليمين: الترس ويمه الحساب
func _corner(w: Control) -> void:
	var A: Node = game.acc
	var g: Button = _at(_glass(w, func() -> void: settings("screen")), 1, 0, Rect2(-104, 26, 72, 72))
	g.name = "set"
	_row(g).add_child(ui.pic("gear", 42))
	var inn: bool = A.on()
	var goog: bool = str(A.tok.get("prov", "")) == "google"
	var c: Button = _at(_glass(w, chip), 1, 0, Rect2(-396, 26, 278, 72))
	c.name = "acc"
	var r: HBoxContainer = _row(c, 12)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	var l: Label = ui.lab(v, A.title() if inn else "ضيف", 21, TXT, HORIZONTAL_ALIGNMENT_RIGHT)
	l.clip_text = true
	ui.lab(v, ("Google" if goog else "Discord") if inn else "اضغط حتى تسجّل", 16, SUB, HORIZONTAL_ALIGNMENT_RIGHT)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sb((Color.WHITE if goog else Color("5865f2")) if inn else STEEL, 9, Color.TRANSPARENT, 5))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ui.pic(("google" if goog else "discord") if inn else "user", 34, INK if inn and goog else Color.WHITE))
	r.add_child(p)


# ============ شاشة البداية ============

func title() -> void:
	game.world.hour = 17.1
	scene("title")
	var w: Control = _win("title")
	_shade(w, Vector2(0, 1), Vector2(0, 0.45), 0.86)
	_shade(w, Vector2(0, 0), Vector2(0, 0.30), 0.45)
	var play := Button.new()
	play.name = "play"
	play.flat = true
	play.focus_mode = Control.FOCUS_NONE
	play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for z in ["normal", "hover", "pressed"]:
		play.add_theme_stylebox_override(z, StyleBoxEmpty.new())
	play.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		enter())
	w.add_child(play)
	# الاسم
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -8)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(logo, 0, 0, Rect2(162, 24, 460, 130)))
	var sg := TextureRect.new()
	sg.texture = ui.Pages.tex("logo")
	sg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(sg, 0, 0, Rect2(34, 16, 118, 128)))
	var l1: Label = ui.lab(logo, "AKKR Stars", 60, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l1.add_theme_constant_override("shadow_offset_y", 3)
	l1.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	ui.lab(logo, "المدينة الجديدة", 24, TXT, HORIZONTAL_ALIGNMENT_LEFT)
	_corner(w)
	# اضغط للعب
	var go := HBoxContainer.new()
	go.alignment = BoxContainer.ALIGNMENT_CENTER
	go.add_theme_constant_override("separation", 26)
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(go, 0.5, 1, Rect2(-420, -222, 840, 66)))
	for i in 3:
		if i == 1:
			var t: Label = ui.lab(go, "اضغط للعب", 46, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			t.add_theme_constant_override("outline_size", 6)
			t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
		else:
			var c := ColorRect.new()
			c.color = Color(1, 1, 1, 0.45)
			c.custom_minimum_size = Vector2(210, 2)
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			go.add_child(c)
	var tw: Tween = go.create_tween().set_loops()
	tw.tween_property(go, "modulate:a", 0.28, 0.95).set_trans(Tween.TRANS_SINE)
	tw.tween_property(go, "modulate:a", 1.0, 0.95).set_trans(Tween.TRANS_SINE)
	# الاسم والمستوى والمدينة
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(r, 0.5, 1, Rect2(-214, -130, 428, 34)))
	var n1: Label = ui.lab(r, _name(), 21, TXT, HORIZONTAL_ALIGNMENT_LEFT)
	n1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.lab(r, "المستوى %d" % int(game.S["lvl"]), 19, TXT, HORIZONTAL_ALIGNMENT_RIGHT)
	var c2: Button = _at(_glass(w, func() -> void: ui.cities()), 0.5, 1, Rect2(-214, -92, 428, 56))
	c2.name = "city"
	var r2: HBoxContainer = _row(c2, 12)
	ui.lab(r2, "المدينة الجديدة", 24)
	var dot := Panel.new()
	dot.add_theme_stylebox_override("panel", ui.sb(Color("5be06a"), 8, Color.TRANSPARENT, 0))
	dot.custom_minimum_size = Vector2(15, 15)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r2.add_child(dot)
	# تحديث وإرسال الأخطاء
	var up: Button = _at(_glass(w, func() -> void: game.live.press()), 0, 1, Rect2(36, -92, 64, 56))
	up.name = "update"
	_row(up).add_child(ui.pic("update", 34, Color("7ee2a0") if game.live.has() else TXT))
	var bg: Button = _at(_glass(w, func() -> void: game.rec.send()), 0, 1, Rect2(112, -92, 64, 56))
	bg.name = "bug"
	_row(bg).add_child(ui.pic("bug", 34))
	var ver := Control.new()
	w.add_child(_at(ver, 1, 1, Rect2(-330, -62, 296, 26)))
	var vl: Label = ui.lab(ver, "نسخة " + game.live.name_v(), 16, SUB, HORIZONTAL_ALIGNMENT_RIGHT)
	vl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.snd.level("menu", 0.5, 1.0)
	if game.Account.just != "":
		game.Account.just = ""
		strip("تم تسجيل الدخول بنجاح")
		game.snd.hit("level", 1.0)
	elif game.Account.left:
		game.Account.left = false
		providers("")


# شريط أخضر فوگ
func strip(t: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sb(Color("2c8a57"), 6, Color("45b87a"), 6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 7
	ui.add_child(_at(p, 0.5, 0, Rect2(-330, 30, 660, 50)))
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	ui.lab(r, t, 21)
	r.add_child(ui.pic("check", 28))
	p.modulate.a = 0.0
	var tw: Tween = p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func enter() -> void:
	if not game.acc.asked and not game.acc.on():
		providers("")
	elif not game.S["made"]:
		ui.play()
	else:
		ui.dark("", lobby)


# ============ الحساب ============

# القائمة الصغيرة جوّه اسم الحساب
func chip() -> void:
	var old: Node = ui.win.find_child("pop", true, false)
	if old != null:
		old.queue_free()
		return
	if not game.acc.on():
		providers("")
		return
	var pn: String = "Google" if str(game.acc.tok.get("prov", "")) == "google" else "Discord"
	var p := PanelContainer.new()
	p.name = "pop"
	p.add_theme_stylebox_override("panel", ui.sb(Color("2a323c"), 8, Color("55626f"), 12))
	ui.win.add_child(_at(p, 1, 0, Rect2(-396, 108, 364, 132)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	ui.lab(v, "انت مسجّل بـ %s" % pn, 21, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var b: Button = ui.btn(v, "بدّل الحساب", bye, Color("55626f"), TXT, "", 52.0, 21)
	b.name = "swap"


func _veil(name_: String) -> Control:
	var w := ColorRect.new()
	w.name = name_
	w.color = Color(0.02, 0.025, 0.03, 0.88)
	w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.mouse_filter = Control.MOUSE_FILTER_STOP
	for n in ["veil_o", "veil_p", "veil_w"]:
		var o: Node = ui.win.find_child(n, true, false)
		if o != null:
			o.name = "gone"
			o.queue_free()
	ui.win.add_child(w)
	return w


func bye() -> void:
	var w: Control = _veil("veil_o")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	w.add_child(_at(v, 0.5, 0.5, Rect2(-250, -120, 500, 240)))
	ui.lab(v, "تريد تسجّل خروج؟", 34, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	ui.lab(v, "تقدمك محفوظ بحسابك ويرجع من تدخل بي مرة ثانية", 19, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	ui.btn(v, "تسجيل خروج", func() -> void:
		game.Account.left = true
		wait_("ثواني...")
		game.acc.out(), GOLD, INK, "exit", 62.0, 24).name = "out"
	ui.btn(v, "إلغاء", w.queue_free, STEEL, TXT, "", 56.0, 22).name = "no"


func providers(note: String) -> void:
	var w: Control = _veil("veil_p")
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sb(Color("323c47"), 10, Color("55626f"), 22))
	var A: Node = game.acc
	var tall: float = 40.0 if note != "" else 0.0
	w.add_child(_at(p, 0.5, 0.5, Rect2(-330, -160 - tall / 2.0, 660, 320 + tall)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var sp := Control.new()
	sp.custom_minimum_size.x = 52
	h.add_child(sp)
	var t: Label = ui.lab(h, "تسجيل الدخول", 30, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var x: Button = ui.btn(h, "", w.queue_free, Color(1, 1, 1, 0.0), TXT, "close", 52.0)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	x.custom_minimum_size.x = 52
	x.name = "x"
	if note != "":
		ui.lab(v, note, 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 18)
	v.add_child(r)
	for q in [["google", "Google", "google", Color("f3f5f7"), INK], ["discord", "Discord", "discord", Color("5865f2"), Color.WHITE], ["guest", "ضيف", "user", Color("55626f"), Color.WHITE]]:
		var b: Button = ui.btn(r, "", func() -> void:
			if q[0] == "guest":
				A.asked = true
				A._keep()
				enter()
			else:
				wait_("جاري تسجيل الدخول...")
				A.login(q[0]), q[3], q[4], "", 150.0)
		b.name = q[0]
		b.custom_minimum_size = Vector2(172, 150)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		var i: TextureRect = ui.pic(q[2], 62, q[4])
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(i)
		ui.lab(c, q[1], 21, q[4], HORIZONTAL_ALIGNMENT_CENTER)
	if A.last_err != "":
		ui.btn(v, "Google من المتصفح", func() -> void:
			wait_("جاري تسجيل الدخول...")
			A._web(), STEEL, TXT, "google", 44.0, 18)
	else:
		ui.lab(v, "سجّل حتى سياراتك وفلوسك ترجعلك على أي جهاز", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# دائرة تلف والدخول شغال
func wait_(t: String) -> void:
	var w: Control = _veil("veil_w")
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(s, 0.5, 0.5, Rect2(-50, -110, 100, 100)))
	s.draw.connect(func() -> void:
		s.draw_arc(Vector2(50, 50), 44, 0.2, PI - 0.2, 40, Color(1, 1, 1, 0.65), 3.0, true)
		s.draw_arc(Vector2(50, 50), 44, PI + 0.2, TAU - 0.2, 40, GOLD, 3.0, true))
	s.pivot_offset = Vector2(50, 50)
	s.create_tween().set_loops().tween_property(s, "rotation", TAU, 1.6).as_relative()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	w.add_child(_at(v, 0.5, 0.5, Rect2(-210, 14, 420, 200)))
	ui.lab(v, t, 22, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var A: Node = game.acc
	if t != "ثواني...":
		ui.lab(v, "من يكمل الدخول ارجع للعبة", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		var r: HBoxContainer = ui.row(v, 10)
		ui.btn(r, "افتحه مرة ثانية", func() -> void:
			if A.prov == "google":
				A._web()
			else:
				A.login(A.prov), STEEL, TXT, "", 48.0, 18)
		ui.btn(r, "إلغاء", func() -> void:
			A.stop_wait()
			w.queue_free(), STEEL, TXT, "", 48.0, 18)


# يناديها الحساب من تتغير حالته. ترجع false إذا الصفحة القديمة تكفي
func account(note: String) -> bool:
	if ui.kind != "title" or str(game.acc.st) == "out":
		return false
	match str(game.acc.st):
		"wait":
			wait_("جاري تسجيل الدخول...")
		"in":
			title()
			strip(note if note != "" else "تم تسجيل الدخول بنجاح")
		_:
			providers(note)
	return true


# ============ قاعة اللاعب ============

func lobby() -> void:
	scene("lobby")
	var S: Dictionary = game.S
	var w: Control = _win("lobby")
	_shade(w, Vector2(0, 0), Vector2(0, 0.34), 0.55)
	_shade(w, Vector2(0, 1), Vector2(0, 0.55), 0.80)
	# فوگ يسار: المستوى والاسم والنقاط
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", ui.sb(Color(0.16, 0.18, 0.22, 0.52), 8, Color(1, 1, 1, 0.30), 10))
	w.add_child(_at(pc, 0, 0, Rect2(28, 20, 330, 78)))
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", 12)
	pc.add_child(c)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(56, 56)
	c.add_child(ring)
	ring.draw.connect(func() -> void:
		ring.draw_circle(Vector2(28, 28), 28, Color(0.06, 0.07, 0.09, 0.8))
		game.pad.word(ring, Vector2(28, 22), str(int(S["lvl"])), 24)
		game.pad.word(ring, Vector2(28, 42), "المستوى", 11, SUB))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	c.add_child(v)
	ui.lab(v, _name(), 19, TXT, HORIZONTAL_ALIGNMENT_LEFT)
	var xp := ProgressBar.new()
	xp.show_percentage = false
	xp.max_value = float(game.need_xp())
	xp.value = float(S["xp"])
	xp.custom_minimum_size.y = 9
	xp.fill_mode = ProgressBar.FILL_BEGIN_TO_END
	xp.add_theme_stylebox_override("background", ui.sb(Color(1, 1, 1, 0.18), 2, Color.TRANSPARENT, 0))
	xp.add_theme_stylebox_override("fill", ui.sb(GOLD, 2, Color.TRANSPARENT, 0))
	v.add_child(xp)
	var xl: Label = ui.lab(v, "%d / %d" % [int(S["xp"]), game.need_xp()], 14, SUB, HORIZONTAL_ALIGNMENT_LEFT)
	xl.text_direction = Control.TEXT_DIRECTION_LTR
	var tm := Control.new()
	w.add_child(_at(tm, 0, 0, Rect2(32, 104, 330, 30)))
	var pl: int = int(S["play"])
	var tl: Label = ui.lab(tm, "وقت اللعب  %02d:%02d" % [pl / 3600, pl / 60 % 60], 18, TXT, HORIZONTAL_ALIGNMENT_LEFT)
	tl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# فوگ بالنص: الدردشة
	_talk(w)
	# فوگ يمين: الفلوس والرموز
	var m := HBoxContainer.new()
	m.alignment = BoxContainer.ALIGNMENT_END
	m.add_theme_constant_override("separation", 9)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(m, 1, 0, Rect2(-440, 22, 408, 40)))
	m.add_child(ui.pic("cash", 32, Color("7ee2a0")))
	ui.lab(m, Data.full(int(S["money"]), int(S.get("cent", 0))), 27)
	var gp := Control.new()
	gp.custom_minimum_size.x = 12
	m.add_child(gp)
	m.add_child(ui.pg.gem(34))
	ui.lab(m, str(int(S["gem"])), 27)
	var gifts: int = ui.gifts()
	var ic := HBoxContainer.new()
	ic.alignment = BoxContainer.ALIGNMENT_END
	ic.add_theme_constant_override("separation", 10)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(ic, 1, 0, Rect2(-440, 68, 412, 56)))
	for q in [["task", "task", tasks, gifts], ["bug", "bug", func() -> void: game.rec.send(), 0], ["pals", "user", func() -> void: ui.pals.open(), 0], ["set", "gear", func() -> void: settings("screen"), 0], ["exit", "exit", quit, 0]]:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.name = "l_" + q[0]
		b.custom_minimum_size = Vector2(56, 56)
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, ui.sb(Color(1, 1, 1, 0.22 if z == "pressed" else 0.0), 8, Color.TRANSPARENT, 0))
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			q[2].call())
		ic.add_child(b)
		_row(b).add_child(ui.pic(q[1], 38))
		if int(q[3]) > 0:
			_dot(b, str(q[3]), Vector2(34, -2))
	# يمين: المهمات والأصدقاء والمدينة
	var r := VBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	w.add_child(_at(r, 1, 0, Rect2(-346, 136, 318, 330)))
	_banner(r, "lb_task", "المهمات", "خلص اليومية وخذ هديتك", "task", Color("6b4a24"), tasks, str(gifts) if gifts > 0 else "")
	_banner(r, "lb_pals", "الأصدقاء", "أضف، اكتم، احظر", "shake", Color("2f6b45"), func() -> void: ui.pals.open())
	_banner(r, "lb_city", "المدينة الجديدة", "اختار المدينة", "map", Color("28588a"), func() -> void: ui.cities(), "", "map")
	# يسار: سياراتي وملابسي
	var l := VBoxContainer.new()
	l.add_theme_constant_override("separation", 12)
	w.add_child(_at(l, 0, 0, Rect2(28, 146, 318, 330)))
	_banner(l, "lb_wear", "شكلي وملابسي", "الي تملكها، بدّلها من هنا", "clothes", Color("5b3f8f"), closet)
	_banner(l, "lb_acc", "حسابي", ("مسجّل بـ %s" % ("Google" if str(game.acc.tok.get("prov", "")) == "google" else "Discord")) if game.acc.on() else "سجّل حتى ينحفظ تقدمك", "key", Color("37424f"), func() -> void: settings("me"))
	# تحت بالنص: أربع أزرار
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	w.add_child(_at(g, 0.5, 1, Rect2(-262, -166, 524, 138)))
	for q in [["update", "التحديثات", "update", func() -> void: game.live.press()], ["news", "الأخبار", "bell", news], ["guide", "شلون ألعب", "info", ui.welcome], ["snd", "الصوت", "sound", func() -> void: settings("snd")]]:
		var b: Button = _glass(g, q[3])
		b.name = "l_" + q[0]
		b.custom_minimum_size = Vector2(255, 63)
		var br: HBoxContainer = _row(b, 14)
		ui.lab(br, q[1], 23)
		br.add_child(ui.pic(q[2], 34))
		if q[0] == "update" and game.live.has():
			_dot(b, "1", Vector2(238, -9))
	# تحت يسار: السيارة الي تطلع بيها
	if not S["cars"].is_empty():
		var q: Dictionary = S["cars"][clampi(int(S["cur"]), 0, S["cars"].size() - 1)]
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", ui.sb(Color(0.05, 0.06, 0.08, 0.62), 8, Color(1, 1, 1, 0.22), 8))
		w.add_child(_at(bx, 0, 1, Rect2(28, -108, 318, 80)))
		var b := HBoxContainer.new()
		b.add_theme_constant_override("separation", 8)
		bx.add_child(b)
		for i in 3:
			if i == 1:
				var bv := VBoxContainer.new()
				bv.add_theme_constant_override("separation", -3)
				bv.alignment = BoxContainer.ALIGNMENT_CENTER
				bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.add_child(bv)
				ui.lab(bv, "سيارة رجل الظل" if q.get("lent", false) else str(game.Cars.DATA[q["k"]].get("n", "سيارتك")), 22, TXT, HORIZONTAL_ALIGNMENT_CENTER)
				ui.lab(bv, "%d من %d   بانزين %d%%" % [int(S["cur"]) + 1, S["cars"].size(), int(float(q["f"]) * 100.0)], 16, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				var d: int = -1 if i == 0 else 1
				var n: Button = ui.btn(b, "", func() -> void:
					S["cur"] = posmod(int(S["cur"]) + d, S["cars"].size())
					lobby(), Color(1, 1, 1, 0.10), TXT, "left" if i == 0 else "right", 60.0)
				n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				n.custom_minimum_size.x = 56
				n.disabled = S["cars"].size() < 2
	# تحت يمين: لعب
	var go := Button.new()
	go.name = "go"
	go.focus_mode = Control.FOCUS_NONE
	for z in [["normal", Color("ffd92e")], ["hover", Color("ffd92e")], ["pressed", Color("fff08a")]]:
		go.add_theme_stylebox_override(z[0], ui.sb(z[1], 8, Color(1, 1, 1, 0.55), 6))
	go.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		ui.play())
	w.add_child(_at(go, 1, 1, Rect2(-346, -108, 318, 80)))
	var gr: HBoxContainer = _row(go, 18)
	ui.lab(gr, "لعب", 36, INK)
	var tri := Control.new()
	tri.custom_minimum_size = Vector2(30, 34)
	tri.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tri.draw.connect(func() -> void: tri.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(30, 17), Vector2(0, 34)]), INK))
	gr.add_child(tri)
	if gifts > 0:
		var gb: Button = ui.btn(w, "عندك هدايا، خذها", tasks, Color("ffd92e"), INK, "gift", 56.0, 21)
		gb.name = "l_gift"
		_at(gb, 1, 1, Rect2(-346, -178, 318, 58))


func _dot(b: Control, t: String, p: Vector2) -> void:
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func() -> void:
		d.draw_circle(Vector2(12, 12), 12, Color("3fcf83"))
		game.pad.word(d, Vector2(12, 12), t, 15))
	b.add_child(d)
	# بعد الاضافة: قبلها المكان ينقلب بالأجهزة العربية
	_at(d, 0, 0, Rect2(p, Vector2(24, 24)))


# بطاقة ملونة: اسم وسطر وأيقونة كبيرة
func _banner(p: Node, nm: String, a1: String, b1: String, k1: String, c: Color, cb: Callable, dot: String = "", pic: String = "") -> void:
	var b := Button.new()
	b.name = nm
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = false
	b.custom_minimum_size.y = 96
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, ui.sb(Color(c.lightened(0.15) if z == "pressed" else c, 0.88), 6, Color(1, 1, 1, 0.34), 0))
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		cb.call())
	p.add_child(b)
	if pic != "":
		var im: TextureRect = ui.pg.photo(pic, true)
		im.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		im.offset_left = 2
		im.offset_top = 2
		im.offset_right = -2
		im.offset_bottom = -2
		im.modulate = Color(0.55, 0.6, 0.66)
		im.clip_contents = true
		b.add_child(im)
	var r: HBoxContainer = _row(b, 14)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(v)
	ui.lab(v, a1, 24, TXT, HORIZONTAL_ALIGNMENT_RIGHT)
	ui.lab(v, b1, 15, Color(1, 1, 1, 0.78), HORIZONTAL_ALIGNMENT_RIGHT)
	r.add_child(ui.pic(k1, 50))
	if dot != "":
		_dot(b, dot, Vector2(-8, -8))


# الدردشة قبل الدخول: نفس دردشة المدينة
var tlist: VBoxContainer = null


func _talk(w: Control) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(_at(v, 0.5, 0, Rect2(-240, 26, 480, 150)))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	v.add_child(r)
	var e := LineEdit.new()
	e.name = "tline"
	e.placeholder_text = "اكتب رسالتك"
	e.max_length = 90
	e.custom_minimum_size.y = 50
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.text_direction = Control.TEXT_DIRECTION_RTL
	e.add_theme_font_size_override("font_size", 19)
	for z in ["normal", "focus"]:
		e.add_theme_stylebox_override(z, ui.sb(Color(0.08, 0.09, 0.11, 0.78), 5, LITE if z == "focus" else Color.TRANSPARENT, 10))
	r.add_child(e)
	var send := func(t: String) -> void:
		if t.strip_edges() == "":
			return
		if not game.net.joined:
			ui.toast("بعدنا ما اتصلنا. انتظر ثانية", true)
		elif game.net.say(t):
			e.text = ""
			e.release_focus()
		else:
			ui.toast("شوية شوية، انتظر ثانية")
	e.text_submitted.connect(send)
	var b: Button = _glass(r, func() -> void: send.call(e.text))
	b.custom_minimum_size = Vector2(62, 50)
	var ar := TextureRect.new()
	ar.texture = ui.Pages.tex("ic_send")
	ar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ar.custom_minimum_size = Vector2(30, 30)
	ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row(b).add_child(ar)
	tlist = VBoxContainer.new()
	tlist.add_theme_constant_override("separation", 3)
	tlist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tlist)
	talk_fill()


func talk_fill() -> void:
	if tlist == null or not is_instance_valid(tlist):
		return
	for c in tlist.get_children():
		tlist.remove_child(c)
		c.queue_free()
	var l: Array = game.net.log_l
	for i in range(maxi(0, l.size() - 2), l.size()):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", ui.sb(Color(0.06, 0.07, 0.09, 0.62), 5, Color.TRANSPARENT, 6))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlist.add_child(p)
		var t: Label = ui.lab(p, "%s: %s" % [l[i][0], l[i][1]], 18, Color("ffe08a"), HORIZONTAL_ALIGNMENT_RIGHT)
		t.clip_text = true


# خزانة اللاعب: الي يملكها بس
func closet() -> void:
	for s in game.world.J["spot"]:
		if s["k"] == "clothes":
			ui.spot = s
			break
	ui.pg.wear_open()
	ui.pg.mine = true
	ui.pg.wear()


# ============ شاشة الصورة: التحميل والتحديث ============

func art(kind: String) -> Control:
	var w: Control = _win(kind)
	var bg := ColorRect.new()
	bg.color = Color("0c1016")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(bg)
	var im: TextureRect = ui.pg.photo("hero", true)
	im.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(im)
	_shade(w, Vector2(0, 1), Vector2(0, 0.45), 0.94)
	_shade(w, Vector2(0, 0), Vector2(0, 0.38), 0.85)
	# فوگ: العنوان والشرح (ينزل لسطر ثاني إذا طال). جوّه: الشريط والأرقام
	var up := VBoxContainer.new()
	up.add_theme_constant_override("separation", 4)
	up.anchor_right = 1.0
	up.offset_left = 60
	up.offset_right = -60
	up.offset_top = 34
	w.add_child(up)
	var head: Label = ui.lab(up, "", 44, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var line: Label = ui.lab(up, "", 23, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	for q in [head, line]:
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.add_theme_constant_override("outline_size", 8)
		q.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.06, 0.75))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.anchor_right = 1.0
	v.anchor_top = 1.0
	v.anchor_bottom = 1.0
	v.offset_left = 60
	v.offset_right = -60
	v.offset_top = -140
	v.offset_bottom = -30
	v.alignment = BoxContainer.ALIGNMENT_END
	w.add_child(v)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	b.custom_minimum_size.y = 14
	b.add_theme_stylebox_override("background", ui.sb(Color(1, 1, 1, 0.18), 3, Color.TRANSPARENT, 0))
	b.add_theme_stylebox_override("fill", ui.sb(GOLD, 3, Color.TRANSPARENT, 0))
	v.add_child(b)
	var r2 := HBoxContainer.new()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.add_theme_constant_override("separation", 22)
	v.add_child(r2)
	var pc: Label = ui.lab(r2, "", 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var sz: Label = ui.lab(r2, "", 23, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var num: Label = ui.lab(v, "", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	for q in [["bar", b], ["head", head], ["num", num], ["pc", pc], ["sz", sz], ["line", line], ["v", v]]:
		w.set_meta(q[0], q[1])
	return w


func update_page(n: int, t: String) -> void:
	var was: String = ui.kind
	if game.stage != null:
		game.stage_clear()
	var w: Control = art("update")
	w.set_meta("was", was)
	(w.get_meta("head") as Label).text = "تحديث %d" % n
	(w.get_meta("num") as Label).text = "عندك " + game.live.name_v()
	(w.get_meta("line") as Label).text = t if t != "" else "ننزل التحديث"


func update_bar(x: float, t: String) -> void:
	if ui.kind != "update":
		return
	(ui.win.get_meta("bar") as ProgressBar).value = x
	(ui.win.get_meta("pc") as Label).text = "%d%%" % int(x * 100.0)
	(ui.win.get_meta("sz") as Label).text = t


# نسخة قديمة: لازم ينزل التحديث حتى يدخل
func must_page(n: int, t: String, go: Callable) -> void:
	update_page(n, t)
	var w: Control = ui.win
	(w.get_meta("bar") as ProgressBar).visible = false
	(w.get_meta("head") as Label).text = "لازم تنزل التحديث"
	# التصليح يبقى بنفس رقم التحديث، فما نكتب نفس الرقم مرتين
	(w.get_meta("num") as Label).text = "عندك نسخة قديمة" if n == game.live.ver else "عندك %s، والجديد تحديث %d" % [game.live.name_v(), n]
	var dk := ColorRect.new()
	dk.color = Color(0.02, 0.03, 0.05, 0.42)
	dk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(dk)
	w.move_child(dk, 2)
	var l: Label = w.get_meta("line")
	l.text = (t + "\n" if t != "" else "") + "النسخة القديمة ما تشتغل بعد. تقدمك محفوظ"
	_two(w, "نزّل التحديث", go)


func _two(w: Control, a: String, go: Callable) -> void:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 14)
	w.add_child(_at(r, 0.5, 1, Rect2(-260, -262, 520, 62)))
	ui.btn(r, a, go, GOLD, INK, "update", 60.0, 22).name = "again"
	ui.btn(r, "اطلع من اللعبة", func() -> void: game.get_tree().quit(), STEEL, TXT, "", 60.0, 21).name = "no"


func update_fail(again: Callable) -> void:
	if ui.kind != "update":
		return
	(ui.win.get_meta("line") as Label).text = "انقطع النت والتحديث ما كمل"
	_two(ui.win, "جرّب مرة ثانية", again)


func quit() -> void:
	ui.ask("تطلع من اللعبة؟", "تقدمك محفوظ", "اي، اطلع", func() -> void: game.get_tree().quit(), lobby)


func tasks() -> void:
	ui.tasks()


# شنو الجديد بهذي النسخة
func news() -> void:
	var v: VBoxContainer = ui.open("news", "التحديثات", "bell", 700.0, GOLD, lobby)
	var s: VBoxContainer = ui.scroll(v, 12)
	for q in [["user", "شخصيات جديدة", "جسم ووجه وشعر وملابس كل وحدة لحالها، وتختار شكلك"], ["car", "الماطورات", "أربعة أنواع ويه الخوذة، وتوگع إذا دعمت بقوة"], ["fix", "طعجات وخدوش", "الدعمة القوية تطعج السيارة، والتصليح يرجعها"], ["shake", "ويه اللاعبين", "سلّم، ارقصوا سوا، أصدقاء، كتم وحظر"], ["clothes", "ملابس عراقية", "دشداشة وشماغ وعگال وعباية وحجاب"], ["chat", "الدردشة على الشاشة", "آخر ثلاث رسايل، وتكتب بدون ما توگف"]]:
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX, 14, Color.TRANSPARENT, 12))
		s.add_child(bx)
		var r: HBoxContainer = ui.row(bx, 16)
		r.add_child(ui.pic(q[0], 44, GOLD))
		var c: VBoxContainer = ui.col(r, 0)
		ui.lab(c, q[1], 23)
		var l: Label = ui.lab(c, q[2], 18, SUB)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# ============ الإعدادات ============
const RAIL := [["screen", "الرسوميات", "screen"], ["ctl", "التحكم", "pad"], ["snd", "الصوت", "sound"], ["me", "ملفي", "user"], ["more", "إضافات", "menu"]]
var tab: String = "screen"
var sv: float = 0.0
var sc: ScrollContainer = null


func settings(t: String) -> void:
	if t == "about":
		t = "more"
	var same: bool = t == tab and ui.kind == "settings"
	sv = float(sc.scroll_vertical) if same and sc != null and is_instance_valid(sc) else 0.0
	tab = t
	var back := func() -> void:
		game.save()
		game.apply_settings()
		if game.mode != "menu":
			ui.menu()
		elif view == "lobby":
			lobby()
		else:
			title()
	var w: Control = _win("settings")
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.25, 1)
	var gd := Gradient.new()
	gd.colors = PackedColorArray([Color("20262d"), Color("404c58")])
	gt.gradient = gd
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(bg)
	# شريط الأقسام على اليمين، لأن الكتابة من اليمين
	var rl := ColorRect.new()
	rl.color = Color("171b21")
	rl.anchor_left = 1.0
	rl.anchor_right = 1.0
	rl.anchor_bottom = 1.0
	rl.offset_left = -150
	w.add_child(rl)
	var rv := VBoxContainer.new()
	rv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rv.add_theme_constant_override("separation", 0)
	rl.add_child(rv)
	var bk: Button = ui.btn(rv, "", back, Color("2b323a"), TXT, "back", 76.0)
	bk.name = "close"
	for q in RAIL:
		var on: bool = q[0] == t
		var b: Button = ui.btn(rv, "", func() -> void: settings(q[0]), Color("5a6975") if on else Color("171b21"), TXT, "", 96.0)
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, ui.sb(Color("5a6975") if on else Color("171b21"), 0, Color.TRANSPARENT, 0))
		b.name = q[0]
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		var i: TextureRect = ui.pic(q[2], 40)
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(i)
		ui.lab(c, q[1], 17, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	# الرأس
	var h := HBoxContainer.new()
	h.anchor_right = 1.0
	h.offset_left = 180
	h.offset_right = -36
	h.offset_bottom = 76
	h.layout_direction = Control.LAYOUT_DIRECTION_RTL
	w.add_child(h)
	var tl: Label = ui.lab(h, "إعدادات اللعبة", 26)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bug: Button = ui.btn(h, "", func() -> void: game.rec.send(), Color(1, 1, 1, 0.0), SUB, "bug", 60.0)
	bug.size_flags_horizontal = Control.SIZE_SHRINK_END
	bug.custom_minimum_size.x = 60
	bug.name = "bug"
	var ln := ColorRect.new()
	ln.color = Color(1, 1, 1, 0.14)
	ln.anchor_right = 1.0
	ln.offset_left = 30
	ln.offset_right = -175
	ln.offset_top = 77
	ln.offset_bottom = 79
	w.add_child(ln)
	sc = ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 36
	sc.offset_right = -180
	sc.offset_top = 82
	sc.offset_bottom = -8
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 14
	w.add_child(sc)
	var s := VBoxContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_theme_constant_override("separation", 0)
	s.layout_direction = Control.LAYOUT_DIRECTION_RTL
	sc.add_child(s)
	_fill(s, t)
	if sv > 0.0:
		var z: ScrollContainer = sc
		await game.get_tree().process_frame
		if is_instance_valid(z):
			z.scroll_vertical = int(sv)


func _fill(s: VBoxContainer, t: String) -> void:
	var S: Dictionary = game.S["set"]
	var again := func() -> void:
		game.apply_settings()
		settings(t)
	var put := func(key: String) -> Callable:
		return func(x: Variant) -> void:
			S[key] = x
			again.call()
	match t:
		"screen":
			_part(s, "الإعدادات الجاهزة")
			_cards(s, [["خفيفة", 0, "q0"], ["متوسطة", 1, "q1"], ["عالية", 2, "q2"]], int(S["q"]), func(x: int) -> void:
				S["q"] = x
				S["res"] = x
				S["sh"] = x
				S["far"] = [0.7, 1.0, 1.2][x]
				S["aa"] = x > 0
				S["glow"] = x == 2
				again.call(), "مناسبة لجهازك" if game.low_n == 0 else "")
			_part(s, "إعدادات عامة")
			_pick(s, "أعلى عدد إطارات بالثانية", [["30", 30], ["45", 45], ["60", 60], ["90", 90]], int(S["fps"]), put.call("fps"))
			_slide(s, "مسافة الرسم", float(S.get("far", 1.0)), 0.5, 1.5, func(x: float) -> void:
				S["far"] = x
				game.apply_settings())
			_pick(s, "دقة الصورة", [["منخفضة", 0], ["متوسطة", 1], ["عالية", 2]], int(S.get("res", S["q"])), put.call("res"))
			_pick(s, "الظلال", [["بدون", 0], ["متوسطة", 1], ["عالية", 2]], int(S.get("sh", 1)), put.call("sh"))
			_check(s, "تنعيم الحواف", bool(S.get("aa", true)), put.call("aa"))
			_part(s, "التأثيرات")
			_check(s, "الدخان والغبار", bool(S.get("fx", true)), put.call("fx"))
			_check(s, "توهج الأضوية", bool(S.get("glow", false)), put.call("glow"))
			_check(s, "الضباب البعيد", bool(S.get("fog", true)), put.call("fog"))
			_part(s, "الواجهة")
			_check(s, "أسماء اللاعبين فوگ راسهم", bool(S.get("tags", true)), put.call("tags"))
			_check(s, "أرقام الأداء على الشاشة", bool(S["info"]), put.call("info"))
		"ctl":
			_part(s, "سياقة السيارة")
			_steer(s, str(S.get("steer", "btn")), put.call("steer"))
			_part(s, "عناصر التحكم")
			_pick(s, "عصا المشي", [["ثابتة", 0], ["وين ما تلمس", 1]], int(S.get("free", 1)), put.call("free"))
			_slide(s, "حجم الأزرار", float(S["size"]), 0.8, 1.3, func(x: float) -> void:
				S["size"] = x
				game.pad.big = x)
			_part(s, "الكاميرا")
			_slide(s, "حساسية الكاميرا يمين ويسار", float(S["sens"]), 0.3, 2.0, func(x: float) -> void: S["sens"] = x)
			_slide(s, "حساسية الكاميرا فوگ وجوّه", float(S.get("sensy", S["sens"])), 0.3, 2.0, func(x: float) -> void: S["sensy"] = x)
			_check(s, "الكاميرا ترجع ورا اللاعب وحدها", bool(S.get("auto", true)), put.call("auto"))
			_part(s, "القياس")
			_pick(s, "السرعة", [["كم/س", 0], ["ميل/س", 1]], int(S.get("mph", 0)), put.call("mph"))
		"snd":
			_part(s, "الصوت")
			for q in [["all", "الصوت العام"], ["music", "الموسيقى والراديو"], ["eng", "السيارات"], ["fx", "المؤثرات"], ["people", "الناس والمدينة"]]:
				_slide(s, q[1], float(S["vol"].get(q[0], game.snd.vol[q[0]])), 0.0, 1.0, func(x: float) -> void:
					S["vol"][q[0]] = x
					game.snd.vol[q[0]] = x
					game.snd.apply())
			_part(s, "أخرى")
			_check(s, "كتم الدردشة", bool(S.get("hush", false)), func(x: bool) -> void:
				S["hush"] = x
				ui.mini_chat()
				again.call())
		"me":
			var A: Node = game.acc
			_part(s, "الاسم")
			var e := LineEdit.new()
			e.name = "nick"
			e.text = str(game.S["name"])
			e.placeholder_text = "اكتب اسمك"
			e.max_length = 14
			e.custom_minimum_size = Vector2(420, 56)
			e.alignment = HORIZONTAL_ALIGNMENT_RIGHT
			e.add_theme_font_size_override("font_size", 22)
			for z in ["normal", "focus"]:
				e.add_theme_stylebox_override(z, ui.sb(Color("1d232a"), 6, LITE if z == "focus" else Color(1, 1, 1, 0.16), 12))
			e.text_changed.connect(func(x: String) -> void: game.S["name"] = game.Online.clean(x, 14))
			_line(s, "اسمك باللعبة").add_child(e)
			if game.S["made"] and A.st in ["in", "guest"]:
				_part(s, "البداية من جديد")
				_small(_line(s, "تنمسح الفلوس والسيارات والملابس والمستوى"), "حذف البيانات", ui.wipe_ask, "wipe", RED)
			_part(s, "الحساب")
			var inn: bool = A.on()
			var pn: String = "Google" if str(A.tok.get("prov", "")) == "google" else "Discord"
			var r: HBoxContainer = _line(s, "مسجّل بـ %s: %s" % [pn, A.title()] if inn else "انت ضيف. تقدمك محفوظ بهذا الجهاز بس")
			_small(r, "بدّل الحساب" if inn else "سجّل دخول", func() -> void:
				if game.mode == "menu":
					title()
					if inn:
						bye()
					else:
						providers("")
				else:
					ui.account(""), "acc")
			_small(_line(s, "سياسة الخصوصية"), "افتح", func() -> void: OS.shell_open(A.URL + "/functions/v1/login/privacy"), "priv")
		_:
			_part(s, "الأونلاين")
			_check(s, "العب ويه الناس", bool(S.get("net", true)), put.call("net"))
			_small(_line(s, "اللعب بدون إنترنت (هوتسبوت)"), "شلون؟", ui.near_help, "near")
			_small(_line(s, "الأصدقاء والمحظورين"), "افتح", func() -> void: ui.pals.open(), "pals")
			_part(s, "اللعبة")
			_small(_line(s, "نسخة " + game.live.name_v()), "تحديث", func() -> void: game.live.press(), "update", GREEN if game.live.has() else Color.TRANSPARENT)
			_small(_line(s, "إرسال تقرير بالأخطاء"), "إرسال", func() -> void: game.rec.send(), "send")
			_part(s, "أصحاب المجسمات")
			var l: Label = ui.lab(s, FileAccess.get_file_as_string("res://data/credits.txt"), 16, SUB, HORIZONTAL_ALIGNMENT_RIGHT)
			l.text_direction = Control.TEXT_DIRECTION_LTR
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var end := Control.new()
	end.custom_minimum_size.y = 30
	s.add_child(end)


func _part(s: Node, t: String) -> void:
	var l: Label = ui.lab(s, t, 20, SUB)
	l.custom_minimum_size.y = 62
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


# سطر: الاسم على اليمين والاختيار على اليسار، وخط خفيف جوّاه
func _line(s: Node, t: String) -> HBoxContainer:
	var r: HBoxContainer = ui.row(s, 12)
	r.custom_minimum_size.y = 72
	var l: Label = ui.lab(r, t, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.08)
	c.custom_minimum_size.y = 1
	s.add_child(c)
	return r


func _block(p: Node, t: String, on: bool, cb: Callable, wide: float) -> Button:
	var b: Button = ui.btn(p, t, cb, LITE if on else Color(0, 0, 0, 0.0), DARKT if on else TXT, "", 50.0, 20)
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, ui.sb(LITE if on or z == "pressed" else Color(0, 0, 0, 0.0), 5, Color.TRANSPARENT, 6))
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size.x = wide
	return b


func _small(r: Node, t: String, cb: Callable, nm: String, c: Color = Color.TRANSPARENT) -> void:
	var b: Button = _block(r, t, false, cb, 190.0)
	b.name = nm
	for z in ["normal", "hover"]:
		b.add_theme_stylebox_override(z, ui.sb(Color("55626f") if c.a == 0.0 else c, 5, Color(1, 1, 1, 0.22), 6))


func _pick(s: Node, t: String, l: Array, now: int, cb: Callable) -> void:
	var r: HBoxContainer = _line(s, t)
	for q in l:
		_block(r, q[0], int(q[1]) == now, func() -> void: cb.call(q[1]), 142.0).name = "p%s" % q[1]


func _check(s: Node, t: String, on: bool, cb: Callable) -> void:
	var r: HBoxContainer = _line(s, t)
	var b: Button = _block(r, "", on, func() -> void: cb.call(not on), 40.0)
	b.custom_minimum_size = Vector2(40, 40)
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, ui.sb(LITE if on else Color("171b21"), 4, LITE if on else Color(1, 1, 1, 0.45), 2))
	if on:
		_row(b).add_child(ui.pic("check", 26, DARKT))


func _slide(s: Node, t: String, v0: float, lo: float, hi: float, cb: Callable) -> void:
	var r: HBoxContainer = _line(s, t)
	var n: Label = ui.lab(r, "%d%%" % int(round(v0 * 100.0)), 20, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	n.custom_minimum_size.x = 90
	var h := HSlider.new()
	h.min_value = lo
	h.max_value = hi
	h.step = 0.05
	h.value = v0
	h.custom_minimum_size = Vector2(420, 50)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.layout_direction = Control.LAYOUT_DIRECTION_LTR
	h.focus_mode = Control.FOCUS_NONE
	h.add_theme_stylebox_override("slider", ui.sb(Color("171b21"), 2, Color.TRANSPARENT, 5))
	h.add_theme_stylebox_override("grabber_area", ui.sb(Color.WHITE, 2, Color.TRANSPARENT, 5))
	h.add_theme_stylebox_override("grabber_area_highlight", ui.sb(Color.WHITE, 2, Color.TRANSPARENT, 5))
	if grab == null:
		var im := Image.create(34, 40, false, Image.FORMAT_RGBA8)
		im.fill(LITE)
		for x in [10, 16, 22]:
			im.fill_rect(Rect2i(x, 11, 2, 18), DARKT)
		grab = ImageTexture.create_from_image(im)
	for z in ["grabber", "grabber_highlight"]:
		h.add_theme_icon_override(z, grab)
	h.value_changed.connect(func(x: float) -> void:
		n.text = "%d%%" % int(round(x * 100.0))
		cb.call(x))
	r.add_child(h)


static var grab: ImageTexture = null


# بطاقات بصورة
func _cards(s: Node, l: Array, now: int, cb: Callable, _tip: String) -> void:
	var r: HBoxContainer = ui.row(s, 18)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in l:
		var on: bool = int(q[1]) == now
		var b: Button = _block(r, "", on, func() -> void: cb.call(q[1]), 250.0)
		b.name = "p%s" % q[1]
		b.custom_minimum_size = Vector2(250, 206)
		for z in ["normal", "hover"]:
			b.add_theme_stylebox_override(z, ui.sb(LITE if on else Color("20262d"), 6, Color.TRANSPARENT, 0))
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.offset_left = 6
		c.offset_right = -6
		c.offset_bottom = -6
		c.add_theme_constant_override("separation", 2)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		var t: Label = ui.lab(c, q[0], 20, DARKT if on else TXT, HORIZONTAL_ALIGNMENT_CENTER)
		t.custom_minimum_size.y = 38
		var im: TextureRect = ui.pg.photo(q[2], true)
		im.size_flags_vertical = Control.SIZE_EXPAND_FILL
		im.clip_contents = true
		c.add_child(im)


# شلون يستدير: أسهم، شريط، عصا
func _steer(s: Node, now: String, cb: Callable) -> void:
	var r: HBoxContainer = ui.row(s, 18)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in [["btn", "أسهم"], ["bar", "شريط سحب"], ["stick", "عصا"]]:
		var on: bool = q[0] == now
		var b: Button = _block(r, "", on, func() -> void: cb.call(q[0]), 250.0)
		b.name = "s_" + q[0]
		b.custom_minimum_size = Vector2(250, 190)
		for z in ["normal", "hover"]:
			b.add_theme_stylebox_override(z, ui.sb(LITE if on else Color("20262d"), 6, Color.TRANSPARENT, 0))
		b.draw.connect(func() -> void:
			var o := Rect2(6, 40, b.size.x - 12, b.size.y - 46)
			b.draw_rect(o, Color("2a3440"))
			var c := Vector2(72, 118)
			var wh := Color(1, 1, 1, 0.92)
			if q[0] == "btn":
				for i in 2:
					var p: Vector2 = c + Vector2(-26 + 56 * i, 0)
					b.draw_circle(p, 24, wh)
					var d: float = -1.0 if i == 0 else 1.0
					b.draw_polyline(PackedVector2Array([p + Vector2(-4 * d, -9), p + Vector2(5 * d, 0), p + Vector2(-4 * d, 9)]), DARKT, 5.0, true)
			elif q[0] == "bar":
				b.draw_style_box(ui.sb(wh, 23, Color.TRANSPARENT, 0), Rect2(c - Vector2(54, 23), Vector2(108, 46)))
				b.draw_circle(c, 18, DARKT)
			else:
				b.draw_circle(c, 40, Color(1, 1, 1, 0.35))
				b.draw_circle(c + Vector2(12, 0), 20, wh)
			b.draw_style_box(ui.sb(Color(1, 1, 1, 0.55), 6, Color.TRANSPARENT, 0), Rect2(b.size.x - 62, 84, 32, 70))
			b.draw_style_box(ui.sb(Color(1, 1, 1, 0.35), 6, Color.TRANSPARENT, 0), Rect2(b.size.x - 116, 112, 44, 42)))
		var t: Label = ui.lab(b, q[1], 20, DARKT if on else TXT, HORIZONTAL_ALIGNMENT_CENTER)
		t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		t.offset_bottom = 38
