extends Node
# السفن: كل وحدة تمشي بطريقها حسب ساعة العالم، فمكانها نفسه عند كل اللاعبين بدون نت.
# ثنين يوگفون بالميناء: درج ينزل، تصعد وتتمشى وتدخل القمرة والعنبر، وإذا بقيت تمشي وياها.

const City = preload("res://city.gd")
const Buf = preload("res://meshbuf.gd")
const People = preload("res://people.gd")
const Human = preload("res://human.gd")
# دورة كل سفينة بالثواني، وقبل الحركة تضرب هورن مرتين
const CYCLE := 1200.0
const RAMP := 14.0
# قياسات السفينة الچبيرة: السطح، نص العرض، نص الطول، أرضية العنبر، طابق القمرة
const DECK := 4.6
const HW := 6.7
const HL := 42.0
const HOLD := 0.7
const TOP := 9.8
# درج النزول على جهة الرصيف
const G0 := -21.8
const G1 := -13.0

var game: Variant = null
# {k, seg[{c: Curve2D, l, r}], berth, t0 وقت الوگفة، v السرعة، n مجسم، ...}
var list: Array = []
var meshes: Dictionary = {}
var clk: float = -1.0
# رقم السفينة الي أني عليها
var on: int = -1
var old_at: Array = []
var crew: Array = []
var horn: AudioStreamPlayer
var said: Dictionary = {}


func setup() -> void:
	horn = AudioStreamPlayer.new()
	add_child(horn)
	var no: int = 0
	for q in game.city.ships:
		var s: Dictionary = {"k": q["k"], "seg": [], "berth": q.has("berth"), "i": no}
		for g in q["seg"]:
			var c := Curve2D.new()
			c.bake_interval = 5.0
			var l: Array = g["p"]
			for i in l.size():
				var a := Vector2(l[i][0], l[i][1])
				var t := Vector2.ZERO
				if i > 0 and i < l.size() - 1:
					var u: Vector2 = a - Vector2(l[i - 1][0], l[i - 1][1])
					var w: Vector2 = Vector2(l[i + 1][0], l[i + 1][1]) - a
					t = (u.normalized() + w.normalized()).normalized() * minf(u.length(), w.length()) * 0.33
				c.add_point(a, -t, t)
			s["seg"].append({"c": c, "l": c.get_baked_length(), "r": int(g["r"]) == 1})
		if s["berth"]:
			# بالميناء: سرعة الطريق تنحسب حتى تكمل الدورة بالضبط
			s["wait"] = [420.0, 210.0][no % 2]
			s["phase"] = [0.0, 640.0][no % 2]
			s["t1"] = float(s["seg"][0]["l"]) / 2.6 + RAMP
			s["v"] = float(s["seg"][1]["l"]) / (CYCLE - float(s["wait"]) - float(s["t1"]) - RAMP)
			s["side"] = [1.0, -1.0][no % 2]
		else:
			s["v"] = 6.5 if q["k"] != "f" else 3.4
			s["phase"] = no * 137.0
		var n := Node3D.new()
		game.add_child(n)
		for far in [false, true]:
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh_of(q["k"], far, float(s.get("side", 1.0)))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if far:
				mi.visibility_range_begin = 230.0
			else:
				mi.visibility_range_end = 230.0
			n.add_child(mi)
		if s["berth"]:
			var gm := MeshInstance3D.new()
			gm.mesh = _gang(s["side"])
			gm.visibility_range_end = 180.0
			n.add_child(gm)
			s["gang"] = gm
			var lb: Label3D = game.make_tag("", 0.0, Color.WHITE, 0.012, 90.0)
			lb.position = Vector3(float(s["side"]) * 8.2, DECK + 2.6, G0)
			n.add_child(lb)
			s["lb"] = lb
		s["n"] = n
		s["at"] = [Vector2.ZERO, 0.0, 0.0]
		list.append(s)
		no += 1


# ============ الوقت والمكان ============

func world_t() -> float:
	return (float(game.days) * 24.0 + game.hour) * game.DAY_HOUR


# مسافة بسرعة v مع بداية ونهاية ناعمة
func _ease(t: float, len: float, v: float) -> float:
	var full: float = len / v + RAMP
	t = clampf(t, 0.0, full)
	if t < RAMP:
		return v * t * t / (2.0 * RAMP)
	if t > full - RAMP:
		var r: float = full - t
		return len - v * r * r / (2.0 * RAMP)
	return v * (t - RAMP / 2.0)


func _pt(c: Curve2D, l: float, s: float, loop: bool) -> Vector2:
	if loop:
		return c.sample_baked(fposmod(s, l))
	if s < 0.0:
		return c.sample_baked(0.0) + (c.sample_baked(0.0) - c.sample_baked(4.0)) / 4.0 * -s
	if s > l:
		return c.sample_baked(l) + (c.sample_baked(l) - c.sample_baked(l - 4.0)) / 4.0 * (s - l)
	return c.sample_baked(s)


