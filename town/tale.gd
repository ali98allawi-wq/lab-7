extends Node3D
# القصة: وصول اللاعب، لقاء رجل الظل، درس السياقة، وجولة المحلات. بعدها إرجاع السيارة من يشتري سيارته

const Man = preload("res://man.gd")
const GOLD := Color("ffc233")
const TXT := Color("f3f5f7")
const SUB := Color("a9b4c2")
const CAR := {"k": "sedan", "c": "15181b", "p": 1.0, "d": 0.55, "e": 0.92, "b": 1.0, "f": 0.7, "lent": true, "m": {"h": 0, "r": 3, "t": 3, "s": 0, "n": 0}}
const NCAR := {"k": "sedan", "c": "a23b52", "p": 1.0, "d": 0.8, "e": 0.95, "b": 1.0, "f": 0.7, "lent": true, "m": {"h": 0, "r": 2, "t": 1, "s": 0, "n": 0}}
const TOUR := [
	["clothes", "روح لمحل الملابس", "كلشي مجاني وقت الدروس، قطعة وحدة من كل جزء. تختار غيرها؟ الجديدة تجي مكان القديمة."],
	["food", "كل شي بالمطعم", "الأكل يرجع دمك إذا وگعت أو تضاربت. هسه مجاني، حبة وحدة من كل نوع."],
	["gas", "عبّي بانزين", "التانكي يكفي 300 كم. إذا خلص توگف السيارة. هسه التعبئة مجانية."],
	["wash", "اغسل السيارة", "السيارة النظيفة سعرها أحسن من تبيعها. هسه الغسل مجاني."],
	["fix", "مر على الفيتر حمودي", "الدعمات تتعب السيارة، وهنا تتصلح. هسه التصليح مجاني."],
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
const Film = preload("res://film.gd")
var film: Node3D = null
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


# مشهد شغال هسه؟
func film_on() -> bool:
	return cam_on


# رجال العصابة الي ينرمى عليهم، وشنو يصير من ينضربون
func foes() -> Array:
	return game.saga.men()


func foe_hit(n: Node3D, k: float, f: Vector3) -> void:
	game.saga.hit(n, k, f)


# مات بنص المهمة: ترجع المهمة هي تتصرف
func on_die() -> bool:
	return game.saga.on_die()


func abu_look() -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = {"b": "m3", "skin": "m2", "hair": "short02", "hc": "17120f", "brow": "eyebrow002", "eye": "brown", "beard": "", "must": false, "face": {}, "top": "male_casualsuit05_top", "topc": "2e3037", "bot": "male_casualsuit04_bot", "botc": "1d1f23", "shoes": "shoes04", "glass": "gl_black", "mask": "17191d"}
	l["g"] = "m"
	return l


func lent() -> Dictionary:
	for q in game.S["cars"]:
		if q.get("lent", false) and not q.get("quest", false):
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


func girl() -> bool:
	return str(game.S["wear"].get("g", "m")) == "f"


func _film() -> Node3D:
	if film == null:
		film = Film.new()
		film.game = game
		add_child(film)
	return film


func nour_look() -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = {"b": "f0", "skin": "f1", "hair": "long01", "hc": "0d0b0a", "brow": "eyebrow009", "eye": "brown", "face": {"eyeSize": 0.7, "lips": 0.6, "chinWidth": -0.5, "noseWidth": -0.6, "noseLength": -0.4, "headWidth": -0.2, "cheekbones": 0.3}, "top": "toigo_fisherman_sweater", "topc": "", "bot": "female_casualsuit01_bot", "botc": "", "shoes": "toigo_ankle_boots_female"}
	l["g"] = "f"
	return l


func gn() -> String:
	return "نور" if girl() else "رجل الظل"


# وين ترجع السيارة: مكان اللقاء، أو محل نور
func back_at() -> Vector3:
	if girl():
		var s: Dictionary = game.nearest_spot("clothes", game.home())
		if not s.is_empty():
			return game.nav.curb(Vector3(s["p"][0], 0.15, s["p"][1]))[0]
	return game.nav.curb(game.home())[0]


# مرشد اللاعب: رجل الظل للولد، ونور للبنت
func guide_look() -> Dictionary:
	return nour_look() if girl() else abu_look()


func cut() -> void:
	on = "cut"
	cam_on = true
	game.me.visible = false
	if girl():
		_cut_girl()
	else:
		_cut_boy()


func camera(dt: float) -> void:
	if auto != null and is_instance_valid(auto):
		game.cars.door_step(auto, dt)
	if film != null and film.on:
		# بالمشهد ما ينزل أحد جديد بالشارع
		game.life.add_t = 1.0
		film.step(dt)


func _auto(l: Dictionary, look: Dictionary, z: float) -> Node3D:
	var n: Node3D = game.cars.make_player({"k": l["k"], "c": l["c"], "e": 0.92, "b": 1.0, "p": 1.0, "d": 0.7, "f": 0.0, "m": l["m"]}, look, 0)
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, cyaw), _w(0.0, z))
	return n


