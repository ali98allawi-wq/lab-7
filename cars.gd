extends RefCounted
# السيارات الست والأشخاص

const Buf = preload("res://meshbuf.gd")
const SC := 0.0148
const COLORS := ["e8432e", "1f7fd1", "ffb11f", "1fa56b", "8a4fd0", "f4f1e8", "2c3a42"]
const KINDS := ["hatch", "sedan", "pickup", "suv", "classic", "sport"]
const DATA := {
	"hatch": {"n": "نخلة", "t": "صغيرة", "v": 7, "mx": 115.0, "w": [82, 226, 23], "lo": [30, 108, 30, 84, 44, 76, 84, 68, 262, 64, 276, 78, 276, 108], "ca": [86, 68, 130, 33, 224, 33, 260, 65]},
	"sedan": {"n": "الرافد", "t": "صالون", "v": 12, "mx": 135.0, "w": [70, 248, 23], "lo": [14, 110, 14, 86, 28, 78, 78, 70, 248, 68, 292, 74, 306, 86, 304, 110], "ca": [80, 70, 124, 40, 204, 40, 246, 69]},
	"pickup": {"n": "جبّار", "t": "بيك أب", "v": 16, "mx": 125.0, "w": [66, 250, 27], "lo": [12, 108, 14, 80, 30, 72, 82, 66, 304, 66, 306, 108], "ca": [84, 66, 110, 30, 182, 30, 184, 66]},
	"suv": {"n": "صحراء", "t": "دفع رباعي", "v": 24, "mx": 145.0, "w": [68, 250, 28], "lo": [12, 108, 14, 78, 32, 68, 80, 62, 302, 62, 306, 108], "ca": [82, 62, 112, 25, 286, 25, 300, 62]},
	"classic": {"n": "تحفة", "t": "كلاسيك", "v": 32, "mx": 130.0, "w": [70, 240, 23], "lo": [12, 106, 12, 82, 26, 76, 96, 70, 270, 66, 308, 54, 302, 84, 308, 106], "ca": [98, 70, 130, 42, 196, 42, 222, 68]},
	"sport": {"n": "شهاب", "t": "رياضية", "v": 42, "mx": 195.0, "w": [70, 250, 25], "lo": [10, 108, 14, 92, 40, 82, 98, 74, 250, 68, 298, 70, 308, 84, 306, 108], "ca": [100, 74, 150, 48, 196, 48, 248, 69]},
}

var mat: Material
var shadow_mat: StandardMaterial3D
var cache: Dictionary = {}


func _init(m: Material) -> void:
	mat = m
	shadow_mat = StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.albedo_color = Color(0.02, 0.12, 0.15, 0.4)
	shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


func zz(x: float) -> float:
	return (160.0 - x) * SC


func yy(y: float) -> float:
	return (138.0 - y) * SC


func _wid(y: float, lo: float, hi: float, w1: float, w2: float) -> float:
	return (w1 + (w2 - w1) * (y - lo) / maxf(hi - lo, 0.001)) / 2.0


func prism(o: Buf, pts: Array, w1: float, w2: float, hex: String) -> void:
	var col: Color = Color(hex)
	var q: Array[Vector2] = []
	var lo: float = 1e9
	var hi: float = -1e9
	var mid: float = 0.0
	var cnt: int = pts.size() / 2
	for i in cnt:
		var p := Vector2(zz(pts[i * 2]), yy(pts[i * 2 + 1]))
		q.append(p)
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
		mid += p.x / cnt
	for i in cnt:
		var a: Vector2 = q[i]
		var b: Vector2 = q[(i + 1) % cnt]
		var wa: float = _wid(a.y, lo, hi, w1, w2)
		var wb: float = _wid(b.y, lo, hi, w1, w2)
		o.quad(Vector3(-wa, a.y, a.x), Vector3(-wb, b.y, b.x), Vector3(wb, b.y, b.x), Vector3(wa, a.y, a.x), col)
		var my: float = (lo + hi) / 2.0
		var mw: float = _wid(my, lo, hi, w1, w2)
		for s in [-1.0, 1.0]:
			o.tri(Vector3(s * mw, my, mid), Vector3(s * wa, a.y, a.x), Vector3(s * wb, b.y, b.x), col)


