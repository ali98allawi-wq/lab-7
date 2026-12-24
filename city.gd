extends RefCounted
# المدينة: الأرض والشوارع والبنايات تنقرا من world.bin (ينصنع بـ tools/world)

const Buf = preload("res://meshbuf.gd")
const Flags = preload("res://flags.gd")
const C := 140.0
const NX := 27
const NZ := 23
const WX := NX * C
const WZ := NZ * C
# أبعد شمال: النفق
const NORTH := -330.0
const SEA := -1.6
const WATER := SEA
# نسخة الخريطة: الحفظ القديم ينتقل مكانه حسبها
const MAP := 3
const HASH := 32.0
const CH := 280.0
const SHOP := ["e8432e", "0c8f92", "ffb11f", "8a4fd0", "1f7fd1"]
# بعد كل شارع محل عن خط القياس القديم
const LOT := 108.0
const INFO := [
	["home", "home", "كراج حويدر", "c4625a"],
	["auction", "auction", "مزاد السيارات", "e8432e"],
	["show1", "show", "معارض الحبيبية", "1f7fd1"],
	["fuel1", "fuel", "محطة الدلتا", "d9860a"],
	["fuel2", "fuel", "محطة النهر", "d9860a"],
	["fix", "fix", "الفيتر حمودي بلايس", "3c5561"],
	["paint", "paint", "الصبّاغ", "8a4fd0"],
	["wash", "wash", "غسل وتلميع", "1391b8"],
	["food", "food", "مطعم بغداد", "b5452c"],
	["mk1", "market", "سوبرماركت النور", "1f8a55"],
	["mk2", "market", "سوبرماركت الفرات", "1f8a55"],
	["tune", "tune", "الحجي المحترف", "0b6b6b"],
	["clinic", "clinic", "عيادة طالب الممرض", "1a8f96"],
	["clothes", "clothes", "محل الملابس", "a63d73"],
	["hotel", "hotel", "فندق باب الشرجي", "a87a24"],
]

static var MOSQUE := Vector2.ZERO
var places: Array = []
# محطات البلم الأربعة، بالترتيب. to = الي بعدها، h = اتجاه البلم وهو واگف
var docks: Array = []
# طريق البلم بين كل محطتين، "01" مثلاً
var boats: Dictionary = {}
var ships: Array = []
const DOCK_N := ["بلم الشاطئ الغربي", "بلم الميناء", "بلم الكورنيش", "بلم الميناء الشمالي"]
# ارتفاع المسطبة العايمة
const RAFT := SEA + 0.55

var root: Node3D
var mat: Material
var font: Font
var rng := RandomNumberGenerator.new()
var cols: Dictionary = {}
var props: Dictionary = {}
# جذوع وأعمدة: مربع 10 متر ← [x, z, نصف القطر]
var poles: Dictionary = {}
# أبواب ما تدخلها السيارة
var car_block: Dictionary = {}
var parks: Array = []
var detail_nodes: Array = []
var cell_nodes: Array = []
var marks: Array = []
var flags: Flags
var flag_small: Mesh
var palm_mesh: ArrayMesh

# ---- بيانات العالم
var d: Dictionary = {}
var raw := PackedByteArray()
var hgt := PackedFloat32Array()
var gx0: float = 0.0
var gz0: float = 0.0
var gd: float = 7.0
var gnx: int = 0
var gnz: int = 0
var lake: float = 0.0
var sdf := PackedByteArray()
var sx0: float = 0.0
var sz0: float = 0.0
var snx: int = 0
var snz: int = 0
# صناديق مايلة: 8 أرقام: مركز، نص، جيب التمام، الجيب، من، إلى
var obb := PackedFloat32Array()
var obb_h: Dictionary = {}
# بنايات سطحها بيه حافة: رقم الصندوق -> ارتفاع الحافة
var fence: Dictionary = {}
# سطوح ينمشي عليها: مركز، نص، جيب التمام، الجيب، ارتفاع البداية والنهاية (على z المحلي)
var srf := PackedFloat32Array()
var srf_h: Dictionary = {}
var decks: Array = []
var deck_h: Dictionary = {}
var nodes: Array = []
var edges: Array = []
var adj: Array = []
var seg_h: Dictionary = {}
var lamps := PackedFloat32Array()
var lamp_at: Array = []
var solid: ShaderMaterial
var tinted: ShaderMaterial
var solid_f: ShaderMaterial
var tinted_f: ShaderMaterial
# النسخ المفصلة ترسم بس يم الكاميرا: [مجسم، بيانات، طول الصف، مربعات، 4 عقد]
var close: Array = []
var far2_nodes: Array = []
var close_r: float = 90.0
var close_at := Vector2(-99999, 0)
var ground_mat: ShaderMaterial
var water: ShaderMaterial
var near_nodes: Array = []
var fine_nodes: Array = []
var mid_nodes: Array = []
var far_nodes: Array = []
var land_near: Array = []
var land_far: Array = []
var line_nodes: Array = []
var pool_nodes: Array = []
var pool_mat: ShaderMaterial
var tun: Array = []


