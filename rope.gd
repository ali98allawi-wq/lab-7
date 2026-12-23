extends MeshInstance3D
# حبل أو صوندة بفيزياء: نقاط مربوطة ببعضها، بيها وزن، تتمدد على الگاع وتلف حول السيارة

const G := 9.8
const SIDES := 6

const ROPE_SHADER := "
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_back;
uniform vec3 tone : source_color = vec3(0.8, 0.7, 0.5);
uniform float weave = 1.0;
uniform float shine = 0.2;
void fragment() {
	float a = UV.y * 6.2831853;
	vec3 c = tone;
	if (weave > 0.5) {
		// جدايل ملفوفة
		float s = fract(UV.x * 9.0 + UV.y * 2.0);
		float d = abs(s - 0.5) * 2.0;
		c *= mix(1.08, 0.45, smoothstep(0.55, 1.0, d));
		c *= 0.92 + 0.08 * sin(UV.x * 170.0 + a * 3.0);
	} else {
		// مطاط: حزوز خفيفة وخط فاتح على طوله
		c *= mix(1.0, 0.80, smoothstep(0.35, 0.5, abs(fract(UV.x * 14.0) - 0.5)));
		c = mix(c, c * 1.5 + 0.06, 1.0 - smoothstep(0.03, 0.06, abs(UV.y - 0.25)));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0 - shine;
	SPECULAR = 0.2 + shine * 0.5;
}
"

static var sh: Shader

var n: int = 24
var rad: float = 0.03
var pts: PackedVector3Array = PackedVector3Array()
var old: PackedVector3Array = PackedVector3Array()
var arr: ArrayMesh
var idx: PackedInt32Array = PackedInt32Array()
var acc: float = 0.0
var length: float = 4.0
var floor_y: float = 0.02
# مستطيلات ما يدخل بيها الحبل: [x, z, اتجاه, نص الطول, نص العرض]
var boxes: Array = []


func setup(count: int, radius: float, col: Color, weave: bool) -> void:
	n = count
	rad = radius
	if sh == null:
		sh = Shader.new()
		sh.code = ROPE_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tone", col)
	m.set_shader_parameter("weave", 1.0 if weave else 0.0)
	m.set_shader_parameter("shine", 0.1 if weave else 0.55)
	material_override = m
	arr = ArrayMesh.new()
	mesh = arr
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 40.0
	var rings: int = (n - 1) * 2 + 1
	for i in rings - 1:
		for k in SIDES:
			var a: int = i * (SIDES + 1) + k
			var b: int = a + SIDES + 1
			idx.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))


func tone(col: Color) -> void:
	material_override.set_shader_parameter("tone", col)


# يبدي ممدود على طريق معيّن
func lay(way: Array) -> void:
	pts = PackedVector3Array()
	var sum: float = 0.0
	for i in way.size() - 1:
		sum += way[i].distance_to(way[i + 1])
	var seg: int = 0
	var done: float = 0.0
	for i in n:
		var at: float = sum * i / (n - 1)
		while seg < way.size() - 2 and at > done + way[seg].distance_to(way[seg + 1]):
			done += way[seg].distance_to(way[seg + 1])
			seg += 1
		var l: float = maxf(way[seg].distance_to(way[seg + 1]), 0.001)
		pts.append(way[seg].lerp(way[seg + 1], clampf((at - done) / l, 0.0, 1.0)))
	old = pts.duplicate()
	length = maxf(sum, 0.2)


func reset() -> void:
	pts = PackedVector3Array()
	visible = false


func pull(a: Vector3, b: Vector3, dt: float) -> void:
	if pts.size() != n or pts[0].distance_to(a) > 8.0 or pts[n - 1].distance_to(b) > 8.0:
		lay([a, b])
	visible = true
	acc = minf(acc + dt, 0.05)
	while acc >= 0.0166:
		acc -= 0.0166
		_tick(a, b, 0.0166)
	pts[0] = a
	pts[n - 1] = b
	_draw_tube()


func _tick(a: Vector3, b: Vector3, dt: float) -> void:
	var fall: float = G * dt * dt
	for i in range(1, n - 1):
		var p: Vector3 = pts[i]
		var d: Vector3 = (p - old[i]).limit_length(0.5)
		# النازل على الگاع يحك ويوگف
		var low: bool = p.y < floor_y + rad + 0.012
		d *= 0.55 if low else 0.985
		old[i] = p
		pts[i] = p + d - Vector3(0.0, fall, 0.0)
	var s: float = length / (n - 1)
	for r in 14:
		pts[0] = a
		pts[n - 1] = b
		for i in n - 1:
			var e: Vector3 = pts[i + 1] - pts[i]
			var l: float = e.length()
			if l < 0.0001:
				continue
			# الحبل ينشد بس ما يندفع: القصير يرتخي
			if l < s:
				if l > s * 0.6:
					continue
				e *= (l - s * 0.6) / l * 0.25
			else:
				e *= (l - s) / l * 0.5
			if i == 0:
				pts[1] -= e * 2.0
			elif i == n - 2:
				pts[i] += e * 2.0
			else:
				pts[i] += e
				pts[i + 1] -= e
	for i in range(1, n - 1):
		if pts[i].y < floor_y + rad:
			pts[i].y = floor_y + rad
		for q in boxes:
			_out(i, q)


# نقطة دخلت بالسيارة تطلع لأقرب جهة
func _out(i: int, q: Array) -> void:
	var p: Vector3 = pts[i]
	var h: float = q[2]
	var dx: float = p.x - float(q[0])
	var dz: float = p.z - float(q[1])
	var x: float = dx * cos(h) - dz * sin(h)
	var z: float = dx * sin(h) + dz * cos(h)
	var px: float = float(q[4]) + rad - absf(x)
	var pz: float = float(q[3]) + rad - absf(z)
	if px <= 0.0 or pz <= 0.0:
		return
	if px < pz:
		x += px * (1.0 if x >= 0.0 else -1.0)
	else:
		z += pz * (1.0 if z >= 0.0 else -1.0)
	pts[i] = Vector3(float(q[0]) + x * cos(h) + z * sin(h), p.y, float(q[1]) - x * sin(h) + z * cos(h))


func _draw_tube() -> void:
	var rings: int = (n - 1) * 2 + 1
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedVector3Array()
	c.resize(rings)
	for i in n - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p3: Vector3 = pts[mini(i + 2, n - 1)]
		c[i * 2] = pts[i]
		c[i * 2 + 1] = (pts[i] + pts[i + 1]) * 0.5625 - (p0 + p3) * 0.0625
	c[rings - 1] = pts[n - 1]
	var up := Vector3(0.31, 0.9, 0.29).normalized()
	var far: float = 0.0
	for i in rings:
		var t: Vector3 = c[mini(i + 1, rings - 1)] - c[maxi(i - 1, 0)]
		t = t.normalized() if t.length_squared() > 0.0000001 else Vector3.FORWARD
		var x: Vector3 = up - t * up.dot(t)
		x = x.normalized() if x.length_squared() > 0.0001 else t.cross(Vector3.RIGHT).normalized()
		up = x
		var y: Vector3 = t.cross(x)
		if i > 0:
			far += c[i].distance_to(c[i - 1])
		for k in SIDES + 1:
			var a: float = TAU * k / SIDES
			var o: Vector3 = x * cos(a) + y * sin(a)
			v.append(c[i] + o * rad)
			nn.append(o)
			uv.append(Vector2(far, float(k) / SIDES))
	var l: Array = []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = nn
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = idx
	arr.clear_surfaces()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
