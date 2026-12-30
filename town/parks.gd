extends Node3D
# المواقف: گراجات بأراضي فاضية وعلامات P بالشوارع. السيارة المتروكة تروح لأقرب موقف، ومن الموقف تطلعها أو تستدعيها

const Cars = preload("res://cars.gd")
const Man = preload("res://man.gd")
# گراج: الوسط والاتجاه (وجهه على الشارع). 17 × 11 متر، ست أماكن
const LOTS := [[-213.28, 0.15, 108.98, -1.544], [-198.17, 0.15, -59.53, -0.089], [420.4, 0.15, 224.21, -1.627], [46.7, 0.15, 321.35, 3.118], [77.37, 0.15, 73.01, -0.013], [-63.87, 0.15, 385.76, -0.06], [261.42, 0.15, 354.9, 1.462], [-191.0, 0.15, 204.37, 3.053], [255.73, 0.15, -107.31, 1.673], [560.92, 0.17, 72.94, -3.067], [-460.8, 0.15, -112.3, -1.469], [-364.1, 0.15, 213.49, 1.516], [-433.44, 0.15, 288.95, 3.111], [156.0, 0.15, 267.59, -1.642]]
const KIND := [["sedan", "c9ced2"], ["suv", "39424a"], ["sedan", "24435f"], ["pickup", "8a7b5e"], ["royal", "15181b"], ["classic", "1f5e3a"], ["sedan", "a5121c"], ["suv", "e6e8ea"], ["roadster", "c9851a"]]
const FEE := 5
const LEFT := 60.0
var game: Node = null
var live: Dictionary = {}
var left_t: float = 0.0
var told: bool = false
var in_p: int = -1
var skip_p: int = -1
var tk: float = 0.0
var asph: StandardMaterial3D = null
var line: StandardMaterial3D = null


static func _lt(i: int) -> Transform3D:
	var l: Array = LOTS[i]
	return Transform3D(Basis(Vector3.UP, l[3]), Vector3(l[0], l[1], l[2]))


# الأماكن 0..5. المكان 0 دايماً فارغ لسيارات اللاعبين
static func slot(i: int, s: int) -> Transform3D:
	return _lt(i) * Transform3D(Basis(Vector3.UP, PI), Vector3((s - 2.5) * 2.75, 0.0, -1.6))


# يضيف العلامات للخريطة: ثابتة لكل اللاعبين
func setup() -> void:
	var P: Array = game.world.J["park"]
	var add: Array = []
	for i in LOTS.size():
		var t: Transform3D = _lt(i)
		var p: Vector3 = t * Vector3(7.4, 0, 5.0)
		var c: Transform3D = slot(i, 0)
		add.append({"p": [p.x, p.z], "car": [c.origin.x, c.origin.z], "yaw": LOTS[i][3] + PI, "lot": i})
	for q in P:
		if add.all(func(z: Dictionary) -> bool: return Vector2(z["p"][0] - q["p"][0], z["p"][1] - q["p"][1]).length() > 45.0):
			add.append(q)
	# علامات على الأرصفة بين المواقف
	var trees: Array = game.world.J["trees"]
	var spots: Array = game.world.J["spot"]
	for e in game.nav.edges:
		if e["k"] != "st" or add.size() >= 64:
			continue
		var l: PackedVector3Array = e["p"]
		for f in [0.35, 0.65]:
			var k: int = clampi(int(l.size() * f), 1, l.size() - 2)
			var d: Vector3 = (l[k + 1] - l[k - 1]).normalized()
			var r: Vector3 = d.cross(Vector3.UP)
			var p: Vector3 = l[k] + r * (float(e["hw"]) + 1.9)
			var v := Vector2(p.x, p.z)
			if add.any(func(z: Dictionary) -> bool: return v.distance_to(Vector2(z["p"][0], z["p"][1])) < 85.0):
				continue
			if trees.any(func(z: Array) -> bool: return absf(z[1] - p.x) < 2.2 and absf(z[2] - p.z) < 2.2) or spots.any(func(z: Dictionary) -> bool: return v.distance_to(Vector2(z["p"][0], z["p"][1])) < 7.0):
				continue
			var c: Array = game.nav.curb(p)
			add.append({"p": [p.x, p.z], "car": [c[0].x, c[0].z], "yaw": c[1]})
			break
	game.world.J["park"] = add


# ============ البناء ============

func _mats() -> void:
	asph = StandardMaterial3D.new()
	asph.albedo_color = Color("3b3f45")
	asph.roughness = 0.95
	line = StandardMaterial3D.new()
	line.albedo_color = Color("e9ecef")
	line.roughness = 0.9


