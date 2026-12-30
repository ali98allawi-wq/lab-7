extends Node3D
# الحيوانات: طيور تحوم بأسراب، أرانب تطفر بالحديقة وتهرب، وبقر يرعى يم التلال

const FILE := "res://data/animals.bin"
const CODE := "shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
instance uniform float a = 0.0;
instance uniform float b = 0.0;
instance uniform float c = 0.0;
mat2 rot(float r) { return mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))); }
void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (KIND == 0) {
		// جناح: a زاوية الأصل، b انثناء الطرف
		float s = sign(v.x);
		vec2 o = vec2(0.024, 0.128);
		vec2 q = vec2(abs(v.x), v.y) - o;
		float tip = smoothstep(0.03, 0.15, length(q));
		float r = (a + b * tip) * COLOR.r;
		q = rot(r) * q;
		vec2 m = rot(r) * vec2(n.x * s, n.y);
		v.xy = vec2((q.x + o.x) * s, q.y + o.y);
		n.xy = vec2(m.x * s, m.y);
		v.y += c * COLOR.g * 0.05;
	} else if (KIND == 1) {
		// a رجلين ورا، b رجلين گدام، c الراس
		vec2 o = vec2(0.115, -0.05);
		vec2 q = rot(a * COLOR.r) * (v.yz - o) + o;
		v.yz = mix(v.yz, q, COLOR.r);
		o = vec2(0.085, 0.06);
		q = rot(b * COLOR.g) * (v.yz - o) + o;
		v.yz = mix(v.yz, q, COLOR.g);
		o = vec2(0.10, 0.10);
		q = rot(c * COLOR.b) * (v.yz - o) + o;
		v.yz = mix(v.yz, q, COLOR.b);
	} else {
		// رگبة البقرة تنحني على طولها، والذيل يهز
		float r = a * COLOR.r;
		vec2 o = vec2(0.98, 0.52);
		v.yz = rot(r) * (v.yz - o) + o;
		n.yz = rot(r) * n.yz;
		v.y -= 0.13 * a * COLOR.r;
		v.x += b * COLOR.r * 0.10 + sin(c) * COLOR.g * 0.16 * clamp((1.25 - v.y), 0.0, 1.0);
	}
	VERTEX = v;
	NORMAL = n;
}
void fragment() {
	ALBEDO = texture(tex, UV).rgb * 1.12;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
}"
var game: Node = null
var ms: Dictionary = {}
var birds: Array = []
var rabs: Array = []
var cows: Array = []
var hold: bool = false
# الأسراب: وسطها، نصف قطرها، ارتفاعها، عددها. مكانها يمشي ويه الساعة المشتركة
const FLOCKS := [[-49.0, 86.0, 26.0, 13.0, 5], [36.0, 430.0, 38.0, 11.0, 5], [-169.0, 131.0, 22.0, 21.0, 4], [170.0, 250.0, 30.0, 17.0, 4], [-350.0, 90.0, 28.0, 14.0, 4], [420.0, 60.0, 30.0, 18.0, 4]]
const PARK := Vector3(-49.1, 0.15, 86.2)


