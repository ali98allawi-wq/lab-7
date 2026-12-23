extends RefCounted
# يجمع المثلثات بمجسم واحد حتى يبقى الرسم خفيف

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()

const PLAIN := Vector2(0.02, 0.02)
const GLOW := Vector2(-0.6, -0.6)


func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, ua: Vector2 = PLAIN, ub: Vector2 = PLAIN, ud: Vector2 = PLAIN) -> void:
	var nor: Vector3 = (b - a).cross(d - a).normalized()
	v.append(a)
	v.append(d)
	v.append(b)
	u.append(ua)
	u.append(ud)
	u.append(ub)
	for i in 3:
		n.append(nor)
		c.append(col)


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, w: float = 0.0, h: float = 0.0) -> void:
	if w > 0.0:
		tri(a, b, d, col, Vector2(0, h), Vector2(w, h), Vector2(w, 0))
		tri(a, d, e, col, Vector2(0, h), Vector2(w, 0), Vector2(0, 0))
	else:
		tri(a, b, d, col)
		tri(a, d, e, col)


func quad_uv(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, uv: Vector2) -> void:
	tri(a, b, d, col, uv, uv, uv)
	tri(a, d, e, col, uv, uv, uv)


# x,z المركز و y القاعدة. win = شبابيك
func box(x: float, y: float, z: float, w: float, h: float, d: float, hex: String, win: bool = false, top: String = "") -> void:
	var col: Color = Color(hex)
	var tcol: Color = col if top == "" else Color(top)
	var a: float = x - w / 2.0
	var b: float = x + w / 2.0
	var e: float = z - d / 2.0
	var f: float = z + d / 2.0
	var t: float = y + h
	var k: float = maxf(1.0, roundf(w / 5.0)) if win else 0.0
	var m: float = maxf(1.0, roundf(d / 5.0)) if win else 0.0
	var r: float = maxf(1.0, roundf(h / 4.0)) if win else 0.0
	quad(Vector3(a, y, f), Vector3(b, y, f), Vector3(b, t, f), Vector3(a, t, f), col, k, r)
	quad(Vector3(b, y, e), Vector3(a, y, e), Vector3(a, t, e), Vector3(b, t, e), col, k, r)
	quad(Vector3(b, y, f), Vector3(b, y, e), Vector3(b, t, e), Vector3(b, t, f), col, m, r)
	quad(Vector3(a, y, e), Vector3(a, y, f), Vector3(a, t, f), Vector3(a, t, e), col, m, r)
	quad(Vector3(a, t, f), Vector3(b, t, f), Vector3(b, t, e), Vector3(a, t, e), tcol)


# اسطوانة أو مخروط: rb نصف القطر تحت و rt فوق
func cyl(x: float, y: float, z: float, rb: float, rt: float, h: float, seg: int, hex: String) -> void:
	var col: Color = Color(hex)
	for i in seg:
		var a: float = TAU * i / seg
		var b: float = TAU * (i + 1) / seg
		var p0 := Vector3(x + sin(a) * rb, y, z + cos(a) * rb)
		var p1 := Vector3(x + sin(b) * rb, y, z + cos(b) * rb)
		var q0 := Vector3(x + sin(a) * rt, y + h, z + cos(a) * rt)
		var q1 := Vector3(x + sin(b) * rt, y + h, z + cos(b) * rt)
		tri(p0, p1, q1, col)
		if rt > 0.0:
			tri(p0, q1, q0, col)
			tri(q0, q1, Vector3(x, y + h, z), col)


func dome(x: float, y: float, z: float, r: float, seg: int, rings: int, hex: String, full: bool = false) -> void:
	var col: Color = Color(hex)
	var span: float = PI if full else PI / 2.0
	for k in rings:
		var t0: float = span * k / rings
		var t1: float = span * (k + 1) / rings
		for i in seg:
			var a: float = TAU * i / seg
			var b: float = TAU * (i + 1) / seg
			var p0 := Vector3(x + sin(a) * sin(t0) * r, y + cos(t0) * r, z + cos(a) * sin(t0) * r)
			var p1 := Vector3(x + sin(b) * sin(t0) * r, y + cos(t0) * r, z + cos(b) * sin(t0) * r)
			var q0 := Vector3(x + sin(a) * sin(t1) * r, y + cos(t1) * r, z + cos(a) * sin(t1) * r)
			var q1 := Vector3(x + sin(b) * sin(t1) * r, y + cos(t1) * r, z + cos(b) * sin(t1) * r)
			tri(q0, q1, p1, col)
			if k > 0:
				tri(q0, p1, p0, col)