func _quad(n: Node3D, m: Material, sz: Vector2, at: Vector3) -> void:
	var q := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = sz
	p.material = m
	q.mesh = p
	q.position = at
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visibility_range_end = 190.0
	n.add_child(q)


func _make(i: int) -> Node3D:
	if asph == null:
		_mats()
	var n := Node3D.new()
	add_child(n)
	n.global_transform = _lt(i)
	_quad(n, asph, Vector2(17.4, 11.4), Vector3(0, 0.020, 0))
	# مدخل للشارع
	_quad(n, asph, Vector2(6.0, 5.0), Vector3(-3.0, 0.018, 8.0))
	for s in 7:
		_quad(n, line, Vector2(0.11, 5.2), Vector3((s - 3.0) * 2.75, 0.030, -2.4))
	_quad(n, line, Vector2(16.6, 0.11), Vector3(0, 0.030, -5.0))
	# عمود العلامة
	var po := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.045
	cy.bottom_radius = 0.045
	cy.height = 2.9
	cy.radial_segments = 10
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("8b929a")
	gm.metallic = 0.6
	gm.roughness = 0.4
	cy.material = gm
	po.mesh = cy
	po.position = Vector3(8.4, 1.45, 5.4)
	n.add_child(po)
	var bd := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.78, 0.78, 0.05)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("1f63d8")
	bm.roughness = 0.5
	bx.material = bm
	bd.mesh = bx
	bd.position = Vector3(8.4, 2.6, 5.45)
	n.add_child(bd)
	for z in [0.03, -0.03]:
		var l := Label3D.new()
		l.text = "P"
		l.font = load("res://font.ttf")
		l.font_size = 120
		l.outline_size = 0
		l.pixel_size = 0.0052
		l.double_sided = false
		l.position = Vector3(8.4, 2.6, 5.45 + z)
		l.rotation.y = 0.0 if z > 0.0 else PI
		l.visibility_range_end = 60.0
		n.add_child(l)
	# سيارات مركونة، نفسها عند كل اللاعبين
	var r := RandomNumberGenerator.new()
	r.seed = 77 + i * 13
	for s in range(1, 6):
		if r.randf() < 0.42:
			continue
		var k: Array = KIND[r.randi() % KIND.size()]
		var b := StaticBody3D.new()
		b.collision_layer = 2
		b.collision_mask = 0
		var d: Dictionary = Cars.DATA[k[0]]
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(float(d["w"]) * 1.9, float(d["top"]) * 0.8, float(d["l"]) * 1.95)
		cs.shape = sh
		cs.position.y = float(d["top"]) * 0.5
		b.add_child(cs)
		b.add_child(game.cars.make(k[0], k[1]))
		n.add_child(b)
		b.global_transform = slot(i, s) * Transform3D(Basis(Vector3.UP, r.randf_range(-0.03, 0.03) + (PI if r.randf() < 0.3 else 0.0)), Vector3(r.randf_range(-0.12, 0.12), 0.02, r.randf_range(-0.2, 0.2)))
	return n


# ============ سياراتي ============

func out_card() -> Dictionary:
	var c: Node3D = game.ride.own()
	return c.get_meta("card") if c != null else {}


# أقرب علامة لمكان
func near_p(at: Vector3) -> int:
	var b: int = 0
	var bd: float = INF
	var P: Array = game.world.J["park"]
	for i in P.size():
		var d: float = Vector2(P[i]["p"][0] - at.x, P[i]["p"][1] - at.z).length()
		if d < bd:
			bd = d
			b = i
	return b


# وين السيارة: بالشارع، أو بأي موقف
func where(q: Dictionary) -> Vector3:
	var c: Node3D = game.ride.own()
	if c != null and c.get_meta("card") == q:
		return c.global_position
	if q.get("pk") is Array and q["pk"].size() == 2:
		return Vector3(q["pk"][0], 0.15, q["pk"][1])
	return Vector3.INF


func find(q: Dictionary) -> void:
	var p: Vector3 = where(q)
	if p == Vector3.INF:
		var P: Dictionary = game.world.J["park"][near_p(game.here())]
		q["pk"] = [P["p"][0], P["p"][1]]
		p = where(q)
	game.nav.go(p, "سيارتك", "car")
	game.nav.step(0.0)
	game.ui.close()
	game.ui.toast("امشي ورا الأسهم لحد سيارتك")


