extends RefCounted
# مدينة بغداد: شوارع، نهر، بنايات، محلات

const Buf = preload("res://meshbuf.gd")
const C := 140.0
const NX := 16
const NZ := 11
const RI := 7
const BR := [1, 4, 7, 10]
const WX := NX * C
const WZ := NZ * C
const WALL := ["e8d3ab", "d9b98a", "f0e2c8", "cf9f73", "c98d6a", "e5c6b0", "b9cfc6", "d8d2c4"]
const SHOP := ["e8432e", "0c8f92", "ffb11f", "8a4fd0", "1f7fd1"]
const D4 := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

var places: Array = [
	{"id": "home", "ty": "home", "n": "كراج حويدر", "i": 8, "j": 5, "c": "c4625a"},
	{"id": "auction", "ty": "auction", "n": "مزاد السيارات", "i": 2, "j": 1, "c": "e8432e"},
	{"id": "show1", "ty": "show", "n": "معارض الحبيبية", "i": 13, "j": 2, "c": "1f7fd1"},
	{"id": "fuel1", "ty": "fuel", "n": "محطة الجسر", "i": 5, "j": 4, "c": "d9860a"},
	{"id": "fuel2", "ty": "fuel", "n": "محطة الشرق", "i": 11, "j": 7, "c": "d9860a"},
	{"id": "fix", "ty": "fix", "n": "الفيتر حمودي بلايس", "i": 14, "j": 9, "c": "3c5561"},
	{"id": "paint", "ty": "paint", "n": "الصبّاغ", "i": 4, "j": 8, "c": "8a4fd0"},
	{"id": "wash", "ty": "wash", "n": "غسل وتلميع", "i": 10, "j": 1, "c": "1391b8"},
	{"id": "food", "ty": "food", "n": "مطعم بغداد", "i": 10, "j": 4, "c": "b5452c"},
	{"id": "mk1", "ty": "market", "n": "سوبرماركت النور", "i": 1, "j": 6, "c": "1f8a55"},
	{"id": "mk2", "ty": "market", "n": "سوبرماركت الفرات", "i": 13, "j": 6, "c": "1f8a55"},
	{"id": "tune", "ty": "tune", "n": "الحجي المحترف", "i": 12, "j": 4, "c": "0b6b6b"},
	{"id": "clothes", "ty": "clothes", "n": "محل الملابس", "i": 9, "j": 8, "c": "a63d73"},
]

var root: Node3D
var mat: Material
var font: Font
var cols: Dictionary = {}
var parks: Array = []
var rng := RandomNumberGenerator.new()
var palm_mesh: ArrayMesh
var lamp_mesh: ArrayMesh
var detail_nodes: Array = []
var cell_nodes: Array = []
var marks: Array = []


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
			p["z"] = p["j"] * C + 94.0
	_make_palm()
	_make_lamp()


func rr(a: float, b: float) -> float:
	return rng.randf_range(a, b)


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


# هل يوجد طريق بين تقاطعين
func is_open(i: int, j: int, a: int, b: int) -> bool:
	if a < 0 or b < 0 or a > NX or b > NZ:
		return false
	return not (j == b and mini(i, a) == RI and not BR.has(j))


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