# عمود مائل من نقطة لنقطة
func bar(a: Vector3, b: Vector3, th: float, hex: String) -> void:
	var col: Color = Color(hex)
	var d: Vector3 = (b - a).normalized()
	var s: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * th / 2.0
	var t: Vector3 = d.cross(s).normalized() * th / 2.0
	var k: Array[Vector3] = [s + t, s - t, -s - t, -s + t]
	for i in 4:
		var p: Vector3 = k[i]
		var q: Vector3 = k[(i + 1) % 4]
		quad(a + p, a + q, b + q, b + p, col)


# طوق عمودي يواجه z (سكان السيارة)
func ring(o: Vector3, r: float, th: float, hex: String) -> void:
	for i in 10:
		var a: float = TAU * i / 10.0
		var b: float = TAU * (i + 1) / 10.0
		bar(o + Vector3(cos(a) * r, sin(a) * r, 0), o + Vector3(cos(b) * r, sin(b) * r, 0), th, hex)


# عجلة بعرض وشكل رنگ. rim: 0 عادي، 1 نجمة، 2 ذهبي، 3 أسود رياضي، 4 قرص
func rim_wheel(r: float, w: float, rim: int, lug: bool) -> void:
	var dark: Color = Color("1b2529")
	var hub: Color = Color(["39464b", "39464b", "2b2417", "7d1d14", "eef4f5"][rim])
	var met: Color = Color(["d6e2e4", "f1f6f7", "d9a520", "20292e", "b9c6ca"][rim])
	var cnt: int = 20
	for i in cnt:
		var a: float = TAU * i / cnt
		var b: float = TAU * (i + 1) / cnt
		var rr: float = r * 0.93 if (lug and i % 2 == 1) else r
		var ca := Vector2(cos(a), sin(a))
		var cb := Vector2(cos(b), sin(b))
		quad(Vector3(-w / 2, ca.x * rr, ca.y * rr), Vector3(w / 2, ca.x * rr, ca.y * rr), Vector3(w / 2, cb.x * rr, cb.y * rr), Vector3(-w / 2, cb.x * rr, cb.y * rr), dark)
		for s in [-1.0, 1.0]:
			var x: float = s * w / 2.0
			tri(Vector3(x, 0, 0), Vector3(x, ca.x * rr, ca.y * rr), Vector3(x, cb.x * rr, cb.y * rr), dark)
			var x2: float = x + s * 0.008
			tri(Vector3(x2, 0, 0), Vector3(x2, ca.x * r * 0.66, ca.y * r * 0.66), Vector3(x2, cb.x * r * 0.66, cb.y * r * 0.66), hub)
			var x3: float = x + s * 0.016
			quad(Vector3(x3, ca.x * r * 0.6, ca.y * r * 0.6), Vector3(x3, ca.x * r * 0.68, ca.y * r * 0.68), Vector3(x3, cb.x * r * 0.68, cb.y * r * 0.68), Vector3(x3, cb.x * r * 0.6, cb.y * r * 0.6), met)
	var spokes: int = [6, 5, 10, 5, 3][rim]
	var half: float = [0.26, 0.3, 0.13, 0.2, 0.08][rim]
	for i in spokes:
		var a: float = TAU * i / spokes
		for s in [-1.0, 1.0]:
			var x: float = s * (w / 2.0 + 0.02)
			tri(Vector3(x, cos(a + PI) * r * 0.08, sin(a + PI) * r * 0.08), Vector3(x, cos(a - half) * r * 0.62, sin(a - half) * r * 0.62), Vector3(x, cos(a + half) * r * 0.62, sin(a + half) * r * 0.62), met)


# عجلة: اسطوانة محورها x
func wheel(x: float, y: float, z: float, r: float) -> void:
	var dark: Color = Color("1b2529")
	var rim: Color = Color("d6e2e4")
	for i in 12:
		var a: float = TAU * i / 12.0
		var b: float = TAU * (i + 1) / 12.0
		var ca := Vector2(cos(a), sin(a))
		var cb := Vector2(cos(b), sin(b))
		quad(Vector3(x - 0.13, y + ca.x * r, z + ca.y * r), Vector3(x + 0.13, y + ca.x * r, z + ca.y * r), Vector3(x + 0.13, y + cb.x * r, z + cb.y * r), Vector3(x - 0.13, y + cb.x * r, z + cb.y * r), dark)
		for s in [-1.0, 1.0]:
			var o := Vector3(x + s * 0.13, y, z)
			tri(o, o + Vector3(0, ca.x * r, ca.y * r), o + Vector3(0, cb.x * r, cb.y * r), dark)
			var o2 := Vector3(x + s * 0.145, y, z)
			var q: float = r * 0.6 if i % 2 == 0 else r * 0.42
			tri(o2, o2 + Vector3(0, ca.x * q, ca.y * q), o2 + Vector3(0, cb.x * q, cb.y * q), rim)


func mesh(mat: Material) -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat)
	return m
