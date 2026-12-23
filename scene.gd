extends Node
# مشاهد قصيرة مثل الألعاب الكبيرة: توقيع بيع السيارة بالمكتب. تنعرض عند صاحبها بس، والعالم يكمّل

const Buf = preload("res://meshbuf.gd")
const AT := Vector3(4600.0, 0.0, 4600.0)
const LONG := 13.4

var game: Variant = null
var on: bool = false
var t: float = 0.0
# بالفحص التلقائي نطفيها حتى ما توقف الباقي
var mute: bool = false
var root: Node3D = null
var me: Node3D
var he: Node3D
var pen: Node3D
var paper: Node3D
var cash: Node3D
var name_l: Label3D
var info: Dictionary = {}
var ui: Control = null
var line: Label
var shade: ColorRect
var said: int = -1
var hits: Dictionary = {}


# buy: اللاعب يشتري من واحد. وإذا لا، اللاعب يبيع
func deal(buy: bool, car: String, price: int, look: Dictionary, nm: String) -> void:
	if mute or on or game.mode != "play":
		return
	info = {"buy": buy, "car": car, "price": price, "n": nm}
	on = true
	t = 0.0
	said = -1
	hits = {}
	_office()
	_people(look)
	_bars()
	game.joy = Vector2.ZERO
	game.stick_id = -1
	game.gas_id = -1
	game.brake_id = -1
	game.run_lock = false
	game.me_v = 0.0
	game.v = 0.0
	game.toast_lbl.visible = false
	game._hud()
	game._ctl_show()


func skip() -> void:
	if on and t < LONG - 0.5:
		game.sounds.hit("click")
		t = LONG - 0.5


func stop() -> void:
	if root != null:
		root.queue_free()
		root = null
	if ui != null:
		ui.queue_free()
		ui = null
	if not on:
		return
	on = false
	game.b_skip.visible = false
	game._hud()


# ============ المكتب ============

