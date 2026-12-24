extends RefCounted
# مدينة بغداد: شوارع، نهر، بنايات، محلات

const Buf = preload("res://meshbuf.gd")
const Flags = preload("res://flags.gd")
const C := 140.0
const NX := 17
const NZ := 14
# النهر: يبدي من عمود RI وعرضه RW أعمدة. BR صفوف الجسور
const RI := 7
const RW := 2
const BR := [1, 4, 7, 10, 13]
const RX0 := RI * C + 11.0
const RX1 := (RI + RW) * C - 11.0
const WATER := 0.16
# نسخة الخريطة: الحفظ القديم ينتقل مكانه حسبها
const MAP := 2
# الجامع بخليته (10، 3)
const MOSQUE := Vector2(1470.0, 505.0)
const WX := NX * C
const WZ := NZ * C
const WALL := ["f1efe9", "e6d3ad", "f4ead6", "d8b286", "c9785a", "ecdcc6", "b9d3c4", "dedbd3", "a9c3cc", "f1efe9", "d9c3a0", "e9e2d2"]
const SHOP := ["e8432e", "0c8f92", "ffb11f", "8a4fd0", "1f7fd1"]
const D4 := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var places: Array = [
	{"id": "home", "ty": "home", "n": "كراج حويدر", "i": 9, "j": 5, "c": "c4625a"},
	{"id": "auction", "ty": "auction", "n": "مزاد السيارات", "i": 2, "j": 1, "c": "e8432e"},
	{"id": "show1", "ty": "show", "n": "معارض الحبيبية", "i": 3, "j": 1, "c": "1f7fd1"},
	{"id": "fuel1", "ty": "fuel", "n": "محطة الجسر", "i": 5, "j": 4, "c": "d9860a"},
	{"id": "fuel2", "ty": "fuel", "n": "محطة الشرق", "i": 12, "j": 7, "c": "d9860a"},
	{"id": "fix", "ty": "fix", "n": "الفيتر حمودي بلايس", "i": 15, "j": 9, "c": "3c5561"},
	{"id": "paint", "ty": "paint", "n": "الصبّاغ", "i": 4, "j": 8, "c": "8a4fd0"},
	{"id": "wash", "ty": "wash", "n": "غسل وتلميع", "i": 11, "j": 1, "c": "1391b8"},
	{"id": "food", "ty": "food", "n": "مطعم بغداد", "i": 11, "j": 4, "c": "b5452c"},
	{"id": "mk1", "ty": "market", "n": "سوبرماركت النور", "i": 1, "j": 6, "c": "1f8a55"},
	{"id": "mk2", "ty": "market", "n": "سوبرماركت الفرات", "i": 14, "j": 6, "c": "1f8a55"},
	{"id": "tune", "ty": "tune", "n": "الحجي المحترف", "i": 13, "j": 4, "c": "0b6b6b"},
	{"id": "clinic", "ty": "clinic", "n": "عيادة طالب الممرض", "i": 10, "j": 6, "c": "1a8f96"},
	{"id": "clothes", "ty": "clothes", "n": "محل الملابس", "i": 10, "j": 8, "c": "a63d73"},
	{"id": "hotel", "ty": "hotel", "n": "فندق باب الشرجي", "i": 9, "j": 4, "c": "a87a24"},
]

# شريعات البلم: side جهة الماي من المحطة، to المحطة المقابلة
var docks: Array = [
	{"n": "بلم الكرخ", "x": RX0, "z": 2.5 * C, "side": 1.0, "to": 1},
	{"n": "بلم الرصافة", "x": RX1, "z": 2.5 * C, "side": -1.0, "to": 0},
	{"n": "بلم الدورة", "x": RX0, "z": 8.5 * C, "side": 1.0, "to": 3},
	{"n": "بلم الزعفرانية", "x": RX1, "z": 8.5 * C, "side": -1.0, "to": 2},
]
const PIER := 5.0
const PIER_W := 1.7
var water: ShaderMaterial

var root: Node3D
var mat: Material
var font: Font
var cols: Dictionary = {}
var parks: Array = []
var rng := RandomNumberGenerator.new()
var palm_mesh: ArrayMesh
var lamp_mesh: ArrayMesh
var tree_mesh: ArrayMesh
var bush_mesh: ArrayMesh
var trees: Array = []
var bushes: Array = []
var detail_nodes: Array = []
var cell_nodes: Array = []
var marks: Array = []
# أثاث وسيارات معروضة: تصدم اللاعب وما تأثر على الكاميرا
var props: Dictionary = {}
# جذوع وأعمدة: مربع 10 متر ← [x, z, نصف القطر]
var poles: Dictionary = {}
# أبواب ما تدخلها السيارة
var car_block: Dictionary = {}
var flags: Flags
var flag_small: Mesh