# الهيكل السفلي بدون المقصورة
func _lower(o: Buf, kind: String, hex: String, w: float) -> void:
	var lo: Array = DATA[kind]["lo"]
	var last: float = lo[lo.size() - 2]
	var first: float = lo[0]
	var dark: String = Color(hex).darkened(0.38).to_html(false)
	prism(o, lo, w, w * 0.97, hex)
	o.box(0, 0.3, zz((first + last) / 2.0), w + 0.05, 0.2, (last - first - 8.0) * SC, dark)
	if kind == "pickup":
		o.box(0, yy(66), zz(246), w - 0.35, 0.03, 1.55, "26363c")
		for s in [-1.0, 1.0]:
			o.box(s * (w / 2.0 - 0.08), yy(66), zz(246), 0.14, 0.22, 1.65, hex)
	var f: float = zz(lo[2])
	var b: float = zz(last)
	for s in [-1.0, 1.0]:
		o.box(s * w * 0.35, yy(92), f - 0.02, 0.4, 0.17, 0.12, "fff6c9")
		o.box(s * w * 0.36, yy(92), b + 0.02, 0.36, 0.17, 0.1, "ff3b30")
	o.box(0, yy(108), f + 0.03, w * 0.94, 0.16, 0.16, "dfe9ea")
	o.box(0, yy(108), b - 0.03, w * 0.94, 0.16, 0.16, "dfe9ea")
	o.box(0, yy(98), b - 0.05, 0.5, 0.14, 0.05, "ffffff")


func body(kind: String, hex: String, with_wheels: bool) -> ArrayMesh:
	var key: String = kind + hex + str(with_wheels)
	if cache.has(key):
		return cache[key]
	var d: Dictionary = DATA[kind]
	var o := Buf.new()
	var w: float = 2.02 if (kind == "suv" or kind == "pickup") else 1.86
	var ca: Array = d["ca"]
	_lower(o, kind, hex, w)
	prism(o, ca, w * 0.93, w * 0.76, "2e6b7c")
	var mid: float = (ca[2] + ca[4]) / 2.0
	o.box(0, yy(ca[3]) - 0.02, zz(mid), w * 0.78, 0.09, (ca[4] - ca[2] + 6.0) * SC, hex)
	o.box(0, yy(ca[7]) - 0.05, zz(mid + 4.0), w * 0.9, yy(ca[3]) - yy(ca[7]) + 0.05, 0.11, hex)
	if kind == "sport":
		o.box(0, yy(50), zz(290), w * 0.9, 0.07, 0.42, "0b2f38")
		for s in [-0.6, 0.6]:
			o.box(s, yy(70), zz(288), 0.08, 0.3, 0.1, "0b2f38")
	elif kind == "suv":
		for s in [-1.0, 1.0]:
			o.box(s * 0.68, yy(22), zz(200), 0.06, 0.09, 2.1, "26363c")
	if with_wheels:
		var r: float = d["w"][2] * SC
		for k in 2:
			for s in [-1.0, 1.0]:
				o.wheel(s * (w / 2.0 - 0.08), r, zz(d["w"][k]), r)
	var m: ArrayMesh = o.mesh(mat)
	cache[key] = m
	return m


# سيارة كاملة. still = للزحام (عجلاتها ثابتة)
func make(kind: String, hex: String, still: bool) -> Node3D:
	var g := Node3D.new()
	var bm := MeshInstance3D.new()
	bm.mesh = body(kind, hex, still)
	g.add_child(bm)
	var wheels: Array = []
	var d: Dictionary = DATA[kind]
	var r: float = d["w"][2] * SC
	var w: float = 2.02 if (kind == "suv" or kind == "pickup") else 1.86
	if not still:
		var o := Buf.new()
		o.wheel(0, 0, 0, r)
		var wm: ArrayMesh = o.mesh(mat)
		for k in 2:
			for s in [-1.0, 1.0]:
				var piv := Node3D.new()
				piv.position = Vector3(s * (w / 2.0 - 0.08), r, zz(d["w"][k]))
				var mi := MeshInstance3D.new()
				mi.mesh = wm
				piv.add_child(mi)
				g.add_child(piv)
				wheels.append([piv, mi])
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w + 0.4, 4.7)
	pm.material = shadow_mat
	sh.mesh = pm
	sh.position.y = 0.21
	g.add_child(sh)
	g.set_meta("wheels", wheels)
	g.set_meta("r", r)
	return g