func _office() -> void:
	root = Node3D.new()
	root.position = AT
	game.add_child(root)
	var o := Buf.new()
	# گاع وحيطان وسگف
	o.box(0.6, -0.1, 0, 7.4, 0.1, 6.4, "b98f63")
	for i in 9:
		o.box(-2.9 + i * 0.86, 0.002, 0, 0.02, 0.002, 6.4, "9c7549")
	o.box(0.6, 0, -3.25, 7.4, 3.1, 0.1, "e9ddc6")
	o.box(0.6, 0, 3.25, 7.4, 3.1, 0.1, "e9ddc6")
	o.box(-3.15, 0, 0, 0.1, 3.1, 6.4, "dccfb4")
	o.box(4.35, 0, 0, 0.1, 3.1, 6.4, "dccfb4")
	o.box(0.6, 3.1, 0, 7.4, 0.1, 6.4, "f4efe3")
	for z in [-3.18, 3.18]:
		o.box(0.6, 0, z, 7.4, 0.95, 0.06, "0c6f78")
		o.box(0.6, 0.95, z, 7.4, 0.06, 0.09, "e9d3a4")
	for x in [-3.08, 4.28]:
		o.box(x, 0, 0, 0.06, 0.95, 6.4, "0c6f78")
		o.box(x, 0.95, 0, 0.09, 0.06, 6.4, "e9d3a4")
	# سجادة
	o.box(0.3, 0.004, 0, 4.4, 0.012, 3.6, "8e2a2a")
	o.box(0.3, 0.010, 0, 3.9, 0.010, 3.1, "a83b34")
	o.box(0.3, 0.014, 0, 3.2, 0.010, 2.4, "c99a4b")
	o.box(0.3, 0.018, 0, 3.0, 0.010, 2.2, "8e2a2a")
	# الميز
	o.box(0, 0.72, 0, 1.9, 0.055, 0.92, "7a4a26")
	o.box(0, 0.70, 0, 1.84, 0.02, 0.86, "5b3519")
	for x in [-0.78, 0.78]:
		o.box(x, 0, 0, 0.30, 0.70, 0.78, "693f20")
		for k in 3:
			o.box(x, 0.10 + k * 0.21, -0.395, 0.25, 0.17, 0.02, "7f5030")
			o.box(x, 0.175 + k * 0.21, -0.41, 0.08, 0.02, 0.02, "e9d3a4")
	o.box(0, 0.25, 0.30, 1.3, 0.45, 0.03, "693f20")
	# كراسي
	for q in [[0.98, 1.0, "3c5561"], [-0.98, -1.0, "8a5430"]]:
		o.box(0, 0.42, q[0], 0.54, 0.09, 0.52, q[2])
		o.box(0, 0.05, q[0], 0.08, 0.38, 0.08, "33505a")
		o.box(0, 0.02, q[0], 0.46, 0.05, 0.46, "33505a")
		o.box(0, 0.52, q[0] + 0.27 * q[1], 0.54, 0.62, 0.08, q[2])
	# أغراض الميز: ملفات، تلفون، استكان چاي
	for k in 3:
		o.box(-0.70 + k * 0.012, 0.775 + k * 0.03, -0.22 - k * 0.01, 0.24, 0.028, 0.33, ["1f7fd1", "e9d3a4", "c4625a"][k])
	o.box(0.70, 0.775, -0.26, 0.20, 0.05, 0.24, "20292d")
	o.box(0.70, 0.825, -0.26, 0.07, 0.04, 0.26, "33505a")
	for q in [Vector2(0.48, 0.26), Vector2(-0.34, -0.30)]:
		o.cyl(q.x, 0.775, q.y, 0.065, 0.075, 0.012, 14, "f4f1ea")
		o.cyl(q.x, 0.787, q.y, 0.026, 0.034, 0.075, 12, "9a3b14")
	# كنتور ملفات وصور سيارات عالحايط
	o.box(3.95, 0, -2.2, 0.6, 1.9, 1.5, "5b6f77")
	for k in 4:
		o.box(3.63, 0.12 + k * 0.45, -2.2, 0.03, 0.38, 1.4, "71868f")
		o.box(3.60, 0.30 + k * 0.45, -2.2, 0.03, 0.03, 0.3, "e9eef0")
	for q in [[2.3, "1f7fd1"], [-2.2, "e8432e"]]:
		o.box(q[0], 1.45, -3.17, 1.0, 0.7, 0.04, "f4f1ea")
		o.box(q[0], 1.51, -3.14, 0.88, 0.58, 0.02, "cfe3da")
		o.box(q[0], 1.62, -3.12, 0.62, 0.12, 0.02, q[1])
		o.box(q[0] - 0.03, 1.74, -3.12, 0.34, 0.10, 0.02, q[1])
		for m in [-0.18, 0.18]:
			o.cyl(q[0] + m, 1.56, -3.11, 0.07, 0.07, 0.10, 10, "20292d")
	# شباك ونور النهار
	o.box(-3.09, 1.0, 0.4, 0.05, 1.5, 2.3, "f4f1ea")
	o.quad_uv(Vector3(-3.05, 1.08, 1.47), Vector3(-3.05, 1.08, -0.67), Vector3(-3.05, 2.42, -0.67), Vector3(-3.05, 2.42, 1.47), Color("bfe4f2") if game.dark < 0.4 else Color("16303c"), Buf.GLOW if game.dark < 0.4 else Buf.PLAIN)
	o.box(-3.03, 1.0, 0.4, 0.05, 1.5, 0.06, "f4f1ea")
	o.quad_uv(Vector3(-0.4, 3.09, 0.4), Vector3(1.0, 3.09, 0.4), Vector3(1.0, 3.09, -0.4), Vector3(-0.4, 3.09, -0.4), Color("fff3d6"), Buf.GLOW)
	# نخلة صغيرة بسندانة
	o.cyl(-2.5, 0, -2.5, 0.20, 0.27, 0.42, 12, "b5452c")
	for k in 9:
		var a: float = k * TAU / 9.0
		o.bar(Vector3(-2.5, 0.4, -2.5), Vector3(-2.5 + sin(a) * 0.45, 1.05 + (k % 3) * 0.2, -2.5 + cos(a) * 0.45), 0.05, "1f8a55")
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(game.city.mat)
	root.add_child(mi)
	# العلم ورا البايع
	var fl: MeshInstance3D = game.city.flags.cloth(1.5, 0.0, 6)
	fl.position = Vector3(-0.75, 2.35, -3.12)
	root.add_child(fl)
	if game.gfx_safe < 1:
		var l := OmniLight3D.new()
		l.position = Vector3(0.6, 2.7, 0.5)
		l.omni_range = 7.0
		l.light_energy = 0.55 + game.dark * 1.1
		l.light_color = Color("ffe6bf")
		root.add_child(l)
	_paper()
	_cash()