func _init(r: Node3D, m: Material, f: Font) -> void:
	root = r
	mat = m
	font = f
	rng.seed = 77
	_read()
	for q in INFO:
		var at: Array = d["places"][q[0]]
		var p: Dictionary = {"id": q[0], "ty": q[1], "n": q[2], "c": q[3], "x": float(at[0]), "rz": float(at[1])}
		p["b"] = float(p["rz"]) - LOT
		p["i"] = floori(p["x"] / C)
		p["j"] = floori((float(p["b"]) + 60.0) / C)
		if p["ty"] == "fuel":
			p["z"] = p["b"] + 72.0
		elif p["ty"] == "wash":
			p["z"] = p["b"] + 82.0
		else:
			p["z"] = p["b"] + 53.0
		places.append(p)
	for i in d["docks"].size():
		var q: Array = d["docks"][i]
		var o := Vector2(q[2], q[3])
		var s := Vector2(-o.y, o.x)
		var e := Vector2(q[0], q[1])
		var k: Vector2 = e + o * 4.0
		docks.append({"n": DOCK_N[i], "e": e, "o": o, "s": s, "y": float(q[4]), "x": k.x, "z": k.y, "m": e + o * 6.45, "h": atan2(s.x, s.y), "in": e - o * 9.0})
	for k in d["boats"]:
		var p := PackedVector2Array()
		for v in d["boats"][k]:
			p.append(Vector2(v[0], v[1]))
		boats[k] = p
	ships = d["ships"]
	for q in d["parks"]:
		parks.append(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
	MOSQUE = Vector2(float(d["mosque"][0]), float(d["mosque"][1]) - 43.0)
	_make_palm()
	flags = Flags.new()
	flag_small = flags.cloth(2.2, 0.4, 8).mesh


# ============ قراءة الملف ============

func _read() -> void:
	var f := FileAccess.open("res://world.bin", FileAccess.READ)
	f.get_buffer(4)
	var hz: int = f.get_32()
	var hl: int = f.get_32()
	var z: int = f.get_32()
	var rl: int = f.get_32()
	d = JSON.parse_string(f.get_buffer(hz).decompress(hl, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
	raw = f.get_buffer(z).decompress(rl, FileAccess.COMPRESSION_DEFLATE)
	var g: Dictionary = d["grid"]
	gx0 = g["x0"]
	gz0 = g["z0"]
	gd = g["d"]
	gnx = int(g["nx"])
	gnz = int(g["nz"])
	hgt = floats(g["h"])
	lake = d["lake"]
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://sdf.img"))
	im.convert(Image.FORMAT_RGB8)
	sdf = im.get_data()
	snx = im.get_width()
	snz = im.get_height()
	sx0 = d["sdf"]["x"]
	sz0 = d["sdf"]["z"]
	lamps = floats(d["lamps"])
	for q in d["nodes"]:
		nodes.append(Vector3(q[0], q[2], q[1]))
		adj.append([])
	for i in d["edges"].size():
		var q: Dictionary = d["edges"][i]
		var p := PackedVector3Array()
		var s := PackedFloat32Array()
		var l: float = 0.0
		for k in q["p"]:
			var v := Vector3(k[0], k[2], k[1])
			if not p.is_empty():
				l += Vector2(v.x - p[-1].x, v.z - p[-1].z).length()
			p.append(v)
			s.append(l)
		var e: Dictionary = {"a": int(q["a"]), "b": int(q["b"]), "w": float(q["w"]), "c": int(q["c"]), "t": int(q["t"]) == 1, "p": p, "s": s, "l": l}
		edges.append(e)
		adj[e["a"]].append([i, 1])
		adj[e["b"]].append([i, -1])
		for k in range(1, p.size()):
			_mark(seg_h, minf(p[k].x, p[k - 1].x) - 20.0, minf(p[k].z, p[k - 1].z) - 20.0, maxf(p[k].x, p[k - 1].x) + 20.0, maxf(p[k].z, p[k - 1].z) + 20.0, i * 1000 + k, 64.0)


func floats(q: Array) -> PackedFloat32Array:
	return raw.slice(int(q[0]), int(q[0]) + int(q[1]) * 4).to_float32_array()


func _mesh(q: Array, m: Material) -> ArrayMesh:
	var o: int = int(q[0])
	var n: int = int(q[1])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = raw.slice(o, o + n * 12).to_vector3_array()
	o += n * 12
	a[Mesh.ARRAY_NORMAL] = raw.slice(o, o + n * 12).to_vector3_array()
	o += n * 12
	a[Mesh.ARRAY_COLOR] = raw.slice(o, o + n * 16).to_color_array()
	o += n * 16
	a[Mesh.ARRAY_TEX_UV] = raw.slice(o, o + n * 8).to_vector2_array()
	o += n * 8
	a[Mesh.ARRAY_TEX_UV2] = raw.slice(o, o + n * 8).to_vector2_array()
	o += n * 8
	a[Mesh.ARRAY_INDEX] = raw.slice(o, o + int(q[2]) * 4).to_int32_array()
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	r.surface_set_material(0, m)
	return r


func _mark(h: Dictionary, a: float, b: float, c: float, e: float, v: int, sz: float = HASH) -> void:
	for i in range(floori(a / sz), floori(c / sz) + 1):
		for j in range(floori(b / sz), floori(e / sz) + 1):
			var k: int = i * 4096 + j
			if not h.has(k):
				h[k] = []
			h[k].append(v)


# صندوق مايل يصدم. y0 و y1 حتى ينمشي فوگه وجواه
func add_box(x: float, z: float, hx: float, hz: float, a: float, y0: float, y1: float) -> void:
	var c: float = cos(a)
	var s: float = sin(a)
	var n: int = obb.size() / 8
	obb.append_array([x, z, hx, hz, c, s, y0, y1])
	var ex: float = absf(hx * c) + absf(hz * s)
	var ez: float = absf(hx * s) + absf(hz * c)
	_mark(obb_h, x - ex - 2.0, z - ez - 2.0, x + ex + 2.0, z + ez + 2.0, n)


func add_floor(x: float, z: float, hx: float, hz: float, a: float, y0: float, y1: float) -> void:
	var c: float = cos(a)
	var s: float = sin(a)
	var n: int = srf.size() / 8
	srf.append_array([x, z, hx, hz, c, s, y0, y1])
	var ex: float = absf(hx * c) + absf(hz * s)
	var ez: float = absf(hx * s) + absf(hz * c)
	_mark(srf_h, x - ex, z - ez, x + ex, z + ez, n)


# ============ الأرض ============

# ارتفاع الأرض الطبيعية بدون رصيف
func land_y(x: float, z: float) -> float:
	var fx: float = (x - gx0) / gd
	var fz: float = (z - gz0) / gd
	var i: int = clampi(floori(fx), 0, gnx - 2)
	var j: int = clampi(floori(fz), 0, gnz - 2)
	fx = clampf(fx - i, 0.0, 1.0)
	fz = clampf(fz - j, 0.0, 1.0)
	var k: int = j * gnx + i
	# نفس مثلثات الرسم بالضبط
	var a: float = hgt[k]
	var b: float = hgt[k + 1]
	var c: float = hgt[k + gnx + 1]
	var e: float = hgt[k + gnx]
	if fx > fz:
		return a + (b - a) * fx + (c - b) * fz
	return a + (e - a) * fz + (c - e) * fx


# بعدي عن حافة الأسفلت: سالب جوّه الشارع (متر، حد 16)
func road_d(x: float, z: float) -> float:
	return _sd(x, z, 0)


func _sd(x: float, z: float, ch: int) -> float:
	var fx: float = (x - sx0) / 2.0 - 0.5
	var fz: float = (z - sz0) / 2.0 - 0.5
	var i: int = clampi(floori(fx), 0, snx - 2)
	var j: int = clampi(floori(fz), 0, snz - 2)
	fx = clampf(fx - i, 0.0, 1.0)
	fz = clampf(fz - j, 0.0, 1.0)
	var k: int = (j * snx + i) * 3 + ch
	var a: float = lerpf(sdf[k], sdf[k + 3], fx)
	var b: float = lerpf(sdf[k + snx * 3], sdf[k + snx * 3 + 3], fx)
	return (lerpf(a, b, fz) - 128.0) / 8.0


# شنو تحتي: 0 شارع وبلاط، 1 حشيش وتراب، 2 رمل
func soil(x: float, z: float) -> int:
	if _sd(x, z, 0) < 3.0:
		return 0
	var k: float = _sd(x, z, 2) * 8.0 + 128.0
	return 2 if k > 165.0 else 1 if k > 50.0 or _sd(x, z, 1) < 0.0 else 0


# الأرض الي أوگف عليها. y = ارتفاع رجلي هسه، حتى نعرف فوگ الجسر لو جواه
func floor_y(x: float, z: float, y: float = INF) -> float:
	var best: float = land_y(x, z)
	if best > -0.6 and best < 60.0:
		var s: float = _sd(x, z, 0)
		if s > 0.0 and s < 3.1 and city_at(x, z):
			best += 0.15
	var lim: float = y + 0.75
	if best > lim and y != INF:
		# جوّه النفق: الجبل فوگي
		var u: float = _deck_y(x, z, lim)
		if u > -900.0:
			return maxf(u, _srf_y(x, z, lim))
	best = maxf(best, _deck_y(x, z, lim))
	best = maxf(best, _srf_y(x, z, lim))
	if y != INF and y > 0.3:
		best = maxf(best, roof_y(x, z, y))
	return best


# المدينة المبنية (بيها رصيف): مو بالتلال ولا بالمطار
func city_at(x: float, z: float) -> bool:
	return absf(land_y(x, z)) < 1.2


func _srf_y(x: float, z: float, lim: float) -> float:
	var best: float = -999.0
	var l: Variant = srf_h.get(floori(x / HASH) * 4096 + floori(z / HASH))
	if l == null:
		return best
	for n in l:
		var k: int = n * 8
		var dx: float = x - srf[k]
		var dz: float = z - srf[k + 1]
		var u: float = dx * srf[k + 4] - dz * srf[k + 5]
		var v: float = dx * srf[k + 5] + dz * srf[k + 4]
		if absf(u) > srf[k + 2] or absf(v) > srf[k + 3]:
			continue
		var h: float = lerpf(srf[k + 6], srf[k + 7], (v / srf[k + 3] + 1.0) * 0.5)
		if h <= lim and h > best:
			best = h
	return best


# سطح البناية تحت رجلي
func roof_y(x: float, z: float, y: float) -> float:
	var best: float = -999.0
	var l: Variant = obb_h.get(floori(x / HASH) * 4096 + floori(z / HASH))
	if l == null:
		return best
	for n in l:
		var k: int = n * 8
		var t: float = obb[k + 7]
		if t > y + 0.45 or t <= best:
			continue
		var dx: float = x - obb[k]
		var dz: float = z - obb[k + 1]
		if absf(dx * obb[k + 4] - dz * obb[k + 5]) <= obb[k + 2] + 0.12 and absf(dx * obb[k + 5] + dz * obb[k + 4]) <= obb[k + 3] + 0.12:
			best = t
	return best


func _deck_y(x: float, z: float, lim: float) -> float:
	var best: float = -999.0
	var l: Variant = deck_h.get(floori(x / HASH) * 4096 + floori(z / HASH))
	if l == null:
		return best
	var p := Vector2(x, z)
	for n in l:
		var q: Dictionary = decks[n / 1000]
		var k: int = n % 1000
		var a: Vector3 = q["p"][k - 1]
		var b: Vector3 = q["p"][k]
		var e := Vector2(b.x - a.x, b.z - a.z)
		var t: float = (p - Vector2(a.x, a.z)).dot(e) / maxf(e.length_squared(), 0.01)
		if t < -0.08 or t > 1.08:
			continue
		var off: float = p.distance_to(Vector2(a.x, a.z) + e * t)
		if off > q["w"]:
			continue
		var h: float = lerpf(a.y, b.y, clampf(t, 0.0, 1.0)) + (0.18 if off > float(q["w"]) - 1.65 else 0.0)
		if h <= lim and h > best:
			best = h
	return best


# رقم محطة البلم الي أني واگف عليها، أو -1
func pier_at(p: Vector2) -> int:
	for i in docks.size():
		var q: Dictionary = docks[i]
		var r: Vector2 = p - Vector2(q["e"])
		var u: float = r.dot(q["o"])
		if u > -4.0 and u < 5.7 and absf(r.dot(q["s"])) < 5.2:
			return i
	return -1


# مسطبة خشب عايمة ودرج إلها من الرصيف
func _docks() -> void:
	for q in docks:
		# مجسم لكل محطة: مدى الرؤية ينقاس من نصه
		var o := Buf.new()
		var e: Vector2 = q["e"]
		var f: Vector2 = q["o"]
		var s: Vector2 = q["s"]
		var a: float = atan2(f.x, f.y)
		var y: float = q["y"]
		var fx: float = absf(f.x)
		var fz: float = absf(f.y)
		var c: Vector2 = e + f * 4.0
		add_floor(c.x, c.y, 5.0, 1.4, a, RAFT, RAFT)
		var g: Vector2 = e + f * 1.25
		add_floor(g.x, g.y, 1.2, 1.55, a, y, RAFT)
		# المسطبة: ألواح وبراميل
		o.box(c.x, RAFT - 0.22, c.y, 2.8 * fx + 10.0 * fz, 0.14, 2.8 * fz + 10.0 * fx, "6e4a28")
		for k in 20:
			var p: Vector2 = c + s * (-4.75 + k * 0.5)
			o.box(p.x, RAFT - 0.08, p.y, 2.8 * fx + 0.45 * fz, 0.08, 2.8 * fz + 0.45 * fx, "a97a45" if k % 3 != 1 else "9a6c3a")
		for k in 4:
			var p: Vector2 = c + s * (-3.9 + k * 2.6)
			o.box(p.x, RAFT - 0.75, p.y, 2.4 * fx + 0.7 * fz, 0.55, 2.4 * fz + 0.7 * fx, "2b6c8f")
		for m in [-1.0, 1.0]:
			for n in [-1.0, 1.0]:
				var p: Vector2 = c + s * m * 4.85 + f * n * 1.25
				o.cyl(p.x, RAFT - 2.0, p.y, 0.11, 0.11, 3.1, 7, "5b3d22")
			var p: Vector2 = c + s * m * 4.85
			o.box(p.x, RAFT + 0.92, p.y, 2.5 * fx + 0.08 * fz, 0.08, 2.5 * fz + 0.08 * fx, "e9d3a4")
			o.box(p.x, RAFT + 0.48, p.y, 2.5 * fx + 0.05 * fz, 0.05, 2.5 * fz + 0.05 * fx, "e9d3a4")
			add_box(p.x, p.y, 0.08, 1.4, a, RAFT, RAFT + 1.0)
			# درابزين الدرج
			var w: Vector2 = g + s * m * 1.2
			o.bar(Vector3(w.x - f.x * 1.3, y + 0.95, w.y - f.y * 1.3), Vector3(w.x + f.x * 1.4, RAFT + 0.95, w.y + f.y * 1.4), 0.07, "e9d3a4")
			for n in [-1.0, 1.0]:
				var v: Vector2 = w + f * n * 1.25
				var b: float = lerpf(y, RAFT, 0.5 + n * 0.45)
				o.cyl(v.x, b - 0.3, v.y, 0.05, 0.05, 1.28, 6, "5b3d22")
			add_box(w.x, w.y, 0.06, 1.45, a, RAFT, y + 0.9)
		var st: int = maxi(4, roundi((y - RAFT) / 0.19))
		for k in st:
			var t: float = (k + 0.5) / st
			var v: Vector2 = e + f * lerpf(-0.05, 2.6, t)
			var ln: float = 2.65 / st + 0.03
			o.box(v.x, lerpf(y, RAFT, t) - 0.16, v.y, ln * fx + 2.3 * fz, 0.14, ln * fz + 2.3 * fx, "a97a45")
		# لوحة المحطة
		var b0: Vector2 = e - f * 1.2 + s * 2.6
		o.cyl(b0.x, y, b0.y, 0.06, 0.05, 2.9, 7, "33505a")
		o.box(b0.x, y + 2.2, b0.y, 3.4 * fz + 0.08 * fx, 0.72, 3.4 * fx + 0.08 * fz, "0c6f78")
		for m in [-1.0, 1.0]:
			var t := Label3D.new()
			t.text = q["n"]
			t.font = font
			t.font_size = 64
			t.outline_size = 0
			t.pixel_size = minf(0.0075, 3.1 / maxf(font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
			t.double_sided = false
			t.position = Vector3(b0.x + f.x * 0.06 * m, y + 2.56, b0.y + f.y * 0.06 * m)
			t.rotation.y = atan2(f.x * m, f.y * m)
			t.visibility_range_end = 70.0
			root.add_child(t)
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh(mat)
		root.add_child(mi)
		cell_nodes.append(mi)


# أني على سطح وگدامي حافته؟ يرجع ارتفاعها، أو 0
func fence_at(x: float, z: float, h: float, y: float) -> float:
	var l: Variant = obb_h.get(floori(x / HASH) * 4096 + floori(z / HASH))
	if l == null:
		return 0.0
	for n in l:
		if not fence.has(n):
			continue
		var k: int = n * 8
		if absf(y - obb[k + 7]) > 0.4:
			continue
		var inn: bool = true
		for q in [0.0, 1.5]:
			var dx: float = x + sin(h) * q - obb[k]
			var dz: float = z + cos(h) * q - obb[k + 1]
			var on: bool = absf(dx * obb[k + 4] - dz * obb[k + 5]) < obb[k + 2] and absf(dx * obb[k + 5] + dz * obb[k + 4]) < obb[k + 3]
			if q == 0.0 and not on:
				inn = false
				break
			if q > 0.0 and not on:
				return fence[n]
	return 0.0


# حافة تنمسك گدام هالنقطة: ارتفاعها ومكان الوگوف فوگها
func ledge(x: float, z: float, h: float, y: float) -> Dictionary:
	var dx: float = sin(h)
	var dz: float = cos(h)
	for far in [0.42, 0.52, 0.62, 0.72, 0.82, 0.92, 1.02, 1.12, 1.22]:
		var px: float = x + dx * far
		var pz: float = z + dz * far
		var l: Variant = obb_h.get(floori(px / HASH) * 4096 + floori(pz / HASH))
		if l == null:
			continue
		var best: int = -1
		for n in l:
			var k: int = n * 8
			var u0: float = px - obb[k]
			var w0: float = pz - obb[k + 1]
			if absf(u0 * obb[k + 4] - w0 * obb[k + 5]) > obb[k + 2] or absf(u0 * obb[k + 5] + w0 * obb[k + 4]) > obb[k + 3]:
				continue
			if fence.has(n) and y > obb[k + 7] - 0.5:
				continue
			if obb[k + 6] > y + 1.9:
				return {}
			if best < 0 or obb[k + 7] > obb[best + 7]:
				best = k
		if best < 0:
			continue
		var ph: float = float(fence.get(best / 8, 0.0))
		var t: float = obb[best + 7] + ph
		if t < y + 0.5 or t > y + (4.95 if ph == 0.0 else 5.5):
			return {}
		# فوگه جسر أو سقف؟ ما بي مكان يوگف
		var dk: float = _deck_y(px, pz, t + 2.6)
		if dk > t + 0.05:
			return {}
		var shut: bool = false
		for n in l:
			var k: int = n * 8
			if obb[k + 6] < t + 1.75 and obb[k + 7] > t + 0.3 and not fence.has(n):
				var fd: float = 0.4 if minf(obb[best + 2], obb[best + 3]) > 0.7 else 0.1
				var u1: float = px + dx * fd - obb[k]
				var w1: float = pz + dz * fd - obb[k + 1]
				shut = shut or absf(u1 * obb[k + 4] - w1 * obb[k + 5]) < obb[k + 2] + 0.15 and absf(u1 * obb[k + 5] + w1 * obb[k + 4]) < obb[k + 3] + 0.15
		if shut:
			return {}
		# نواجه الوجه الأقرب من الصندوق
		var c: float = obb[best + 4]
		var s: float = obb[best + 5]
		var u: float = (x - obb[best]) * c - (z - obb[best + 1]) * s
		var w: float = (x - obb[best]) * s + (z - obb[best + 1]) * c
		var hx: float = obb[best + 2]
		var hz: float = obb[best + 3]
		var nu: float = 0.0
		var nw: float = 0.0
		if absf(u) - hx > absf(w) - hz:
			nu = signf(u)
		else:
			nw = signf(w)
		var fu: float = clampf(u, -hx + 0.35, hx - 0.35) if nu == 0.0 else nu * (hx + 0.40)
		var fw: float = clampf(w, -hz + 0.35, hz - 0.35) if nw == 0.0 else nw * (hz + 0.40)
		var tu: float = fu if nu == 0.0 else nu * maxf(hx - 0.55, 0.0)
		var tw: float = fw if nw == 0.0 else nw * maxf(hz - 0.55, 0.0)
		var ang: float = atan2(-(nu * c + nw * s), -(-nu * s + nw * c))
		if absf(wrapf(ang - h, -PI, PI)) > 0.95:
			return {}
		return {"y": t, "h": ang, "ex": obb[best] + fu * c + fw * s, "ez": obb[best + 1] - fu * s + fw * c, "tx": obb[best] + tu * c + tw * s, "tz": obb[best + 1] - tu * s + tw * c}
	return {}


# وگع بالبحر أو البحيرة؟
func in_sea(x: float, z: float, y: float) -> bool:
	var l: float = floor_y(x, z, y + 0.3)
	if l < SEA - 0.65 and y < SEA + 0.4:
		return true
	return l < lake - 1.2 and l > lake - 3.6 and y < lake - 0.4 and absf(x - 1790.0) < 170.0 and absf(z - 380.0) < 110.0


# فوگ الماي (مو على جسر ولا رصيف)؟
func on_water(p: Vector2) -> bool:
	return floor_y(p.x, p.y) < SEA - 0.3


# ============ شبكة الشوارع ============

# أقرب شارع: رقمه، المسافة من بدايته، النقطة بالنص، والاتجاه
func near_edge(p: Vector2, car: bool = false, r: float = 400.0) -> Dictionary:
	var best: float = 1e9
	var out: Dictionary = {}
	var ci: int = floori(p.x / 64.0)
	var cj: int = floori(p.y / 64.0)
	for ring in ceili(r / 64.0) + 1:
		if best < (ring - 1) * 64.0 + 20.0:
			break
		for i in range(-ring, ring + 1):
			for j in range(-ring, ring + 1):
				if maxi(absi(i), absi(j)) != ring:
					continue
				var l: Variant = seg_h.get((ci + i) * 4096 + cj + j)
				if l == null:
					continue
				for n in l:
					var e: Dictionary = edges[n / 1000]
					if car and (e["c"] == 0 or e["t"]):
						continue
					var k: int = n % 1000
					var a := Vector2(e["p"][k - 1].x, e["p"][k - 1].z)
					var b := Vector2(e["p"][k].x, e["p"][k].z)
					var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
					var dd: float = c.distance_to(p)
					if dd < best:
						best = dd
						out = {"e": n / 1000, "s": float(e["s"][k - 1]) + a.distance_to(c), "p": c, "f": (b - a).normalized(), "d": dd}
	return out


# نقطة على شارع: مكانها واتجاهها وارتفاعها
func on_edge(i: int, s: float) -> Array:
	var e: Dictionary = edges[i]
	var l: PackedFloat32Array = e["s"]
	var k: int = clampi(l.bsearch(s), 1, l.size() - 1)
	var a: Vector3 = e["p"][k - 1]
	var b: Vector3 = e["p"][k]
	var t: float = clampf((s - l[k - 1]) / maxf(l[k] - l[k - 1], 0.01), 0.0, 1.0)
	var q: Vector3 = a.lerp(b, t)
	return [Vector2(q.x, q.z), Vector2(b.x - a.x, b.z - a.z).normalized(), q.y]


# بُعد نص مسار اليمين عن نص الشارع
func lane(i: int) -> float:
	return [1.7, 3.1, 4.3, 5.2][edges[i]["c"]]


# رصيف عشوائي قريب: مكان على يمين أو يسار شارع
func walk_spot(p: Vector2, lo: float, hi: float) -> Dictionary:
	for k in 36:
		var a: float = randf() * TAU
		var q: Vector2 = p + Vector2(sin(a), cos(a)) * randf_range(lo, hi)
		var n: Dictionary = near_edge(q, true, 90.0)
		if n.is_empty():
			continue
		var e: Dictionary = edges[n["e"]]
		if e["l"] < 50.0 or e["c"] == 3:
			continue
		var s: float = clampf(n["s"], 22.0, float(e["l"]) - 22.0)
		var o: Array = on_edge(n["e"], s)
		var sd: float = 1.0 if randf() < 0.5 else -1.0
		var w: Vector2 = o[0] + Vector2(-o[1].y, o[1].x) * sd * (float(e["w"]) * 0.5 + 1.7)
		if absf(o[2]) > 0.3 or _deck_y(w.x, w.y, INF) > -900.0:
			continue
		var dd: float = w.distance_to(p)
		if dd >= lo and dd <= hi:
			return {"p": w, "e": n["e"], "s": s, "sd": sd, "r": o[0]}
	return {}


# ============ أدوات قديمة تبقى ============

func rr(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func place_no(id: String) -> int:
	for i in places.size():
		if places[i]["id"] == id:
			return i + 1
	return 0


func add_col(i: int, j: int, a: float, b: float, c: float, d: float) -> void:
	var k: int = i * 100 + j
	if not cols.has(k):
		cols[k] = []
	cols[k].append(Rect2(a, b, c - a, d - b))


func add_prop(i: int, j: int, a: float, b: float, c: float, d: float) -> void:
	var k: int = i * 100 + j
	if not props.has(k):
		props[k] = []
	props[k].append(Rect2(a, b, c - a, d - b))


func pole(x: float, z: float, r: float) -> void:
	var k: int = floori(x / 10.0) * 10000 + floori(z / 10.0)
	if not poles.has(k):
		poles[k] = []
	poles[k].append(Vector3(x, z, r))


# ============ البناء ============

const GROUND := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform highp sampler2D hgt : filter_nearest, repeat_disable;
uniform sampler2D sdf : filter_linear, repeat_disable;
uniform sampler2D far_c : source_color, filter_linear, repeat_disable;
uniform sampler2DArray surf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 org;
uniform vec4 box;
uniform vec4 tun_a;
uniform vec4 tun_b;
uniform vec2 tun_y;
uniform float wet = 0.0;
varying highp vec3 w;
varying vec3 nn;
float hh(ivec2 p) { return texelFetch(hgt, clamp(p, ivec2(0), textureSize(hgt, 0) - 1), 0).r; }
void vertex() {
	highp vec3 q = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 p = ivec2(round((q.xz - org.xy) / org.z));
	float h = hh(p);
	nn = normalize(vec3(hh(p - ivec2(1, 0)) - hh(p + ivec2(1, 0)), 2.0 * org.z, hh(p - ivec2(0, 1)) - hh(p + ivec2(0, 1))));
	NORMAL = nn;
	VERTEX.y += h;
	w = vec3(q.x, VERTEX.y, q.z);
}
bool hole(vec4 t, float y) {
	vec2 e = w.xz - t.xy;
	float a = dot(e, t.zw);
	return a > -0.6 && a < 75.0 && abs(e.x * t.w - e.y * t.z) < 11.4 && w.y < y + 7.6;
}
void fragment() {
	if (hole(tun_a, tun_y.x) || hole(tun_b, tun_y.y)) { discard; }
	vec2 uv = (w.xz - box.xy) / box.zw;
	vec3 k = texture(sdf, uv).rgb * 255.0;
	float road = (k.r - 128.0) / 8.0;
	float dirt = (k.g - 128.0) / 8.0;
	float d = length(VERTEX);
	float px = clamp(d * 0.0022, 0.02, 1.2);
	float big = texture(surf, vec3(w.xz / 47.0, 13.0)).r;
	float big2 = texture(surf, vec3(w.zx / 171.0, 13.0)).r;
	vec3 fc = texture(far_c, uv).rgb;
	vec3 grass = texture(surf, vec3(w.xz / 4.0, 10.0)).rgb * vec3(0.30, 0.45, 0.13) * (0.62 + 0.5 * big + 0.35 * big2);
	vec3 conc = texture(surf, vec3(w.xz / 5.0, 8.0)).rgb * vec3(0.62, 0.59, 0.52) * (0.62 + 0.55 * big);
	vec3 sand = texture(surf, vec3(w.xz / 6.0, 13.0)).rgb * vec3(1.02, 0.84, 0.56) * (0.85 + 0.2 * big2);
	vec3 rock = texture(surf, vec3(w.xz * 0.11 + w.y * 0.06, 13.0)).rgb * vec3(0.52, 0.46, 0.38) * (0.55 + 0.6 * big);
	float g = k.b / 85.0;
	vec3 c = g < 1.0 ? mix(conc, grass, smoothstep(0.25, 0.75, g + (big - 0.6) * 0.5)) : mix(grass, sand, smoothstep(0.1, 0.9, g - 1.0));
	float st = 1.0 - normalize(nn).y;
	c = mix(c, rock, clamp(smoothstep(0.16, 0.34, st + (big - 0.6) * 0.2) + smoothstep(95.0, 135.0, w.y + big * 24.0), 0.0, 1.0) * step(1.5, w.y));
	c = mix(c, vec3(0.86, 0.87, 0.88), smoothstep(178.0, 205.0, w.y + big * 30.0) * smoothstep(0.55, 0.3, st));
	c = mix(c, rock * 0.8, smoothstep(-0.7, -1.5, w.y) * step(g, 1.6));
	c = mix(c, c * (fc / max(0.12, dot(fc, vec3(0.33)))) * 0.95, smoothstep(250.0, 1100.0, d) * 0.45);
	vec3 trail = texture(surf, vec3(w.xz / 5.0, 13.0)).rgb * vec3(0.62, 0.45, 0.28) * (0.7 + 0.4 * big);
	c = mix(trail, c, smoothstep(-0.5 - px, 0.7 + px, dirt + (big - 0.6) * 1.5));
	vec3 asp = texture(surf, vec3(w.xz / 6.0, 7.0)).rgb * vec3(0.205, 0.212, 0.222) * (0.80 + 0.30 * big) * (1.0 - 0.35 * wet);
	c = mix(asp, c, smoothstep(-px * 0.5, px * 0.5, road));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(nn), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
"
const SOLID := "
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2DArray surf : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D signs : source_color, filter_linear_mipmap;
uniform float night = 0.0;
uniform float inst = 0.0;
// البعيد يختفي لما نسخته المفصلة ترسم: مكان الكاميرا ونص القطر
uniform highp vec3 near_at = vec3(0.0, 0.0, -1.0);
uniform vec3 sky_c : source_color = vec3(0.6, 0.75, 0.85);
varying flat float ly;
varying highp vec3 w;
varying float seed;
const float SC[16] = float[16](1.0, 2.0, 2.5, 4.0, 2.0, 2.0, 2.0, 6.0, 4.0, 3.0, 5.0, 1.0, 1.0, 5.0, 1.0, 2.0);
void vertex() {
	ly = UV2.x;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
	seed = 0.0;
	if (inst > 0.5) {
		if (UV2.y > 1.5) { if (abs(UV2.y - 2.0 - floor(INSTANCE_CUSTOM.a * 4.0 + 0.01)) > 0.5) { VERTEX = vec3(0.0, -30.0, 0.0); } } else if (UV2.y > 0.5) { COLOR.rgb *= pow(INSTANCE_CUSTOM.rgb, vec3(2.2)); }
		if (ly > 11.5 && ly < 12.5) { UV.x += floor(INSTANCE_CUSTOM.a * 4.0 + 0.01) * 0.25; }
		seed = INSTANCE_CUSTOM.a * 7.0 + INSTANCE_CUSTOM.g * 31.0 + INSTANCE_CUSTOM.b * 13.0;
	}
	if (near_at.z > 0.0 && distance(MODEL_MATRIX[3].xz, near_at.xy) < near_at.z) { VERTEX = vec3(0.0, -30.0, 0.0); }
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	int l = int(ly + 0.5);
	vec3 t = l == 12 ? texture(signs, UV).rgb : texture(surf, vec3(UV / SC[l], ly)).rgb;
	vec3 c = t * COLOR.rgb;
	vec3 e = COLOR.rgb * COLOR.a * (l == 12 ? t * (0.25 + 1.5 * night) : vec3(0.35 + 1.6 * night));
	if (l == 9) {
		vec3 r = reflect(-VIEW, NORMAL);
		vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
		float fr = 0.16 + 0.70 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		float s = smoothstep(-0.15, 0.55, rw.y + 0.10 * sin(rw.x * 9.0 + w.x) * sin(rw.z * 7.0));
		e += sky_c * fr * mix(0.25, 1.0, s) * (1.0 - night * 0.85);
		vec2 id = floor(w.xz / 2.7) + floor(w.y / 3.05) * 17.0 + seed;
		float q = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
		e += vec3(1.0, 0.72, 0.36) * step(0.58, q) * night * 0.75;
		c *= 0.45;
	}
	if (l == 15) { NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.35)); }
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = 1.0;
}
"
const SEA_S := "
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D far_c : source_color, filter_linear, repeat_disable;
uniform vec4 box;
uniform vec3 sky_c : source_color = vec3(0.6, 0.75, 0.85);
uniform float lakey = 0.0;
varying highp vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = clamp(length(VERTEX) / 260.0, 0.0, 1.0);
	highp vec2 p = mod(w.xz, 1257.0);
	float t = TIME;
	float a = sin(p.x * 0.35 + t * 0.9 + sin(p.y * 0.13) * 1.7) + sin(p.y * 0.45 - t * 1.1 + p.x * 0.11);
	float b = sin(p.x * 1.3 - t * 1.7 + p.y * 0.7) * sin(p.y * 1.1 + t * 1.1);
	vec3 n = normalize(vec3(cos(p.x * 0.35 + t * 0.9) * 0.06 + b * 0.06 * (1.0 - far), 1.0, cos(p.y * 0.45 - t * 1.1) * 0.06));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 uv = (w.xz - box.xy) / box.zw;
	vec3 deep = vec3(0.008, 0.075, 0.135);
	vec3 m = texture(far_c, uv).rgb;
	vec2 e = abs(uv - 0.5);
	vec3 c = mix(m * vec3(0.8, 1.05, 1.0), deep, smoothstep(0.42, 0.5, max(e.x, e.y)));
	c = mix(c, vec3(0.012, 0.13, 0.12), lakey);
	c += vec3(0.02, 0.05, 0.05) * (a * 0.35 + b * 0.5) * (1.0 - far * 0.9);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	c = mix(c, sky_c * 0.9, fr * 0.6);
	float g = smoothstep(0.80, 1.0, sin(p.x * 0.23 + p.y * 0.05 + t * 0.35) * sin(p.y * 0.7 + sin(p.x * 0.4) * 1.3 - t * 0.5));
	c += vec3(0.20, 0.24, 0.24) * g * (1.0 - far);
	ALBEDO = c;
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
}
"
var tex_a: Texture2DArray
var far_tex: Texture2D
var sdf_tex: Texture2D
var lake_mat: ShaderMaterial
var box_u: Vector4


func _tex(path: String, mips: bool = true) -> Image:
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	im.convert(Image.FORMAT_RGB8)
	if mips:
		im.generate_mipmaps()
	return im


# خطوات البناء، وحدة كل مرة حتى شاشة التحميل تتحرك
func steps() -> Array:
	var l: Array = [_mats, _land, _boxes, _kits, _props_all, _lamps]
	var ks: Array = d["ch"].keys()
	var n: int = 0
	while n < ks.size():
		var part: Array = ks.slice(n, n + 12)
		l.append(func() -> void:
			for k in part:
				_chunk(k))
		n += 12
	l.append(_known)
	l.append(finish)
	return l


func _mats() -> void:
	var strip: Image = _tex("res://surf.img", false)
	var l: Array[Image] = []
	for i in 16:
		var q: Image = strip.get_region(Rect2i(0, i * 256, 256, 256))
		q.generate_mipmaps()
		l.append(q)
	tex_a = Texture2DArray.new()
	tex_a.create_from_images(l)
	far_tex = ImageTexture.create_from_image(_tex("res://far.img", false))
	sdf_tex = ImageTexture.create_from_image(Image.create_from_data(snx, snz, false, Image.FORMAT_RGB8, sdf))
	box_u = Vector4(sx0, sz0, snx * 2.0, snz * 2.0)
	var h := ImageTexture.create_from_image(Image.create_from_data(gnx, gnz, false, Image.FORMAT_RF, hgt.to_byte_array()))
	for q in d["decks"]:
		var p := PackedVector3Array()
		for v in q["p"]:
			p.append(Vector3(v[0], v[1], v[2]))
		var i: int = decks.size()
		decks.append({"w": float(q["w"]), "t": q["t"], "p": p})
		for k in range(1, p.size()):
			var r: float = float(q["w"]) + 1.0
			_mark(deck_h, minf(p[k].x, p[k - 1].x) - r, minf(p[k].z, p[k - 1].z) - r, maxf(p[k].x, p[k - 1].x) + r, maxf(p[k].z, p[k - 1].z) + r, i * 1000 + k)
		if q["t"] == "t":
			tun = [p[0], (p[1] - p[0]).normalized(), p[-1], (p[-2] - p[-1]).normalized()]
	var s := Shader.new()
	s.code = GROUND
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = s
	ground_mat.set_shader_parameter("hgt", h)
	ground_mat.set_shader_parameter("sdf", sdf_tex)
	ground_mat.set_shader_parameter("far_c", far_tex)
	ground_mat.set_shader_parameter("surf", tex_a)
	ground_mat.set_shader_parameter("org", Vector3(gx0, gz0, gd))
	ground_mat.set_shader_parameter("box", box_u)
	ground_mat.set_shader_parameter("tun_a", Vector4(tun[0].x, tun[0].z, tun[1].x, tun[1].z))
	ground_mat.set_shader_parameter("tun_b", Vector4(tun[2].x, tun[2].z, tun[3].x, tun[3].z))
	ground_mat.set_shader_parameter("tun_y", Vector2(tun[0].y, tun[2].y))
	var b := Shader.new()
	b.code = SOLID
	var sg := ImageTexture.create_from_image(_tex("res://signs.img"))
	solid = ShaderMaterial.new()
	tinted = ShaderMaterial.new()
	solid_f = ShaderMaterial.new()
	tinted_f = ShaderMaterial.new()
	for m in [solid, tinted, solid_f, tinted_f]:
		m.shader = b
		m.set_shader_parameter("surf", tex_a)
		m.set_shader_parameter("signs", sg)
	tinted.set_shader_parameter("inst", 1.0)
	tinted_f.set_shader_parameter("inst", 1.0)
	var w := Shader.new()
	w.code = SEA_S
	water = ShaderMaterial.new()
	lake_mat = ShaderMaterial.new()
	for m in [water, lake_mat]:
		m.shader = w
		m.set_shader_parameter("far_c", far_tex)
		m.set_shader_parameter("box", box_u)
	lake_mat.set_shader_parameter("lakey", 1.0)


# الليل والسما للبنايات والماي
func light(night: float, sky: Color, wet: float) -> void:
	if pool_mat != null:
		pool_mat.set_shader_parameter("night", night)
		for n in pool_nodes:
			n.visible = night > 0.05
	for m in [solid, tinted, solid_f, tinted_f]:
		m.set_shader_parameter("night", night)
		m.set_shader_parameter("sky_c", sky)
	for m in [water, lake_mat]:
		m.set_shader_parameter("sky_c", sky)
	ground_mat.set_shader_parameter("wet", wet)


func _grid(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var s: float = C / n
	for j in n + 1:
		for i in n + 1:
			v.append(Vector3(i * s, 0, j * s))
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			ix.append_array([a, a + 1, a + n + 2, a, a + n + 2, a + n + 1])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, ground_mat)
	return m


func _land() -> void:
	var fine: ArrayMesh = _grid(20)
	var mid: ArrayMesh = _grid(5)
	var one: ArrayMesh = _grid(1)
	for i in (gnx - 1) / 20:
		for j in (gnz - 1) / 20:
			var lo: float = 1e9
			var hi: float = -1e9
			for b in range(0, 21):
				var r: PackedFloat32Array = hgt.slice((j * 20 + b) * gnx + i * 20, (j * 20 + b) * gnx + i * 20 + 21)
				for h in r:
					lo = minf(lo, h)
					hi = maxf(hi, h)
			if hi < -4.0:
				continue
			var flat: bool = hi - lo < 0.03
			for q in [[one, land_near]] if flat else [[fine, land_near], [mid, land_far]]:
				var n := MeshInstance3D.new()
				n.mesh = q[0]
				n.position = Vector3(gx0 + i * C, 0, gz0 + j * C)
				n.custom_aabb = AABB(Vector3(0, lo - 1.0, 0), Vector3(C, hi - lo + 2.0, C))
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if not flat:
					if q[1] == land_near:
						n.visibility_range_end = 520.0
						fine_nodes.append(n)
					else:
						n.visibility_range_begin = 520.0
						mid_nodes.append(n)
				root.add_child(n)
				q[1].append(n)
	# البحر والبحيرة
	for q in [[Vector3(WX / 2.0, SEA, WZ / 2.0), Vector2(14000, 14000), water], [Vector3(1790.0, lake, 380.0), Vector2(330, 210), lake_mat]]:
		var pm := PlaneMesh.new()
		pm.size = q[1]
		pm.subdivide_width = 24
		pm.subdivide_depth = 24
		pm.material = q[2]
		var m := MeshInstance3D.new()
		m.mesh = pm
		m.position = q[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)


func _boxes() -> void:
	var o: PackedFloat32Array = floats(d["obb"])
	for i in o.size() / 8:
		var k: int = i * 8
		add_box(o[k], o[k + 1], o[k + 2], o[k + 3], o[k + 4], o[k + 5], o[k + 6])
	var s: PackedFloat32Array = floats(d["surf"])
	for i in s.size() / 7:
		var k: int = i * 7
		add_floor(s[k], s[k + 1], s[k + 2], s[k + 3], s[k + 4], s[k + 5], s[k + 6])


# مجسمات متكررة: مجموعة لكل مربع 280 متر
func _multi_list(mesh: Mesh, buf: PackedFloat32Array, n: int, custom: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# لون أبيض وياه: بدون اللون الرسم الخفيف يقرا البيانات غلط
	mm.use_colors = custom
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)
	return mi


func _row(b: PackedFloat32Array, x: float, y: float, z: float, a: float, s: float) -> void:
	var c: float = cos(a) * s
	var k: float = sin(a) * s
	b.append_array([c, 0.0, k, x, 0.0, s, 0.0, y, -k, 0.0, c, z])


func _kits() -> void:
	var near: Array = []
	var far: Array = []
	for q in d["kit"]:
		near.append(_mesh(q["near"], tinted))
		far.append(_mesh(q["far"], tinted_f))
	var o: PackedFloat32Array = floats(d["inst"])
	var g: Dictionary = {}
	for i in o.size() / 8:
		var k: int = i * 8
		var x: float = o[k]
		var z: float = o[k + 1]
		var y: float = o[k + 2]
		var a: float = o[k + 3]
		var t: int = int(o[k + 4])
		var q: Dictionary = d["kit"][t]
		var key: int = (floori(x / CH) * 64 + floori(z / CH)) * 32 + t
		if not g.has(key):
			g[key] = PackedFloat32Array()
		_row(g[key], x, y, z, a, 1.0)
		var tc := Color(q["tints"][int(o[k + 5])])
		g[key].append_array([1.0, 1.0, 1.0, 1.0, tc.r, tc.g, tc.b, o[k + 6] / 4.0])
		var c: float = cos(a)
		var s: float = sin(a)
		for g0 in q["gear"][clampi(int(o[k + 6]), 0, 3)]:
			# أغراض السطح مال هاي النسخة
			add_box(x + g0[0] * c + g0[1] * s, z - g0[0] * s + g0[1] * c, g0[2], g0[3], a, y + g0[4], y + g0[5])
		for bi in q["cols"].size():
			var b: Array = q["cols"][bi]
			if bi == int(q["par"]):
				fence[obb.size() / 8] = float(q["ph"])
			var mx: float = (b[0] + b[1]) * 0.5
			var mz: float = (b[2] + b[3]) * 0.5
			add_box(x + mx * c + mz * s, z - mx * s + mz * c, absf(b[1] - b[0]) * 0.5, absf(b[3] - b[2]) * 0.5, a, y + b[4] - (3.0 if b[4] == 0 else 0.0), y + b[5])
		for b in q["ramps"]:
			var mx: float = (b[0] + b[1]) * 0.5
			var mz: float = (b[2] + b[3]) * 0.5
			# z المحلي يبدي من b2 ويخلص b3
			var up: bool = b[3] > b[2]
			add_floor(x + mx * c + mz * s, z - mx * s + mz * c, absf(b[1] - b[0]) * 0.5, absf(b[3] - b[2]) * 0.5, a, y + (b[4] if up else b[5]), y + (b[5] if up else b[4]))
		if q["cls"] == "house":
			add_floor(x - 3.0 * s, z - 3.0 * c, float(q["w"]) * 0.5, 3.0, a, y + 0.15, y + 0.15)
	for key in g:
		var t: int = key % 32
		var n: int = g[key].size() / 20
		far2_nodes.append(_multi_list(far[t], g[key], n, true))
	for t in near.size():
		var all := PackedFloat32Array()
		for key in g:
			if key % 32 == t:
				all.append_array(g[key])
		_close_add(near[t], all, 20)


func _props_all() -> void:
	for q in [["palms", ["palm"], 0.30], ["trees", ["tree", "tree2"], 0.24]]:
		var o: PackedFloat32Array = floats(d[q[0]])
		var g: Dictionary = {}
		for i in o.size() / 4:
			var k: int = i * 4
			if _in_shop(o[k], o[k + 2]):
				continue
			var key: int = (floori(o[k] / CH) * 64 + floori(o[k + 2] / CH)) * 4 + i % q[1].size()
			if not g.has(key):
				g[key] = PackedFloat32Array()
			_row(g[key], o[k], o[k + 1], o[k + 2], fmod(i * 2.39, TAU), o[k + 3])
			pole(o[k], o[k + 2], float(q[2]) * o[k + 3])
		for key in g:
			var nm: String = q[1][key & 3]
			if not _pm.has(nm + "_f"):
				_pm[nm + "_f"] = _mesh(d["prop"][nm + "_f"], solid_f)
			far2_nodes.append(_multi_list(_prop_mesh(nm + "_f"), g[key], g[key].size() / 12, false))
		for t in q[1].size():
			var all := PackedFloat32Array()
			for key in g:
				if key & 3 == t:
					all.append_array(g[key])
			_close_add(_prop_mesh(q[1][t]), all, 12)


# جوّه بناية محل؟ لا نخلة ولا شجرة هناك
func _in_shop(x: float, z: float) -> bool:
	for p in places:
		if absf(x - float(p["x"])) < 27.0 and z > float(p["b"]) + 14.0 and z < float(p["b"]) + 50.0:
			return true
	return false


func _close_add(mesh: Mesh, b: PackedFloat32Array, w: int) -> void:
	var g: Dictionary = {}
	for i in b.size() / w:
		var k: int = floori(b[i * w + 3] / 60.0) * 4096 + floori(b[i * w + 11] / 60.0)
		if not g.has(k):
			g[k] = PackedInt32Array()
		g[k].append(i)
	var four: Array = []
	for i in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = w == 20
		mm.use_custom_data = w == 20
		mm.mesh = mesh
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visible = false
		root.add_child(mi)
		four.append(mi)
	close.append([mesh, b, w, g, four])


# كل ما تتحرك الكاميرا 6 متر: نختار البنايات والأشجار القريبة ونقسمها 4 جهات حتى الي ورانا ما ينرسم
func close_step(at: Vector2) -> void:
	if at.distance_to(close_at) < 6.0:
		return
	close_at = at
	for m in [solid_f, tinted_f]:
		m.set_shader_parameter("near_at", Vector3(at.x, at.y, close_r))
	var c: int = ceili(close_r / 60.0)
	var ci: int = floori(at.x / 60.0)
	var cj: int = floori(at.y / 60.0)
	var r2: float = (close_r + 0.05) * (close_r + 0.05)
	for q in close:
		var b: PackedFloat32Array = q[1]
		var w: int = q[2]
		var g: Dictionary = q[3]
		var out: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		for i in range(ci - c, ci + c + 1):
			for j in range(cj - c, cj + c + 1):
				var l: Variant = g.get(i * 4096 + j)
				if l == null:
					continue
				for n in l:
					var dx: float = b[n * w + 3] - at.x
					var dz: float = b[n * w + 11] - at.y
					if dx * dx + dz * dz < r2:
						out[(1 if dx > 0.0 else 0) + (2 if dz > 0.0 else 0)].append_array(b.slice(n * w, n * w + w))
		for k in 4:
			var mi: MultiMeshInstance3D = q[4][k]
			var n: int = out[k].size() / w
			mi.visible = n > 0
			if n > 0:
				if mi.multimesh.instance_count != n:
					mi.multimesh.instance_count = n
				mi.multimesh.buffer = out[k]


var _pm: Dictionary = {}


func _prop_mesh(n: String) -> ArrayMesh:
	if not _pm.has(n):
		_pm[n] = _mesh(d["prop"][n], solid)
	return _pm[n]


# الأعمدة: كل عمود نعرف مكانه بالمجموعة حتى نوگعه
func _lamps() -> void:
	var g: Dictionary = {}
	var w: Dictionary = {}
	for i in lamps.size() / 4:
		var k: int = i * 4
		var key: int = floori(lamps[k] / CH) * 64 + floori(lamps[k + 2] / CH)
		if not g.has(key):
			g[key] = PackedFloat32Array()
		lamp_at.append([key, g[key].size() / 12])
		_row(g[key], lamps[k], lamps[k + 1], lamps[k + 2], lamps[k + 3], 1.0)
		pole(lamps[k], lamps[k + 2], 0.16)
	for key in g:
		var a: MultiMeshInstance3D = _multi_list(_prop_mesh("lamp"), g[key], g[key].size() / 12, false)
		var b: MultiMeshInstance3D = _multi_list(_prop_mesh("lamp_f"), g[key], g[key].size() / 12, false)
		detail_nodes.append(a)
		far_nodes.append(b)
		w[key] = [a, b]
	for q in lamp_at:
		q[0] = w[q[0]]
	_pools(g)


# ضوا العمود عالگاع بالليل
func _pools(g: Dictionary) -> void:
	var s := Shader.new()
	s.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\nuniform float night = 0.0;\nvoid fragment() { float r = length(UV - 0.5) * 2.0; float a = pow(max(0.0, 1.0 - r), 1.6) * night * smoothstep(150.0, 90.0, length(VERTEX)); ALBEDO = vec3(1.0, 0.76, 0.46) * a * 0.75; }"
	pool_mat = ShaderMaterial.new()
	pool_mat.shader = s
	var pm := PlaneMesh.new()
	pm.size = Vector2(24.0, 24.0)
	pm.material = pool_mat
	for key in g:
		var b := PackedFloat32Array()
		var o: PackedFloat32Array = g[key]
		for i in o.size() / 12:
			# الراس مال العمود فوگ الشارع
			var x: float = o[i * 12 + 3] + o[i * 12 + 2] * 1.6
			var z: float = o[i * 12 + 11] + o[i * 12] * 1.6
			_row(b, x, land_y(x, z) + 0.24, z, 0.0, 1.0)
		var m: MultiMeshInstance3D = _multi_list(pm, b, b.size() / 12, false)
		m.visible = false
		pool_nodes.append(m)


# مكان يد الأسلاك على العمود
func lamp_top(i: int, s: float) -> Vector3:
	var k: int = i * 4
	return Vector3(lamps[k] + cos(lamps[k + 3]) * 0.42 * s, lamps[k + 1] + 6.46, lamps[k + 2] - sin(lamps[k + 3]) * 0.42 * s)


func _chunk(k: String) -> void:
	var q: Dictionary = d["ch"][k]
	for t in q:
		var n := MeshInstance3D.new()
		n.mesh = _mesh(q[t], solid)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
		if t == "l":
			line_nodes.append(n)
		else:
			cell_nodes.append(n)


# الأماكن المعروفة والجامع
func _known() -> void:
	for p in places:
		var o := Buf.new()
		_place(o, p)
		var m := MeshInstance3D.new()
		m.mesh = o.mesh(mat)
		root.add_child(m)
		cell_nodes.append(m)
		add_floor(p["x"], p["b"] + 60.5, 49.0, 39.0, 0.0, 0.12, 0.12)
	_docks()
	var o := Buf.new()
	_mosque(o)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(mat)
	root.add_child(mi)
	cell_nodes.append(mi)
	add_floor(MOSQUE.x, MOSQUE.y - 9.0, 49.0, 42.0, 0.0, 0.12, 0.12)


func finish() -> void:
	raw = PackedByteArray()
	d.erase("ch")
	d.erase("edges")
	d.erase("nodes")


# مدى الرؤية حسب الجودة. القياس لنص المربع (280 متر)
func ranges(far: float, det: float) -> void:
	var a: float = det * 0.35 + 150.0
	for n in near_nodes + detail_nodes:
		n.visibility_range_end = a
	for n in far_nodes:
		n.visibility_range_begin = a
		n.visibility_range_end = far * 1.35 + 160.0
	for n in far2_nodes:
		n.visibility_range_end = far * 1.35 + 160.0
	close_r = 50.0 + det * 0.38
	close_at = Vector2(-99999, 0)
	# التل القريب بتفاصيل، والبعيد أخف حسب الجودة
	var lr: float = minf(520.0, 200.0 + det * 1.05)
	for n in fine_nodes:
		n.visibility_range_end = lr
	for n in mid_nodes:
		n.visibility_range_begin = lr
	for n in cell_nodes:
		n.visibility_range_end = far * 1.5 + 200.0
	for n in pool_nodes:
		n.visibility_range_end = 330.0
	for n in line_nodes:
		n.visibility_range_end = det * 0.5 + 210.0


func _make_palm() -> void:
	var o := Buf.new()
	o.cyl(0, 0, 0, 0.32, 0.18, 6.0, 5, "8a5a35")
	for i in 8:
		var a: float = i * PI / 4.0
		var s: float = sin(a)
		var c: float = cos(a)
		var col: Color = Color("14a078" if i % 2 == 1 else "0b7a5c")
		var top := Vector3(0, 6, 0)
		var m1 := Vector3(s * 1.8 + c * 0.42, 6.7, c * 1.8 - s * 0.42)
		var m2 := Vector3(s * 1.8 - c * 0.42, 6.7, c * 1.8 + s * 0.42)
		o.tri(top, m1, m2, col)
		o.tri(m2, m1, Vector3(s * 3.5, 5.1, c * 3.5), col)
	palm_mesh = o.mesh(mat)


# ثلاث أعلام على سواري قصيرة كدام بناية
func _trio(o: Buf, x: float, z: float) -> void:
	for q in 3:
		var fx: float = x + (q - 1) * 3.4
		o.box(fx, 0, z, 0.5, 0.35, 0.5, "d8c7a4")
		pole(fx, z, 0.3)
		o.cyl(fx, 0.3, z, 0.09, 0.07, 7.2 + (0.9 if q == 1 else 0.0), 6, "e4ecee")
		var f: MeshInstance3D = flags.cloth(2.7, 0.45, 10)
		f.position = Vector3(fx + 0.07, 7.4 + (0.9 if q == 1 else 0.0), z)
		root.add_child(f)
		detail_nodes.append(f)


# هيكل محل مجوف بباب. glassy = واجهة زجاج
func _shell(o: Buf, p: Dictionary, w: float, d: float, h: float, dw: float, wall: String, flr: String, glassy: bool) -> void:
	var x: float = p["x"]
	var i: int = p["i"]
	var j: int = p["j"]
	var hex: String = p["c"]
	var z1: float = p["b"] + 46.0
	var z0: float = z1 - d
	var zm: float = (z0 + z1) / 2.0
	o.box(x, 0.02, zm, w, 0.13, d, flr)
	o.box(x, 0, z0, w, h, 0.4, wall)
	for s in [-1.0, 1.0]:
		o.box(x + s * w / 2.0, 0, zm, 0.4, h, d, wall)
	var top: float = 4.4 if glassy else 5.2
	o.box(x, top, z1, w, h - top, 0.4, wall)
	var seg: float = (w - dw) / 2.0
	for s in [-1.0, 1.0]:
		var sx: float = x + s * (dw / 2.0 + seg / 2.0)
		if glassy:
			o.box(sx, 0, z1, seg, 0.55, 0.4, hex)
			var n: int = maxi(1, roundi(seg / 5.0))
			for q in n + 1:
				o.box(sx - seg / 2.0 + seg * q / n, 0, z1, 0.3, top, 0.42, wall)
		else:
			o.box(sx, 0, z1, seg, top, 0.4, wall)
			o.box(sx, 0, z1 + 0.05, seg, 1.1, 0.4, hex)
		add_col(i, j, minf(sx - seg / 2.0, sx + seg / 2.0), z1 - 0.2, sx + seg / 2.0, z1 + 0.2)
		add_col(i, j, x + s * w / 2.0 - 0.2, z0, x + s * w / 2.0 + 0.2, z1)
	add_col(i, j, x - w / 2.0, z0 - 0.2, x + w / 2.0, z0 + 0.2)
	o.box(x, h, zm, w + 1.0, 0.5, d + 1.0, hex, false, "cbb792")
	if glassy:
		var ck: int = i * 100 + j
		car_block[ck] = [Rect2(x - dw / 2.0, z1 - 0.2, dw, 0.4)]
		o.box(x, 4.3, z1 + 1.5, w + 0.6, 0.3, 3.0, hex)
	p["in"] = Rect2(x - w / 2.0 + 0.3, z0 + 0.3, w - 0.6, d - 0.6)
	p["door"] = {"x": x, "z": z1, "w": dw, "h": top}


func _board(txt: String, hex: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font = font
	l.font_size = 160
	l.outline_size = 0
	l.pixel_size = minf(0.022, 25.0 / maxf(font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 160).x, 1.0))
	l.modulate = Color.WHITE
	l.double_sided = false
	l.position = pos + Vector3(0, 0, 0.12)
	root.add_child(l)
	var o := Buf.new()
	var c: Color = Color(hex)
	var w: float = 27.0
	o.box(pos.x, pos.y - 3.5, pos.z - 0.6, w + 1.0, 7.0, 0.5, "ffffff")
	o.quad_uv(Vector3(pos.x - w / 2, pos.y - 3, pos.z), Vector3(pos.x + w / 2, pos.y - 3, pos.z), Vector3(pos.x + w / 2, pos.y + 3, pos.z), Vector3(pos.x - w / 2, pos.y + 3, pos.z), c, Buf.PLAIN)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(mat)
	root.add_child(mi)


func _place(o: Buf, p: Dictionary) -> void:
	var x: float = p["x"]
	var b: float = p["b"]
	var i: int = p["i"]
	var j: int = p["j"]
	var hex: String = p["c"]
	o.box(x, -0.05, b + 60.5, 98, 0.17, 78, "8d8f8c")
	var sg := Vector3(x, 10.2, b + 47)
	var ring: float = 4.6
	match p["ty"]:
		"fuel":
			for q in range(-4, 5):
				o.box(x + q * 9, 0.12, b + 93, 0.25, 0.03, 7, "ffffff")
			o.box(x, 0, b + 30, 36, 6, 18, "f0e2c8", false, hex)
			o.box(x, 6.4, b + 72, 46, 1.1, 24, "ffffff", false, hex)
			o.box(x, 6.1, b + 72, 47, 0.4, 25, hex)
			for s in [-14.0, 14.0]:
				o.box(x + s, 0, b + 72, 1, 6.3, 1, "dfe9ea")
				for q in [-6.0, 6.0]:
					o.box(x + s, 0, b + 72 + q, 1.3, 2.1, 0.9, hex)
					o.box(x + s, 1.4, b + 72 + q, 1, 0.5, 1, "0b2f38")
				add_col(i, j, x + s - 1, b + 65, x + s + 1, b + 79)
			add_col(i, j, x - 18, b + 21, x + 18, b + 39)
			sg = Vector3(x, 11.2, b + 84.8)
		"wash":
			o.box(x - 26, 0, b + 34, 26, 6, 20, "e2f6f1", false, hex)
			add_col(i, j, x - 39, b + 24, x - 13, b + 44)
			# أرضية الغسل المبللة والسقيفة
			o.box(x, 0.1, b + 82, 13, 0.05, 11, "5f6b72")
			for q in 5:
				o.box(x, 0.14, b + 78 + q * 2.0, 12, 0.02, 0.12, "454f55")
			for s in [-7.0, 7.0]:
				for q in [-6.0, 6.0]:
					o.box(x + s, 0, b + 82 + q, 0.35, 4.6, 0.35, hex)
					add_col(i, j, x + s - 0.25, b + 82 + q - 0.25, x + s + 0.25, b + 82 + q + 0.25)
			o.box(x, 4.6, b + 82, 15.5, 0.3, 13.5, "ffffff", false, hex)
			# مكينة الغسل وحوامل الصوندات
			o.box(x + 10, 0, b + 80, 1.6, 2.1, 1.2, "1f7fd1")
			o.box(x + 10, 1.35, b + 80.62, 1.1, 0.5, 0.05, "0b2f38")
			o.box(x + 10, 0.5, b + 80.62, 0.5, 0.5, 0.05, "ffc93c")
			for q in [[12.6, "4fc3f7"], [15.0, "ff8fc4"]]:
				o.box(x + q[0], 0, b + 80, 0.25, 2.2, 0.25, "dfe9ea")
				o.box(x + q[0], 2.0, b + 80, 1.3, 0.3, 0.3, q[1])
				o.cyl(x + q[0], 0.1, b + 79.2, 0.45, 0.45, 1.1, 10, q[1])
			add_box(x + 10, b + 80, 0.8, 0.6, 0.0, 0.0, 2.1)
			for q in [12.6, 15.0]:
				add_box(x + q, b + 79.5, 0.45, 0.8, 0.0, 0.0, 1.2)
			for q in 4:
				o.cyl(x - 11, 0.1, b + 76 + q * 1.3, 0.4, 0.4, 0.9, 8, SHOP[q])
				pole(x - 11, b + 76 + q * 1.3, 0.42)
			sg = Vector3(x - 26, 9.6, b + 44.8)
			ring = 0.0
		"home":
			_shell(o, p, 30, 24, 6.4, 9.0, "f0e2c8", "9aa5a8", false)
			o.box(x - 24, 0, b + 34, 17, 7.5, 22, "e8d3ab", true, "c4625a")
			add_col(i, j, x - 32.5, b + 23, x - 15.5, b + 45)
			_trio(o, x + 24, b + 54)
		"auction":
			_shell(o, p, 60, 30, 8.0, 7.0, "f4efe4", "b98a5a", true)
			var top := Vector3(x, 16, b + 31)
			var r := Color("e8432e")
			var c1 := Vector3(x - 31, 8.4, b + 47)
			var c2 := Vector3(x + 31, 8.4, b + 47)
			var c3 := Vector3(x + 31, 8.4, b + 15)
			var c4 := Vector3(x - 31, 8.4, b + 15)
			o.tri(c1, c2, top, r)
			o.tri(c2, c3, top, r)
			o.tri(c3, c4, top, r)
			o.tri(c4, c1, top, r)
			_trio(o, x - 14, b + 56)
			_trio(o, x + 14, b + 56)
			sg = Vector3(x, 9.6, b + 50.5)
		"show":
			_shell(o, p, 46, 24, 7.0, 7.0, "ffffff", "dfe3e4", true)
			_trio(o, x - 28, b + 52)
			# كراج المعارض: صفوف السيارات وحبال الزينة
			p["slots"] = []
			for q in 3:
				for s in [-40.0, -30.0, -20.0, 20.0, 30.0, 40.0]:
					var pz: float = b + 68.0 + q * 17.0
					p["slots"].append([x + s, pz, 0.35 if s < 0.0 else -0.35])
					for e in [-2.0, 2.0]:
						o.box(x + s + e * 1.2, 0.12, pz, 0.14, 0.03, 6.0, "ffffff")
			for q in 4:
				for s in [-46.0, 46.0]:
					o.box(x + s, 0, b + 60 + q * 17, 0.18, 5.5, 0.18, "dfe9ea")
					pole(x + s, b + 60 + q * 17, 0.14)
				for e in 24:
					var bx: float = x - 44 + e * 3.8
					var sag: float = 5.3 - 1.1 * sin(PI * e / 23.0)
					o.tri(Vector3(bx, sag, b + 60 + q * 17), Vector3(bx + 1.0, sag, b + 60 + q * 17), Vector3(bx + 0.5, sag - 0.9, b + 60 + q * 17), Color(SHOP[e % 5]))
			sg = Vector3(x, 10.8, b + 47)
		"food":
			_shell(o, p, 44, 24, 6.0, 5.0, "f0e2c8", "a9714b", true)
			for q in [-17.0, -10.0, 10.0, 17.0]:
				o.cyl(x + q, 0.1, b + 54, 0.12, 0.12, 2.6, 6, "8a5430")
				o.cyl(x + q, 0.1, b + 54, 1.3, 1.3, 0.8, 10, "ffffff")
				o.cyl(x + q, 2.6, b + 54, 2.4, 0, 1.0, 8, "e8432e")
				add_box(x + q, b + 54, 1.15, 1.15, 0.0, 0.0, 0.9)
			sg = Vector3(x, 9.6, b + 47)
		"market":
			_shell(o, p, 48, 26, 6.2, 5.0, "ffffff", "d6dde0", true)
			for q in 6:
				o.box(x + 27 + q * 1.2, 0.3, b + 49, 0.8, 0.8, 1.5, "9fb2b8")
				add_box(x + 27 + q * 1.2, b + 49, 0.4, 0.75, 0.0, 0.0, 1.1)
			sg = Vector3(x, 9.8, b + 47)
		"hotel":
			_shell(o, p, 44, 24, 6.2, 5.0, "f6ecd8", "d8c6a2", true)
			# الطوابق فوق الاستقبال
			o.box(x, 6.7, b + 34, 38, 28, 21, "ecdcbc", true, "cbb792")
			o.box(x, 34.7, b + 34, 39.5, 1.0, 22.5, hex)
			o.box(x, 35.7, b + 34, 14, 3.2, 9, "ecdcbc", false, hex)
			for s in [-1.0, 1.0]:
				o.box(x + s * 19.3, 6.7, b + 34, 1.2, 29, 22, hex)
				o.box(x + s * 6.3, 6.7, b + 44.6, 0.7, 28, 0.5, hex)
			# مظلة المدخل والأعمدة والسجادة
			for s in [-1.0, 1.0]:
				o.cyl(x + s * 4.6, 0.1, b + 51.5, 0.34, 0.3, 4.2, 12, "f6ecd8")
				o.cyl(x + s * 4.6, 0.1, b + 51.5, 0.5, 0.5, 0.3, 12, hex)
				add_col(i, j, x + s * 4.6 - 0.35, b + 51.15, x + s * 4.6 + 0.35, b + 51.85)
				o.cyl(x + s * 6.8, 0.1, b + 48.5, 0.6, 0.75, 0.7, 10, "c4625a")
				pole(x + s * 6.8, b + 48.5, 0.75)
				o.dome(x + s * 6.8, 1.35, b + 48.5, 0.7, 10, 6, "1f8a55", true)
			o.box(x, 4.3, b + 49.6, 11, 0.35, 5.6, hex)
			o.box(x, 0.12, b + 51, 3.2, 0.03, 9.5, "8a2430")
			sg = Vector3(x, 9.8, b + 47)
		"clothes":
			_shell(o, p, 42, 24, 6.0, 5.0, "f4e6ec", "c9a58a", true)
			sg = Vector3(x, 9.6, b + 47)
		"clinic":
			_shell(o, p, 38, 22, 5.8, 4.6, "f4f8f8", "d9e6e6", true)
			# قلب على جهتين المدخل
			for s in [-9.0, 9.0]:
				for q in 6:
					var hw: float = [1.0, 2.0, 2.9, 3.2, 3.2, 2.6][q]
					if q < 5:
						o.box(x + s, 6.6 + q * 0.42, b + 46.6, hw, 0.44, 0.25, "e5566d")
					else:
						for e in [-0.8, 0.8]:
							o.box(x + s + e, 6.6 + q * 0.42, b + 46.6, 1.1, 0.44, 0.25, "e5566d")
			for s in [-6.5, 6.5]:
				o.cyl(x + s, 0.1, b + 49, 0.75, 0.9, 0.8, 10, "1a8f96")
				pole(x + s, b + 49, 0.9)
				o.dome(x + s, 1.5, b + 49, 0.85, 8, 5, "4c9443", true)
			sg = Vector3(x, 9.4, b + 47)
		_:
			# الفيتر والصباغ والحجي: كيبنك حديد
			var wall: String = {"fix": "8fa3a8", "paint": "f0e2c8", "tune": "2b3338"}.get(p["ty"], "8fa3a8")
			var flr: String = {"fix": "6d777b", "paint": "cfd6d8", "tune": "1c2226"}.get(p["ty"], "6d777b")
			_shell(o, p, 34, 24, 6.4, 9.0, wall, flr, false)
			for q in 5:
				if p["ty"] != "fix":
					pole(x - 15 + q * 1.8, b + 47.8, 0.7)
				elif q == 0:
					pole(x + 13, b + 48, 0.75)
				if p["ty"] == "paint":
					o.cyl(x - 15 + q * 1.9, 0, b + 48, 0.7, 0.7, 1.6, 8, SHOP[q])
				elif p["ty"] == "fix":
					o.cyl(x + 13, q * 0.46, b + 48, 0.75, 0.75, 0.45, 10, "1b2529")
				else:
					o.cyl(x - 15 + q * 1.7, 0.75, b + 47.4, 0.7, 0.7, 0.3, 12, ["d9a520", "dfe9ea", "20292e"][q % 3])
			if p["ty"] == "tune":
				o.box(x, 5.0, b + 46.4, 30, 0.12, 0.12, "2aa8ff")
			sg = Vector3(x, 10.0, b + 47)
	_board(p["n"], hex, sg)
	if ring <= 0.0 or p.has("in"):
		return
	# حلقة الدخول للأماكن المكشوفة
	var ri := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = ring
	cm.bottom_radius = ring
	cm.height = 1.4
	cm.radial_segments = 28
	cm.rings = 0
	cm.cap_top = false
	cm.cap_bottom = false
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.albedo_color = Color(Color(hex), 0.35)
	cm.material = rm
	ri.mesh = cm
	ri.position = Vector3(x, 0.8, p["z"])
	root.add_child(ri)
	marks.append(ri)


func _mosque(o: Buf) -> void:
	var cx: float = MOSQUE.x
	var z0: float = MOSQUE.y - 85.0
	var i: int = floori(cx / C)
	var j: int = floori((z0 + 60.0) / C)
	o.box(cx, -0.05, z0 + 76.0, 98, 0.17, 84, "cfc6b4")
	o.box(cx, 0, z0 + 60, 56, 11, 50, "f0e2c8", false, "e8d3ab")
	o.cyl(cx, 11, z0 + 60, 15, 15, 5, 16, "e8d3ab")
	o.dome(cx, 16, z0 + 60, 15.4, 16, 8, "12a6a4")
	for s in [-32.0, 32.0]:
		o.cyl(cx + s, 0, z0 + 88, 2.4, 1.8, 36, 8, "f0e2c8")
		o.cyl(cx + s, 27, z0 + 88, 2, 3, 2, 8, "12a6a4")
		o.cyl(cx + s, 36, z0 + 88, 2.4, 0, 6, 8, "12a6a4")
		add_col(i, j, cx + s - 2, z0 + 86, cx + s + 2, z0 + 90)
	add_col(i, j, cx - 28, z0 + 35, cx + 28, z0 + 85)
	o.cyl(cx, 32, z0 + 60, 0.35, 0.05, 3.4, 6, "e8b93c")
	# البوابة: طاق تركوازي وباب خشب، وشبابيك بأقواس
	var fz: float = z0 + 85.0
	o.box(cx, 0, fz + 0.5, 14, 13, 1.6, "f5ead4")
	o.box(cx, 13, fz + 0.5, 14.6, 0.6, 2, "12a6a4")
	for a in [[10.6, 11.2, 1.33, "0c7f86"], [9.4, 10.4, 1.36, "1b9fae"], [7.6, 9.0, 1.40, "f7efdc"], [5.2, 7.2, 1.44, "6a4326"]]:
		_arch(o, cx, 0.0, fz + float(a[2]), a[0], a[1], Color(a[3]), Buf.PLAIN)
	o.box(cx, 0, fz + 1.46, 0.1, 6.8, 0.05, "3e2614")
	o.box(cx, 0, fz + 3.0, 14, 0.20, 3, "e2d6bd")
	add_col(i, j, cx - 7, fz - 1.0, cx + 7, fz + 1.5)
	for s in [-1.0, 1.0]:
		for x in [9.6, 25.4]:
			_arch(o, cx + s * x, 3.0, fz + 0.05, 3.0, 5.7, Color("12a6a4"), Buf.PLAIN)
			_arch(o, cx + s * x, 3.2, fz + 0.08, 2.4, 5.2, Color("ffe6ae"), Buf.GLOW)


# طاق بقمة مدورة على وجه الحايط
func _arch(o: Buf, x: float, y: float, z: float, w: float, h: float, col: Color, uv: Vector2) -> void:
	var r: float = w / 2.0
	var s: float = h - r * 1.25
	var p: Array = [Vector3(x - r, y, z), Vector3(x + r, y, z), Vector3(x + r, y + s, z)]
	for i in range(1, 10):
		var a: float = PI * i / 10.0
		p.append(Vector3(x + r * cos(a), y + s + r * 1.25 * pow(sin(a), 0.8), z))
	p.append(Vector3(x - r, y + s, z))
	for i in range(1, p.size() - 1):
		o.tri(p[0], p[i], p[i + 1], col, uv, uv, uv)


# صورة المدينة من فوگ
func map_image() -> ImageTexture:
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://map.img")) != OK:
		img = Image.create_empty(int(WX / 4.0), int(WZ / 4.0), false, Image.FORMAT_RGB8)
		img.fill(Color("5f6f5a"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