func _init(r: Node3D, m: Material, f: Font) -> void:
	root = r
	mat = m
	font = f
	rng.seed = 77
	for p in places:
		p["x"] = (p["i"] + 0.5) * C
		p["rz"] = (p["j"] + 1) * C
		p["z"] = p["rz"] - 34.0
		if p["ty"] == "fuel":
			p["z"] = p["j"] * C + 72.0
		elif p["ty"] == "wash":
			p["z"] = p["j"] * C + 82.0
		else:
			p["z"] = p["j"] * C + 53.0
	_make_palm()
	_make_lamp()
	_make_tree()
	flags = Flags.new()
	flag_small = flags.cloth(2.2, 0.4, 8).mesh


func rr(a: float, b: float) -> float:
	return rng.randf_range(a, b)


func place_no(id: String) -> int:
	for i in places.size():
		if places[i]["id"] == id:
			return i + 1
	return 0


func place_at(i: int, j: int) -> Dictionary:
	for p in places:
		if p["i"] == i and p["j"] == j:
			return p
	return {}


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


# هل يوجد طريق بين تقاطعين
func is_open(i: int, j: int, a: int, b: int) -> bool:
	if a < 0 or b < 0 or a > NX or b > NZ:
		return false
	if j == b:
		return not is_river(mini(i, a)) or BR.has(j)
	# الشارع الي يصير بنص النهر ما موجود
	return i <= RI or i >= RI + RW


func is_river(i: int) -> bool:
	return i >= RI and i < RI + RW


# فوگ الماي (مو على الجسر ولا على المسطبة)؟
func on_water(p: Vector2) -> bool:
	if p.x < RX0 or p.x > RX1 or p.y < 0.0 or p.y > WZ:
		return false
	for b in BR:
		if absf(p.y - b * C) < 9.7:
			return false
	return pier_at(p) < 0


func pier_at(p: Vector2) -> int:
	for i in docks.size():
		var d: Dictionary = docks[i]
		var k: float = (p.x - d["x"]) * d["side"]
		if k > -1.0 and k < PIER + 0.3 and absf(p.y - d["z"]) < PIER_W + 0.3:
			return i
	return -1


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


func _make_lamp() -> void:
	var o := Buf.new()
	o.box(0, 0, 0, 0.16, 7, 0.16, "33505a")
	o.box(-1.2, 7, 0, 2.6, 0.14, 0.3, "33505a")
	var g: Color = Color("fff3c4")
	o.quad_uv(Vector3(-2.5, 6.97, 0.2), Vector3(-1.3, 6.97, 0.2), Vector3(-1.3, 6.97, -0.2), Vector3(-2.5, 6.97, -0.2), g, Buf.GLOW)
	o.quad_uv(Vector3(-2.5, 6.98, 0.17), Vector3(-1.3, 6.98, 0.17), Vector3(-1.3, 7.16, 0.17), Vector3(-2.5, 7.16, 0.17), g, Buf.GLOW)
	lamp_mesh = o.mesh(mat)


# شجرة مدورة وشجيرة واطية
func _make_tree() -> void:
	var o := Buf.new()
	o.cyl(0, 0, 0, 0.2, 0.14, 2.2, 5, "7a5133")
	o.dome(0, 3.4, 0, 1.75, 7, 4, "4f9a45", true)
	o.dome(0.75, 4.3, 0.35, 1.15, 6, 3, "63ad52", true)
	tree_mesh = o.mesh(mat)
	var b := Buf.new()
	b.dome(0, 0.35, 0, 0.62, 6, 3, "4c9443", true)
	bush_mesh = b.mesh(mat)


func _tree(x: float, z: float, k: float = 1.0) -> void:
	pole(x, z, 0.22 * k)
	var s: float = k * rr(0.85, 1.2)
	trees.append(Transform3D(Basis(Vector3.UP, rr(0.0, TAU)).scaled(Vector3(s, s * rr(0.92, 1.1), s)), Vector3(x, 0, z)))