# الراس مع الشعر أو الحجاب. s = الحجم
func _head(t: Buf, look: Dictionary, c: Vector3, s: float) -> void:
	var skin: String = look["skin"]
	var hc: String = look["hc"]
	var x: float = c.x
	var y: float = c.y
	var z: float = c.z
	t.dome(x, y, z, 0.2 * s, 10, 7, skin, true)
	for e in [-0.075, 0.075]:
		t.box(x + e * s, y, z + 0.185 * s, 0.035 * s, 0.045 * s, 0.03 * s, "15191c")
	match look["style"]:
		"long":
			t.dome(x, y + 0.02 * s, z - 0.03 * s, 0.225 * s, 10, 4, hc)
			t.box(x, y - 0.38 * s, z - 0.15 * s, 0.38 * s, 0.44 * s, 0.13 * s, hc)
		"hijab":
			t.dome(x, y + 0.01 * s, z - 0.045 * s, 0.235 * s, 10, 7, hc, true)
			t.box(x, y - 0.3 * s, z, 0.36 * s, 0.16 * s, 0.32 * s, hc)
		"cap":
			t.dome(x, y + 0.04 * s, z - 0.01 * s, 0.218 * s, 10, 3, hc)
			t.box(x, y + 0.05 * s, z + 0.24 * s, 0.28 * s, 0.03 * s, 0.2 * s, hc)
		"shemagh":
			t.dome(x, y + 0.03 * s, z - 0.02 * s, 0.225 * s, 10, 4, hc)
			t.box(x, y - 0.36 * s, z - 0.16 * s, 0.42 * s, 0.42 * s, 0.1 * s, hc)
			for e in [-0.2, 0.2]:
				t.box(x + e * s, y - 0.3 * s, z - 0.04 * s, 0.06 * s, 0.36 * s, 0.2 * s, hc)
			t.cyl(x, y + 0.11 * s, z - 0.02 * s, 0.215 * s, 0.205 * s, 0.04 * s, 10, "15191c")
		_:
			t.dome(x, y + 0.02 * s, z - 0.03 * s, 0.222 * s, 10, 3, hc)
			t.box(x, y - 0.1 * s, z - 0.13 * s, 0.3 * s, 0.16 * s, 0.1 * s, hc)


const UP := [0.0, -0.09, 0.2, 0.42]
const WHEEL_K := [1.0, 1.0, 1.22, 1.8]
const OUT := [0.0, 0.0, 0.08, 0.36]
const WHEEL_W := [0.26, 0.28, 0.32, 0.52]
const DECK := {"hatch": 64.0, "sedan": 74.0, "pickup": 66.0, "suv": 62.0, "classic": 56.0, "sport": 70.0}
const NEON := ["", "2aa8ff", "ff3b30", "35e06f", "b04dff", "ffffff"]

var glass: Array = []


func _glass(tint: int) -> StandardMaterial3D:
	if glass.is_empty():
		for c in [Color(0.62, 0.86, 0.92, 0.22), Color(0.2, 0.32, 0.36, 0.45), Color(0.08, 0.13, 0.15, 0.72), Color(0.02, 0.03, 0.04, 0.96)]:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.2
			glass.append(m)
	return glass[clampi(tint, 0, 3)]


# لون البدي حسب الصبغ والنظافة
func tone(c: Dictionary) -> String:
	var col := Color(c["c"])
	var p: float = c["p"]
	var d: float = c["d"]
	if p < 0.5:
		col = col.lerp(Color("8a6a52"), 0.4 * (1.0 - p * 2.0))
	if d < 0.5:
		col = col.lerp(Color("a87b48"), 0.45 * (1.0 - d * 2.0))
	return col.to_html(false)