func setup() -> void:
	var f: PackedByteArray = FileAccess.get_file_as_bytes(FILE)
	if f.size() < 8:
		return
	var n: int = f.decode_u32(0)
	var J: Dictionary = JSON.parse_string(f.slice(4, 4 + n).get_string_from_utf8())
	var kd: int = 0
	for k in ["bird", "rabbit", "cow"]:
		var q: Dictionary = J[k]
		var o: int = 4 + n + int(q["o"])
		var nv: int = int(q["nv"])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.slice(o, o + nv * 12).to_vector3_array()
		o += nv * 12
		a[Mesh.ARRAY_NORMAL] = f.slice(o, o + nv * 12).to_vector3_array()
		o += nv * 12
		a[Mesh.ARRAY_TEX_UV] = f.slice(o, o + nv * 8).to_vector2_array()
		o += nv * 8
		var c := PackedColorArray()
		c.resize(nv)
		for i in nv:
			c[i] = Color(f[o + i * 4] / 255.0, f[o + i * 4 + 1] / 255.0, f[o + i * 4 + 2] / 255.0)
		a[Mesh.ARRAY_COLOR] = c
		o += nv * 4
		a[Mesh.ARRAY_INDEX] = f.slice(o, o + int(q["ni"]) * 4).to_int32_array()
		o += int(q["ni"]) * 4
		var im := Image.new()
		im.load_webp_from_buffer(f.slice(o, o + int(q["tex"])))
		im.generate_mipmaps()
		var s := Shader.new()
		s.code = CODE.replace("KIND", str(kd))
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("tex", ImageTexture.create_from_image(im))
		var ig := ImporterMesh.new()
		ig.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		ig.generate_lods(25.0, 60.0, [])
		var r: ArrayMesh = ig.get_mesh()
		r.surface_set_material(0, m)
		ms[k] = r
		kd += 1
	for i in FLOCKS.size():
		for j in int(FLOCKS[i][4]):
			birds.append({"n": _new("bird", 95.0), "f": i, "j": j, "p": Vector3.ZERO})
	for i in 6:
		var a: float = TAU * i / 6.0
		var p: Vector3 = PARK + Vector3(cos(a), 0, sin(a)) * (9.0 + 3.0 * (i % 3))
		rabs.append({"n": _new("rabbit", 60.0), "p": p, "y": a, "to": p, "h": -1.0, "t": randf_range(1.0, 5.0), "from": p, "k": 0})
	_cows()