func build_ground() -> void:
	var img := Image.create_empty(1024, 1024, false, Image.FORMAT_RGB8)
	var k: float = 1024.0 / C
	var f := func(hex: String, x: float, y: float, w: float, h: float) -> void:
		img.fill_rect(Rect2i(roundi(x * k), roundi(y * k), maxi(1, roundi(w * k)), maxi(1, roundi(h * k))), Color(hex))
	f.call("4b555b", 0.0, 0.0, C, C)
	f.call("c0b39b", 8.0, 8.0, C - 16.0, C - 16.0)
	f.call("d8cdb8", 8.5, 8.5, C - 17.0, C - 17.0)
	f.call("e3c794", 11.0, 11.0, C - 22.0, C - 22.0)
	for i in 240:
		f.call("dcbd87" if i % 2 == 0 else "ead2a4", randf_range(12, 124), randf_range(12, 126), randf_range(0.5, 3.0), randf_range(0.4, 1.6))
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
	return Transform3D(Basis(Vector3.UP, rr(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, 0, z))


func build_cell(i: int, j: int) -> void:
	var o := Buf.new()
	var palms: Array = []
	var lamps: Array = []
	var x0: float = i * C
	var z0: float = j * C
	var p: Dictionary = place_at(i, j)
	if i == RI:
		_river(o, i, j)
	elif not p.is_empty():
		_place(o, p)
	elif rng.randf() < 0.1:
		_park(o, i, j, palms)
	elif i == 9 and j == 3:
		_mosque(o, i, j, palms)
	else:
		_blocks(o, i, j, palms)
	if i != RI:
		var q: float = 24.0
		var n: int = 0
		while q < C - 16.0:
			palms.append(_palm_t(x0 + q, z0 + 9.6, rr(5.5, 7.0)))
			if p.is_empty():
				palms.append(_palm_t(x0 + q + 8.0, z0 + C - 9.6, rr(5.5, 7.0)))
			if n % 2 == 1:
				lamps.append(Transform3D(Basis(), Vector3(x0 + 9.4, 0, z0 + q)))
			n += 1
			q += 23.0
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(mat)
	root.add_child(mi)
	cell_nodes.append(mi)
	_multi(palm_mesh, palms)
	_multi(lamp_mesh, lamps)


func _river(o: Buf, i: int, j: int) -> void:
	var x0: float = i * C
	var z0: float = j * C
	var a: float = z0 + (9.6 if BR.has(j) else -9.6)
	var b: float = z0 + C - (9.6 if BR.has(j + 1) else -9.6)
	add_col(i, j, x0 + 11.0, a, x0 + C - 11.0, b)
	var w: Color = Color("1b9fae")
	o.quad(Vector3(x0 + 11, 0.16, b), Vector3(x0 + C - 11, 0.16, b), Vector3(x0 + C - 11, 0.16, a), Vector3(x0 + 11, 0.16, a), w)
	var foam: Color = Color("8fe0dc")
	for q in 26:
		var x: float = rr(x0 + 16, x0 + C - 26)
		var z: float = rr(a + 3, b - 3)
		var l: float = rr(3, 10)
		o.quad(Vector3(x, 0.22, z + 0.3), Vector3(x + l, 0.22, z + 0.3), Vector3(x + l, 0.22, z), Vector3(x, 0.22, z), foam)
	for x in [x0 + 10.6, x0 + C - 10.6]:
		o.box(x, 0, (a + b) / 2.0, 0.6, 1, b - a, "f0e2c8")
	for e in [[a, BR.has(j)], [b, BR.has(j + 1)]]:
		var z: float = e[0]
		if e[1]:
			o.box(x0 + 70, 0, z, 118, 1.1, 0.5, "e8432e")
			for q in 9:
				o.box(x0 + 14 + q * 14, 0, z, 0.9, 6, 0.9, "ffffff")
				if q < 8:
					o.box(x0 + 21 + q * 14, 5.4, z, 13.2, 0.45, 0.4, "e8432e")
		else:
			o.box(x0 + 70, 0, z, 118, 1, 0.6, "f0e2c8")


func _park(o: Buf, i: int, j: int, palms: Array) -> void:
	parks.append(i * 100 + j)
	var cx: float = i * C + 70.0
	var cz: float = j * C + 70.0
	o.box(cx, 0.02, cz, 114, 0.12, 114, "7cb563")
	o.box(cx, 0.1, cz, 8, 0.08, 114, "e3c794")
	o.box(cx, 0.1, cz, 114, 0.08, 8, "e3c794")
	o.cyl(cx, 0, cz, 12, 11, 1.1, 16, "f0e2c8")
	o.cyl(cx, 0.1, cz, 9.6, 9.6, 1.12, 16, "1b9fae")
	o.cyl(cx, 0.6, cz, 1.4, 0, 5, 8, "d8fbff")
	add_col(i, j, cx - 12, cz - 12, cx + 12, cz + 12)
	for q in 16:
		var x: float = rr(-54, 54)
		var z: float = rr(-54, 54)
		if absf(x) > 14 and absf(z) > 6:
			palms.append(_palm_t(cx + x, cz + z, rr(5, 8)))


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
		palms.append(_palm_t(i * C + 22 + q * 13.5, z0 + 114, 7))


func _blocks(o: Buf, i: int, j: int, palms: Array) -> void:
	var ct: float = Vector2(i - 8, (j - 5) * 1.3).length()
	var tall: float = rr(6, 13)
	if ct < 2.8:
		tall = rr(26, 56)
	elif ct < 4.6:
		tall = rr(12, 28)
	for a in 3:
		for b in 3:
			if a == 1 and b == 1:
				continue
			var x: float = i * C + 31 + a * 39
			var z: float = j * C + 31 + b * 39
			if rng.randf() < 0.13:
				for q in 4:
					palms.append(_palm_t(x + rr(-14, 14), z + rr(-14, 14), rr(5, 9)))
				continue
			var w: float = rr(24, 34)
			var d: float = rr(24, 34)
			var h: float = maxf(5.0, tall * rr(0.6, 1.25))
			var col: String = WALL[rng.randi() % WALL.size()]
			var sh: String = SHOP[rng.randi() % SHOP.size()]
			o.box(x, 4, z, w, h, d, col, true, "cbb792")
			o.box(x, 0, z, w - 0.6, 4, d - 0.6, "5b7a80")
			o.box(x, 3.4, z, w + 2.4, 0.55, d + 2.4, sh)
			for e in [-1.0, 0.0, 1.0]:
				for f in [-1.0, 1.0]:
					o.box(x + e * w * 0.36, 0, z + f * (d / 2.0 - 0.4), 1.3, 3.5, 1, col)
			o.box(x, 4 + h, z, w + 0.8, 0.7, d + 0.8, col, false, "cbb792")
			if h < 16:
				o.cyl(x + w * 0.25, 4.7 + h, z + d * 0.2, 1.2, 1.2, 2, 6, "dfe9ea")
			else:
				o.box(x, 4.7 + h, z, w * 0.4, 3.4, d * 0.4, "e8d3ab")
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
	for q in range(-4, 5):
		o.box(x + q * 9, 0.12, b + 64, 0.25, 0.03, 8, "ffffff")
	var sg := Vector3(x, 11.6, b + 47)
	match p["ty"]:
		"fuel":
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
		"home":
			o.box(x - 14, 0, b + 34, 28, 8, 24, "f0e2c8", true, "c4625a")
			o.box(x - 14, 8, b + 36, 18, 5, 16, "e8d3ab", true, "c4625a")
			o.box(x + 16, 0, b + 34, 28, 6, 24, "d9b98a", false, "c4625a")
			for s in [9.0, 23.0]:
				o.box(x + s, 0, b + 46.1, 11, 4.4, 0.3, "0c8f92")
				for q in 4:
					o.box(x + s, 0.9 + q, b + 46.3, 10.4, 0.12, 0.1, "e2f6f1")
			add_col(i, j, x - 30, b + 21.5, x + 30, b + 46.5)
			sg = Vector3(x, 17, b + 47)
		"auction":
			o.box(x, 0, b + 34, 78, 14, 34, "ffffff", false, "a02617")
			for q in range(-3, 4):
				o.box(x + q * 11, 0, b + 51.5, 4, 14, 1, "e8432e")
			var top := Vector3(x, 24, b + 34)
			var r: Color = Color("e8432e")
			var c1 := Vector3(x - 41, 14, b + 53)
			var c2 := Vector3(x + 41, 14, b + 53)
			var c3 := Vector3(x + 41, 14, b + 15)
			var c4 := Vector3(x - 41, 14, b + 15)
			o.tri(c1, c2, top, r)
			o.tri(c2, c3, top, r)
			o.tri(c3, c4, top, r)
			o.tri(c4, c1, top, r)
			for q in range(-4, 5):
				o.box(x + q * 11, 0, b + 124, 0.2, 7, 0.2, "dfe9ea")
				o.box(x + q * 11 + 1, 5.6, b + 124, 1.9, 1.3, 0.08, SHOP[(q + 4) % 5])
			add_col(i, j, x - 39, b + 16, x + 39, b + 52)
			sg = Vector3(x, 16, b + 54)
		"show":
			o.box(x, 0, b + 32, 72, 2, 32, "dfe9ea")
			o.box(x, 2, b + 32, 71, 7, 31, "4fa6b8")
			for q in range(-6, 7):
				o.box(x + q * 5.9, 2, b + 47.6, 0.35, 7, 0.35, "ffffff")
			o.box(x, 9, b + 32, 76, 1.6, 36, "ffffff", false, hex)
			add_col(i, j, x - 37, b + 15, x + 37, b + 49)
			sg = Vector3(x, 14, b + 50.5)
		"wash":
			o.box(x - 16, 0, b + 30, 30, 7, 22, "e2f6f1", false, hex)
			for q in 4:
				var z: float = b + 56 + q * 8
				var g: String = "1391b8" if q % 2 == 1 else "ffc93c"
				for s in [-4.6, 4.6]:
					o.box(x + s, 0, z, 1.2, 5.6, 1.2, g)
					add_col(i, j, x + s - 1, z - 1, x + s + 1, z + 1)
				o.box(x, 5.6, z, 10.4, 1, 1.2, g)
				for s in [-3.7, 3.7]:
					o.cyl(x + s, 0.1, z, 0.6, 0.6, 3.6, 8, "e8432e")
			add_col(i, j, x - 31, b + 19, x - 1, b + 41)
			sg = Vector3(x - 16, 11.4, b + 41.6)
		"food":
			o.box(x, 0, b + 32, 50, 7, 26, "f0e2c8", false, hex)
			for q in range(-2, 3):
				o.box(x + q * 10, 0.8, b + 45.1, 7, 4.2, 0.2, "2e6b7c")
			o.box(x, 5.4, b + 47, 52, 0.4, 5, hex)
			for q in [-22.0, -11.0, 11.0, 22.0]:
				o.cyl(x + q, 0.1, b + 56, 0.2, 0.2, 2.6, 6, "8a5430")
				o.cyl(x + q, 0.1, b + 56, 1.5, 1.5, 0.9, 10, "ffffff")
				o.cyl(x + q, 2.6, b + 56, 2.8, 0, 1.1, 8, "e8432e")
				add_col(i, j, x + q - 1.5, b + 54.5, x + q + 1.5, b + 57.5)
			add_col(i, j, x - 25, b + 19, x + 25, b + 45.2)
			sg = Vector3(x, 11, b + 46.5)
		"market":
			o.box(x, 0, b + 32, 58, 7.5, 28, "ffffff", false, hex)
			for q in range(-2, 3):
				o.box(x + q * 11, 0.4, b + 46.1, 9, 4.6, 0.2, "4fa6b8")
			for q in range(-7, 8):
				o.box(x + q * 4, 5.2, b + 48, 4, 0.35, 4.4, hex if q % 2 == 0 else "ffffff")
			for q in 5:
				o.box(x + 34 + q * 1.3, 0.3, b + 50, 0.9, 0.8, 1.6, "9fb2b8")
			add_col(i, j, x - 29, b + 18, x + 29, b + 46.4)
			sg = Vector3(x, 11.6, b + 47)
		"clothes":
			o.box(x, 0, b + 32, 54, 8, 28, "f0e2c8", false, hex)
			o.box(x, 0.5, b + 46.1, 44, 5, 0.2, "8fd0dc")
			for q in range(-2, 3):
				# مانيكان بالواجهة
				o.box(x + q * 9, 0.5, b + 46.6, 1.1, 0.5, 0.7, "ffffff")
				o.box(x + q * 9, 1.0, b + 46.6, 0.7, 1.3, 0.35, "2c3a42")
				o.box(x + q * 9, 2.3, b + 46.6, 0.95, 1.2, 0.45, SHOP[q + 2])
				o.dome(x + q * 9, 3.85, b + 46.6, 0.33, 8, 5, "f4f1e8", true)
			o.box(x, 5.7, b + 48, 56, 0.4, 5, hex)
			add_col(i, j, x - 27, b + 18, x + 27, b + 47.4)
			sg = Vector3(x, 11.8, b + 47)
		_:
			var pa: bool = p["ty"] == "paint"
			o.box(x, 0, b + 32, 62, 8, 28, "f0e2c8" if pa else "8fa3a8", false, hex)
			for q in range(-1, 2):
				o.box(x + q * 19, 0, b + 46.2, 14, 5.6, 0.3, "1c2a30")
				o.box(x + q * 19, 5.4, b + 46.5, 14.6, 0.7, 0.6, SHOP[q + 1] if pa else "ffc93c")
			for q in 5:
				if pa:
					o.cyl(x - 29 + q * 1.9, 0, b + 50, 0.7, 0.7, 1.6, 8, SHOP[q])
				else:
					o.cyl(x + 34, q * 0.46, b + 48, 0.75, 0.75, 0.45, 10, "1b2529")
			add_col(i, j, x - 31, b + 18, x + 31, b + 46.8)
			sg = Vector3(x, 11.8, b + 47)
	_board(p["n"], hex, sg)
	# حلقة الدخول
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 4.6
	cm.bottom_radius = 4.6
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
	ring.mesh = cm
	ring.position = Vector3(x, 0.8, p["z"])
	root.add_child(ring)
	marks.append(ring)


func map_image() -> ImageTexture:
	var img := Image.create_empty(int(WX / 2.0), int(WZ / 2.0), false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for i in NX:
		for j in NZ:
			var k: int = i * 100 + j
			var p: Dictionary = place_at(i, j)
			if i == RI:
				var q: Rect2 = cols[k][0]
				img.fill_rect(Rect2i(int(q.position.x / 2), int(q.position.y / 2), int(q.size.x / 2), int(q.size.y / 2)), Color("35b3bd"))
				continue
			var col := Color("cfe3da")
			if not p.is_empty():
				col = Color(p["c"])
			elif parks.has(k):
				col = Color("94c97a")
			img.fill_rect(Rect2i(i * 70 + 5, j * 70 + 5, 60, 60), col)
			if p.is_empty() and cols.has(k):
				for q in cols[k]:
					img.fill_rect(Rect2i(int(q.position.x / 2), int(q.position.y / 2), int(q.size.x / 2), int(q.size.y / 2)), Color("a9cbbf"))
	return ImageTexture.create_from_image(img)