# مكان السفينة: [المكان، الاتجاه، السرعة، ثواني باقية للحركة أو -1]
func place(s: Dictionary, t: float) -> Array:
	var h: float = 32.0 if s["k"] != "f" else 13.0
	var g: Dictionary = s["seg"][0]
	var x: float
	var v: float = s["v"]
	var left: float = -1.0
	if s["berth"]:
		var c: float = fposmod(t + float(s["phase"]), CYCLE)
		if c < float(s["wait"]):
			x = 0.0
			v = 0.0
			left = float(s["wait"]) - c
		elif c < float(s["wait"]) + float(s["t1"]):
			x = _ease(c - float(s["wait"]), g["l"], 2.6)
			v = -2.6
		else:
			g = s["seg"][1]
			x = _ease(c - float(s["wait"]) - float(s["t1"]), g["l"], v)
	else:
		x = t * v + float(s["phase"]) * 9.0
	var a: Vector2 = _pt(g["c"], g["l"], x + h, not s["berth"])
	var b: Vector2 = _pt(g["c"], g["l"], x - h, not s["berth"])
	var d: Vector2 = a - b if not g["r"] else b - a
	return [(a + b) * 0.5, atan2(d.x, d.y), v, left]


func _loc(s: Dictionary, x: float, z: float) -> Vector2:
	var at: Array = s["at"]
	var dx: float = x - at[0].x
	var dz: float = z - at[0].y
	var c: float = cos(at[1])
	var k: float = sin(at[1])
	return Vector2(dx * c - dz * k, dx * k + dz * c)


func _glob(s: Dictionary, q: Vector2) -> Vector2:
	var at: Array = s["at"]
	var c: float = cos(at[1])
	var k: float = sin(at[1])
	return Vector2(at[0].x + q.x * c + q.y * k, at[0].y - q.x * k + q.y * c)


# ============ أرضيات وحيطان السفينة ============

# نص عرض السطح حسب الطول: المقدمة تضيق
static func half(z: float) -> float:
	if z > 22.0:
		var t: float = (z - 22.0) / (HL - 22.0)
		return HW * sqrt(maxf(0.0, 1.0 - t * t)) * (1.0 - 0.12 * t) + 0.3
	if z < -38.0:
		return HW - (-38.0 - z) * 0.35
	return HW


# أرضيات محلية: x0,x1,z0,z1,ارتفاع عند z0، وعند z1
func _floors(s: Dictionary) -> Array:
	var sd: float = s["side"]
	var l: Array = [
		[-4.0, 4.0, 8.0, 21.5, HOLD, HOLD], [-4.0, -2.7, 14.3, 21.5, HOLD, DECK],
		[-5.0, 5.0, -36.0, -24.0, TOP, TOP],
		# درجين القمرة على اليسار البعيد عن الرصيف
		[-sd * 5.75 - 0.75, -sd * 5.75 + 0.75, -28.2, -23.0, DECK + 2.6, DECK], [-sd * 5.75 - 0.75, -sd * 5.75 + 0.75, -29.6, -28.2, DECK + 2.6, DECK + 2.6],
		[-sd * 5.75 - 0.75, -sd * 5.75 + 0.75, -34.4, -29.6, TOP, DECK + 2.6], [-sd * 5.75 - 0.75, -sd * 5.75 + 0.75, -36.0, -34.4, TOP, TOP]]
	if docked(s):
		l.append([sd * 7.75 - 0.7, sd * 7.75 + 0.7, G0 - 1.1, G0, DECK, DECK])
		l.append([sd * 7.75 - 0.7, sd * 7.75 + 0.7, G0, G1, DECK, 0.05 - City.SEA])
	return l


func docked(s: Dictionary) -> bool:
	return s["berth"] and float(s["at"][3]) > 6.0


# ارتفاع السفينة تحت النقطة، أو -999
func floor_y(x: float, z: float, y: float) -> float:
	var best: float = -999.0
	for s in list:
		if not s["berth"] or absf(x - s["at"][0].x) + absf(z - s["at"][0].y) > 70.0:
			continue
		var q: Vector2 = _loc(s, x, z)
		if absf(q.y) > HL or absf(q.x) > 9.0:
			continue
		var lim: float = y - City.SEA + 0.8
		if absf(q.x) < half(q.y) and not (absf(q.x) < 4.0 and q.y > 8.0 and q.y < 21.5) and DECK <= lim:
			best = maxf(best, DECK)
		for f in _floors(s):
			if q.x >= f[0] and q.x <= f[1] and q.y >= f[2] and q.y <= f[3]:
				var h: float = lerpf(f[4], f[5], (q.y - f[2]) / (f[3] - f[2]))
				if h <= lim:
					best = maxf(best, h)
	return best + City.SEA if best > -900.0 else best