# يطلعها من الموقف الي هو واگف بيه
func take(i: int, q: Dictionary) -> void:
	var P: Dictionary = game.world.J["park"][i]
	var at := Vector3(P["car"][0], 0.2, P["car"][1])
	var yw: float = P["yaw"]
	var busy: bool = false
	for o in game.net.others.values():
		if o["car"] != null and o["car"].global_position.distance_to(at) < 4.0:
			busy = true
	for c in game.life.tr:
		if c["n"].global_position.distance_to(at) < 4.5:
			busy = true
	if busy:
		var r: Array = game.free_curb(at)
		at = r[0]
		yw = r[1]
	else:
		game.world.stream(at, true)
		at.y = game._gy(at + Vector3(0, 1.0, 0)) + 0.1
	q.erase("pk")
	game.S["cur"] = game.S["cars"].find(q)
	game.quest.count("park")
	game.spawn_car(q, at, yw)
	left_t = 0.0
	game.ui.close()
	game.snd.hit("click", 1.0)


func _gone(c: Node3D) -> void:
	var q: Dictionary = c.get_meta("card")
	var P: Dictionary = game.world.J["park"][near_p(c.global_position)]
	q["pk"] = [P["p"][0], P["p"][1]]
	game._keep_cars()
	game.fleet.erase(c)
	c.queue_free()
	left_t = 0.0
	told = false
	if str(game.nav.goal.get("i", "")) == "car":
		game.nav.stop()
	game.ui.toast("سيارتك راحت لأقرب موقف. تلگاها على الخريطة")
	game.save()


func step(dt: float) -> void:
	# الگراجات القريبة بس مبنية
	tk -= dt
	if tk <= 0.0:
		tk = 0.5
		var h: Vector3 = game.here()
		for i in LOTS.size():
			var d: float = Vector2(LOTS[i][0] - h.x, LOTS[i][2] - h.z).length()
			if d < 170.0 and not live.has(i):
				live[i] = _make(i)
				break
			elif d > 230.0 and live.has(i):
				live[i].queue_free()
				live.erase(i)
	var c: Node3D = game.ride.own()
	# متروكة دقيقة: تروح للموقف. مو وهو بشغل، ولا بيها راكب، ولا هو واگف يمها
	if c == null or game.mode in ["drive", "enter", "leave"] or game.tale.busy() or game.jobs.busy() or game.saga.live or c.global_position.distance_to(game.here()) < 14.0 or c.get_meta("card").get("exam", false):
		left_t = 0.0
		told = false
	else:
		var t: Dictionary = game.ride.taken(game.net.id)
		if t.is_empty():
			left_t += dt
			if left_t > LEFT - 15.0 and not told:
				told = true
				game.ui.toast("سيارتك متروكة. بعد 15 ثانية تروح للموقف")
			if left_t > LEFT:
				_gone(c)
		else:
			left_t = 0.0
	# علامة P
	if game.mode != "walk" or game.ui.busy() or game.tale.busy() or game.me.mode != "walk" or game.swim_on:
		return
	var p: Vector3 = game.me.global_position
	var now: int = -1
	var P: Array = game.world.J["park"]
	for i in P.size():
		if absf(P[i]["p"][0] - p.x) < 1.3 and absf(P[i]["p"][1] - p.z) < 1.3:
			now = i
			break
	if now < 0:
		skip_p = -1
	elif now != skip_p and game.spot_in < 0:
		skip_p = now
		game.pad.clear()
		game.me.vel = 0.0
		menu(now)


# ============ القائمة ============