func _new(k: String, far: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = ms[k]
	n.visibility_range_end = far
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == "cow" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	add_child(n)
	return n


# مراعي على زرع يم طرق التلال
func _cows() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var spots: Array = []
	for e in game.nav.edges:
		if e["k"] != "hill":
			continue
		var l: PackedVector3Array = e["p"]
		for f in [0.12, 0.3]:
			var i: int = clampi(int(l.size() * f), 1, l.size() - 2)
			var d: Vector3 = (l[i + 1] - l[i - 1]).normalized()
			spots.append(l[i] + d.cross(Vector3.UP) * 17.0)
	for s in spots.slice(0, 3):
		for i in 3:
			var p: Vector3 = s + Vector3(r.randf_range(-7, 7), 0, r.randf_range(-7, 7))
			p.y = game.world.ground_y(p.x, p.z)
			var g := Vector2(game.world.ground_y(p.x + 1.0, p.z) - p.y, game.world.ground_y(p.x, p.z + 1.0) - p.y)
			if g.length() > 0.45:
				continue
			var y: float = r.randf() * TAU
			var up: Vector3 = Vector3(-g.x, 1.0, -g.y).normalized()
			var z: Vector3 = Vector3(sin(y), 0, cos(y))
			z = (z - up * z.dot(up)).normalized()
			var n: MeshInstance3D = _new("cow", 170.0)
			n.global_transform = Transform3D(Basis(up.cross(z), up, z), p)
			var b := StaticBody3D.new()
			b.collision_layer = 1
			var c := CollisionShape3D.new()
			var x := BoxShape3D.new()
			x.size = Vector3(0.6, 1.3, 2.0)
			c.shape = x
			c.position.y = 0.68
			b.add_child(c)
			n.add_child(b)
			cows.append({"n": n, "o": r.randf() * 60.0, "g": 0.0})


func step(dt: float) -> void:
	if ms.is_empty() or hold:
		return
	var c: Vector3 = game.cam.global_position
	var now: float = fmod(game.now_s(), 86400.0)
	var ngt: bool = game.world.night > 0.6
	for b in birds:
		_bird(b, now, dt, c, ngt)
	for r in rabs:
		_rab(r, dt, c)
	for q in cows:
		var n: MeshInstance3D = q["n"]
		var far: float = n.global_position.distance_to(c)
		n.visible = far < 175.0
		if far < 110.0 and not q.has("ok"):
			_clear(q, n)
		if not n.visible:
			continue
		# يرعى أغلب الوقت، ويرفع راسه يباوع كل شوية
		var k: float = fmod(now + q["o"], 34.0)
		var near: bool = n.global_position.distance_to(game.here()) < 7.0
		q["g"] = lerpf(q["g"], 0.0 if k > 25.0 or near else 1.0, 1.0 - exp(-dt * 1.1))
		n.set_instance_shader_parameter("a", (1.38 * float(q["g"]) + 0.035 * sin(now * 3.4 + q["o"]) * float(q["g"])))
		n.set_instance_shader_parameter("b", sin(now * 0.45 + q["o"]) * (0.6 if q["g"] > 0.5 else 1.3))
		n.set_instance_shader_parameter("c", now * 1.9 + q["o"])


# ما توگف بنص شجرة أو سياج: تتزحزح لمكان فارغ
func _clear(q: Dictionary, n: MeshInstance3D) -> void:
	q["ok"] = true
	var s := BoxShape3D.new()
	s.size = Vector3(2.4, 1.0, 3.4)
	var pq := PhysicsShapeQueryParameters3D.new()
	pq.shape = s
	pq.collision_mask = 1
	pq.exclude = [(n.get_child(0) as StaticBody3D).get_rid()]
	var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var p0: Vector3 = n.global_position
	for i in 24:
		var a: float = i * 2.4
		var p: Vector3 = p0 + Vector3(cos(a), 0, sin(a)) * 0.9 * i
		p.y = game.world.ground_y(p.x, p.z)
		pq.transform = Transform3D(n.global_basis, p + n.global_basis.y * 1.15)
		if sp.intersect_shape(pq, 1).is_empty():
			n.global_position = p
			return
	n.scale = Vector3.ONE * 0.001


func _at(f: Array, j: int, t: float) -> Vector3:
	var w: float = 6.4 / float(f[2])
	var a: float = t * w + j * 0.16 + sin(t * 0.11 + j) * 0.25
	var r: float = float(f[2]) * (1.0 + 0.22 * sin(t * 0.07 + float(f[0]))) + (j % 3 - 1) * 1.7
	return Vector3(float(f[0]) + cos(a) * r, float(f[3]) + 2.2 * sin(t * 0.19 + j * 0.7) + (j % 2) * 0.9, float(f[1]) + sin(a) * r * 0.8)


func _bird(b: Dictionary, now: float, dt: float, c: Vector3, ngt: bool) -> void:
	var f: Array = FLOCKS[b["f"]]
	var n: MeshInstance3D = b["n"]
	if ngt or game.weather == "rain" or Vector2(float(f[0]) - c.x, float(f[1]) - c.z).length() > 150.0:
		n.visible = false
		return
	n.visible = true
	var j: int = b["j"]
	var p: Vector3 = _at(f, j, now)
	var q: Vector3 = _at(f, j, now + 0.25)
	var q2: Vector3 = _at(f, j, now + 0.9)
	var d: Vector3 = (q - p).normalized()
	var turn: float = d.cross((q2 - q).normalized()).y
	n.global_transform = Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.BACK, clampf(-turn * 2.2, -0.7, 0.7)), p)
	# يرفرف شوية وبعدها يفرد جناحه وينساب
	var k: float = fmod(now * 0.31 + j * 0.37, 1.0)
	var glide: float = smoothstep(0.62, 0.70, k) * (1.0 - smoothstep(0.93, 1.0, k))
	var w: float = now * 34.0 + j * 1.7
	n.set_instance_shader_parameter("a", lerpf(-0.95 + 0.72 * sin(w), -0.86, glide))
	n.set_instance_shader_parameter("b", lerpf(0.42 * sin(w - 1.1), 0.06, glide))
	n.set_instance_shader_parameter("c", sin(now * 2.0 + j))


func rab_pack() -> Array:
	var o: Array = []
	for r in rabs:
		var p: Vector3 = r["to"] if r["h"] >= 0.0 else r["p"]
		o.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(wrapf(r.get("y1", r["y"]), -PI, PI), 0.01)])
	return o


func rab_take(a: Array, N: Object) -> void:
	for i in mini(rabs.size(), a.size() / 4):
		var r: Dictionary = rabs[i]
		var p := Vector3(N.num(a[i * 4], -1500, 1500), N.num(a[i * 4 + 1], -60, 400), N.num(a[i * 4 + 2], -1500, 1500))
		if r["h"] >= 0.0 or r["p"].distance_to(p) < 0.12:
			continue
		if r["p"].distance_to(p) > 4.0:
			r["p"] = p
			continue
		r["from"] = r["p"]
		r["to"] = p
		r["y1"] = N.num(a[i * 4 + 3], -4, 4)
		r["h"] = 0.0
		r["hl"] = 0.3
		r["hh"] = 0.2