# صناديق الصدم: x0,x1,z0,z1,y0,y1
func _walls(s: Dictionary) -> Array:
	var l: Array = [
		[-5.0, 5.0, -36.0, -24.0, 0.0, TOP - 0.1],
		# غرفة القيادة: حيطان وبابها من ورا
		[-5.0, 5.0, -24.25, -24.0, TOP, TOP + 2.7], [-5.0, -4.75, -32.0, -24.0, TOP, TOP + 2.7], [4.75, 5.0, -32.0, -24.0, TOP, TOP + 2.7],
		[-5.0, -0.7, -32.2, -32.0, TOP, TOP + 2.7], [0.7, 5.0, -32.2, -32.0, TOP, TOP + 2.7],
		[-3.2, 3.2, -25.6, -24.2, TOP, TOP + 1.0],
		# سياج سطح القمرة
		[-5.0, 5.0, -36.1, -35.9, TOP, TOP + 1.1],
		# سياج فتحة العنبر
		[-4.15, -4.0, 8.0, 21.5, DECK, DECK + 1.0], [4.0, 4.15, 8.0, 21.5, DECK, DECK + 1.0], [-4.1, 4.1, 7.85, 8.0, DECK, DECK + 1.0], [-2.7, 4.1, 21.5, 21.65, DECK, DECK + 1.0],
		# حيطان العنبر من جوّه
		[-4.6, -4.0, 8.0, 21.5, 0.0, DECK - 0.1], [4.0, 4.6, 8.0, 21.5, 0.0, DECK - 0.1], [-4.0, 4.0, 7.4, 8.0, 0.0, DECK - 0.1], [-4.0, 4.0, 21.5, 22.1, 0.0, DECK - 0.4],
		[0.4, 3.6, 9.0, 12.4, HOLD, HOLD + 1.9], [1.8, 3.6, 13.4, 15.6, HOLD, HOLD + 1.0]]
	for c in stacks(s["k"]):
		l.append([c[0] - 1.22, c[0] + 1.22, c[1] - 3.03, c[1] + 3.03, DECK, DECK + 2.6 * c[2]])
	return l


# الحاويات: [x، z، كم طابق]
static func stacks(k: String) -> Array:
	var out: Array = []
	var r: int = 7 if k == "c" else 3
	for zz in 4:
		for xx in 4:
			r = (r * 5 + 3) % 17
			var h: int = 1 + r % 3
			if k == "d":
				h = r % 3
			if h > 0:
				out.append([-3.72 + xx * 2.48, -16.6 + zz * 6.5, h, r])
	return out


# يدفع دائرة برّه حيطان السفينة. يرجع [دفع x، دفع z، تصادم]
func push(x: float, z: float, r: float, y: float, cam: bool = false) -> Vector3:
	for s in list:
		if not s["berth"] or absf(x - s["at"][0].x) + absf(z - s["at"][0].y) > 70.0:
			continue
		var q: Vector2 = _loc(s, x, z)
		if absf(q.y) > HL + 2.0 or absf(q.x) > 10.0:
			continue
		var p: Vector2 = q
		var ly: float = y - City.SEA
		var hit: bool = false
		var sd: float = s["side"]
		if ly > DECK - 0.5 and absf(q.x) < HW + 1.6 and not cam:
			# الحافة، وفتحة الدرج بس من توگف
			var hw: float = half(p.y) - r - 0.12
			var gap: bool = docked(s) and p.y > G0 - 1.2 and p.y < G0 + 0.1 and p.x * sd > 0.0
			if ly < DECK + 1.0 and absf(p.x) > hw and not gap and absf(q.x) < HW + 0.4:
				p.x = clampf(p.x, -hw, hw)
				hit = true
			if ly < DECK + 1.0 and p.y > HL - 3.0:
				p.y = HL - 3.0
				hit = true
			if ly < DECK + 1.0 and p.y < -HL + 0.6:
				p.y = -HL + 0.6
				hit = true
			if p.x * sd > HW + 0.3 and docked(s):
				# على الدرج نفسه
				p.x = clampf(p.x, sd * 7.75 - 0.35, sd * 7.75 + 0.35) if p.y > G0 + 0.1 else (minf(p.x * sd, 8.1) * sd)
				p.y = maxf(p.y, G0 - 0.8)
				hit = hit or p != q
			# درابزين درج القمرة
			if ly > DECK + 0.6 and p.x * -sd > 5.0 and p.y < -23.0:
				p.x = -sd * minf(p.x * -sd, 6.2)
				hit = hit or p != q
		elif not cam and docked(s) and p.y > G0 and p.y < G1 and ly > 0.05 - City.SEA + 0.3 and absf(p.x - sd * 7.75) < 1.4:
			p.x = clampf(p.x, sd * 7.75 - 0.35, sd * 7.75 + 0.35)
			hit = p != q
		elif ly < DECK - 0.5 and not (absf(q.x) < 4.0 and q.y > 7.5 and q.y < 22.0):
			# بدن السفينة من برّه
			var hw: float = half(p.y) + r
			if absf(p.x) < hw and absf(p.y) < HL:
				p.x = signf(p.x) * hw
				hit = true
		for b in _walls(s):
			if ly > b[5] - 0.42 or ly + (0.2 if cam else 1.7) < b[4]:
				continue
			var nx: float = clampf(p.x, b[0], b[1])
			var nz: float = clampf(p.y, b[2], b[3])
			var e := Vector2(p.x - nx, p.y - nz)
			var d: float = e.length()
			if d >= r:
				continue
			hit = true
			if d > 0.001:
				p = Vector2(nx, nz) + e / d * r
			else:
				var m: Array = [p.x - b[0], b[1] - p.x, p.y - b[2], b[3] - p.y]
				var k: int = m.find(m.min())
				if k == 0:
					p.x = b[0] - r
				elif k == 1:
					p.x = b[1] + r
				elif k == 2:
					p.y = b[2] - r
				else:
					p.y = b[3] + r
		if hit:
			var o: Vector2 = _glob(s, p)
			return Vector3(o.x - x, o.y - z, 1.0)
	return Vector3.ZERO


# ============ كل إطار ============