func _bush(x: float, z: float) -> void:
	pole(x, z, 0.42)
	bushes.append(Transform3D(Basis(Vector3.UP, rr(0.0, TAU)).scaled(Vector3.ONE * rr(0.8, 1.25)), Vector3(x, 0, z)))


func build_ground() -> void:
	var img := Image.create_empty(1024, 1024, false, Image.FORMAT_RGB8)
	var k: float = 1024.0 / C
	var f := func(hex: String, x: float, y: float, w: float, h: float) -> void:
		img.fill_rect(Rect2i(roundi(x * k), roundi(y * k), maxi(1, roundi(w * k)), maxi(1, roundi(h * k))), Color(hex))
	f.call("4b555b", 0.0, 0.0, C, C)
	# حافة الرصيف، بلاط الرصيف، وأرضية الحارة
	f.call("8d9295", 8.0, 8.0, C - 16.0, C - 16.0)
	f.call("b4b7b5", 8.5, 8.5, C - 17.0, C - 17.0)
	f.call("a6a9a6", 11.0, 11.0, C - 22.0, C - 22.0)
	for i in 260:
		f.call("abaeab" if i % 2 == 0 else "a0a4a1", randf_range(12, 124), randf_range(12, 126), randf_range(0.6, 3.0), randf_range(0.6, 2.0))
	var tl: float = 10.0
	while tl < C - 10.0:
		for e in [8.6, C - 11.0]:
			f.call("a3a7a6", tl, e, 0.13, 2.4)
			f.call("a3a7a6", e, tl, 2.4, 0.13)
		tl += 2.5
	var a: float = 18.0
	while a < C - 18.0:
		for e in [0.0, C - 0.16]:
			f.call("ffe49a", a, e, 4.0, 0.16)
			f.call("ffe49a", e, a, 0.16, 4.0)
		a += 8.0
	var i2: float = 0.8
	while i2 < 7.0:
		for s in [9.5, C - 12.5]:
			for m in [i2, C - i2 - 0.8]:
				f.call("e9eef0", s, m, 3.0, 0.8)
				f.call("e9eef0", m, s, 0.8, 3.0)
		i2 += 1.6
	img.generate_mipmaps()
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = ImageTexture.create_from_image(img)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	gm.metallic_specular = 0.0
	gm.roughness = 1.0
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var o := Buf.new()
	# مربعات كبيرة بدل قطعة وحدة حتى الإضاءة والضباب يبقون دقيقين
	for x in NX:
		for z in NZ:
			var x0: float = x * C - (11.0 if x == 0 else 0.0)
			var x1: float = (x + 1) * C + (11.0 if x == NX - 1 else 0.0)
			var z0: float = z * C - (11.0 if z == 0 else 0.0)
			var z1: float = (z + 1) * C + (11.0 if z == NZ - 1 else 0.0)
			var a3 := Vector3(x0, 0, z1)
			var b3 := Vector3(x1, 0, z1)
			var c3 := Vector3(x1, 0, z0)
			var d3 := Vector3(x0, 0, z0)
			var ua := Vector2(x0 / C, z1 / C)
			var ub := Vector2(x1 / C, z1 / C)
			var uc := Vector2(x1 / C, z0 / C)
			var ud := Vector2(x0 / C, z0 / C)
			o.tri(a3, b3, c3, Color.WHITE, ua, ub, uc)
			o.tri(a3, c3, d3, Color.WHITE, ua, uc, ud)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(gm)
	root.add_child(mi)
	var sand := Buf.new()
	sand.box(WX / 2.0, -1.4, WZ / 2.0, WX + 1800.0, 1.0, WZ + 1800.0, "e6c78e")
	var si := MeshInstance3D.new()
	si.mesh = sand.mesh(mat)
	root.add_child(si)


func _multi(mesh: Mesh, list: Array) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)
	detail_nodes.append(mi)