func _face(m: Man, to: Vector3, k: float = 1.0) -> void:
	var d: Vector3 = to - m.global_position
	m.yaw = lerp_angle(m.yaw, atan2(d.x, d.z), k)
	m.rotation.y = m.yaw


# ============ بداية البنت ============

var bus: Node3D = null
var moto: Node3D = null
var thief: Man = null
var bag: Node3D = null
# خط الملاحقة: شارع طويل وعدل
var r0 := Vector3.ZERO
var ryaw: float = 0.0


func _long() -> void:
	var best: float = 0.0
	for e in game.nav.edges:
		if e["k"] != "st" or float(e["hw"]) < 7.0:
			continue
		var p: PackedVector3Array = e["p"]
		var l: float = p[0].distance_to(p[p.size() - 1])
		if l > best and l > float(e["len"]) * 0.995:
			best = l
			r0 = p[0]
			var d: Vector3 = p[p.size() - 1] - p[0]
			ryaw = atan2(d.x, d.z)


# نقطة على شارع الملاحقة
func _r(x: float, z: float) -> Vector3:
	return r0 + Vector3(sin(ryaw), 0, cos(ryaw)) * z + Vector3(-cos(ryaw), 0, sin(ryaw)) * x


func _bag() -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7a2f1d")
	m.roughness = 0.55
	var a := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.30, 0.21, 0.10)
	b.material = m
	a.mesh = b
	a.position.y = -0.24
	n.add_child(a)
	var h := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.085
	t.outer_radius = 0.102
	t.rings = 20
	t.ring_segments = 8
	t.material = m
	h.mesh = t
	h.rotation.x = PI / 2.0
	h.position.y = -0.10
	n.add_child(h)
	var c := MeshInstance3D.new()
	var k := BoxMesh.new()
	k.size = Vector3(0.05, 0.03, 0.108)
	var g := StandardMaterial3D.new()
	g.albedo_color = Color("d9a520")
	g.metallic = 0.8
	g.roughness = 0.3
	k.material = g
	c.mesh = k
	c.position.y = -0.17
	n.add_child(c)
	add_child(n)
	return n


func _hold(n: Node3D, m: Man, right: bool = true) -> void:
	if n == null or not is_instance_valid(n) or m == null:
		return
	var b: int = Man.ARM_R + 2 if right else Man.ARM_L + 2
	var t: Transform3D = m.sk.global_transform * m.sk.get_bone_global_pose(b)
	n.global_transform = Transform3D(Basis(Vector3.UP, m.yaw + PI / 2.0), t.origin + t.basis.x * (-0.09 if right else 0.09))