# قبل حركة اللاعب: السفينة تمشي وتشيله وياها
func update(dt: float) -> void:
	var w: float = world_t()
	clk = w if clk < 0.0 or absf(w - clk) > 4.0 else clk + dt + (w - clk - dt) * minf(1.0, dt * 0.5)
	var me: Vector2 = game.pos2()
	for s in list:
		var was: Array = s["at"]
		var q: Vector2 = _loc(s, game.me_x, game.me_z)
		s["at"] = place(s, clk)
		var at: Array = s["at"]
		var n: Node3D = s["n"]
		n.position = Vector3(at[0].x, City.SEA + sin(clk * 0.5 + s["i"]) * (0.0 if s["berth"] else 0.12), at[0].y)
		n.rotation.y = at[1]
		n.visible = me.distance_to(at[0]) < 1500.0
		if s["berth"]:
			s["gang"].visible = docked(s)
			if on == s["i"] and was.size() > 3 and not game.in_car and was[0].distance_to(at[0]) < 30.0:
				var o: Vector2 = _glob(s, q)
				game.me_x = o.x
				game.me_z = o.y
				var da: float = wrapf(at[1] - was[1], -PI, PI)
				game.me_h += da
				game.cam_h += da
			_talk(s)
	on = _aboard()
	_crew(dt)


func _aboard() -> int:
	if game.in_car or game.me_x > City.WX + 200.0:
		return -1
	for s in list:
		if s["berth"]:
			var q: Vector2 = _loc(s, game.me_x, game.me_z)
			if absf(q.y) < HL and absf(q.x) < HW + 1.9 and game.me_abs() > City.SEA + 0.3:
				if absf(q.x) < half(q.y) + 0.2 or docked(s) and game.me_abs() > 0.4 and q.y < G1 and q.y > G0 - 1.3 and q.x * float(s["side"]) > 0.0:
					return s["i"]
	return -1


func _talk(s: Dictionary) -> void:
	var left: float = s["at"][3]
	var me: Vector2 = game.pos2()
	var d: float = me.distance_to(s["at"][0])
	if d < 140.0:
		s["lb"].text = "تتحرك بعد %d:%02d" % [int(left) / 60, int(left) % 60] if left > 0.0 else ""
	# هورنين قبل ما تتحرك
	for k in [22.0, 17.0]:
		var key: String = "%d_%d" % [s["i"], int(k)]
		var hot: bool = left > k - 1.0 and left <= k
		if hot and not said.get(key, false) and d < 420.0 and game.mode == "play":
			var p: AudioStreamPlayer = game.sounds.shots.get("horn")
			if p != null and p.stream != null:
				horn.stream = p.stream
				horn.pitch_scale = 0.36
				horn.volume_db = linear_to_db(clampf(1.0 - d / 420.0, 0.02, 1.0))
				horn.play()
			if k > 20.0 and on == s["i"]:
				game.toast("السفينة راح تتحرك. انزل إذا ما تريد تسافر وياها")
		said[key] = hot


# مكان ينحفظ اللاعب بيه إذا طلع وهو على السفينة
func safe() -> Vector2:
	var s: Dictionary = list[on]
	var b: Array = place(s, -float(s["phase"]))
	var x: float = float(s["side"]) * 10.5
	return Vector2(b[0].x + x * cos(b[1]) + G1 * sin(b[1]), b[0].y - x * sin(b[1]) + G1 * cos(b[1]))


# ============ العمال ============

# مرات تجي بضاعة ومرات لا: حسب رقم الدورة، حتى يصير نفسه عند الكل
func busy_now(s: Dictionary) -> int:
	if not docked(s):
		return 0
	var left: float = s["at"][3]
	if left > float(s["wait"]) - 12.0 or left < 35.0:
		return 0
	var c: int = floori((clk + float(s["phase"])) / CYCLE)
	var r: int = posmod(c * 7 + int(s["i"]) * 5, 3)
	# 0 ماكو شغل، 1 تنزيل، 2 تحميل
	return r