func _text(p: Node3D, s: String, at: Vector3, px: float, col: Color, w: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = game.font
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = px
	l.modulate = col
	l.rotation = Vector3(-PI / 2.0, 0, 0)
	l.position = at
	l.shaded = false
	if w > 0.0:
		l.pixel_size = minf(px, w / maxf(game.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
	p.add_child(l)
	return l


# ورقة البيع: عنوان، السيارة، السعر، ومكان التوقيع
func _paper() -> void:
	paper = Node3D.new()
	var o := Buf.new()
	o.box(0, 0, 0, 0.30, 0.003, 0.40, "fbf8ef")
	o.box(0, 0.003, -0.115, 0.26, 0.001, 0.003, "0c6f78")
	o.box(0, 0.003, 0.135, 0.17, 0.001, 0.002, "33505a")
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(game.city.mat)
	paper.add_child(mi)
	var ink := Color("16303c")
	_text(paper, "ورقة بيع سيارة", Vector3(0, 0.006, -0.15), 0.00062, Color("0c6f78"))
	_text(paper, info["car"], Vector3(0, 0.006, -0.075), 0.00046, ink, 0.26)
	_text(paper, "السعر: " + game.money(info["price"]), Vector3(0, 0.006, -0.025), 0.00046, ink, 0.26)
	_text(paper, ("البائع: %s" if info["buy"] else "المشتري: %s") % info["n"], Vector3(0, 0.006, 0.025), 0.00042, ink, 0.26)
	_text(paper, "التوقيع", Vector3(0.105, 0.006, 0.105), 0.00034, Color("5b6f77"))
	name_l = _text(paper, "", Vector3(-0.005, 0.007, 0.112), 0.00062, Color("1f3fb0"))
	root.add_child(paper)
	pen = Node3D.new()
	var p := Buf.new()
	p.cyl(0, 0.012, 0, 0.0045, 0.0045, 0.12, 8, "1f3fb0")
	p.cyl(0, 0.0, 0, 0.0008, 0.0045, 0.012, 8, "d9c39a")
	p.cyl(0, 0.128, 0, 0.0048, 0.004, 0.018, 8, "20292d")
	var pi2 := MeshInstance3D.new()
	pi2.mesh = p.mesh(game.city.mat)
	pi2.rotation = Vector3(0.55, 0, -0.35)
	pen.add_child(pi2)
	root.add_child(pen)


func _cash() -> void:
	cash = Node3D.new()
	var o := Buf.new()
	for q in [[-0.09, 0.0, 0.0], [0.09, 0.0, 0.0], [0.0, 0.036, 0.0]]:
		o.box(q[0], q[1], q[2], 0.16, 0.034, 0.075, "7fae8a" if q[1] > 0.0 else "c98d6a")
		o.box(q[0], q[1] - 0.0005, q[2], 0.03, 0.0355, 0.077, "f4f1ea")
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(game.city.mat)
	cash.add_child(mi)
	root.add_child(cash)


func _people(look: Dictionary) -> void:
	me = game.cars.person(game.menus.look())
	he = game.cars.person(look)
	for q in [me, he]:
		q.fixed_lod = 0
		root.add_child(q)
		q._set_lod(0)


# شريطين سود مثل السينما، والكلام جوّه
func _bars() -> void:
	var s: Vector2 = game.ui.size
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.size = s
	game.ui.add_child(ui)
	for y in [0.0, s.y - 84.0]:
		var c := ColorRect.new()
		c.color = Color("05090b")
		c.position = Vector2(0, y)
		c.size = Vector2(s.x, 84)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(c)
	line = game._label(ui, "", 28, Color.WHITE)
	line.position = Vector2(150, s.y - 74)
	line.size = Vector2(s.x - 300, 64)
	shade = ColorRect.new()
	shade.color = Color("05090b")
	shade.size = s
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	game.b_skip.move_to_front()
	game._cap(game.b_skip, "تخطي")
	game.b_skip.position = Vector2(s.x - 130, s.y - 250)
	game.b_skip.visible = true


func _say(i: int, who: String, txt: String) -> void:
	if said == i:
		return
	said = i
	line.text = "%s: %s" % [who, txt]


func _once(k: String, snd: String) -> void:
	if not hits.has(k):
		hits[k] = true
		game.sounds.hit(snd)


# ============ المشهد ============

func _cam(p: Vector3, look: Vector3, fov: float) -> void:
	game.cam.fov = fov
	game.cam.position = AT + p
	game.cam.look_at(AT + look, Vector3.UP)
	game.sky.position = Vector3(game.cam.position.x, 0, game.cam.position.z)


func _hand(q: Node3D, p: Vector3, use: bool) -> void:
	q.reach = AT + p if use else Vector3.INF


func view(dt: float) -> void:
	t += dt
	if t >= LONG:
		stop()
		return
	var buy: bool = info["buy"]
	var hn: String = info["n"]
	shade.color.a = maxf(1.0 - t / 0.45, clampf((t - (LONG - 0.5)) / 0.4, 0.0, 1.0))
	var top: float = 0.776
	var sit: bool = t < 9.3
	if sit:
		me.position = Vector3(0, 0, 0.92)
		me.rotation.y = PI
		he.position = Vector3(0, 0, -0.92)
		he.rotation.y = 0.0
		me.state("sit")
		he.state("sit")
	else:
		me.position = Vector3(1.75, 0, 0.41)
		me.rotation.y = PI
		he.position = Vector3(1.75, 0, -0.41)
		he.rotation.y = 0.0
		me.state("idle")
		he.state("idle")
	# الورقة: البايع يدفعها للاعب
	var k1: float = smoothstep(1.2, 2.7, t)
	paper.position = Vector3(0.05, top, lerpf(-0.20, 0.24, k1))
	# التوقيع: القلم يمشي على السطر من اليمين لليسار
	var sg: float = clampf((t - 4.0) / 1.9, 0.0, 1.0)
	var nm: String = game.pname
	name_l.text = nm.substr(0, ceili(nm.length() * sg)) if sg > 0.0 else ""
	var w: float = minf(0.13, game.font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * 0.00062)
	var tip: Vector3 = paper.position + Vector3(-0.005 + w * (0.5 - sg), 0.004, 0.115 + sin(t * 17.0) * 0.007 * float(sg > 0.0 and sg < 1.0))
	var writing: bool = t > 3.1 and t < 6.4
	if t < 3.1:
		tip = Vector3(0.30, top + 0.005, 0.30)
	elif t > 6.4:
		tip = paper.position + Vector3(0.20, 0.005, 0.02)
	pen.position = pen.position.lerp(tip, minf(1.0, dt * 16.0)) if t > 0.1 else tip
	# الفلوس
	var k2: float = smoothstep(7.1, 8.5, t)
	var za: float = 0.27 if buy else -0.27
	cash.position = Vector3(-0.22, top, lerpf(za, -za, k2))
	cash.visible = t > 6.2
	paper.visible = true
	# الإيدين
	var giver: Node3D = me if buy else he
	var taker: Node3D = he if buy else me
	var gs: float = 1.0 if giver == me else -1.0
	if sit:
		if writing:
			_hand(me, pen.position + Vector3(0.012, 0.055, 0.035), true)
			_hand(he, Vector3.ZERO, false)
		elif t < 3.1:
			_hand(he, paper.position + Vector3(-0.06, 0.03, -0.17), t > 0.9 and t < 2.9)
			_hand(me, Vector3.ZERO, false)
		else:
			_hand(giver, cash.position + Vector3(0.0, 0.07, 0.05 * gs), t > 6.8 and t < 8.5)
			_hand(taker, cash.position + Vector3(0.0, 0.07, -0.06 * gs), t > 8.2)
	else:
		var u: float = sin((t - 10.1) * 11.0) * 0.035 * smoothstep(10.1, 10.4, t) * (1.0 - smoothstep(11.4, 11.8, t))
		var mid := Vector3(1.75, 1.05 + u, 0.0)
		var go: bool = t > 9.5 and t < 12.1
		_hand(me, mid + Vector3(0.018, 0.0, -0.005), go)
		_hand(he, mid + Vector3(-0.018, 0.0, 0.005), go)
	# الكاميرا والكلام
	if t < 3.3:
		var a: float = t / 3.3
		_cam(Vector3(lerpf(2.7, 2.2, a), lerpf(1.95, 1.75, a), lerpf(2.3, 1.75, a)), Vector3(-0.05, 0.92, -0.1), 48.0)
		if t > 0.4:
			_say(0, hn, "هاي ورقة البيع، اقراها ووقّع جوّه" if buy else "السيارة عجبتني، جهزت ورقة البيع")
	elif t < 6.5:
		var b: float = (t - 3.3) / 3.2
		_cam(Vector3(-0.10 - 0.05 * b, 1.20 - 0.04 * b, 0.66), paper.position + Vector3(0.0, 0.0, 0.045), 32.0)
		if t > 3.9:
			_say(1, nm, "على بركة الله")
	elif t < 9.3:
		var c: float = (t - 6.5) / 2.8
		_cam(Vector3(-1.75 + 0.15 * c, 1.42, 0.95 - 0.35 * c), Vector3(0.05, 0.90, 0.0), 46.0)
		_say(2, nm if buy else hn, "تفضل، %s كاملة" % game.money(info["price"]))
		if t > 8.4:
			_once("cash", "cash")
	else:
		var d: float = (t - 9.3) / 4.1
		_cam(Vector3(4.05 - 0.25 * d, 1.45, 0.45 - 0.7 * d), Vector3(1.75, 1.20, 0.0), 47.0)
		if t < 11.2:
			_say(3, hn, ("مبروك عليك، تستاهلها" if game.gender != "f" else "مبروك عليچ، تستاهليها") if buy else ("الله يبارك بيك" if game.gender != "f" else "الله يبارك بيچ"))
		else:
			_say(4, nm, "الله يبارك بيك، عاشت إيدك")