func _cut_girl() -> void:
	var c: Array = game.free_curb(game.home())
	c0 = c[0]
	cyaw = c[1]
	_clear_spot()
	_long()
	game.life.clear(c0, 90.0)
	game.life.calm(c0, 60.0)
	game.life.clear(_r(0, 60), 110.0)
	game.life.calm(_r(0, 60), 90.0)
	act = _actor(game.look())
	abu = _actor(nour_look())
	abu.visible = false
	thief = _actor(_thief())
	thief.visible = false
	bag = _bag()
	bus = MeshInstance3D.new()
	(bus as MeshInstance3D).mesh = game.world.mesh("v_bus")
	add_child(bus)
	bus.global_transform = Transform3D(Basis(Vector3.UP, cyaw), _w(-0.2, 1.0))
	auto = _auto(NCAR, nour_look(), -60.0)
	auto.visible = false
	var li := OmniLight3D.new()
	li.light_color = Color("ffe2bd")
	li.light_energy = 1.0
	li.omni_range = 2.4
	li.position = Vector3(-0.25, 1.35, 1.0)
	auto.add_child(li)
	moto = game.cars.make_player({"k": "race", "c": "1b1d21", "e": 0.9, "b": 1.0, "p": 1.0, "d": 0.8, "f": 0.0, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}, _thief(), 0)
	add_child(moto)
	moto.visible = false
	var f: Node3D = _film()
	var cam: Camera3D = game.cam
	var up := Vector3.UP
	f.play({"me": act, "nour": abu}, [
		{"len": 5.2, "tick": func(u: float, dt: float) -> void:
			_put(act, 3.0, 2.2, _w(0.0, 4.0))
			act.state("stop")
			_hold(bag, act)
			var z: float = 1.0 + 1.6 * maxf(0.0, u - 1.4) * maxf(0.0, u - 1.4)
			bus.global_position = _w(-0.2, z)
			game.snd.level("engine", 0.25 if u > 1.2 else 0.1, 0.55), "cam": func(u: float, _d: float) -> void:
			var e: float = smoothstep(0.0, 5.2, u)
			cam.fov = 46.0
			cam.look_at_from_position(_w(5.6 - 0.6 * e, -6.5 + 1.6 * e) + up * (2.6 - 0.9 * e), _w(1.4 + 1.4 * e, 2.4) + up * 1.25)},
		{"say": "gs00", "do": func() -> void:
			bus.visible = false
			game.snd.level("engine", 0.0), "tick": func(_u: float, _d: float) -> void: _hold(bag, act), "cam": func(u: float, _d: float) -> void:
			cam.fov = 36.0
			var h: Vector3 = act.global_position + up * 1.42
			cam.look_at_from_position(h + act.global_basis.z * (2.3 - 0.06 * u) + act.global_basis.x * 0.6 - up * 0.02, h - up * 0.12)},
		{"len": 4.6, "do": func() -> void:
			moto.visible = true
			ev = 0, "tick": _snatch},
		{"say": "gs01", "act": "", "tick": func(u: float, _d: float) -> void:
			if u > 0.9:
				act.vel = 0.0
				act.state("stop")
			else:
				_step(act, _w(3.0, 40.0), 4.6 * (1.0 - u / 0.9), _d), "cam": func(u: float, _d: float) -> void:
			var h: Vector3 = act.global_position + up * 1.40
			cam.fov = 36.0
			cam.look_at_from_position(h + act.global_basis.z * (2.4 - 0.1 * u) - act.global_basis.x * 0.5, h - up * 0.1)},
		{"len": 2.6, "do": func() -> void:
			auto.visible = true
			auto.get_meta("driver").visible = true, "tick": _pull_up},
		{"say": "gs02", "by": "car", "cam": _cam_car},
		{"say": "gs03"},
		{"say": "gs04", "by": "car", "cam": _cam_car},
		{"len": 3.6, "do": _chase_on, "tick": _chase, "cam": func(u: float, _d: float) -> void:
			cam.fov = 46.0
			cam.look_at_from_position(_r(-1.0, _cz(u) + 5.4) + up * 0.75, _r(1.7, _cz(u) + 0.6) + up * 0.75)},
		{"len": 3.4, "do": func() -> void: ch0 = 3.6, "tick": _chase, "cam": func(u: float, _d: float) -> void:
			cam.fov = 40.0
			cam.look_at_from_position(_r(5.4, _cz(3.6 + u) + 13.0 - 2.4 * u) + up * 1.7, _r(1.7, _cz(3.6 + u) + 4.0) + up * 0.7)},
		{"len": 4.4, "do": _alley_on, "tick": _alley, "cam": func(u: float, _d: float) -> void:
			cam.fov = 44.0
			cam.look_at_from_position(_w(4.8, 10.5 - 0.3 * u) + up * 1.5, _w(1.6, 4.2 + 0.4 * u) + up * 0.75)},
		{"say": "gs05", "do": _give, "tick": func(_u: float, _d: float) -> void: _hold(bag, abu)},
		{"say": "gs06", "tick": func(_u: float, _d: float) -> void: _hold(bag, act)},
		{"say": "gs07", "cam": "two", "tick": func(_u: float, _d: float) -> void: _hold(bag, act)},
		{"say": "gs08", "tick": func(_u: float, _d: float) -> void: _hold(bag, act)},
		{"say": "gs09", "tick": func(_u: float, _d: float) -> void: _hold(bag, act)},
	], lesson)
	f.cast["car"] = auto.get_meta("driver")
	f.names["car"] = "نور"