func _crew(_dt: float) -> void:
	var me: Vector2 = game.pos2()
	var s: Dictionary = {}
	for q in list:
		if q["berth"] and busy_now(q) != 0 and me.distance_to(q["at"][0]) < 110.0:
			s = q
	if s.is_empty() or game.mode != "play":
		if not crew.is_empty():
			for q in crew:
				q["n"].queue_free()
			crew = []
		return
	if crew.is_empty():
		for i in 5:
			var look: Dictionary = People.seeded(4100 + i * 31, "m")
			var m: Node3D = game.cars.person(look)
			var b: MeshInstance3D = game.cars.cargo_box([Vector3.ZERO, [Vector3(0.44, 0.32, 0.34), Vector3(0.38, 0.40, 0.32), Vector3(0.50, 0.24, 0.36)][i % 3], ["c98d4f", "2b6c8f", "e0b070", "b5402f", "3f7f57"][i]])
			b.position = Vector3(0, 0.98, 0.40)
			m.add_child(b)
			game.add_child(m)
			crew.append({"n": m, "b": b, "x": 0.0, "z": 0.0})
		# شاحنة يمهم وصناديق مكدسة
		var tk: Node3D = game.cars.model("tipper", "2b6c8f", 1)
		game.add_child(tk)
		crew.append({"n": tk})
		var pile := Node3D.new()
		for i in 11:
			var b: MeshInstance3D = game.cars.cargo_box([Vector3((i % 4) * 0.62 - 0.9, 0.5 * (i / 8), ((i / 4) % 2) * 0.6), Vector3(0.54, 0.48, 0.5), ["c98d4f", "e0b070", "a8743c", "2b6c8f", "b5402f"][i % 5]])
			pile.add_child(b)
		game.add_child(pile)
		crew.append({"n": pile})
	var sd: float = s["side"]
	var out: bool = busy_now(s) == 1
	# من باب الدرج فوگ إلى ورا الشاحنة
	var way: Array = [Vector3(sd * 5.6, DECK, G0 - 0.6), Vector3(sd * 7.75, DECK, G0 - 0.6), Vector3(sd * 7.75, 0.05 - City.SEA, G1 + 0.3), Vector3(sd * 10.2, 0.05 - City.SEA, G1 + 2.6)]
	var len: float = 0.0
	for i in range(1, way.size()):
		len += way[i].distance_to(way[i - 1])
	for i in 5:
		var q: Dictionary = crew[i]
		var per: float = len * 2.0 / 1.25 + 5.0
		var t: float = fposmod(clk + i * per / 5.0, per)
		var go: float = len / 1.25
		# نص الطريق شايل ونصه فارغ
		var fwd: bool = t < go + 2.5
		var x: float = clampf(t * 1.25, 0.0, len) if fwd else clampf(len - (t - go - 2.5) * 1.25, 0.0, len)
		var p: Vector3 = way[-1]
		var dir := Vector3.ZERO
		for k in range(1, way.size()):
			var l: float = way[k].distance_to(way[k - 1])
			if x <= l or k == way.size() - 1:
				p = way[k - 1].lerp(way[k], clampf(x / l, 0.0, 1.0))
				dir = way[k] - way[k - 1]
				break
			x -= l
		# الرايح والراجع كل واحد بصفه
		var lane: float = 0.26 if fwd else -0.26
		p += Vector3(dir.z, 0, -dir.x).normalized() * lane
		var g: Vector2 = _glob(s, Vector2(p.x, p.z))
		var n: Node3D = q["n"]
		n.position = Vector3(g.x, p.y + City.SEA, g.y)
		if not fwd:
			dir = -dir
		n.rotation.y = atan2(dir.x, dir.z) + float(s["at"][1])
		n.state("carry" if fwd == out else "idle")
		q["b"].visible = fwd == out
	var tp: Vector2 = _glob(s, Vector2(sd * 11.6, G1 + 7.6))
	crew[5]["n"].position = Vector3(tp.x, 0.05, tp.y)
	crew[5]["n"].rotation.y = s["at"][1]
	var pp: Vector2 = _glob(s, Vector2(sd * 9.9, G1 + 4.2))
	crew[6]["n"].position = Vector3(pp.x, 0.05, pp.y)
	crew[6]["n"].rotation.y = s["at"][1]


# مكان الشاحنة والصناديق ما ينمشي بيهن
func block() -> Array:
	if crew.size() < 7:
		return []
	var t: Node3D = crew[5]["n"]
	return [[t.position.x, t.position.z, t.rotation.y, 4.0, 1.35, 0.0, "tipper"]]


# ============ الشكل ============

func _mesh_of(k: String, far: bool, side: float) -> ArrayMesh:
	var key: String = "%s%s%d" % [k, far, int(side)]
	if not meshes.has(key):
		var o := Buf.new()
		if k == "f":
			_fisher(o, far)
		else:
			_cargo(o, k, far, side)
		meshes[key] = o.mesh(game.city.mat)
	return meshes[key]


func _hull(o: Buf, zs: Array, hw: Callable, y0: float, y1: Callable, col: String, low: String, line: String) -> void:
	for i in zs.size() - 1:
		var a: float = zs[i]
		var b: float = zs[i + 1]
		for m in [1.0, -1.0]:
			var ta := Vector3(hw.call(a) * m, y1.call(a), a)
			var tb := Vector3(hw.call(b) * m, y1.call(b), b)
			# تحت أضيق، والمقدمة مايلة لورا
			var ra: float = clampf((a - zs[-1] * 0.45) / (zs[-1] * 0.55), 0.0, 1.0)
			var rb: float = clampf((b - zs[-1] * 0.45) / (zs[-1] * 0.55), 0.0, 1.0)
			var la := Vector3(ta.x * (0.94 - 0.5 * ra), y0, a - ra * 4.5 * zs[-1] / 42.0)
			var lb := Vector3(tb.x * (0.94 - 0.5 * rb), y0, b - rb * 4.5 * zs[-1] / 42.0)
			var k: float = (0.9 - y0) / (ta.y - y0)
			var ma: Vector3 = la.lerp(ta, k)
			var mb: Vector3 = lb.lerp(tb, (0.9 - y0) / (tb.y - y0))
			var na: Vector3 = la.lerp(ta, k + 0.05)
			var nb: Vector3 = lb.lerp(tb, (0.9 - y0) / (tb.y - y0) + 0.05)
			for q in [[la, lb, mb, ma, low], [ma, mb, nb, na, line], [na, nb, tb, ta, col]]:
				if m > 0.0:
					o.quad(q[1], q[0], q[3], q[2], Color(q[4]))
				else:
					o.quad(q[0], q[1], q[2], q[3], Color(q[4]))
	# المؤخرة
	var z: float = zs[0]
	var w: float = hw.call(z)
	o.quad(Vector3(-w * 0.94, y0, z), Vector3(w * 0.94, y0, z), Vector3(w, y1.call(z), z), Vector3(-w, y1.call(z), z), Color(col))
	o.quad(Vector3(w * 0.94, y0, z), Vector3(-w * 0.94, y0, z), Vector3(-w, y1.call(z), z), Vector3(w, y1.call(z), z), Color(col))