func _rab(r: Dictionary, dt: float, c: Vector3) -> void:
	var n: MeshInstance3D = r["n"]
	if r["p"].distance_to(c) > 75.0:
		n.visible = false
		return
	n.visible = true
	var me: Vector3 = game.here()
	var away: Vector3 = (r["p"] - me) * Vector3(1, 0, 1)
	var scared: bool = away.length() < 6.5
	r["t"] -= dt
	for o in game.flock.pals():
		var aw: Vector3 = (r["p"] - (o["at"] as Vector3)) * Vector3(1, 0, 1)
		if aw.length() < away.length():
			away = aw
			scared = aw.length() < 6.5
	# لاعب ثاني يحركها: أطفر لوين ما هو يگول
	if game.flock.clock() - game.flock.rab_t < 1.5:
		scared = false
		r["t"] = 1.0
	if r["h"] < 0.0:
		# واگف يشم ويباوع، وبعدها يطفر
		if scared or r["t"] <= 0.0:
			var a: float = atan2(away.x, away.z) + randf_range(-0.7, 0.7) if scared else r["y"] + randf_range(-1.3, 1.3)
			var home: Vector3 = (PARK - r["p"]) * Vector3(1, 0, 1)
			if home.length() > 17.0:
				a = atan2(home.x, home.z) + (randf_range(1.0, 1.5) if scared else 0.0)
			var l: float = randf_range(0.95, 1.35) if scared else randf_range(0.4, 0.7)
			var to: Vector3 = r["p"] + Vector3(sin(a), 0, cos(a)) * l
			var hw: Dictionary = game.me._ray(r["p"] + Vector3(0, 0.25, 0), to + Vector3(sin(a), 0, cos(a)) * 0.35 + Vector3(0, 0.25, 0), 3)
			if not hw.is_empty():
				r["y"] += 1.2
				r["t"] = 0.05
				return
			to.y = game._gy(to + Vector3(0, 0.3, 0))
			r["from"] = r["p"]
			r["to"] = to
			r["y1"] = a
			r["h"] = 0.0
			r["hl"] = 0.27 if scared else 0.36
			r["hh"] = 0.24 if scared else 0.13
	else:
		r["h"] += dt / float(r["hl"])
		var k: float = minf(1.0, r["h"])
		r["y"] = lerp_angle(r["y"], r["y1"], 1.0 - exp(-dt * 18.0))
		r["p"] = (r["from"] as Vector3).lerp(r["to"], k)
		n.global_transform = Transform3D(Basis(Vector3.UP, r["y"]) * Basis(Vector3.RIGHT, (k - 0.45) * 0.75 * float(r["hh"]) / 0.24), r["p"] + Vector3(0, sin(k * PI) * float(r["hh"]), 0))
		# الورا يدفع ويمتد، والگدام يمد إيديه للنزلة
		n.set_instance_shader_parameter("a", -0.62 * sin(k * PI) * (1.0 - k * 0.4))
		n.set_instance_shader_parameter("b", lerpf(-0.75, 0.85, smoothstep(0.2, 0.8, k)) * sin(k * PI))
		n.set_instance_shader_parameter("c", -0.12 * sin(k * PI))
		if k >= 1.0:
			r["h"] = -1.0
			r["k"] = int(r["k"]) + 1
			r["t"] = 0.04 if scared or r["k"] % 3 != 0 else randf_range(1.6, 6.0)
		return
	n.global_transform = Transform3D(Basis(Vector3.UP, r["y"]), r["p"])
	n.set_instance_shader_parameter("a", 0.0)
	n.set_instance_shader_parameter("b", 0.0)
	n.set_instance_shader_parameter("c", 0.05 * sin(game.t * 7.0 + r["y"]) - 0.10 * smoothstep(0.2, 0.9, sin(game.t * 0.7 + r["y"] * 3.0)))