func _thief() -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = {"b": "m2", "skin": "m2", "hair": "short01", "hc": "17120f", "brow": "eyebrow003", "eye": "brown", "face": {}, "top": "male_casualsuit04_top", "topc": "1d1f23", "bot": "male_casualsuit04_bot", "botc": "23262b", "shoes": "shoes01", "mask": "111418", "hat": "helm_black"}
	l["g"] = "m"
	return l


# يمشي أو يركض لنقطة بسرعة معينة
func _step(m: Man, to: Vector3, v: float, dt: float) -> void:
	var d: Vector3 = (to - m.global_position) * Vector3(1, 0, 1)
	m.yaw = lerp_angle(m.yaw, atan2(d.x, d.z), 1.0 - exp(-dt * 10.0))
	m.rotation.y = m.yaw
	m.global_position += d.normalized() * minf(d.length(), v * dt)
	m.vel = v
	m.gait = 2 if v > 4.4 else (1 if v > 2.2 else 0)
	m.state("walk" if v > 0.2 else "stop")


# الماطور يمر ويخطف الجنطة من إيدها
func _snatch(u: float, dt: float) -> void:
	var cam: Camera3D = game.cam
	var up := Vector3.UP
	var z: float = -26.0 + 14.5 * u
	moto.global_transform = Transform3D(Basis(up, cyaw), _w(1.75, z))
	spin = fposmod(spin + 14.5 * dt / 0.31, TAU)
	game.cars.roll(moto, spin, 0.0, 14.5, true)
	game.snd.level("engine", clampf(1.0 - absf(z - 2.0) / 40.0, 0.1, 0.9), 1.8)
	if ev == 0 and z > 1.7:
		ev = 1
		game.snd.hit("bump", 1.5, 0.6)
		act.ouch(_w(0.0, 6.0) - _w(0.0, 0.0), 1.0)
	if ev == 0:
		_hold(bag, act)
	else:
		bag.global_transform = Transform3D(Basis(up, cyaw), moto.global_transform * Vector3(-0.42, 1.02, 0.1))
		if act.ouch_t < 0.0 or u > 2.9:
			_step(act, _w(3.0, 60.0), minf(5.2, (u - 2.6) * 5.0), dt)
	var e: float = smoothstep(1.6, 3.4, u)
	cam.fov = lerpf(44.0, 38.0, e)
	cam.look_at_from_position(_w(5.0, 7.6 + 0.4 * u).lerp(_w(4.6, -1.6), e) + up * 1.55, _w(2.6, 1.6).lerp(_w(2.0, 14.0), e) + up * 1.0)


# نور توگف يمها
func _pull_up(u: float, dt: float) -> void:
	var k: float = 1.0 - pow(1.0 - clampf(u / 2.2, 0.0, 1.0), 2.0)
	var zt: float = (act.global_position - c0).dot(Vector3(sin(cyaw), 0, cos(cyaw))) - 0.2
	var z: float = zt - 26.0 * (1.0 - k)
	auto.global_transform = Transform3D(Basis(Vector3.UP, cyaw), _w(0.4, z))
	var v: float = 52.0 / 2.2 * (1.0 - clampf(u / 2.2, 0.0, 1.0))
	spin = fposmod(spin + v * dt / 0.36, TAU)
	game.cars.roll(auto, spin, 0.0, v, true)
	game.cars.lights(auto, 0.0, 1.0)
	game.snd.level("engine", 0.5 * (1.0 - k) + 0.08, 0.9)
	if u > 0.8:
		_face(act, auto.global_position + Vector3(0, 0, 0), 1.0 - exp(-dt * 6.0))
	var cam: Camera3D = game.cam
	cam.fov = 42.0
	cam.look_at_from_position(act.global_position + (_w(2.0, 4.6) - c0) + Vector3(0, 1.6, 0), act.global_position + (_w(-1.0, -1.2) - c0) + Vector3(0, 0.95, 0))


# نور بالسيارة، من شباك الراكب
func _cam_car(u: float, _d: float) -> void:
	var t: Transform3D = auto.global_transform
	var d: Node3D = auto.get_meta("driver")
	var h: Vector3 = d.sk.global_transform * d.sk.get_bone_global_pose(Man.HEAD).origin
	game.cam.fov = 40.0
	game.cam.look_at_from_position(t * Vector3(-1.28 + 0.03 * u, 1.30, 0.98), h)
	_face(act, h)


var ch0: float = 0.0


func _cz(u: float) -> float:
	return 8.0 + 17.0 * u