func _cargo(o: Buf, k: String, far: bool, side: float) -> void:
	var red: bool = k == "c"
	var col: String = "1f3d56" if red else "7a2a22"
	var zs: Array = [-HL, -38.0, -24.0, -10.0, 4.0, 22.0, 27.0, 31.0, 34.5, 37.5, 39.8, 41.3, HL] if not far else [-HL, -38.0, 22.0, 31.0, 38.0, HL]
	var hw: Callable = func(z: float) -> float: return half(z)
	var top: Callable = func(z: float) -> float: return DECK + (1.05 if z < 30.0 else 1.05 + (z - 30.0) * 0.06)
	_hull(o, zs, hw, -1.6, top, col, "8a2f26" if red else "2b2f33", "f1efe8")
	# السطح، وبيه فتحة العنبر
	var dk := Color("6d4038" if red else "55686b")
	for i in zs.size() - 1:
		var a: float = zs[i]
		var b: float = zs[i + 1]
		var cut: Array = [a, b]
		if a < 8.0 and b > 8.0:
			cut = [a, 8.0, 21.5, b]
		for j in cut.size() - 1:
			var p: float = cut[j]
			var q: float = cut[j + 1]
			var wp: float = half(p) - 0.1
			var wq: float = half(q) - 0.1
			if p == 8.0 and not far:
				for m in [-1.0, 1.0]:
					var x0: float = 4.0 if m > 0.0 else -wp
					var x1: float = wp if m > 0.0 else -4.0
					o.quad(Vector3(x0, DECK, q), Vector3(x1, DECK, q), Vector3(x1, DECK, p), Vector3(x0, DECK, p), dk)
			else:
				o.quad(Vector3(-wq, DECK, q), Vector3(wq, DECK, q), Vector3(wp, DECK, p), Vector3(-wp, DECK, p), dk)
			# الجدار الواطي من جوّه
			if not far:
				for m in [-1.0, 1.0]:
					var a1 := Vector3(wp * m, DECK, p)
					var b1 := Vector3(wq * m, DECK, q)
					var up := Vector3(0, 1.05, 0)
					if m > 0.0:
						o.quad(a1, b1, b1 + up, a1 + up, Color("d9d4c6"))
					else:
						o.quad(b1, a1, a1 + up, b1 + up, Color("d9d4c6"))
	# غرف الطاقم والقمرة
	var wh: String = "f3f1ea"
	o.box(0, DECK, -30.0, 10.0, TOP - DECK, 12.0, wh)
	var y: float = TOP
	if far:
		o.box(0, y, -28.0, 10.0, 2.7, 8.0, wh)
		o.box(0, y + 1.0, -23.98, 9.4, 1.2, 0.05, "22323b")
	else:
		# شبابيك مدورة وباب
		for m in [-1.0, 1.0]:
			for fl in 2:
				for q in 4:
					o.box(5.02 * m, DECK + 1.1 + fl * 2.6, -34.6 + q * 2.7, 0.05, 0.75, 0.75, "22323b")
					o.box(5.01 * m, DECK + 1.02 + fl * 2.6, -34.6 + q * 2.7, 0.05, 0.91, 0.91, "b9b2a0")
		for q in 4:
			o.box(-3.6 + q * 2.4, DECK + 3.7, -23.97, 0.9, 0.8, 0.05, "22323b")
		o.box(0, DECK, -23.96, 1.0, 2.1, 0.06, "9a5b2d")
		# غرفة القيادة: جدران وشبابيك وسقف
		for q in [[0.0, -24.12, 10.0, 0.25], [0.0, -32.1, 0.0, 0.0]]:
			if q[2] > 0.0:
				o.box(q[0], y, q[1], q[2], 0.95, q[3], wh)
				o.box(q[0], y + 2.25, q[1], q[2], 0.45, q[3], wh)
		for q in 6:
			o.box(-4.87 + q * 1.95, y + 0.9, -24.12, 0.16, 1.4, 0.24, wh)
		for m in [-1.0, 1.0]:
			o.box(4.87 * m, y, -28.0, 0.25, 0.95, 8.0, wh)
			o.box(4.87 * m, y + 2.25, -28.0, 0.25, 0.45, 8.0, wh)
			for q in 4:
				o.box(4.87 * m, y + 0.9, -31.9 + q * 2.6, 0.24, 1.4, 0.16, wh)
			o.box(2.85 * m, y, -32.1, 4.3, 2.7, 0.2, wh)
		o.box(0, y + 2.15, -32.1, 1.4, 0.55, 0.2, wh)
		o.box(0, y + 0.005, -28.0, 9.6, 0.02, 7.8, "7d6a55")
		# طاولة القيادة والشاشات والستيرن
		o.box(0, y, -24.9, 6.4, 0.95, 1.3, "33414a")
		for q in 5:
			o.box(-2.4 + q * 1.2, y + 0.95, -24.75, 0.8, 0.42, 0.07, "15191c")
			o.box(-2.4 + q * 1.2, y + 0.99, -24.80, 0.7, 0.33, 0.04, ["2fd07a", "4fb0c4", "ffb41f", "4fb0c4", "2fd07a"][q])
		o.cyl(0, y, -26.1, 0.12, 0.08, 0.95, 8, "5b3d22")
		for q in 8:
			var a: float = q * PI / 4.0
			o.bar(Vector3(0, y + 1.15, -26.05), Vector3(sin(a) * 0.52, y + 1.15 + cos(a) * 0.52, -26.05), 0.045, "8a5430")
			o.bar(Vector3(sin(a) * 0.42, y + 1.15 + cos(a) * 0.42, -26.05), Vector3(sin(a + PI / 4.0) * 0.42, y + 1.15 + cos(a + PI / 4.0) * 0.42, -26.05), 0.06, "8a5430")
		for m in [-1.0, 1.0]:
			o.box(2.4 * m, y, -27.6, 0.7, 0.5, 0.7, "2a3338")
			o.box(2.4 * m, y + 0.5, -27.95, 0.7, 0.75, 0.12, "2a3338")
		o.box(-3.9, y, -30.9, 1.6, 0.85, 1.6, "8a5430")
		o.box(-3.9, y + 0.86, -30.9, 1.4, 0.01, 1.4, "bcd8e4")
		# سياج سطح القمرة وسياج الفتحة
		for q in [0.5, 1.05]:
			o.box(0, y + q, -36.0, 10.0, 0.06, 0.06, "e9b23a")
			for m in [-1.0, 1.0]:
				o.box(4.08 * m, DECK + q, 14.75, 0.06, 0.06, 13.5, "e9b23a")
			o.box(0, DECK + q, 7.95, 8.2, 0.06, 0.06, "e9b23a")
			o.box(0.7, DECK + q, 21.55, 6.8, 0.06, 0.06, "e9b23a")
		for q in 8:
			for m in [-1.0, 1.0]:
				o.box(4.08 * m, DECK, 8.0 + q * 1.93, 0.07, 1.05, 0.07, "e9b23a")
		for q in 6:
			o.box(-5.0 + q * 2.0, y, -36.0, 0.07, 1.05, 0.07, "e9b23a")
		# العنبر: أرضية وحيطان ودرج وبضاعة
		var hc := Color("4a5459")
		o.quad(Vector3(-4, HOLD, 21.5), Vector3(4, HOLD, 21.5), Vector3(4, HOLD, 8), Vector3(-4, HOLD, 8), Color("5a4a3c"))
		o.quad(Vector3(-4, HOLD, 8), Vector3(4, HOLD, 8), Vector3(4, DECK, 8), Vector3(-4, DECK, 8), hc)
		o.quad(Vector3(4, HOLD, 21.5), Vector3(-4, HOLD, 21.5), Vector3(-4, DECK, 21.5), Vector3(4, DECK, 21.5), hc)
		o.quad(Vector3(-4, HOLD, 21.5), Vector3(-4, HOLD, 8), Vector3(-4, DECK, 8), Vector3(-4, DECK, 21.5), hc)
		o.quad(Vector3(4, HOLD, 8), Vector3(4, HOLD, 21.5), Vector3(4, DECK, 21.5), Vector3(4, DECK, 8), hc)
		for q in 18:
			var t: float = (q + 0.5) / 18.0
			o.box(-3.35, lerpf(HOLD, DECK, t) - 0.12, lerpf(14.3, 21.5, t), 1.25, 0.1, 0.36, "e9b23a")
		o.box(2.0, HOLD, 10.7, 3.2, 1.9, 3.4, "a8743c")
		o.box(2.0, HOLD + 0.9, 10.7, 3.26, 0.12, 3.46, "6e4522")
		o.box(2.7, HOLD, 14.5, 1.8, 1.0, 2.2, "2b6c8f")
		# الرافعات والحبال بالمقدمة
		o.cyl(0, DECK, 29.0, 0.35, 0.22, 9.0, 8, "e9b23a")
		o.bar(Vector3(0, DECK + 2.0, 29.0), Vector3(0, DECK + 7.5, 20.0), 0.25, "e9b23a")
		o.bar(Vector3(0, DECK + 9.0, 29.0), Vector3(0, DECK + 7.5, 20.0), 0.06, "22282c")
		for m in [-1.0, 1.0]:
			o.cyl(1.8 * m, DECK, 32.0, 0.5, 0.5, 0.7, 10, "33414a")
			o.box(3.0 * m, DECK, -39.5, 1.2, 0.8, 0.8, "33414a")
		# درج القمرة على الجهة البعيدة عن الرصيف
		var sx: float = -side * 5.75
		for fl in 2:
			for q in 13:
				var t: float = (q + 0.5) / 13.0
				var z1: float = -23.0 if fl == 0 else -29.6
				o.box(sx, DECK + fl * 2.6 + 2.6 * t - 0.1, z1 - 5.2 * t if fl == 0 else z1 - 4.8 * t, 1.4, 0.08, 0.38, "8d979d")
			var za: float = -23.0 if fl == 0 else -29.6
			var zb: float = -28.2 if fl == 0 else -34.4
			for h in [0.55, 1.0]:
				o.bar(Vector3(sx - side * 0.7, DECK + fl * 2.6 + h, za), Vector3(sx - side * 0.7, DECK + fl * 2.6 + 2.6 + h, zb), 0.05, "e9b23a")
		o.box(sx, DECK + 2.5, -28.9, 1.5, 0.1, 1.5, "8d979d")
		o.box(sx, TOP - 0.1, -35.2, 1.5, 0.1, 1.7, "8d979d")
	o.box(0, y + 2.7, -28.0, 10.8, 0.16, 8.8, "d9d4c6")
	# المدخنة والصاري
	o.box(0, y, -34.2, 2.6, 4.6, 2.2, col if not red else "c0392b")
	o.box(0, y + 3.4, -34.2, 2.64, 0.7, 2.24, "f3f1ea")
	o.cyl(0, y + 2.8, -27.0, 0.14, 0.08, 5.0, 6, "e9b23a")
	if not far:
		o.box(0, y + 5.6, -27.0, 3.0, 0.1, 0.1, "e9b23a")
		o.box(0, y + 6.4, -27.0, 1.8, 0.18, 0.3, "f3f1ea")
	# الحاويات
	var cc: Array = ["b5402f", "2b6c8f", "3f7f57", "d08a35", "7a8186", "8f3f5f", "c9c4b6"]
	for c in stacks(k):
		for h in c[2]:
			var hx: String = cc[(int(c[3]) + h * 3) % 7]
			o.box(c[0], DECK + 0.02 + h * 2.6, c[1], 2.42, 2.56, 6.04, hx)
			if not far:
				for q in 5:
					for m in [-1.0, 1.0]:
						o.box(c[0] + 1.22 * m, DECK + 0.2 + h * 2.6, c[1] - 2.4 + q * 1.2, 0.05, 2.2, 0.5, hx)
				o.box(c[0], DECK + 0.2 + h * 2.6, c[1] + 3.03, 0.05, 2.2, 0.05, "e8e4da")