# i: العلامة الي واگف بيها، أو ناقص واحد من القائمة الرئيسية
func menu(i: int) -> void:
	var ui: Control = game.ui
	in_p = i
	var v: VBoxContainer = ui.open("garage", "موقف سيارات" if i >= 0 else "سياراتي", "park" if i >= 0 else "car", 640.0, Color("4a90ff") if i >= 0 else ui.GOLD, Callable() if i >= 0 else ui.menu)
	var s: VBoxContainer = ui.scroll(v, 10)
	var L: Array = game.S["cars"]
	if L.is_empty():
		ui.lab(s, "ما عندك سيارة بعد. اشتري من معارض الحبيبية", 20, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
	for n in L.size():
		var q: Dictionary = L[n]
		var d: Dictionary = Cars.DATA[q["k"]]
		var out: bool = out_card() == q and not out_card().is_empty()
		var at: Vector3 = where(q)
		var here: bool = false
		if i >= 0 and not out:
			var P: Dictionary = game.world.J["park"][i]
			# السيارة الي ما إلها مكان تنحسب بهالموقف
			here = at == Vector3.INF or Vector2(at.x - P["p"][0], at.z - P["p"][1]).length() < 3.0
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX, 16, ui.GREEN if here else Color.TRANSPARENT, 12))
		bx.mouse_filter = Control.MOUSE_FILTER_PASS
		s.add_child(bx)
		var r: HBoxContainer = ui.row(bx, 14)
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(ui.pic("bike" if Cars.TWO.has(q["k"]) and ui.ic.has("bike") else "car", 46, Color(str(q["c"])).lightened(0.25)))
		var w: VBoxContainer = ui.col(r, 0)
		w.mouse_filter = Control.MOUSE_FILTER_PASS
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.lab(w, "سيارة " + game.tale.gn() if q.get("lent", false) else str(d["n"]), 22)
		var st: String = "بالشارع" if out else ("هنا" if here else ("بموقف  %s" % game.nav.far_text(at.distance_to(game.here())) if at != Vector3.INF else "بالموقف"))
		ui.lab(w, "%s     بانزين %d%%     حالتها %d%%" % [st, int(float(q["f"]) * 100.0), int(float(q["e"]) * 100.0)], 16, ui.GREEN if here else ui.SUB)
		if here:
			var a: Button = ui.btn(r, "طلّعها", func() -> void: take(i, q), ui.GREEN, Color.WHITE, "", 50.0, 19)
			a.name = "take_%d" % n
			_fit(a, 118)
		else:
			var a: Button = ui.btn(r, "دليني", func() -> void: find(q), ui.BOX2, ui.TXT, "pin", 50.0, 18)
			a.name = "find_%d" % n
			_fit(a, 118)
			var free: bool = q.get("lent", false)
			var b: Button = ui.btn(r, "استدعاء" if free else "استدعاء %s" % game.Data.cash(FEE), func() -> void:
				if game.mode in ["drive", "pass"]:
					ui.toast("انزل من السيارة أول", true)
				elif game.call_car(n, free):
					q.erase("pk")
					left_t = 0.0
					ui.close()
					ui.toast("سيارتك وصلت يمك"), ui.GREEN, Color.WHITE, "", 50.0, 18)
			b.name = "call_%d" % n
			_fit(b, 150)
	ui.lab(v, "الي تتركها دقيقة تروح لأقرب موقف وحدها، ببلاش", 17, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)


func _fit(b: Button, w: float) -> void:
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(w, 50)


# ============ مشهد الشراء ============

var guy: Node3D = null
var buyer: Node3D = null
var pad_n: Node3D = null


func deal(q: Dictionary, at: Dictionary, done: Callable) -> void:
	var T: Node3D = game.tale
	T.on = "deal"
	game.ui.dark("", func() -> void:
		var f := Vector3(sin(float(at["yaw"])), 0, cos(float(at["yaw"])))
		var sd: Vector3 = f.cross(Vector3.UP)
		var p := Vector3(at["p"][0], 0.2, at["p"][1])
		game.world.stream(p, true)
		game.life.clear(p, 40.0)
		game.life.calm(p, 25.0)
		var c: Node3D = game.spawn_car(q, p + f * 4.4 + Vector3(0, 0.1, 0), float(at["yaw"]) + PI / 2.0)
		T.cam_on = true
		game.me.visible = false
		buyer = game.lic._man(game.look(), p + sd * 0.72, p - sd)
		guy = game.lic._man(game.lic._look({"b": "m3", "skin": "m1", "hair": "short02", "hc": "3a3532", "brow": "eyebrow002", "eye": "brown", "beard": "full", "face": {"old": 0.5}, "top": "male_elegantsuit01_top", "topc": "", "bot": "male_elegantsuit01_bot", "botc": "", "shoes": "shoes04"}), p - sd * 0.72, p + sd)
		pad_n = _board()
		var film: Node3D = T._film()
		film.play({"me": buyer, "dealer": guy}, [
			{"say": "de00", "cam": "two"},
			{"say": "de01", "tick": func(_u: float, _d: float) -> void: T._hold(pad_n, guy, false)},
			{"len": 3.2, "do": func() -> void: buyer.act("sign"), "tick": func(u: float, _d: float) -> void:
				_paper(buyer)
				var h: Vector3 = buyer.global_position + Vector3(0, 1.28, 0)
				var g: Vector3 = buyer.global_basis.z
				game.cam.fov = 38.0
				game.cam.look_at_from_position(h + g * 0.05 - buyer.global_basis.x * (0.62 - 0.05 * u) + Vector3(0, 0.52, 0), h + g * 0.36 - Vector3(0, 0.14, 0))},
			{"len": 3.0, "do": func() -> void:
				pad_n.visible = false
				if pen != null:
					pen.visible = false
				var mid: Vector3 = (buyer.global_position + guy.global_position) * 0.5
				guy.global_position = mid - sd * 0.57
				buyer.global_position = mid + sd * 0.57
				game.saga.shake_at(guy, buyer)
				guy.act("shake1")
				buyer.act("shake2"), "tick": func(u: float, _d: float) -> void:
				var m: Vector3 = (buyer.global_position + guy.global_position) * 0.5
				game.cam.fov = 40.0
				game.cam.look_at_from_position(m + f * 2.7 + sd * (0.7 - 0.12 * u) + Vector3(0, 1.45, 0), m + Vector3(0, 1.12, 0))},
			{"say": "de02"},
		], func() -> void:
			for z in [guy, buyer, pad_n, pen]:
				if z != null and is_instance_valid(z):
					z.queue_free()
			guy = null
			buyer = null
			pad_n = null
			pen = null
			game.lic._shut()
			T.on = ""
			game.me.visible = true
			var side: float = float(Cars.DATA[q["k"]]["side"]) + 0.9
			var w: Vector3 = c.global_transform * Vector3(side, 0.2, 1.6)
			game.put_me(w, atan2(c.global_position.x - w.x, c.global_position.z - w.z))
			game.cy = game.me.yaw
			done.call()))