func _chase_on() -> void:
	ch0 = 0.0
	act.visible = false
	abu.visible = false
	auto.get_meta("driver").visible = true
	guest = _rider(auto, game.look())


# السيارة ورا الماطور
func _chase(u: float, dt: float) -> void:
	var t: float = ch0 + u
	var z: float = _cz(t)
	var sway: float = sin(t * 1.3) * 0.5
	auto.global_transform = Transform3D(Basis(Vector3.UP, ryaw + cos(t * 1.3) * 0.03), _r(1.9 + sway, z))
	moto.global_transform = Transform3D(Basis(Vector3.UP, ryaw + cos(t * 1.7) * 0.06), _r(1.9 + sin(t * 1.7) * 0.8, z + 9.5 - 0.5 * t))
	moto.rotation.z = -sin(t * 1.7) * 0.16
	bag.global_transform = Transform3D(Basis(Vector3.UP, ryaw), moto.global_transform * Vector3(-0.42, 1.02, 0.1))
	spin = fposmod(spin + 17.0 * dt / 0.36, TAU)
	game.cars.roll(auto, spin, 0.0, 17.0, true)
	game.cars.roll(moto, spin, 0.0, 17.0, true)
	game.snd.level("engine", 0.85, 1.7)


# الزقاق مسدود: يذب الجنطة ويهرب
func _alley_on() -> void:
	if guest != null:
		guest.queue_free()
		guest = null
	ev = 0
	_park()
	auto.global_position = _w(0.0, -1.5)
	moto.global_transform = Transform3D(Basis(Vector3.UP, cyaw - 0.7), _w(0.7, 6.6))
	moto.rotation.z = -0.13
	moto.get_meta("driver").visible = false
	thief.visible = true
	_put(thief, 2.7, 5.6, _w(0.0, -1.5))
	act.visible = true
	abu.visible = true
	_put(act, -1.35, -1.0, _w(2.0, 6.0))
	_put(abu, 1.45, -1.0, _w(2.0, 6.0))
	bag.global_position = thief.global_position + Vector3(0, 1.1, 0)
	game.snd.hit("skid1", 1.1, 0.8)


func _alley(u: float, dt: float) -> void:
	if ev == 0:
		thief.state("stop")
		_hold(bag, thief)
		if u > 0.7:
			ev = 1
			from = bag.global_position
			thief.act("throw_m")
	else:
		var k: float = clampf((u - 1.0) / 0.55, 0.0, 1.0)
		if u < 1.0:
			_hold(bag, thief)
			from = bag.global_position
		else:
			bag.global_position = from.lerp(_w(1.7, 2.3) + Vector3(0, 0.36, 0), k) + Vector3(0, sin(k * PI) * 0.7, 0)
			if ev == 1 and k >= 1.0:
				ev = 2
				game.snd.hit("land", 1.3, 0.5)
		if u > 1.3:
			if thief.act_on != "":
				thief.act_stop()
			_step(thief, _w(5.5, 40.0), 6.0, dt)
	_step(abu, _w(1.7, 1.5), 2.8 if u > 1.2 else 0.0, dt)
	_step(act, _w(-1.2, 3.0), 2.4 if u > 1.2 else 0.0, dt)


func _give() -> void:
	thief.visible = false
	_put(abu, 1.75, 0.6, _w(3.0, 1.3))
	_put(act, 3.0, 1.3, _w(1.75, 0.6))
	abu.state("stop")
	act.state("stop")


# ============ بداية الولد ============