func _fisher(o: Buf, far: bool) -> void:
	var hw: Callable = func(z: float) -> float: return 3.6 * sqrt(maxf(0.02, 1.0 - pow(maxf(0.0, z) / 17.2, 2.4))) if z > 0.0 else 3.6 + z * 0.03
	var top: Callable = func(z: float) -> float: return 2.4 + maxf(0.0, z) * 0.11
	_hull(o, [-17.0, -8.0, 0.0, 6.0, 10.0, 13.0, 15.3, 17.0], hw, -1.2, top, "0c6f78", "8a2f26", "f1efe8")
	for q in [[-17.0, -8.0], [-8.0, 0.0], [0.0, 6.0], [6.0, 10.0], [10.0, 13.0], [13.0, 17.0]]:
		o.quad(Vector3(-hw.call(q[1]), 1.6, q[1]), Vector3(hw.call(q[1]), 1.6, q[1]), Vector3(hw.call(q[0]), 1.6, q[0]), Vector3(-hw.call(q[0]), 1.6, q[0]), Color("a57f52"))
	o.box(0, 1.6, 3.0, 4.2, 3.0, 5.0, "f3f1ea")
	o.box(0, 3.3, 5.52, 3.7, 0.9, 0.05, "22323b")
	o.box(0, 4.6, 3.0, 4.8, 0.18, 5.6, "c65a3a")
	o.cyl(0, 4.7, 2.0, 0.12, 0.08, 5.0, 6, "e9b23a")
	o.cyl(0, 1.6, -9.0, 0.16, 0.10, 7.5, 6, "e9b23a")
	if far:
		return
	for m in [-1.0, 1.0]:
		o.bar(Vector3(0, 8.6, -9.0), Vector3(6.5 * m, 5.0, -10.5), 0.10, "e9b23a")
		o.bar(Vector3(0, 9.0, 2.0), Vector3(0, 9.0, -9.0), 0.04, "22282c")
		o.box(2.2 * m, 1.6, -13.0, 1.4, 0.7, 1.4, ["2b6c8f", "d08a35"][int(m > 0.0)])
	o.box(0, 1.6, -13.5, 1.8, 0.9, 1.6, "3f7f57")