# سيارة اللاعب بكل تعديلاتها، من جوّه وبرّه
func make_player(c: Dictionary, look: Dictionary) -> Node3D:
	var kind: String = c["k"]
	var hex: String = tone(c)
	var mods: Dictionary = c["m"]
	var h: int = clampi(int(mods["h"]), 0, 3)
	var opened: bool = int(mods["o"]) == 1
	var d: Dictionary = DATA[kind]
	var w: float = 2.02 if (kind == "suv" or kind == "pickup") else 1.86
	var lo: Array = d["lo"]
	var ca: Array = d["ca"]
	var r0: float = d["w"][2] * SC
	var r: float = r0 * WHEEL_K[h]
	var g := Node3D.new()
	var hull := Node3D.new()
	hull.position.y = UP[h] + r - r0
	g.add_child(hull)
	var o := Buf.new()
	_lower(o, kind, hex, w)
	# المقصورة
	var belt: float = maxf(yy(ca[1]), yy(ca[7])) + 0.012
	var roof: float = yy(ca[3])
	var ih: float = roof - belt
	var za: float = zz(ca[0])
	var zt: float = zz(ca[2])
	var zr: float = zz(ca[4])
	var zb: float = zz(ca[6])
	o.box(0, belt, (za + zb) / 2.0, w * 0.84, 0.015, za - zb - 0.12, "1c2a30")
	o.box(0, belt, zt + 0.24, w * 0.78, 0.1, 0.18, "26363c")
	var sz: float = zt - 0.5
	for x in [-0.4, 0.4]:
		o.box(x, belt, sz - 0.24, 0.46, ih * 0.68, 0.1, "7a4a2b")
		o.box(x, belt + ih * 0.68, sz - 0.24, 0.22, ih * 0.16, 0.07, "5f3920")
	if zt - zr > 1.2:
		o.box(0, belt, zr + 0.02, w * 0.68, ih * 0.58, 0.1, "7a4a2b")
	o.ring(Vector3(0.4, belt + ih * 0.3, sz + 0.42), 0.13, 0.03, "15191c")
	var gl := Buf.new()
	var wb: float = w * 0.465
	var wt: float = w * 0.38
	if opened:
		var k: float = 0.8
		var ty: float = belt + ih * k
		var tz: float = lerpf(za, zt, k)
		var tw: float = lerpf(wb, wt, k)
		gl.quad(Vector3(-wb, belt, za), Vector3(wb, belt, za), Vector3(tw, ty, tz), Vector3(-tw, ty, tz), Color.WHITE)
		o.bar(Vector3(-tw, ty, tz), Vector3(tw, ty, tz), 0.06, hex)
		for s in [-1.0, 1.0]:
			o.bar(Vector3(s * wb, belt, za), Vector3(s * tw, ty, tz), 0.06, hex)
		o.box(0, belt, zb + 0.28, w * 0.72, 0.13, 0.36, "20292e")
	else:
		prism(gl, ca, w * 0.93, w * 0.76, "ffffff")
		o.box(0, roof - 0.02, (zt + zr) / 2.0, w * 0.78, 0.09, zt - zr + 0.08, hex)
		for s in [-1.0, 1.0]:
			o.bar(Vector3(s * wb, belt, za), Vector3(s * wt, roof, zt), 0.07, hex)
			o.bar(Vector3(s * wb, belt, zb), Vector3(s * wt, roof, zr), 0.09, hex)
			o.bar(Vector3(s * wb, belt, (zt + zr) / 2.0 - 0.05), Vector3(s * wt, roof, (zt + zr) / 2.0 - 0.05), 0.08, hex)
		if kind == "suv":
			for s in [-1.0, 1.0]:
				o.box(s * 0.68, roof + 0.06, (zt + zr) / 2.0, 0.06, 0.08, 2.1, "26363c")
	# السبويلر
	var sp: int = int(mods["s"])
	var ys: float = yy(DECK[kind])
	var zs: float = zz(lo[lo.size() - 2]) + 0.24
	if (kind == "suv" or kind == "hatch") and not opened:
		ys = roof + 0.06
		zs = zr + 0.02
	if sp == 0 and kind == "sport":
		sp = 2
	if sp == 1:
		o.box(0, ys, zs, w * 0.84, 0.07, 0.2, hex)
		o.box(0, ys + 0.07, zs - 0.07, w * 0.86, 0.05, 0.12, "15191c")
	elif sp == 2:
		for s in [-0.55, 0.55]:
			o.box(s, ys - 0.03, zs, 0.06, 0.34, 0.14, "15191c")
		o.box(0, ys + 0.3, zs - 0.03, w * 0.95, 0.05, 0.36, "15191c")
		for s in [-1.0, 1.0]:
			o.box(s * w * 0.475, ys + 0.22, zs - 0.03, 0.04, 0.2, 0.4, hex)
	var bm := MeshInstance3D.new()
	bm.mesh = o.mesh(mat)
	hull.add_child(bm)
	var gm := MeshInstance3D.new()
	gm.mesh = gl.mesh(_glass(int(mods["t"])))
	hull.add_child(gm)
	# السائق
	var dr := Buf.new()
	var hs: float = minf(0.85, ih * 2.0)
	dr.box(0.4, belt, sz - 0.08, 0.42, ih * 0.26, 0.22, look["shirt"])
	_head(dr, look, Vector3(0.4, belt + ih * 0.54, sz - 0.03), hs)
	for s in [-1.0, 1.0]:
		dr.bar(Vector3(0.4 + s * 0.22, belt + ih * 0.2, sz - 0.05), Vector3(0.4 + s * 0.12, belt + ih * 0.32, sz + 0.4), 0.08, look["shirt"])
	var dm := MeshInstance3D.new()
	dm.mesh = dr.mesh(mat)
	hull.add_child(dm)
	# العجلات
	var wo := Buf.new()
	wo.rim_wheel(r, WHEEL_W[h], clampi(int(mods["r"]), 0, 4), h >= 2)
	var wm: ArrayMesh = wo.mesh(mat)
	var wheels: Array = []
	var ax: float = w / 2.0 - 0.08 + OUT[h]
	for k2 in 2:
		var wz: float = zz(d["w"][k2])
		for s in [-1.0, 1.0]:
			var piv := Node3D.new()
			piv.position = Vector3(s * ax, r, wz)
			var mi := MeshInstance3D.new()
			mi.mesh = wm
			piv.add_child(mi)
			g.add_child(piv)
			wheels.append([piv, mi])
	if h >= 2:
		# محاور ونوابض تبين تحت الهيكل المرفوع
		var f := Buf.new()
		for k3 in 2:
			var fz: float = zz(d["w"][k3])
			f.bar(Vector3(-ax, r, fz), Vector3(ax, r, fz), 0.12, "33505a")
			for s in [-0.5, 0.5]:
				f.bar(Vector3(s, r, fz), Vector3(s * 1.1, hull.position.y + 0.4, fz), 0.09, "e8432e")
		var fm := MeshInstance3D.new()
		fm.mesh = f.mesh(mat)
		g.add_child(fm)
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w + 0.4 + OUT[h] * 1.4, 4.7)
	pm.material = shadow_mat
	sh.mesh = pm
	sh.position.y = 0.21
	g.add_child(sh)
	var ne: int = clampi(int(mods["n"]), 0, 5)
	if ne > 0:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		var gt := GradientTexture2D.new()
		gt.gradient = grad
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var nm := StandardMaterial3D.new()
		nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		nm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		nm.albedo_color = Color(NEON[ne])
		nm.albedo_texture = gt
		var np := PlaneMesh.new()
		np.size = Vector2(w + 2.2, 6.6)
		np.material = nm
		var ni := MeshInstance3D.new()
		ni.mesh = np
		ni.position.y = 0.24
		g.add_child(ni)
	g.set_meta("wheels", wheels)
	g.set_meta("r", r)
	g.set_meta("driver", dm)
	return g