func _cut_boy() -> void:
	var c: Array = game.free_curb(game.home())
	c0 = c[0]
	cyaw = c[1]
	_clear_spot()
	game.life.clear(c0, 90.0)
	game.life.calm(c0, 60.0)
	act = _actor(game.look())
	abu = _actor(abu_look())
	abu.visible = false
	auto = _auto(CAR, abu_look(), -60.0)
	auto.visible = false
	var f: Node3D = _film()
	var cam: Camera3D = game.cam
	var up := Vector3.UP
	f.play({"me": act, "shadow": abu}, [
		{"len": 3.6, "tick": func(u: float, _d: float) -> void: _walk(-13.0 + u * 1.35), "cam": func(u: float, _d: float) -> void:
			var e: float = smoothstep(0.0, 3.6, u)
			cam.fov = 50.0
			cam.look_at_from_position((_w(-16.0, -70.0) + up * 52.0).lerp(_w(-5.0, -26.0) + up * 7.0, e), _w(2.6, -2.0) + up * lerpf(12.0, 1.6, e))},
		{"say": "st00", "act": "", "tick": func(u: float, _d: float) -> void: _walk(-8.2 + u * 1.35), "cam": func(u: float, _d: float) -> void:
			var p: Vector3 = act.global_position
			cam.fov = 38.0
			cam.look_at_from_position(p + (_w(0.9, 2.9 - 0.08 * u) - c0) + up * 1.38, p + up * 1.36)},
		{"len": T0 + 5.1, "do": _rush_on, "tick": _rush},
		{"say": "st01", "act": "", "do": func() -> void:
			act.act("floor")
			_park(), "cam": func(u: float, _d: float) -> void:
			var h: Vector3 = act.sk.global_transform * act.sk.get_bone_global_pose(Man.HEAD).origin
			var d: Vector3 = (_w(0.6, 0.2) - act.global_position).normalized()
			cam.fov = 40.0
			cam.look_at_from_position(h + d * (1.75 - 0.05 * u) + d.cross(up) * 0.5 + up * 0.35, h - up * 0.16)},
		{"say": "st02", "cam": "low", "do": _out},
		{"len": 7.7, "tick": _rise, "cam": func(u: float, _d: float) -> void:
			var e: float = smoothstep(0.0, 7.0, u)
			cam.fov = 40.0
			cam.look_at_from_position(_w(1.2 - 0.5 * e, 4.6 - 0.8 * e) + up * (1.0 + 0.5 * e), act.global_position + up * lerpf(0.45, 1.05, smoothstep(0.6, 3.6, u)))},
		{"say": "st03", "do": _close},
		{"say": "st04"}, {"say": "st05"}, {"say": "st06"}, {"say": "st07"}, {"say": "st08", "cam": "two"}, {"say": "st09"}, {"say": "st10"},
	], lesson)


func _rush_on() -> void:
	auto.visible = true
	ev = 0
	zc = -60.0


# السيارة واگفة والباب ينفتح
func _park() -> void:
	game.snd.level("engine", 0.0)
	auto.visible = true
	auto.global_transform = Transform3D(Basis(Vector3.UP, cyaw), c0)
	auto.get_meta("hull").rotation.x = 0.0
	game.cars.roll(auto, 0.0, 0.0, 0.0, true)
	game.cars.lights(auto, 0.0, 0.0)
	_swing(auto, true, 1.0)


# باب السايق أو الراكب
func _swing(n: Node3D, drv: bool, k: float) -> void:
	var ds: Dictionary = n.get_meta("doors", {})
	for z in (["Door_FL", "Door_L"] if drv else ["Door_FR", "Door_R"]):
		if ds.has(z):
			if ds[z][3] != k:
				game.snd.hit("door_open" if k > 0.5 else "door_close")
			ds[z][3] = k
			return


# نزل من السيارة وواگف فوگ راسه
func _out() -> void:
	auto.get_meta("driver").visible = false
	abu.visible = true
	_put(abu, 1.75, -0.35, act.global_position)
	abu.state("stop")
	_swing(auto, true, 0.0)


# يگوم وينفض ملابسه
func _rise(u: float, dt: float) -> void:
	abu.state("stop")
	if u < 0.1 and act.act_on == "floor":
		act.act_root("getup")
	act.root_step()
	if u > 4.35 and act.act_on == "getup":
		act.act("dust")
	if u > 4.4:
		_face(act, abu.global_position, 1.0 - exp(-dt * 2.5))
	if u > 7.62 and act.act_on == "dust":
		act.act_stop()


func _close() -> void:
	act.act_stop()
	_put(act, 3.05, 0.15, _w(1.75, -0.35))
	_put(abu, 1.75, -0.45, act.global_position)
	act.state("stop")
	abu.state("stop")


var spin: float = 0.0
# مشهد الوصول: شنو صار لحد هسه، ومكان السيارة على الشارع
var ev: int = 0
var zc: float = 0.0
var lay: Array = []
const V0 := 25.0
const T0 := 1.55
const T1 := 1.60