func _palm_t(x: float, z: float, h: float) -> Transform3D:
	var s: float = h / 6.0
	pole(x, z, 0.30 * s)
	return Transform3D(Basis(Vector3.UP, rr(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, 0, z))


func build_cell(i: int, j: int) -> void:
	var o := Buf.new()
	var palms: Array = []
	var lamps: Array = []
	var x0: float = i * C
	var z0: float = j * C
	trees = []
	bushes = []
	var p: Dictionary = place_at(i, j)
	if is_river(i):
		_river(o, i, j)
	elif not p.is_empty():
		_place(o, p)
	elif i == 9 and j == 6:
		_plaza(o, i, j, palms)
	elif i == 10 and j == 3:
		_mosque(o, i, j, palms)
	elif (i * 7 + j * 5) % 9 == 0:
		_park(o, i, j, palms)
	else:
		_blocks(o, i, j, palms)
	if not is_river(i):
		var q: float = 24.0
		var n: int = 0
		while q < C - 16.0:
			if n % 2 == 0:
				palms.append(_palm_t(x0 + q, z0 + 8.9, rr(5.5, 7.0)))
			else:
				_tree(x0 + q, z0 + 8.9, 0.95)
			if p.is_empty():
				if n % 2 == 1:
					palms.append(_palm_t(x0 + q + 8.0, z0 + C - 8.9, rr(5.5, 7.0)))
				else:
					_tree(x0 + q + 8.0, z0 + C - 8.9, 0.95)
			if n % 2 == 1:
				lamps.append(Transform3D(Basis(), Vector3(x0 + 9.4, 0, z0 + q)))
				pole(x0 + 9.4, z0 + q, 0.14)
			n += 1
			q += 23.0
	else:
		_bank(o, i, j, palms)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(mat)
	root.add_child(mi)
	cell_nodes.append(mi)
	_multi(palm_mesh, palms)
	_multi(lamp_mesh, lamps)
	_multi(tree_mesh, trees)
	_multi(bush_mesh, bushes)


# الضفة: شريط زرع ونخل على طول سياج النهر
func _bank(o: Buf, i: int, j: int, palms: Array) -> void:
	var left: bool = i == RI
	if not left and i != RI + RW - 1:
		return
	var x: float = i * C + 9.9 if left else (i + 1) * C - 9.9
	var a: float = j * C + 12.0
	var b: float = (j + 1) * C - 12.0
	var cut: Array = [[a, b]]
	for d in docks:
		if d["z"] > a and d["z"] < b and (float(d["side"]) > 0.0) == left:
			cut = [[a, d["z"] - 5.0], [d["z"] + 5.0, b]]
	for q in cut:
		var l: float = q[1] - q[0]
		o.box(x, 0.0, (q[0] + q[1]) / 2.0, 1.5, 0.16, l, "8d9295", false, "6fae57")
		var n: int = int(l / 9.0)
		for k in n:
			var z: float = q[0] + (k + 0.5) * l / n
			if k % 3 == 1:
				_tree(x, z, 0.85)
			else:
				palms.append(_palm_t(x, z, rr(5.5, 7.5)))
			_bush(x, z + l / n * 0.5)


var bridge_flags: Array = []


# ساحة العلم الكبير
func _plaza(o: Buf, i: int, j: int, palms: Array) -> void:
	parks.append(i * 100 + j)
	var cx: float = i * C + 70.0
	var cz: float = j * C + 70.0
	o.box(cx, 0.02, cz, 114, 0.12, 114, "74b05a")
	o.box(cx, 0.1, cz, 10, 0.08, 114, "cfc6b4")
	o.box(cx, 0.1, cz, 114, 0.08, 10, "cfc6b4")
	o.cyl(cx, 0.05, cz, 17, 17, 0.2, 24, "e8dcc2")
	o.cyl(cx, 0.1, cz, 6.5, 6.0, 0.9, 16, "f0e2c8")
	o.cyl(cx, 0.9, cz, 4.2, 3.8, 0.8, 16, "d8c7a4")
	o.cyl(cx, 1.6, cz, 0.42, 0.24, 25.0, 10, "e4ecee")
	o.dome(cx, 26.7, cz, 0.45, 8, 6, "ffc93c", true)
	add_col(i, j, cx - 6.5, cz - 6.5, cx + 6.5, cz + 6.5)
	var f: MeshInstance3D = flags.cloth(13.0, 1.0, 22)
	f.position = Vector3(cx + 0.25, 26.2, cz)
	root.add_child(f)
	for q in 8:
		var a: float = TAU * (q + 0.5) / 8.0
		var p := Vector3(cx + sin(a) * 14.0, 0, cz + cos(a) * 14.0)
		o.cyl(p.x, 0.1, p.z, 0.08, 0.06, 6.0, 6, "dfe9ea")
		pole(p.x, p.z, 0.12)
		var g: MeshInstance3D = flags.cloth(2.4, 0.4, 8)
		g.position = Vector3(p.x + 0.06, 6.0, p.z)
		root.add_child(g)
		detail_nodes.append(g)
	for q in 4:
		for e in 2:
			var bx: float = cx + (24.0 if q % 2 == 0 else -24.0)
			var bz: float = cz + (24.0 if q < 2 else -24.0) + (e * 5.0 - 2.5)
			o.box(bx, 0.35, bz, 2.6, 0.12, 0.7, "8a5430")
			o.box(bx, 0, bz, 2.2, 0.35, 0.4, "4b555b")
			add_prop(i, j, bx - 1.3, bz - 0.35, bx + 1.3, bz + 0.35)
	for q in 14:
		var x: float = rr(-54, 54)
		var z: float = rr(-54, 54)
		if absf(x) > 28 and absf(z) > 9:
			palms.append(_palm_t(cx + x, cz + z, rr(5, 8)))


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
	var z1: float = j * C + 46.0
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


func _river(o: Buf, i: int, j: int) -> void:
	var z0: float = j * C
	var xa: float = i * C + (11.0 if i == RI else 0.0)
	var xb: float = (i + 1) * C - (11.0 if i == RI + RW - 1 else 0.0)
	var a: float = z0 + (9.6 if BR.has(j) else 0.0)
	var b: float = z0 + C - (9.6 if BR.has(j + 1) else 0.0)
	if j == 0:
		a = z0 - 10.5
	if j == NZ - 1 and not BR.has(NZ):
		b = z0 + C + 10.5
	# الحايط الحجري على الضفة، والي بيه شريعة نفتح بيه مدخل
	var gap: Array = []
	for d in docks:
		if d["z"] > a and d["z"] < b and ((d["side"] > 0.0 and i == RI) or (d["side"] < 0.0 and i == RI + RW - 1)):
			gap = [d["z"] - PIER_W, d["z"] + PIER_W]
			var px: float = d["x"] + PIER * d["side"]
			add_col(i, j, xa, a, xb, gap[0])
			add_col(i, j, xa, gap[1], xb, b)
			add_col(i, j, minf(px, xb) if d["side"] > 0.0 else xa, gap[0], xb if d["side"] > 0.0 else maxf(px, xa), gap[1])
			_pier(o, d)
	if gap.is_empty():
		add_col(i, j, xa, a, xb, b)
	for e in [[RI, xa - 0.4], [RI + RW - 1, xb + 0.4]]:
		if i != e[0]:
			continue
		for q in ([[a, b]] if gap.is_empty() else [[a, gap[0]], [gap[1], b]]):
			o.box(e[1], 0, (q[0] + q[1]) / 2.0, 0.6, 1, q[1] - q[0], "f0e2c8")
			o.box(e[1], 1, (q[0] + q[1]) / 2.0, 0.8, 0.12, q[1] - q[0], "d9c39a")
	# سياج الجسر وأعمدته وأعلامه
	for e in [[a, BR.has(j)], [b, BR.has(j + 1)]]:
		if not e[1]:
			continue
		var z: float = e[0]
		var n: int = 9
		var st: float = (xb - xa) / n
		o.box((xa + xb) / 2.0, 0, z, xb - xa, 1.1, 0.5, "e8432e")
		for q in n:
			var x: float = xa + (q + 0.5) * st
			o.box(x, 0, z, 0.9, 6, 0.9, "ffffff")
			o.box(x + st / 2.0, 5.4, z, st - 0.9, 0.45, 0.4, "e8432e")
			if q % 2 == 0:
				o.box(x, 6, z, 0.12, 3.2, 0.12, "dfe9ea")
				bridge_flags.append(Transform3D(Basis(), Vector3(x + 0.1, 9.1, z)))
	# نص الجسر: نغطي رسمة التقاطع بالأسفلت
	if i > RI and BR.has(j):
		var x2: float = i * C
		o.quad(Vector3(x2 - 17, 0.035, z0 + 9.4), Vector3(x2 + 17, 0.035, z0 + 9.4), Vector3(x2 + 17, 0.035, z0 - 9.4), Vector3(x2 - 17, 0.035, z0 - 9.4), Color("4b555b"))
		for q in 3:
			o.quad(Vector3(x2 - 14 + q * 11, 0.05, z0 + 0.08), Vector3(x2 - 9 + q * 11, 0.05, z0 + 0.08), Vector3(x2 - 9 + q * 11, 0.05, z0 - 0.08), Vector3(x2 - 14 + q * 11, 0.05, z0 - 0.08), Color("ffe49a"))


# مسطبة خشب داخل الماي وبيها لوحة ومظلة
func _pier(o: Buf, d: Dictionary) -> void:
	var s: float = d["side"]
	var x: float = d["x"]
	var z: float = d["z"]
	o.box(x + s * (PIER / 2.0 - 0.6), 0.02, z, PIER + 1.2, 0.2, PIER_W * 2.0, "8a6238")
	for k in 8:
		o.box(x + s * (-1.0 + k * 0.82), 0.215, z, 0.06, 0.012, PIER_W * 2.0, "6d4b29")
	for k in [0.4, 2.7, PIER - 0.1]:
		for m in [-1.0, 1.0]:
			o.cyl(x + s * k, 0.0, z + m * (PIER_W + 0.05), 0.11, 0.1, 1.15, 6, "5d4024")
	for m in [-1.0, 1.0]:
		o.box(x + s * (PIER / 2.0 + 0.1), 0.98, z + m * (PIER_W + 0.05), PIER - 0.4, 0.07, 0.07, "a97a45")
	# مدخل الشريعة: عمودين ولوحة تنقرا من الشارع
	for m in [-1.0, 1.0]:
		o.box(x - s * 0.7, 0, z + m * (PIER_W + 0.35), 0.24, 3.5, 0.24, "0c6f78")
	o.box(x - s * 0.7, 3.2, z, 0.2, 1.0, PIER_W * 2.0 + 1.2, "0c8f92")
	for m in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = d["n"]
		l.font = font
		l.font_size = 96
		l.outline_size = 0
		l.pixel_size = 0.0062
		l.double_sided = false
		l.position = Vector3(x - s * 0.7 + m * 0.12, 3.7, z)
		l.rotation.y = PI / 2.0 * m
		root.add_child(l)


# ماي النهر: قطعة لكل مسافة بين جسرين، ويكمل بعيد ورا حدود المدينة
func _water() -> void:
	var s := Shader.new()
	s.code = "
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = clamp(length(VERTEX) / 160.0, 0.0, 1.0);
	vec2 p = w.xz;
	float t = TIME;
	float a = sin(p.x * 0.55 + t * 0.9 + sin(p.y * 0.21) * 1.7) + sin(p.y * 0.8 - t * 1.3 + p.x * 0.17);
	float b = sin(p.x * 1.9 - t * 1.7 + p.y * 0.9) * sin(p.y * 1.6 + t * 1.1);
	float k = (a * 0.35 + b * 0.5) * (1.0 - far * 0.85);
	vec3 n = normalize(vec3(cos(p.x * 0.55 + t * 0.9) * 0.05 + b * 0.05 * (1.0 - far), 1.0, cos(p.y * 0.8 - t * 1.3) * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float edge = smoothstep(9.0, 0.0, min(p.x - EDGE0, EDGE1 - p.x));
	vec3 c = mix(vec3(0.030, 0.235, 0.255), vec3(0.075, 0.330, 0.315), edge);
	c += vec3(0.035, 0.06, 0.055) * k;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	c = mix(c, vec3(0.42, 0.62, 0.66), fr * 0.55);
	float g = smoothstep(0.78, 1.0, sin(p.x * 0.31 + p.y * 0.07 + t * 0.35) * sin(p.y * 0.9 + sin(p.x * 0.5) * 1.3 - t * 0.5));
	c += vec3(0.20, 0.24, 0.24) * g * (1.0 - far);
	ALBEDO = c;
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
}
".replace("EDGE0", "%.1f" % RX0).replace("EDGE1", "%.1f" % RX1)
	water = ShaderMaterial.new()
	water.shader = s
	var o := Buf.new()
	var from: float = -760.0
	for k in BR.size() + 1:
		var to: float = BR[k] * C - 9.6 if k < BR.size() else WZ + 760.0
		o.quad(Vector3(RX0, WATER, to), Vector3(RX1, WATER, to), Vector3(RX1, WATER, from), Vector3(RX0, WATER, from), Color.WHITE)
		if k < BR.size():
			from = BR[k] * C + 9.6
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(water)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


func _park(o: Buf, i: int, j: int, palms: Array) -> void:
	parks.append(i * 100 + j)
	var cx: float = i * C + 70.0
	var cz: float = j * C + 70.0
	var way: String = "cfc6b4"
	o.box(cx, 0.02, cz, 114, 0.12, 114, "b4b7b5", false, way)
	# أربع مروج وممرات بيناتها ونافورة بالنص
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var gx: float = cx + sx * 31.0
			var gz: float = cz + sz * 31.0
			o.box(gx, 0.05, gz, 46, 0.14, 46, "c9bfa8", false, "74b05a")
			for q in 5:
				_tree(gx + rr(-19, 19), gz + rr(-19, 19), 1.15)
			palms.append(_palm_t(gx + sx * 20.0, gz + sz * 20.0, rr(6, 8)))
			for q in 6:
				_bush(gx - 20.0 + q * 8.0, gz - sz * 21.5)
				_bush(gx - sx * 21.5, gz - 20.0 + q * 8.0)
			# حوض ورد
			o.cyl(gx, 0.15, gz, 3.4, 3.2, 0.18, 12, "9a6a44")
			pole(gx, gz, 3.0)
			add_prop(i, j, gx - 1.3, cz + sz * 6.8 - 0.4, gx + 1.3, cz + sz * 6.8 + 0.4)
			for q in 9:
				var a: float = TAU * q / 9.0
				o.box(gx + sin(a) * 2.1, 0.3, gz + cos(a) * 2.1, 0.55, 0.4, 0.55, ["e85a7a", "ffc93c", "f4f1e8"][q % 3])
			# مصطبة على الممر
			o.box(gx, 0.5, cz + sz * 6.6, 2.6, 0.12, 0.7, "8a5430")
			o.box(gx, 0.86, cz + sz * 6.95, 2.6, 0.5, 0.1, "8a5430")
			o.box(gx, 0.1, cz + sz * 6.6, 2.2, 0.4, 0.4, "4b555b")
	o.cyl(cx, 0.04, cz, 15.5, 15.5, 0.12, 20, way)
	o.cyl(cx, 0, cz, 6.4, 6.0, 0.9, 16, "f0e2c8")
	o.cyl(cx, 0.1, cz, 5.4, 5.4, 0.9, 16, "1b9fae")
	o.cyl(cx, 0.6, cz, 0.8, 0, 3.6, 8, "d8fbff")
	add_col(i, j, cx - 6, cz - 6, cx + 6, cz + 6)


func _mosque(o: Buf, i: int, j: int, palms: Array) -> void:
	var cx: float = i * C + 70.0
	var z0: float = j * C
	o.box(cx, 0, z0 + 60, 56, 11, 50, "f0e2c8", false, "e8d3ab")
	o.cyl(cx, 11, z0 + 60, 15, 15, 5, 16, "e8d3ab")
	o.dome(cx, 16, z0 + 60, 15.4, 16, 8, "12a6a4")
	for s in [-32.0, 32.0]:
		o.cyl(cx + s, 0, z0 + 88, 2.4, 1.8, 36, 8, "f0e2c8")
		o.cyl(cx + s, 27, z0 + 88, 2, 3, 2, 8, "12a6a4")
		o.cyl(cx + s, 36, z0 + 88, 2.4, 0, 6, 8, "12a6a4")
		add_col(i, j, cx + s - 2, z0 + 86, cx + s + 2, z0 + 90)
	add_col(i, j, cx - 28, z0 + 35, cx + 28, z0 + 85)
	for q in 8:
		palms.append(_palm_t(i * C + 22 + q * 13.5, z0 + 118, 7))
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


func _blocks(o: Buf, i: int, j: int, palms: Array) -> void:
	var ct: float = Vector2(i - 8, (j - 5) * 1.3).length()
	var tall: float = rr(6, 13)
	if ct < 2.8:
		tall = rr(26, 56)
	elif ct < 4.6:
		tall = rr(12, 28)
	# عمارات حوالين حديقة صغيرة بنص الحارة
	for a in 4:
		for b in 4:
			if (a == 1 or a == 2) and (b == 1 or b == 2):
				continue
			var x: float = i * C + 29.0 + a * 27.4
			var z: float = j * C + 29.0 + b * 27.4
			if rng.randf() < 0.1:
				o.box(x, 0.02, z, 20, 0.14, 20, "c9bfa8", false, "74b05a")
				for q in 3:
					_tree(x + rr(-8, 8), z + rr(-8, 8), 1.1)
				palms.append(_palm_t(x + rr(-7, 7), z + rr(-7, 7), rr(6, 9)))
				continue
			_house(o, i, j, x, z, rr(18, 23.5), rr(18, 23.5), maxf(4.5, tall * rr(0.55, 1.3)))
	var gx: float = i * C + 70.0
	var gz: float = j * C + 70.0
	o.box(gx, 0.02, gz, 34, 0.12, 34, "c9bfa8", false, "74b05a")
	o.box(gx, 0.06, gz, 3.4, 0.1, 34, "cfc6b4")
	o.box(gx, 0.06, gz, 34, 0.1, 3.4, "cfc6b4")
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			_tree(gx + s * rr(6, 14), gz + e * rr(6, 14), 1.15)


# عمارة وحدة: محل جوّه بمظلته، طوابق بشبابيك، وسطح بسياج وخزان ومكيفات
func _house(o: Buf, i: int, j: int, x: float, z: float, w: float, d: float, h: float) -> void:
	var col: String = WALL[rng.randi() % WALL.size()]
	var sh: String = SHOP[rng.randi() % SHOP.size()]
	var top: float = 4.0 + h
	o.box(x, 4, z, w, h, d, col, true, "bdb8ae")
	o.box(x, 0, z, w - 0.6, 4, d - 0.6, "5b7a80")
	o.box(x, 3.4, z, w + 1.8, 0.55, d + 1.8, sh if rng.randf() < 0.55 else col)
	for e in [-1.0, 1.0]:
		for f in [-1.0, 1.0]:
			o.box(x + e * (w * 0.5 - 0.8), 0, z + f * (d * 0.5 - 0.8), 1.7, 3.5, 1.7, col)
	# سياج السطح أفتح من الحايط
	for s in [-1.0, 1.0]:
		o.box(x + s * (w / 2.0 - 0.1), top, z, 0.4, 0.8, d + 0.3, "f4f1ea")
		o.box(x, top, z + s * (d / 2.0 - 0.1), w + 0.3, 0.8, 0.4, "f4f1ea")
	# بيت الدرج وخزانات الماي
	o.box(x - w * 0.2, top, z - d * 0.15, w * 0.32, 2.6, d * 0.3, col, false, "bdb8ae")
	for k in 1 + rng.randi() % 2:
		o.cyl(x + w * 0.22 + k * 2.2, top, z + d * 0.22, 0.85, 0.85, 1.7, 7, "dfe9ea")
	o.box(x + w * 0.2, top, z - d * 0.25, 1.6, 1.1, 1.1, "c4cbcd")
	# شرفات على الشارع لبعض العمارات
	if h > 7.0 and h < 24.0 and rng.randf() < 0.5:
		var zs: float = 1.0 if z > j * C + 70.0 else -1.0
		var y: float = 7.0
		while y < top - 1.5:
			o.box(x, y, z + zs * (d / 2.0 + 0.6), w * 0.42, 0.95, 1.2, "f4f1ea", false, "bdb8ae")
			y += 3.4
	add_col(i, j, x - w / 2.0, z - d / 2.0, x + w / 2.0, z + d / 2.0)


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
	var b: float = p["j"] * C
	var i: int = p["i"]
	var j: int = p["j"]
	var hex: String = p["c"]
	o.box(x, 0.02, b + 88, 96, 0.1, 78, "77838a")
	var sg := Vector3(x, 10.2, b + 47)
	var ring: float = 4.6
	match p["ty"]:
		"fuel":
			for q in range(-4, 5):
				o.box(x + q * 9, 0.12, b + 108, 0.25, 0.03, 8, "ffffff")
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
			add_prop(i, j, x + 9.1, b + 78.7, x + 15.7, b + 80.5)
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
				add_prop(i, j, x + q - 1.3, b + 52.7, x + q + 1.3, b + 55.3)
			sg = Vector3(x, 9.6, b + 47)
		"market":
			_shell(o, p, 48, 26, 6.2, 5.0, "ffffff", "d6dde0", true)
			for q in 6:
				o.box(x + 27 + q * 1.2, 0.3, b + 49, 0.8, 0.8, 1.5, "9fb2b8")
				add_prop(i, j, x + 26.6 + q * 1.2, b + 48.2, x + 27.4 + q * 1.2, b + 49.8)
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


# بعد ما تكمل كل الخلايا
func finish() -> void:
	_multi(flag_small, bridge_flags)
	_water()


# صورة المدينة من فوگ، متصورة من نفس المجسمات (ci/map.gd)
func map_image() -> ImageTexture:
	var img := Image.new()
	if img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://map.img")) != OK:
		img = Image.create_empty(int(WX / 4.0), int(WZ / 4.0), false, Image.FORMAT_RGB8)
		img.fill(Color("5f6f5a"))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