func _board() -> Node3D:
	var n := Node3D.new()
	for z in [[Vector3(0.24, 0.32, 0.012), Color("5a3a22"), 0.0], [Vector3(0.21, 0.28, 0.004), Color("f4f5f7"), 0.009]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = z[0]
		var t := StandardMaterial3D.new()
		t.albedo_color = z[1]
		b.material = t
		m.mesh = b
		m.position.z = z[2]
		n.add_child(m)
	# خطوط الكتابة على العقد
	for i in 9:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.10 if i == 0 else (0.16 if i % 3 else 0.12), 0.007 if i == 0 else 0.0028, 0.001)
		var t := StandardMaterial3D.new()
		t.albedo_color = Color("2a2f38") if i == 0 else Color("7b828c")
		b.material = t
		m.mesh = b
		m.position = Vector3(0, 0.115 - i * 0.021, 0.0115)
		n.add_child(m)
	add_child(n)
	return n


# الورقة بإيده اليسار، مايلة إله
func _paper(m: Node3D) -> void:
	# على كفه اليسار: ظهر اللوحة ينام على الكف، والأصابع جوّاها
	var h: Transform3D = m.sk.global_transform * m.sk.get_bone_global_pose(Man.ARM_L + 2)
	var n: Vector3 = -h.basis.y.normalized()
	var f: Vector3 = h.basis.x.normalized()
	var y: Vector3 = (m.global_basis.z - n * m.global_basis.z.dot(n)).normalized()
	pad_n.global_transform = Transform3D(Basis(y.cross(n), y, n), h.origin + f * 0.115 + n * 0.050 + y * 0.055)
	# القلم بين أصابع اليمين، راسه على الورقة
	if pen == null or not is_instance_valid(pen):
		pen = _pen()
	pen.visible = true
	var r: Transform3D = m.sk.global_transform * m.sk.get_bone_global_pose(Man.ARM_R + 2)
	var tip: Vector3 = r.origin - r.basis.x.normalized() * 0.155 - r.basis.y.normalized() * 0.030
	var d: float = (tip - pad_n.global_position).dot(n) - 0.013
	var at: Vector3 = tip - n * d
	var ax: Vector3 = (tip + (r.origin - tip) * 0.32 + n * 0.055 - at).normalized()
	pen.global_transform = Transform3D(Basis(ax.cross(n).normalized(), ax, ax.cross(n).normalized().cross(ax)), at)


var pen: Node3D = null


func _pen() -> Node3D:
	var g := Node3D.new()
	var c := MeshInstance3D.new()
	var y := CylinderMesh.new()
	y.top_radius = 0.0045
	y.bottom_radius = 0.0012
	y.height = 0.135
	y.radial_segments = 8
	var t := StandardMaterial3D.new()
	t.albedo_color = Color("16264f")
	t.roughness = 0.35
	y.material = t
	c.mesh = y
	c.position.y = 0.0675
	g.add_child(c)
	add_child(g)
	return g