# رجل الظل يجي مسرع، يدوس بريك، ويوگف يم اللاعب بالضبط. اللاعب يلتفت وينصدم ويوگع ويگوم
func _rush(u: float, dt: float) -> void:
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
	if ev == 2 and u >= T0 + 0.35:
		# ينصدم، يرجع لورا ويتعثر ويوگع على مؤخرته
		ev = 3
		act.vel = 0.0
		_face(act, _w(0.0, 0.6))
		act.state("stop")
		act.act_root("stumble")
	if ev == 3 and u >= T0 + 2.55:
		ev = 4
		game.snd.hit("land", 0.9, 0.9)
	if ev < 2:
		_walk(-0.4 + u * 1.35)
	elif ev == 2:
		_face(act, auto.global_position, 1.0 - exp(-dt * 14.0))
		act.state("stop")
	else:
		act.root_step()
		if act.act_on == "" and u > T0 + 1.0:
			act.act("floor")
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
		var e: float = smoothstep(T0 + 1.75, T0 + 5.0, u)
		cam.look_at_from_position(_w(-0.6, 5.6 - 0.7 * e) + up * (1.45 - 0.25 * e), _w(3.9, 1.7) + up * (0.75 - 0.2 * e))


func _walk(z: float) -> void:
	_put(act, 3.0, z, _w(3.0, z + 5.0))
	act.vel = 1.35
	act.gait = 0
	act.state("walk")


func _clean() -> void:
	for n in [act, abu, auto, bus, moto, thief, bag]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	act = null
	abu = null
	auto = null
	bus = null
	moto = null
	thief = null
	bag = null
	cam_on = false
	game.snd.level("engine", 0.0)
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
		game.S["cars"].append((NCAR if girl() else CAR).duplicate(true))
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
	guest = _rider(car.model, guide_look())
	ls = -1
	_next()
	game.save()


# رجل الظل بالكرسي الي يمه
func _rider(m: Node3D, look: Dictionary) -> Node3D:
	var C: RefCounted = game.cars
	var d: Dictionary = game.Cars.DATA["sedan"]
	var s := Vector3(-float(d["seat"][0]), float(d["seat"][1]), float(d["seat"][2]))
	var fl: float = d["floor"]
	var ft: Array = C._fit("sedan", false, d["rec"])
	s.y -= float(ft[0])
	var n: Node3D = C._rider(look, s, [], [Vector3(s.x + 0.12, fl, s.z + 0.74), Vector3(s.x - 0.12, fl, s.z + 0.76)], ft[2])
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
	var id: String = "%s%02d" % ["gl" if girl() else "ls", ls]
	_say("نور" if girl() else "رجل الظل", str(Film.line(id).get("t", LESSON[ls][1])), "تخطي الدرس", _lesson_end)
	_film().speak(id, guest)


func _lesson_end() -> void:
	if on != "lesson":
		return
	on = "after"
	game.pad.only = []
	game.pad.point = ""
	game.S["money"] = int(game.S["money"]) + 10
	game.S["tale"] = 2
	_hush()
	_film().hush()
	game.save()
	game.ui.dark("", _after)