# درج النزول للرصيف
func _gang(side: float) -> ArrayMesh:
	var o := Buf.new()
	var x: float = side * 7.75
	var y1: float = 0.05 - City.SEA
	o.box(x, DECK - 0.1, G0 - 0.55, 1.5, 0.1, 1.2, "8d979d")
	o.box(side * 6.85, DECK - 0.02, G0 - 0.55, 0.7, 0.06, 1.2, "8d979d")
	for q in 16:
		var t: float = (q + 0.5) / 16.0
		o.box(x, lerpf(DECK, y1, t) - 0.1, lerpf(G0, G1, t), 1.35, 0.07, 0.42, "a9b2b6")
	for m in [-1.0, 1.0]:
		o.bar(Vector3(x + 0.7 * m, DECK - 0.12, G0), Vector3(x + 0.7 * m, y1 - 0.02, G1), 0.12, "5b666c")
		for h in [0.55, 1.05]:
			o.bar(Vector3(x + 0.7 * m, DECK + h, G0), Vector3(x + 0.7 * m, y1 + h, G1), 0.05, "e9b23a")
		for q in 7:
			var t: float = q / 6.0
			o.box(x + 0.7 * m, lerpf(DECK, y1, t), lerpf(G0, G1, t), 0.06, 1.08, 0.06, "e9b23a")
	return o.mesh(game.city.mat)