# look: g جنس، shirt، pants، skin، style شكل الراس، hc لونه
func person(look: Dictionary) -> Node3D:
	var g := Node3D.new()
	var t := Buf.new()
	var fem: bool = look["g"] == "f"
	var shirt: String = look["shirt"]
	var pants: String = look["pants"]
	var skin: String = look["skin"]
	var tw: float = 0.42 if fem else 0.5
	t.box(0, 0.86, 0, tw, 0.58, 0.27, shirt)
	t.box(0, 0.78, 0, tw + (0.05 if fem else -0.04), 0.14 if not fem else 0.2, 0.29, shirt if fem else pants)
	t.box(0, 1.42, 0, 0.14, 0.1, 0.14, skin)
	_head(t, look, Vector3(0, 1.66, 0), 1.0)
	var tm := MeshInstance3D.new()
	tm.mesh = t.mesh(mat)
	g.add_child(tm)
	var limbs: Array = []
	var ax: float = tw / 2.0 + 0.08
	for q in [[-0.12, 0.84, 0.8, 0.18, pants, true], [0.12, 0.84, 0.8, 0.18, pants, true], [-ax, 1.42, 0.58, 0.13, shirt, false], [ax, 1.42, 0.58, 0.13, shirt, false]]:
		var o := Buf.new()
		var h: float = q[2]
		var w: float = q[3]
		var foot: bool = q[5]
		o.box(0, -h, 0, w, h, w, q[4])
		if foot:
			o.box(0, -h, 0.05, w + 0.02, 0.12, 0.3, "f4f1e8")
		else:
			o.box(0, -h, 0, w + 0.02, 0.13, w + 0.02, skin)
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh(mat)
		mi.position = Vector3(q[0], q[1], 0)
		g.add_child(mi)
		limbs.append(mi)
	g.set_meta("limbs", limbs)
	return g


static func walk(g: Node3D, t: float, a: float) -> void:
	var limbs: Array = g.get_meta("limbs")
	for i in 4:
		limbs[i].rotation.x = sin(t + (0.0 if (i == 0 or i == 3) else PI)) * a