# مشهد جوّه السيارة بعد الدرس
func _after() -> void:
	var c: Node3D = game.car
	if c == null:
		on = ""
		return
	c.linear_velocity = Vector3.ZERO
	c.hand = true
	cam_on = true
	var d: Node3D = c.model.get_meta("driver")
	var cam: Camera3D = game.cam
	var look := func(who: Node3D, x: float) -> Callable:
		return func(u: float, _d: float) -> void:
			var h: Vector3 = who.sk.global_transform * (who.sk.get_bone_global_pose(Man.HEAD).origin + Vector3(0, 0.03, 0))
			cam.fov = 44.0
			cam.look_at_from_position(c.model.global_transform * Vector3(x, 1.20, 1.02 - 0.015 * u), h)
	# ضوة خفيفة على الوجوه جوّه السيارة
	var li := OmniLight3D.new()
	li.light_color = Color("ffe2bd")
	li.light_energy = 1.1
	li.omni_range = 2.6
	li.shadow_enabled = false
	li.position = Vector3(0.0, 1.32, 1.15)
	c.model.add_child(li)
	var on_g: Callable = look.call(guest, 0.30)
	var on_d: Callable = look.call(d, -0.30)
	var pay := func() -> void:
		game.snd.hit("cash", 1.0)
	var st: Array = []
	if girl():
		var by := Node3D.new()
		c.add_child(by)
		st = [{"say": "ge00", "cam": on_g, "do": pay}, {"say": "ge01", "cam": on_d}, {"say": "ge02", "cam": on_g},
			{"len": 4.2, "do": func() -> void:
				bus = game.cars.make_player({"k": "suv", "c": "0b0c0e", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 3, "s": 0, "n": 0}}, _thief(), 1)
				add_child(bus), "tick": func(u: float, dt: float) -> void:
				var t: Transform3D = c.global_transform
				bus.global_transform = Transform3D(t.basis, t * Vector3(3.4, 0, -16.0 + 6.0 * u))
				spin = fposmod(spin + 6.0 * dt / 0.36, TAU)
				game.cars.roll(bus, spin, 0.0, 6.0, true)
				game.snd.level("engine", 0.3, 0.6), "cam": func(u: float, _d: float) -> void:
				var t: Transform3D = c.global_transform
				cam.fov = 46.0
				cam.look_at_from_position(t * Vector3(-3.4, 1.7, 6.2), t * Vector3(1.6 + 0.35 * u, 0.9, -4.0 + 1.6 * u))},
			{"say": "ge03", "cam": on_d}, {"say": "ge04", "cam": on_g}]
	else:
		st = [{"say": "le00", "cam": on_g, "do": pay}, {"say": "le01", "cam": on_d}, {"say": "le02", "cam": on_g}]
	_film().play({"me": d, "shadow": guest, "nour": guest}, st, func() -> void:
		if guest != null and is_instance_valid(guest):
			guest.queue_free()
		guest = null
		li.queue_free()
		_clean()
		if game.ui.win != null:
			game.ui.win.queue_free()
			game.ui.win = null
		game.ui.kind = ""
		game.pad.visible = true
		game.pad.driving = game.mode == "drive"
		on = ""
		game.ui.big(game.Data.full(10) + " دينار", "من نور" if girl() else "من رجل الظل")
		game.save())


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
	elif note != null and not back_on and not game.saga.live:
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
	# تخطى درس محل: يرجع سعره
	if not ok and TOUR[n][0] in game.FREE and not TOUR[n][0] in game.S["skip"]:
		game.S["skip"].append(TOUR[n][0])
	if TOUR[n][0] == "clothes" and not ok:
		game.S["free"] = false
	if n + 1 >= TOUR.size():
		game.S["tale"] = -1
		game.S["gw"] = []
		_hush()
		game.gems(2, "خلصت البداية")
		game.earn(5, 40, "هدية البداية")
		game.ui.big("المدينة صارت إلك", "خلصت الدروس ورجعت الأسعار. اشتغل، اجمع، واشتري سيارتك الأولى")
	elif ok and TOUR[n][0] != "jobs":
		game.earn(1, 10, "من نور" if girl() else "من رجل الظل")
	game.save()


# ============ إرجاع السيارة ============

func _give_back() -> void:
	if game.saga.live:
		return
	var q: Dictionary = lent()
	var own: bool = game.S["cars"].any(func(z: Dictionary) -> bool: return not z.get("lent", false))
	if q.is_empty() or not own:
		return
	if note_k != "back":
		note_k = "back"
		back_on = true
		_say("رجعي سيارة نور" if girl() else "رجّع سيارة رجل الظل", "استدعيها من «سياراتي» مجاناً، " + ("وودّيها لمحل نور." if girl() else "وودّيها للمكان الي تلاقيتوا بي."), "", Callable())
	if note != null:
		note.visible = not game.ui.busy()
	var c: Array = [back_at()]
	# أول شي السهم على السيارة نفسها، وبعد ما يصعد على مكان اللقاء
	if game.mode == "walk" and game.nav.goal.is_empty() and not game.jobs.busy():
		var lc: Node3D = game.ride.own()
		if lc != null and lc.get_meta("card") == q:
			game.nav.go(lc.global_position, "سيارة " + gn(), "car")
			game.nav.goal["keep"] = true
	if game.mode == "drive" and game.card() == q:
		if str(game.nav.goal.get("i", "")) == "car":
			game.nav.stop()
		if game.nav.goal.is_empty():
			game.nav.go(c[0], gn(), "user")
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
	abu = _actor(guide_look())
	_put(abu, 2.3, -0.9, p)
	game.me.yaw = atan2(abu.global_position.x - p.x, abu.global_position.z - p.z)
	game.me.rotation.y = game.me.yaw
	game.cy = game.me.yaw + 0.5
	_say(gn(), "وفيتي بكلمتچ، وصار عندچ سيارتچ. مرّي عليّ من تريدين." if girl() else "وفيت بكلمتك، وصار عندك سيارتك. من أحتاجك أعرف وين ألگاك.", "", Callable())
	game.S["money"] = int(game.S["money"]) + 10
	game.snd.hit("cash", 1.0)
	game.ui.big(game.Data.full(10) + " دينار", "من " + gn())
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
