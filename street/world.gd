extends Node3D
# الشارع: أسفلت ورصيف وبيوت وشجر وأعمدة. كل شي ينبني هنا مرة وحدة

const HALF := 8.0
const CROSS := 7.0
const LEN := 215.0
const WIDE := 78.0
const KERB := 0.15
const R := 5.0
const WALK := 3.4

var mats: Dictionary = {}
var buf: Dictionary = {}
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
# أعمدة تنكسر: {n, at, r, h, free, wires}
var poles: Array = []
var glass_m: StandardMaterial3D
var sun: DirectionalLight3D
var props: Props
const Props = preload("res://props.gd")


func tx(n: String) -> Texture2D:
	return load("res://tex/" + n)


const SURF := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform float vary = 0.0;
uniform float mixk = 1.0;
uniform float bump = 1.0;
uniform float rough = 0.9;
uniform float spec = 0.3;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 n = texture(nrm, UV).rgb;
	if (vary > 0.0) {
		// نفس الخامة بزاوية وحجم ثاني حتى ما يبين التكرار
		vec2 u2 = mat2(vec2(0.829, 0.559), vec2(-0.559, 0.829)) * UV * 0.61 + 0.37;
		float k = smoothstep(0.42, 0.58, texture(noi, wp.xz * 0.021).b) * mixk;
		c = mix(c, texture(tex, u2).rgb, k);
		n = mix(n, texture(nrm, u2).rgb, k);
		c *= 1.0 + (texture(noi, wp.xz * 0.0083).r - 0.5) * vary;
	}
	ALBEDO = c * COLOR.rgb;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"
const LEAF := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.05;
uniform float cut = 0.4;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(TIME * 1.3 + w.x * 0.35 + w.z * 0.27) + 0.5 * sin(TIME * 2.9 + w.x * 1.7 + w.y);
	VERTEX.x += a * sway * COLOR.a;
	VERTEX.z += a * sway * 0.6 * COLOR.a;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * COLOR.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	// الورق القريب من الكاميرا يختفي بالتدريج بدل ما يغطي الشاشة
	float nd = -VERTEX.z;
	if (nd < 2.8 && fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) > smoothstep(1.0, 2.8, nd)) { discard; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), 0.35));
	BACKLIGHT = c.rgb * 0.45;
	ROUGHNESS = 1.0;
}
"
const PAINT := "
shader_type spatial;
render_mode diffuse_burley, depth_draw_never;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noi, wp.xz * 0.9).b * 0.6 + texture(noi, wp.xz * 0.13).b * 0.55;
	vec3 a = texture(road, wp.xz * 0.25).rgb;
	ALBEDO = COLOR.rgb * (0.80 + a * 0.55);
	ALPHA = COLOR.a * smoothstep(0.32, 0.52, n) * 0.92;
	ROUGHNESS = 0.8;
}
"
const SKY := "
shader_type sky;
uniform sampler2D noi : filter_linear_mipmap, repeat_enable;
void sky() {
	float y = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 top = vec3(0.040, 0.145, 0.40);
	vec3 mid = vec3(0.115, 0.30, 0.60);
	vec3 low = vec3(0.43, 0.60, 0.77);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.16, y));
	c = mix(c, top, smoothstep(0.12, 0.75, y));
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(1.0, 0.86, 0.66) * (pow(s, 12.0) * 0.10 + pow(s, 220.0) * 0.6);
	if (EYEDIR.y > 0.02) {
		vec2 u = EYEDIR.xz / (EYEDIR.y + 0.16) * 0.10;
		float n = texture(noi, u + TIME * 0.0004).b * 0.7 + texture(noi, u * 2.7 + 0.3).b * 0.3;
		float k = smoothstep(0.60, 0.86, n) * smoothstep(0.02, 0.22, y) * 0.42;
		c = mix(c, vec3(0.93, 0.95, 0.98), k);
	}
	if (EYEDIR.y < 0.0) { c = mix(low, vec3(0.30, 0.28, 0.25), smoothstep(0.0, -0.12, EYEDIR.y)); }
	if (!AT_CUBEMAP_PASS && s > 0.99965) { c = vec3(8.0, 7.4, 6.4); }
	COLOR = c;
}
"


func surf(k: String, t: String, vary: float, bump: float, rough: float, spec: float = 0.3) -> void:
	if not mats.has("_s"):
		var s := Shader.new()
		s.code = SURF
		mats["_s"] = s
	var m := ShaderMaterial.new()
	m.shader = mats["_s"]
	m.set_shader_parameter("tex", tx(t + ".jpg"))
	m.set_shader_parameter("nrm", tx(t + "_n.jpg"))
	m.set_shader_parameter("noi", tx("noise.png"))
	m.set_shader_parameter("vary", vary)
	m.set_shader_parameter("bump", bump)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("spec", spec)
	mats[k] = m


func leaf(k: String, t: String, sway: float, cut: float) -> void:
	if not mats.has("_l"):
		var s := Shader.new()
		s.code = LEAF
		mats["_l"] = s
	var m := ShaderMaterial.new()
	m.shader = mats["_l"]
	m.set_shader_parameter("tex", tx(t + ".png"))
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("cut", cut)
	mats[k] = m


func plain(k: String, c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false
	m.roughness = rough
	m.metallic = metal
	mats[k] = m
	return m


func build() -> void:
	rng.seed = 11
	surf("road", "road", 0.5, 1.0, 0.86, 0.35)
	surf("patch", "patch", 0.2, 1.0, 0.85, 0.35)
	surf("walk", "walk", 0.35, 1.0, 0.92)
	mats["walk"].set_shader_parameter("mixk", 0.0)
	surf("curb", "curb", 0.3, 0.8, 0.92)
	surf("wall", "wall", 0.0, 0.7, 0.95, 0.2)
	surf("brick", "brick", 0.0, 1.0, 0.95, 0.2)
	surf("ground", "ground", 0.4, 1.0, 1.0, 0.1)
	surf("lawn", "lawn", 0.4, 0.8, 1.0, 0.1)
	surf("brick2", "brick2", 0.0, 1.0, 0.95, 0.2)
	surf("paver", "paver", 0.25, 1.0, 0.95)
	mats["paver"].set_shader_parameter("mixk", 0.0)
	surf("dirt", "dirt", 0.4, 1.0, 1.0, 0.1)
	surf("metal", "metal", 0.0, 1.0, 0.55, 0.5)
	surf("tile", "tile", 0.0, 1.0, 0.85, 0.25)
	leaf("leaf", "leaf", 0.06, 0.42)
	leaf("bush", "bush", 0.02, 0.42)
	leaf("frond", "frond", 0.10, 0.35)
	leaf("grass", "grass4", 0.05, 0.4)
	props = Props.new()
	props.leafy = mats["_l"]
	plain("flat", Color.WHITE, 0.75, 0.0)
	plain("steel", Color.WHITE, 0.45, 0.6)
	glass_m = plain("glass", Color("1c262c"), 0.06, 0.55)
	var ps := Shader.new()
	ps.code = PAINT
	var pm := ShaderMaterial.new()
	pm.shader = ps
	pm.set_shader_parameter("noi", tx("noise.png"))
	pm.set_shader_parameter("road", tx("road.jpg"))
	mats["paint"] = pm
	var ao := StandardMaterial3D.new()
	ao.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao.vertex_color_use_as_albedo = true
	ao.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao.albedo_color = Color.WHITE
	mats["ao"] = ao
	body = StaticBody3D.new()
	body.collision_layer = 1
	var pmx := PhysicsMaterial.new()
	pmx.friction = 0.5
	body.physics_material_override = pmx
	add_child(body)
	_light()
	_roads()
	_lots()
	_poles()
	_props()
	_far()
	_flush("all")
	_plants()


func _light() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sk := Sky.new()
	var sm := ShaderMaterial.new()
	var ss := Shader.new()
	ss.code = SKY
	sm.shader = ss
	sm.set_shader_parameter("noi", tx("noise.png"))
	sk.sky_material = sm
	sk.radiance_size = Sky.RADIANCE_SIZE_128
	sk.process_mode = Sky.PROCESS_MODE_QUALITY
	e.background_mode = Environment.BG_SKY
	e.sky = sk
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = 0.95
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.88
	e.tonemap_white = 5.0
	e.fog_enabled = true
	e.fog_light_color = Color("8fabc6")
	e.fog_density = 0.0008
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.35
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.10
	we.environment = e
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-43.0, 142.0, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 58.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.48
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.0
	add_child(sun)


# ---------- أدوات الرسم ----------
func _b(m: String) -> Array:
	if not buf.has(m):
		buf[m] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedFloat32Array()]
	return buf[m]


func _v(b: Array, p: Vector3, n: Vector3, uv: Vector2, c: Color, t: Vector3) -> void:
	b[0].append(p)
	b[1].append(n)
	b[2].append(uv)
	b[3].append(c)
	b[4].append(t.x)
	b[4].append(t.y)
	b[4].append(t.z)
	b[4].append(1.0)


static func uv_of(p: Vector3, n: Vector3, s: float) -> Vector2:
	var a: Vector3 = n.abs()
	if a.y > 0.75:
		return Vector2(p.x, p.z) / s
	if a.x > a.z:
		return Vector2(p.z * -signf(n.x), -p.y) / s
	return Vector2(p.x * signf(n.z), -p.y) / s


static func tan_of(n: Vector3) -> Vector3:
	var a: Vector3 = n.abs()
	if a.y > 0.75:
		return Vector3.RIGHT
	if a.x > a.z:
		return Vector3(0, 0, -signf(n.x))
	return Vector3(signf(n.z), 0, 0)


# مثلث وجهه باتجاه n مهما كان ترتيب نقاطه
func tri(m: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3, s: float, col: Array) -> void:
	var q: Array = _b(m)
	var t: Vector3 = tan_of(n)
	if (b - a).cross(c - a).dot(n) > 0.0:
		var z: Vector3 = b
		b = c
		c = z
		col = [col[0], col[2], col[1]]
	_v(q, a, n, uv_of(a, n, s), col[0], t)
	_v(q, b, n, uv_of(b, n, s), col[1], t)
	_v(q, c, n, uv_of(c, n, s), col[2], t)


func quad(m: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, s: float = 4.0, col: Color = Color.WHITE, up: Vector3 = Vector3.ZERO, cb: Color = Color(-1, 0, 0)) -> void:
	var n: Vector3 = (b - a).cross(c - a).normalized()
	if n.length() < 0.5:
		n = (c - a).cross(d - a).normalized()
	if up != Vector3.ZERO and n.dot(up) < 0.0:
		n = -n
	var c2: Color = col if cb.r < 0.0 else cb
	tri(m, a, b, c, n, s, [col, col, c2])
	tri(m, a, c, d, n, s, [col, c2, c2])


# صندوق: c المركز من جوّه، z حجمه
func box(m: String, c: Vector3, z: Vector3, s: float = 3.0, col: Color = Color.WHITE, solid: bool = false, yaw: float = 0.0) -> void:
	var q := Basis(Vector3.UP, yaw)
	var h: Vector3 = Vector3(z.x * 0.5, 0, z.z * 0.5)
	var p: Array = []
	for y in [0.0, z.y]:
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			p.append(c + q * Vector3(h.x * k[0], y, h.z * k[1]))
	quad(m, p[4], p[5], p[6], p[7], s, col, Vector3.UP)
	if c.y > 0.4:
		quad(m, p[0], p[1], p[2], p[3], s, col, Vector3.DOWN)
	for i in 4:
		var j: int = (i + 1) % 4
		var o: Vector3 = (p[i] + p[j]) * 0.5 - c
		o.y = 0
		quad(m, p[i], p[j], p[j + 4], p[i + 4], s, col, o.normalized())
	if solid:
		hard(c + Vector3(0, z.y * 0.5, 0), z, yaw)


func hard(c: Vector3, z: Vector3, yaw: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = z
	cs.shape = bs
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), c)
	body.add_child(cs)


func tube(m: String, a: Vector3, b: Vector3, ra: float, rb: float, seg: int, col: Color = Color.WHITE, s: float = 2.0) -> void:
	var d: Vector3 = (b - a).normalized()
	var x: Vector3 = d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	var y: Vector3 = d.cross(x)
	var q: Array = _b(m)
	var l: float = a.distance_to(b)
	for i in seg:
		var r: Array = []
		for k in 2:
			var t: float = TAU * (i + k) / seg
			var o: Vector3 = x * cos(t) + y * sin(t)
			var tg: Vector3 = -x * sin(t) + y * cos(t)
			var u: float = float(i + k) / seg * maxf(1.0, roundf(TAU * ra / s))
			r.append([a + o * ra, o, Vector2(u, 0), tg])
			r.append([b + o * rb, o, Vector2(u, l / s), tg])
		for k in [0, 1, 2, 2, 1, 3]:
			_v(q, r[k][0], r[k][1], r[k][2], col, r[k][3])


func cap(m: String, c: Vector3, r: float, seg: int, col: Color, y: float = 1.0) -> void:
	for i in seg:
		var a: float = TAU * i / seg
		var b: float = TAU * (i + 1) / seg
		tri(m, c, c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, Vector3(0, y, 0), 1.0, [col, col, col])


func _mesh_of(d: Dictionary) -> ArrayMesh:
	var am := ArrayMesh.new()
	for k in d:
		var q: Array = d[k]
		if q[0].is_empty():
			continue
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = q[0]
		a[Mesh.ARRAY_NORMAL] = q[1]
		a[Mesh.ARRAY_TEX_UV] = q[2]
		a[Mesh.ARRAY_COLOR] = q[3]
		a[Mesh.ARRAY_TANGENT] = q[4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, mats[k])
	return am


# نقسم الشارع قطع: الي ورا الكاميرا أو بعيد عن الظل ما ينرسم
func _cells(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in d:
		var q: Array = d[k]
		var where: Dictionary = {}
		var n: int = q[0].size()
		var i: int = 0
		while i < n:
			var c: Vector3 = (q[0][i] + q[0][i + 1] + q[0][i + 2]) / 3.0
			var key := Vector2i(signi(int(c.x / 11.5)), int(floorf(c.z / 48.0)))
			if absf(c.x) > 85.0 or absf(c.z) > 230.0:
				key = Vector2i(9, int(floorf(c.z / 260.0)))
			if not where.has(key):
				where[key] = PackedInt32Array()
			where[key].append(i)
			i += 3
		for key in where:
			if not out.has(key):
				out[key] = {}
			var o: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedFloat32Array()]
			for t in where[key]:
				for a in 4:
					o[a].append_array(q[a].slice(t, t + 3))
				o[4].append_array(q[4].slice(t * 4, t * 4 + 12))
			out[key][k] = o
	return out


func _flush(nm: String) -> void:
	var ao: Dictionary = {}
	for k in ["ao", "paint"]:
		if buf.has(k):
			ao[k] = buf[k]
			buf.erase(k)
	var l: Dictionary = _cells(buf)
	for key in l:
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d_%d" % [nm, key.x, key.y]
		mi.mesh = _mesh_of(l[key])
		if key.x == 9:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	l = _cells(ao)
	for key in l:
		var m2 := MeshInstance3D.new()
		m2.mesh = _mesh_of(l[key])
		m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m2)
	buf = {}


func _take() -> ArrayMesh:
	var m: ArrayMesh = _mesh_of(buf)
	buf = {}
	return m


# ظل خفيف وين الحايط يلزم الگاع
func skirt(x0: float, z0: float, x1: float, z1: float, y: float, w: float = 0.8, a: float = 0.42) -> void:
	var c0 := Color(0.03, 0.03, 0.04, a)
	var c1 := Color(0.03, 0.03, 0.04, 0.0)
	y += 0.012
	var i: Array = [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)]
	var o: Array = [Vector3(x0 - w, y, z0 - w), Vector3(x1 + w, y, z0 - w), Vector3(x1 + w, y, z1 + w), Vector3(x0 - w, y, z1 + w)]
	for k in 4:
		var j: int = (k + 1) % 4
		quad("ao", i[k], i[j], o[j], o[k], 1.0, c0, Vector3.UP, c1)


# ---------- الشارع والرصيف ----------
func _roads() -> void:
	# الأسفلت مقسم حتى الإضاءة والخامة تبقى مضبوطة
	for i in range(-6, 6):
		quad("road", Vector3(-HALF, 0, i * 36.0), Vector3(HALF, 0, i * 36.0), Vector3(HALF, 0, (i + 1) * 36.0), Vector3(-HALF, 0, (i + 1) * 36.0), 4.2, Color(1.02, 1.0, 0.98), Vector3.UP)
	for s in [-1.0, 1.0]:
		quad("road", Vector3(s * HALF, 0, -CROSS), Vector3(s * WIDE, 0, -CROSS), Vector3(s * WIDE, 0, CROSS), Vector3(s * HALF, 0, CROSS), 4.2, Color.WHITE, Vector3.UP)
		for t in [-1.0, 1.0]:
			tri("road", Vector3(s * HALF, 0, t * CROSS), Vector3(s * (HALF + R), 0, t * CROSS), Vector3(s * HALF, 0, t * (CROSS + R)), Vector3.UP, 4.2, [Color.WHITE, Color.WHITE, Color.WHITE])
			_quarter(s, t)
	hard(Vector3(0, -0.5, 0), Vector3(WIDE * 2.0, 1.0, LEN * 2.2))
	# حدود
	for s in [-1.0, 1.0]:
		hard(Vector3(s * (WIDE - 6.0), 3, 0), Vector3(1, 8, LEN * 2.2))
		hard(Vector3(0, 3, s * (LEN - 8.0)), Vector3(WIDE * 2.0, 8, 1))
	# رقع أسفلت أغمق وأغطية
	for q in [[-4.6, 26, 2.6, 7.5], [3.2, -38, 2.2, 11], [5.4, 62, 3.0, 4.0], [-2.0, -92, 3.4, 6.0], [2.6, 118, 2.4, 9.0], [-5.2, -20, 1.6, 5.0]]:
		quad("patch", Vector3(q[0] - q[2] / 2.0, 0.004, q[1] - q[3] / 2.0), Vector3(q[0] + q[2] / 2.0, 0.004, q[1] - q[3] / 2.0), Vector3(q[0] + q[2] / 2.0, 0.004, q[1] + q[3] / 2.0), Vector3(q[0] - q[2] / 2.0, 0.004, q[1] + q[3] / 2.0), 2.6, Color.WHITE, Vector3.UP)
	for q in [[2.1, 14.0], [-3.0, -48.0], [4.4, 88.0], [-2.4, 44.0], [1.6, -118.0]]:
		cap("steel", Vector3(q[0], 0.012, q[1]), 0.40, 24, Color(0.16, 0.16, 0.17))
		cap("steel", Vector3(q[0], 0.016, q[1]), 0.33, 24, Color(0.25, 0.25, 0.26))
	# الخطوط
	var ye := Color(0.80, 0.56, 0.10)
	var wh := Color(0.86, 0.86, 0.84)
	for s in [-1.0, 1.0]:
		var a: float = CROSS + 5.6
		for x in [-0.16, 0.16]:
			line(x, s * a, x, s * LEN, 0.12, ye)
		var z: float = a + 1.5
		while z < LEN - 6.0:
			for x in [-4.0, 4.0]:
				line(x, s * z, x, s * (z + 3.0), 0.13, wh)
			z += 9.0
		# خط الوگفة والعبور
		line(0.4 * s, s * (a - 0.2), 7.4 * s, s * (a - 0.2), 0.45, wh)
		for i in 15:
			var x2: float = -7.0 + i
			line(x2, s * (CROSS + 1.3), x2, s * (CROSS + 4.2), 0.48, wh)
		for q in [-0.16, 0.16]:
			line(s * (HALF + 5.6), q, s * (WIDE - 4.0), q, 0.12, ye)
		line(s * (HALF + 5.4), 0.4 * s, s * (HALF + 5.4), 6.4 * s, 0.45, wh)


func line(x0: float, z0: float, x1: float, z1: float, w: float, c: Color) -> void:
	var a := Vector3(x0, 0.009, z0)
	var b := Vector3(x1, 0.009, z1)
	var o: Vector3 = (b - a).cross(Vector3.UP).normalized() * w * 0.5
	quad("paint", a - o, a + o, b + o, b - o, 1.0, c, Vector3.UP)


# ربع من الأربعة: حافة الرصيف تمشي ويه الشارع وتلف بالزاوية
func _quarter(s: float, t: float) -> void:
	var pts: Array = []
	var z: float = LEN
	while z > CROSS + R + 0.1:
		pts.append([Vector2(HALF, z), Vector2(1, 0)])
		z -= 12.0
	for i in 9:
		var a: float = PI / 2.0 * i / 8.0
		pts.append([Vector2(HALF + R - cos(a) * R, CROSS + R - sin(a) * R), Vector2(cos(a), sin(a))])
	var x: float = HALF + R + 12.0
	while x < WIDE + 11.0:
		pts.append([Vector2(minf(x, WIDE), CROSS), Vector2(0, 1)])
		x += 12.0
	var f := func(k: Array, d: float, y: float) -> Vector3:
		var p: Vector2 = k[0] + k[1] * d
		return Vector3(p.x * s, y, p.y * t)
	var far := Vector3(WIDE * s, KERB - 0.01, LEN * t)
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		var out := Vector3(-(a[1].x + b[1].x) * s, 0, -(a[1].y + b[1].y) * t).normalized()
		# مجرى ماي، وجه الحافة، شطفة، الحافة، الرصيف
		quad("curb", f.call(a, -0.42, 0.006), f.call(b, -0.42, 0.006), f.call(b, 0.0, 0.003), f.call(a, 0.0, 0.003), 2.4, Color(0.72, 0.71, 0.69), Vector3.UP)
		quad("curb", f.call(a, 0.0, 0.0), f.call(b, 0.0, 0.0), f.call(b, 0.02, KERB - 0.03), f.call(a, 0.02, KERB - 0.03), 2.4, Color(0.62, 0.61, 0.59), out, Color(0.9, 0.9, 0.88))
		quad("curb", f.call(a, 0.02, KERB - 0.03), f.call(b, 0.02, KERB - 0.03), f.call(b, 0.05, KERB), f.call(a, 0.05, KERB), 2.4, Color(1.05, 1.04, 1.0), Vector3.UP)
		quad("curb", f.call(a, 0.05, KERB), f.call(b, 0.05, KERB), f.call(b, 0.24, KERB), f.call(a, 0.24, KERB), 2.4, Color.WHITE, Vector3.UP)
		quad("walk", f.call(a, 0.24, KERB), f.call(b, 0.24, KERB), f.call(b, WALK, KERB), f.call(a, WALK, KERB), 3.2, Color.WHITE, Vector3.UP)
		# حافة غامقة بين الأسفلت والرصيف
		quad("ao", f.call(a, 0.0, 0.010), f.call(b, 0.0, 0.010), f.call(b, -0.30, 0.010), f.call(a, -0.30, 0.010), 1.0, Color(0.03, 0.03, 0.03, 0.38), Vector3.UP, Color(0.03, 0.03, 0.03, 0.0))
		tri("ground", f.call(a, WALK, KERB - 0.01), f.call(b, WALK, KERB - 0.01), far, Vector3.UP, 5.0, [Color.WHITE, Color.WHITE, Color.WHITE])
	var h: float = 0.6
	var cx: float = (HALF + R + WIDE) * 0.5
	hard(Vector3(s * cx, KERB - h / 2.0, t * (CROSS + LEN) * 0.5), Vector3(WIDE - HALF - R, h, LEN - CROSS))
	hard(Vector3(s * (HALF + R * 0.5), KERB - h / 2.0, t * (CROSS + R + LEN) * 0.5), Vector3(R, h, LEN - CROSS - R))
	var cp := PackedVector3Array()
	for i in 9:
		var k: Array = [Vector2(HALF + R - cos(PI / 16.0 * i) * R, CROSS + R - sin(PI / 16.0 * i) * R), Vector2.ZERO]
		cp.append(Vector3(k[0].x * s, KERB, k[0].y * t))
		cp.append(Vector3(k[0].x * s, KERB - h, k[0].y * t))
	cp.append(Vector3((HALF + R) * s, KERB, (CROSS + R) * t))
	cp.append(Vector3((HALF + R) * s, KERB - h, (CROSS + R) * t))
	var cv := ConvexPolygonShape3D.new()
	cv.points = cp
	var cs := CollisionShape3D.new()
	cs.shape = cv
	body.add_child(cs)


# ---------- البيوت ----------
const TINTS := ["d9cdb4", "e6ddc9", "c8b89a", "d8b9a0", "cfd3cc", "e2d2a8", "b9c4c6"]


func _lots() -> void:
	var i: int = 0
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			var z: float = CROSS + R + 14.0
			while z < LEN - 14.0:
				var k: int = i % 7
				var c := Vector3(s * (HALF + WALK + 14.0 + rng.randf_range(0.0, 3.0)), KERB, t * z)
				if k == 1 and t > 0.0:
					_shop(s, t * z)
				elif k == 3:
					_empty_lot(s, t * z)
				else:
					_house(c, s, k)
				i += 1
				z += 26.0
	# بيوت الصف الثاني البعيدة، خفيفة
	for s in [-1.0, 1.0]:
		var z2: float = -LEN + 10.0
		while z2 < LEN:
			if absf(z2) > 16.0:
				var w: float = rng.randf_range(9, 14)
				var h: float = rng.randf_range(3.2, 6.6)
				var c2 := Vector3(s * rng.randf_range(52, 62), KERB, z2)
				var tc := Color(TINTS[rng.randi() % TINTS.size()]).srgb_to_linear()
				box("wall", c2, Vector3(w, h, 11), 4.0, tc)
				_roof(c2 + Vector3(0, h, 0), w, 11.0, rng.randf_range(1.2, 2.0), Color(1, 0.92, 0.88), false)
				for q in 3:
					quad("glass", c2 + Vector3(-s * (w / 2.0 + 0.03), 1.0, -3.6 + q * 3.2), c2 + Vector3(-s * (w / 2.0 + 0.03), 1.0, -2.2 + q * 3.2), c2 + Vector3(-s * (w / 2.0 + 0.03), 2.3, -2.2 + q * 3.2), c2 + Vector3(-s * (w / 2.0 + 0.03), 2.3, -3.6 + q * 3.2), 1.0, Color.WHITE, Vector3(-s, 0, 0))
			z2 += rng.randf_range(15, 24)


func _house(c: Vector3, s: float, k: int) -> void:
	# الوجه باتجاه الشارع: f
	var f := Vector3(-s, 0, 0)
	var g := Vector3(0, 0, 1)
	var two: bool = k == 1 or k == 5
	var w: float = rng.randf_range(12.0, 15.5)
	var d: float = rng.randf_range(9.5, 11.5)
	var h: float = 6.3 if two else 3.3
	var tone: Color = Color(TINTS[(k * 3 + int(absf(c.z))) % TINTS.size()]).srgb_to_linear()
	var br: bool = k == 2 or k == 5
	var m: String = ("brick" if k == 5 else "brick2") if br else "wall"
	var ms: float = 2.0 if br else 4.0
	if br:
		tone = Color(1.0, 0.96, 0.9)
	var trim := Color("ece5d6").srgb_to_linear()
	var dark := Color("5a4a3c").srgb_to_linear()
	box(m, c, Vector3(d, h, w), ms, tone, true)
	box("curb", c, Vector3(d + 0.16, 0.42, w + 0.16), 2.4, Color(0.8, 0.79, 0.76))
	skirt(c.x - d / 2.0, c.z - w / 2.0, c.x + d / 2.0, c.z + w / 2.0, KERB, 1.1)
	var face: Vector3 = c + f * d / 2.0
	var dz: float = rng.randf_range(-1.2, 1.2)
	# الباب والدرج
	_door(face + g * dz, f, g, trim, dark)
	for fl in (2 if two else 1):
		var y: float = 0.95 + fl * 3.0
		for z in [-w * 0.34, w * 0.34, 0.0]:
			if fl == 0 and z == 0.0:
				continue
			_window(face + g * z + Vector3(0, y, 0), f, g, 1.9 if z != 0.0 else 1.3, 1.35, trim, k != 1)
		for q in [-1.0, 1.0]:
			_window(c + g * q * w / 2.0 + Vector3(0.8, y, 0), g * q, -f * q, 1.3, 1.2, trim, false)
	# السطح
	if k == 1 or k == 2 or k == 6:
		box("curb", c + Vector3(0, h, 0), Vector3(d + 0.5, 0.22, w + 0.5), 2.4, Color(0.95, 0.94, 0.9), true)
		for q in [[Vector3(d / 2.0 + 0.1, 0, 0), Vector3(0.2, 0.75, w + 0.4)], [Vector3(-d / 2.0 - 0.1, 0, 0), Vector3(0.2, 0.75, w + 0.4)], [Vector3(0, 0, w / 2.0 + 0.1), Vector3(d + 0.4, 0.75, 0.2)], [Vector3(0, 0, -w / 2.0 - 0.1), Vector3(d + 0.4, 0.75, 0.2)]]:
			box(m, c + Vector3(0, h + 0.2, 0) + q[0], q[1], ms, tone, true)
			box("curb", c + Vector3(0, h + 0.95, 0) + q[0], q[1] * Vector3(1, 0, 1) + Vector3(0.1, 0.08, 0.1), 2.4, trim)
		# خزان ماي ومبردة
		var tk: Vector3 = c + Vector3(s * 2.0, h + 0.2, -w * 0.25)
		box("steel", tk, Vector3(1.3, 0.35, 1.3), 2.0, Color(0.3, 0.3, 0.3))
		tube("steel", tk + Vector3(0, 0.35, 0), tk + Vector3(0, 1.75, 0), 0.62, 0.62, 18, Color(0.62, 0.64, 0.66))
		cap("steel", tk + Vector3(0, 1.75, 0), 0.62, 18, Color(0.55, 0.57, 0.6))
		box("steel", c + Vector3(-s * 1.4, h + 0.2, w * 0.2), Vector3(1.0, 0.95, 1.0), 2.0, Color(0.68, 0.66, 0.6))
	else:
		_roof(c + Vector3(0, h, 0), d, w, 1.9, Color(1, 0.95, 0.92) if k != 4 else Color(0.62, 0.6, 0.62), true)
	# طارمة بأعمدة
	if k == 0 or k == 4 or k == 5:
		var pd: float = 2.4
		var pw: float = 5.2
		var pc: Vector3 = face + f * pd / 2.0 + g * dz
		box("curb", pc, Vector3(pd, 0.30, pw), 2.4, Color(0.92, 0.9, 0.86), true)
		box("curb", pc + f * (pd / 2.0 + 0.2), Vector3(0.4, 0.15, 2.0), 2.4, Color(0.85, 0.83, 0.8), true)
		for q in [-1.0, 1.0]:
			box("wall", pc + f * (pd / 2.0 - 0.2) + g * q * (pw / 2.0 - 0.2) + Vector3(0, 0.3, 0), Vector3(0.24, 2.45, 0.24), 3.0, trim, true)
		box("wall", pc + Vector3(0, 2.72, 0), Vector3(pd + 0.3, 0.2, pw + 0.3), 3.0, trim)
		box("tile", pc + Vector3(0, 2.92, 0), Vector3(pd + 0.5, 0.07, pw + 0.5), 3.0, Color.WHITE)
		skirt(pc.x - pd / 2.0, pc.z - pw / 2.0, pc.x + pd / 2.0, pc.z + pw / 2.0, KERB, 0.6)
	# مكيف
	var ac: Vector3 = face + f * 0.2 + g * w * 0.44 + Vector3(0, 2.35, 0)
	box("flat", ac, Vector3(0.36, 0.55, 0.8), 2.0, Color(0.78, 0.78, 0.76))
	box("flat", ac + f * 0.19 + Vector3(0, 0.06, 0), Vector3(0.02, 0.42, 0.5), 2.0, Color(0.12, 0.12, 0.13))
	# ممر للباب وممر سيارة وحديقة
	var x0: float = s * (HALF + WALK)
	var fx: float = face.x
	_slab("paver", x0, fx, c.z + dz - 0.8, c.z + dz + 0.8, KERB + 0.012, Color(0.95, 0.94, 0.92))
	var dw: float = c.z + (w / 2.0 + 2.6)
	_slab("paver", x0, fx + s * 3.0, dw - 1.7, dw + 1.7, KERB + 0.014, Color(0.82, 0.81, 0.79))
	if k != 4:
		_slab("lawn", x0 + s * 0.3, fx - s * 0.4, c.z - w / 2.0 - 1.0, c.z + dz - 0.9, KERB + 0.006, Color(1, 1, 1))
		_slab("lawn", x0 + s * 0.3, fx - s * 0.4, c.z + dz + 0.9, dw - 1.8, KERB + 0.006, Color(1, 1, 1))
	# سياج گدام
	if k == 0 or k == 2 or k == 6:
		for q in [[c.z - w / 2.0 - 3.0, c.z + dz - 1.1], [c.z + dz + 1.1, dw - 2.0]]:
			var l: float = q[1] - q[0]
			var wc := Vector3(x0 + s * 0.25, KERB, (q[0] + q[1]) / 2.0)
			box("brick2" if k == 2 else "wall", wc, Vector3(0.24, 0.95, l), ms, tone, true)
			box("curb", wc + Vector3(0, 0.95, 0), Vector3(0.36, 0.09, l + 0.1), 2.4, trim)
			skirt(wc.x - 0.12, q[0], wc.x + 0.12, q[1], KERB, 0.5, 0.35)
			for e in [q[0], q[1]]:
				box("curb", Vector3(wc.x, KERB, e), Vector3(0.42, 1.25, 0.42), 2.4, trim, true)
		if k == 6:
			for q in [[c.z - w / 2.0 - 3.0, c.z + dz - 1.1], [c.z + dz + 1.1, dw - 2.0]]:
				var z: float = q[0] + 0.3
				while z < q[1]:
					box("steel", Vector3(x0 + s * 0.25, KERB + 1.0, z), Vector3(0.035, 0.8, 0.035), 1.0, Color(0.05, 0.05, 0.055))
					z += 0.16
				hard(Vector3(x0 + s * 0.25, KERB + 1.38, (q[0] + q[1]) / 2.0), Vector3(0.08, 0.76, q[1] - q[0] - 0.3))
				box("steel", Vector3(x0 + s * 0.25, KERB + 1.72, (q[0] + q[1]) / 2.0), Vector3(0.05, 0.05, q[1] - q[0]), 1.0, Color(0.05, 0.05, 0.055))
	# حايط بين الجيران
	var nz: float = c.z - w / 2.0 - 3.4
	var nc := Vector3(s * (HALF + WALK + 14.0), KERB, nz)
	if k % 2 == 0:
		box("wall", nc, Vector3(24, 1.9, 0.22), 4.0, Color(0.72, 0.68, 0.6), true)
		box("curb", nc + Vector3(0, 1.9, 0), Vector3(24.1, 0.08, 0.34), 2.4, Color(0.85, 0.83, 0.8))
		skirt(nc.x - 12, nz - 0.11, nc.x + 12, nz + 0.11, KERB, 0.7)


# محل طابوگ بأبواب رول شتر وسلم حريق وأغراض گدامه
func _shop(s: float, z: float) -> void:
	var f := Vector3(-s, 0, 0)
	var g := Vector3(0, 0, 1)
	var d: float = 11.0
	var c := Vector3(s * (HALF + WALK + 2.6 + d / 2.0), KERB, z)
	var w: float = 17.0
	var h: float = 7.9
	var face: Vector3 = c + f * d / 2.0
	var trim := Color("d8cfbd").srgb_to_linear()
	box("brick", c, Vector3(d, h, w), 2.4, Color(1, 0.97, 0.93), true)
	box("curb", c, Vector3(d + 0.18, 0.5, w + 0.18), 2.4, Color(0.62, 0.60, 0.57))
	box("curb", c + Vector3(0, h, 0), Vector3(d + 0.7, 0.35, w + 0.7), 2.4, trim, true)
	box("curb", c + Vector3(0, 4.72, 0), Vector3(d + 0.24, 0.2, w + 0.24), 2.4, trim)
	skirt(c.x - d / 2.0, c.z - w / 2.0, c.x + d / 2.0, c.z + w / 2.0, KERB, 1.2)
	_slab("paver", s * (HALF + WALK), face.x, z - w / 2.0 - 1.0, z + w / 2.0 + 1.0, KERB + 0.012, Color.WHITE)
	var yaw: float = -PI / 2.0 if s > 0.0 else PI / 2.0
	# ثلاث محلات: كبنك بعرض المحل كله، وباب صغير للطابق الثاني
	var nm: Array = ["أسواق النخلة", "حلويات الجوري", "كهربائيات السلام"]
	var tint: Array = [Color("1f5d3a"), Color("8a1f3d"), Color("1d4470")]
	for i in 3:
		var o: float = -5.9 + i * 4.75
		var sh: MeshInstance3D = still("sh_door_g" if (i + int(absf(z))) % 3 == 1 else "sh_door", face + g * o + f * 0.13 + Vector3(0, 0.02, 0), yaw)
		sh.scale = Vector3(3.75, 1.24, 0.85)
		# إطار وعتبة ولوحة
		for q in [-1.0, 1.0]:
			_bx("curb", face, f, g, 0.20, 0.0, 3.2, o + q * 2.18 - 0.17, o + q * 2.18 + 0.17, 0.1, trim)
		_bx("curb", face, f, g, 0.75, 0.0, 0.10, o - 2.0, o + 2.0, 0.0, Color(0.8, 0.79, 0.76))
		_bx("flat", face, f, g, 0.24, 3.82, 4.62, o - 2.15, o + 2.15, 0.1, tint[i].srgb_to_linear())
		var lb := Label3D.new()
		lb.text = nm[i]
		lb.font = load("res://font.ttf")
		lb.font_size = 96
		lb.outline_size = 0
		lb.pixel_size = 0.0050
		lb.modulate = Color("f6efdf")
		lb.double_sided = false
		lb.shaded = true
		lb.position = face + g * o + f * 0.27 + Vector3(0, 4.22, 0)
		lb.rotation.y = yaw
		lb.visibility_range_end = 70.0
		add_child(lb)
	_door(face + g * 7.85 + Vector3(0, -0.15, 0), f, g, trim, Color("3d2c22").srgb_to_linear())
	for o in [-6.6, -3.3, 0.0, 3.3, 6.6]:
		_window(face + g * o + Vector3(0, 5.15, 0), f, g, 1.5, 1.6, trim, false)
	# مظلة فوگ الواجهة
	for k in 9:
		var a: Vector3 = face + g * (-w / 2.0 + 0.4 + k * 1.8) + Vector3(0, 3.76, 0)
		quad("flat", a, a + g * 1.8, a + g * 1.8 + f * 1.25 - Vector3(0, 0.55, 0), a + f * 1.25 - Vector3(0, 0.55, 0), 1.0, Color(0.34, 0.05, 0.05) if k % 2 == 0 else Color(0.72, 0.68, 0.60), Vector3.UP)
		quad("flat", a - Vector3(0, 0.02, 0), a + g * 1.8 - Vector3(0, 0.02, 0), a + g * 1.8 + f * 1.25 - Vector3(0, 0.57, 0), a + f * 1.25 - Vector3(0, 0.57, 0), 1.0, Color(0.16, 0.05, 0.05), Vector3.DOWN)
	for q in [["box", 1.2, -7.4, 0.2, 3.0, 0.0], ["box", 1.2, -6.7, 0.9, 3.0, 0.0], ["box", 1.2, -7.1, 0.5, 3.0, 0.345], ["crate", 0.8, 4.8, 0.1, 2.0, 0.0], ["crate", 0.8, 4.8, 0.3, 2.0, 0.26], ["gas", 0.7, 7.2, 0.0, 9.0, 0.0], ["truck", 0.9, 1.15, 2.6, 12.0, 0.0]]:
		thing(q[0], face + f * q[1] + g * q[2] + Vector3(0, 0.02 + q[5], 0), q[3], q[4])
	still("table", c - g * (w / 2.0 + 2.4) + f * 3.0, PI / 2.0, true)


var paved: Array = []


func _slab(m: String, x0: float, x1: float, z0: float, z1: float, y: float, c: Color) -> void:
	if m == "paver" or m == "curb":
		paved.append([minf(x0, x1), maxf(x0, x1), minf(z0, z1), maxf(z0, z1)])
	quad(m, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), 3.0, c, Vector3.UP)


func _bx(m: String, p: Vector3, f: Vector3, g: Vector3, out: float, y0: float, y1: float, z0: float, z1: float, back: float, c: Color) -> void:
	# صندوق ملزوگ بالحايط: يطلع out ويدخل back
	var a: Vector3 = p + f * (out - back) / 2.0 + g * (z0 + z1) / 2.0 + Vector3(0, y0, 0)
	var z: Vector3 = f.abs() * (out + back) + g.abs() * absf(z1 - z0) + Vector3(0, y1 - y0, 0)
	box(m, a, z, 2.0, c)


func _window(p: Vector3, f: Vector3, g: Vector3, w: float, h: float, trim: Color, shut: bool) -> void:
	var a: float = w / 2.0
	_bx("glass", p, f, g, 0.015, 0, h, -a, a, 0.1, Color.WHITE)
	for q in [-a - 0.05, a + 0.05]:
		_bx("wall", p, f, g, 0.09, -0.06, h + 0.06, q - 0.06, q + 0.06, 0.1, trim)
	_bx("wall", p, f, g, 0.09, h, h + 0.13, -a - 0.11, a + 0.11, 0.1, trim)
	_bx("curb", p, f, g, 0.17, -0.15, -0.03, -a - 0.17, a + 0.17, 0.1, trim)
	_bx("flat", p, f, g, 0.045, 0, h, -0.025, 0.025, 0.1, trim)
	_bx("flat", p, f, g, 0.045, h * 0.52, h * 0.52 + 0.05, -a, a, 0.1, trim)
	if shut:
		for s in [-1.0, 1.0]:
			_bx("flat", p, f, g, 0.05, 0, h, s * (a + 0.13), s * (a + 0.53), 0.02, Color(0.055, 0.10, 0.09))


func _door(p: Vector3, f: Vector3, g: Vector3, trim: Color, dark: Color) -> void:
	_bx("flat", p, f, g, 0.03, 0.30, 2.45, -0.5, 0.5, 0.1, dark)
	for y in [0.45, 1.45]:
		_bx("flat", p, f, g, 0.05, y, y + 0.8, -0.36, 0.36, 0.1, dark * 1.25)
	for s in [-1.0, 1.0]:
		_bx("wall", p, f, g, 0.10, 0.30, 2.55, s * 0.50, s * 0.62, 0.1, trim)
	_bx("wall", p, f, g, 0.10, 2.45, 2.6, -0.62, 0.62, 0.1, trim)
	_bx("steel", p, f, g, 0.12, 1.28, 1.33, 0.36, 0.42, 0.0, Color(0.7, 0.6, 0.35))
	_bx("curb", p, f, g, 1.1, 0.0, 0.30, -0.9, 0.9, 0.0, Color(0.9, 0.88, 0.85))
	_bx("curb", p, f, g, 1.45, 0.0, 0.15, -0.9, 0.9, 0.0, Color(0.9, 0.88, 0.85))
	hard(p + f * 0.55 + Vector3(0, 0.15, 0), f.abs() * 1.1 + g.abs() * 1.8 + Vector3(0, 0.3, 0))


# سطح قرميد مايل بأربع جهات، ويطلع برّه الحايط
func _roof(c: Vector3, d: float, w: float, h: float, col: Color, solid: bool) -> void:
	var o: float = 0.65
	var a: float = d / 2.0 + o
	var b: float = w / 2.0 + o
	var r: float = maxf(0.3, b - a)
	var y: float = 0.10
	var p: Array = [c + Vector3(-a, y, -b), c + Vector3(a, y, -b), c + Vector3(a, y, b), c + Vector3(-a, y, b)]
	var e: Array = [c + Vector3(0, h, -r), c + Vector3(0, h, r)]
	_slope(p[1], p[2], e[1], e[0], Vector3(1, 1, 0), col)
	_slope(p[3], p[0], e[0], e[1], Vector3(-1, 1, 0), col)
	_slope(p[0], p[1], e[0], e[0], Vector3(0, 1, -1), col)
	_slope(p[2], p[3], e[1], e[1], Vector3(0, 1, 1), col)
	var tr := Color("e4dccb").srgb_to_linear()
	for i in 4:
		var j: int = (i + 1) % 4
		var n: Vector3 = ((p[i] + p[j]) / 2.0 - c) * Vector3(1, 0, 1)
		quad("flat", p[i] + Vector3(0, -0.2, 0), p[j] + Vector3(0, -0.2, 0), p[j], p[i], 2.0, tr, n.normalized())
	quad("flat", p[0] + Vector3(0, -0.2, 0), p[1] + Vector3(0, -0.2, 0), p[2] + Vector3(0, -0.2, 0), p[3] + Vector3(0, -0.2, 0), 2.0, tr * 0.8, Vector3.DOWN)
	if solid:
		var cv := ConvexPolygonShape3D.new()
		cv.points = PackedVector3Array([p[0] - Vector3(0, 0.2, 0), p[1] - Vector3(0, 0.2, 0), p[2] - Vector3(0, 0.2, 0), p[3] - Vector3(0, 0.2, 0), p[0], p[1], p[2], p[3], e[0], e[1]])
		var cs := CollisionShape3D.new()
		cs.shape = cv
		body.add_child(cs)


# وجه مايل بإحداثيات خامة على طول الميلان
func _slope(a: Vector3, b: Vector3, c: Vector3, d: Vector3, up: Vector3, col: Color) -> void:
	var n: Vector3 = (b - a).cross((c + d) * 0.5 - a).normalized()
	if n.dot(up) < 0.0:
		n = -n
	var t: Vector3 = (b - a).normalized()
	var v: Vector3 = n.cross(t)
	if v.y > 0.0:
		v = -v
	var q: Array = _b("tile")
	var l: Array = [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:
		l = [a, c, b, a, d, c]
	for p in l:
		_v(q, p, n, Vector2((p - a).dot(t), (p - a).dot(v)) / 3.4, col, t)


# أرض فارغة: سياج جينكو ينتسلق، قاعدة خرسانة، وشوية طابوگ وبراميل
func _empty_lot(s: float, z: float) -> void:
	var x0: float = s * (HALF + WALK + 0.5)
	var red := Color(0.40, 0.06, 0.06)
	var gray := Color(0.50, 0.56, 0.62)
	var i: int = 0
	var q: float = z - 10.0
	while q < z + 9.9:
		var c := Vector3(x0, KERB + 0.35, q + 1.25)
		quad("metal", c + Vector3(-s * 0.03, 0, -1.25), c + Vector3(-s * 0.03, 0, 1.25), c + Vector3(-s * 0.03, 1.75, 1.25), c + Vector3(-s * 0.03, 1.75, -1.25), 2.4, red if i % 5 == 2 or i % 5 == 3 else gray, Vector3(-s, 0, 0))
		quad("metal", c + Vector3(s * 0.03, 0, -1.25), c + Vector3(s * 0.03, 0, 1.25), c + Vector3(s * 0.03, 1.75, 1.25), c + Vector3(s * 0.03, 1.75, -1.25), 2.4, gray, Vector3(s, 0, 0))
		tube("steel", Vector3(x0, KERB, q), Vector3(x0, KERB + 2.2, q), 0.045, 0.045, 8, Color(0.10, 0.07, 0.055))
		var uv: PackedVector2Array = buf["metal"][2]
		for w in 12:
			uv[uv.size() - 1 - w] += Vector2(0, float((i * 7) % 5) * 0.37)
		buf["metal"][2] = uv
		q += 2.5
		i += 1
	box("steel", Vector3(x0, KERB + 2.10, z), Vector3(0.07, 0.07, 20.0), 1.0, Color(0.10, 0.07, 0.055))
	box("curb", Vector3(x0, KERB, z), Vector3(0.36, 0.36, 20.2), 2.4, Color(0.92, 0.91, 0.88))
	hard(Vector3(x0, KERB + 0.18, z), Vector3(0.36, 0.36, 20.2))
	hard(Vector3(x0, KERB + 1.08, z), Vector3(0.12, 2.17, 20.0))
	skirt(x0 - 0.18, z - 10.0, x0 + 0.18, z + 10.0, KERB, 0.6)
	# منصة شحن وسطحين للتسلق
	_slab("dirt", x0 + s * 0.3, x0 + s * 24.0, z - 10.0, z + 10.0, KERB + 0.006, Color.WHITE)
	var p := Vector3(s * (HALF + WALK + 13.0), KERB, z + 3.0)
	box("curb", p, Vector3(7, 1.15, 5), 2.4, Color(0.9, 0.88, 0.84), true)
	box("brick2", p + Vector3(s * 3.4, 0, -5.0), Vector3(6, 2.7, 5), 2.0, Color(1, 0.95, 0.9), true)
	box("curb", p + Vector3(s * 3.4, 2.7, -5.0), Vector3(6.3, 0.14, 5.3), 2.4, Color(0.9, 0.88, 0.85))
	skirt(p.x - 3.5, p.z - 2.5, p.x + 3.5, p.z + 2.5, KERB)
	skirt(p.x + s * 3.4 - 3.0, p.z - 7.5, p.x + s * 3.4 + 3.0, p.z - 2.5, KERB)
	for e in [["barrel", 4.0, -8.0, 0.0, 22.0], ["barrel", 4.6, -7.6, 1.0, 22.0], ["barrel", 5.3, -8.1, 2.0, 22.0], ["gas", 6.2, -8.0, 0.5, 9.0], ["can", 6.7, -7.7, 0.3, 5.0], ["comp", 9.0, -7.0, 0.7, 180.0], ["shelf", 13.0, -3.0, 0.0, 70.0], ["truck", 7.4, -2.0, 0.6, 12.0], ["box", 8.6, 0.6, 0.2, 3.0], ["box", 8.5, 1.2, 1.1, 3.0], ["crate", 5.5, 5.0, 0.4, 2.0], ["crate", 5.6, 5.6, 0.1, 2.0], ["bags", 3.4, 7.0, 0.3, 30.0]]:
		thing(e[0], Vector3(s * (HALF + WALK + e[1]), KERB + 0.01, z + e[2]), e[3] + (0.0 if s > 0.0 else PI), e[4])
	var sm := MeshInstance3D.new()
	sm.mesh = props.mesh("stump")
	sm.position = Vector3(s * (HALF + WALK + 6.0), KERB - 0.03, z + 8.0)
	add_child(sm)
	# جذع الشجرة صلب بشكله الحقيقي
	var sc := CollisionShape3D.new()
	sc.shape = sm.mesh.create_trimesh_shape()
	sc.position = sm.position
	body.add_child(sc)


# غرض من المجسمات الجاهزة: ينگلب وينداس
func thing(k: String, at: Vector3, yaw: float, kg: float) -> RigidBody3D:
	var m: ArrayMesh = props.mesh(k)
	var a: AABB = m.get_aabb()
	if kg >= 60.0:
		# الثقيل واگف بمكانه وينصعد عليه، وتزحزحه السيارة بس
		var p: Dictionary = _breaker(m, at, minf(a.size.x, a.size.z) * 0.5, a.size.y, kg)
		var b: RigidBody3D = p["n"]
		var bs := BoxShape3D.new()
		bs.size = a.size
		b.get_child(1).shape = bs
		b.get_child(1).position = a.get_center()
		b.rotation.y = yaw
		p["at"] = b.transform
		return b
	var n: RigidBody3D = _loose(m, at, a.size * Vector3(0.96, 1.0, 0.96), kg)
	n.rotation.y = yaw
	n.get_child(0).visibility_range_end = 90.0
	return n


func still(k: String, at: Vector3, yaw: float, solid: bool = false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = props.mesh(k)
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	if solid:
		var a: AABB = n.mesh.get_aabb()
		hard(at + Vector3(0, a.size.y / 2.0, 0), a.size, yaw)
	return n


# ---------- الأعمدة والأسلاك ----------
func _poles() -> void:
	var last: Vector3 = Vector3.INF
	var lx: Dictionary = {}
	var z: float = -LEN + 14.0
	var keep: Dictionary = buf
	while z < LEN - 10.0:
		if absf(z) < 14.0:
			z += 6.0
			continue
		var at := Vector3(-(HALF + 0.85), KERB, z)
		buf = {}
		tube("curb", Vector3(0, -0.3, 0), Vector3(0, 9.4, 0), 0.17, 0.11, 12, Color(0.40, 0.31, 0.23), 1.0)
		box("curb", Vector3(0, 8.7, 0), Vector3(2.3, 0.13, 0.12), 1.0, Color(0.36, 0.28, 0.21))
		for x in [-1.0, -0.4, 0.4, 1.0]:
			tube("flat", Vector3(x, 8.83, 0), Vector3(x, 9.0, 0), 0.045, 0.03, 6, Color(0.35, 0.18, 0.12))
		if int(z) % 3 == 0:
			tube("steel", Vector3(0.36, 7.0, 0), Vector3(0.36, 7.95, 0), 0.24, 0.24, 14, Color(0.42, 0.44, 0.45))
		tube("steel", Vector3(0, 6.6, 0), Vector3(1.9, 7.0, 0), 0.035, 0.03, 6, Color(0.42, 0.43, 0.44))
		box("steel", Vector3(2.1, 6.95, 0), Vector3(0.7, 0.10, 0.24), 1.0, Color(0.45, 0.46, 0.47))
		var pl: Dictionary = _breaker(_take(), at, 0.17, 9.4, 230.0)
		lx[z] = pl
		if last != Vector3.INF and z - last.z < 40.0:
			var im: Dictionary = buf
			buf = {}
			for x in [-1.0, -0.4, 0.4, 1.0]:
				_wire(last + Vector3(x, 9.0, 0), at + Vector3(x, 9.0, 0), 0.55)
			var wi := MeshInstance3D.new()
			wi.mesh = _take()
			wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(wi)
			pl["wires"].append(wi)
			poles[poles.size() - 2]["wires"].append(wi)
			buf = im
		last = at
		z += 27.0
	# أعمدة ضوا معدن بالجهة الثانية
	z = -LEN + 26.0
	while z < LEN - 10.0:
		if absf(z) > 14.0:
			buf = {}
			tube("steel", Vector3(0, -0.2, 0), Vector3(0, 7.6, 0), 0.11, 0.07, 12, Color(0.50, 0.52, 0.53))
			box("steel", Vector3(0, 0, 0), Vector3(0.42, 0.10, 0.42), 1.0, Color(0.40, 0.41, 0.42))
			tube("steel", Vector3(0, 7.5, 0), Vector3(-2.2, 7.95, 0), 0.055, 0.045, 8, Color(0.50, 0.52, 0.53))
			box("steel", Vector3(-2.5, 7.9, 0), Vector3(0.8, 0.12, 0.28), 1.0, Color(0.42, 0.43, 0.44))
			_breaker(_take(), Vector3(HALF + 0.75, KERB, z), 0.12, 7.7, 120.0)
		z += 31.0
		z += 0.0
	z = -LEN + 40.0
	while z < LEN - 20.0:
		if absf(z) > 13.0:
			var l: Dictionary = _breaker(props.mesh("lamp"), Vector3(-(HALF + 0.7), KERB, z), 0.12, 3.9, 90.0)
			l["n"].get_child(0).visibility_range_end = 120.0
		z += 27.0
	buf = keep


func _wire(a: Vector3, b: Vector3, sag: float) -> void:
	var p: Vector3 = a
	for i in range(1, 9):
		var t: float = i / 8.0
		var q: Vector3 = a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		tube("flat", p, q, 0.014, 0.014, 3, Color(0.02, 0.02, 0.02))
		p = q


# غرض واگف ما يتحرك لحد ما تدعمه السيارة بقوة
func _breaker(m: ArrayMesh, at: Vector3, r: float, h: float, kg: float) -> Dictionary:
	var n := RigidBody3D.new()
	n.freeze = true
	n.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	n.mass = kg
	n.collision_layer = 1
	n.collision_mask = 1 | 2
	n.linear_damp = 0.1
	n.angular_damp = 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = m
	n.add_child(mi)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	cs.shape = cy
	cs.position.y = h / 2.0
	n.add_child(cs)
	n.position = at
	add_child(n)
	var d: Dictionary = {"n": n, "at": n.transform, "r": r, "h": h, "free": 0.0, "wires": [], "kg": kg}
	poles.append(d)
	return d


# ترجع الأعمدة لمكانها بعد 20 ثانية
func step(dt: float) -> void:
	for p in poles:
		if p["free"] > 0.0:
			p["free"] -= dt
			if p["free"] <= 0.0:
				p["n"].freeze = true
				p["n"].collision_layer = 1
				p["n"].transform = p["at"]
				for w in p["wires"]:
					w.visible = true


func strike(p: Dictionary, v: Vector3, at: Vector3) -> void:
	var n: RigidBody3D = p["n"]
	p["free"] = 20.0
	n.freeze = false
	# بعد الكسر ما يوگف السيارة: ثقله خفيف وتگدر تصعد عليه
	n.apply_impulse(v * p["kg"] * 0.55 + Vector3(0, p["kg"] * 1.2, 0), at - n.global_position)
	for w in p["wires"]:
		w.visible = false


# ---------- أغراض ----------
func _props() -> void:
	var keep: Dictionary = buf
	# حنفيات حريق
	for q in [[HALF + 0.6, 24.0], [-HALF - 0.6, -52.0], [HALF + 0.6, -96.0]]:
		_breaker(props.mesh("hydrant"), Vector3(q[0], KERB, q[1]), 0.15, 0.80, 60.0)
	# حاويات وبراميل نفايات تنگلب
	for q in [[HALF + 1.1, 40.0], [HALF + 1.2, 40.9], [-HALF - 1.1, 70.0], [-HALF - 1.1, -34.0], [HALF + 1.1, -66.0], [HALF + 1.2, -66.9], [-HALF - 1.0, 122.0]]:
		buf = {}
		var c2 := [Color(0.03, 0.09, 0.05), Color(0.04, 0.05, 0.06)][int(absf(q[1])) % 2] as Color
		box("flat", Vector3(0, 0.05, 0), Vector3(0.56, 0.86, 0.60), 1.0, c2)
		box("flat", Vector3(0, 0.90, 0), Vector3(0.62, 0.07, 0.68), 1.0, c2 * 1.5)
		tube("flat", Vector3(-0.25, 0.1, -0.28), Vector3(0.25, 0.1, -0.28), 0.1, 0.1, 10, Color(0.02, 0.02, 0.02))
		_loose(_take(), Vector3(q[0], KERB + 0.02, q[1]), Vector3(0.58, 0.95, 0.62), 14.0)
	# أقماع
	for i in 5:
		buf = {}
		tube("flat", Vector3(0, 0.04, 0), Vector3(0, 0.30, 0), 0.15, 0.095, 14, Color(0.80, 0.14, 0.02))
		tube("flat", Vector3(0, 0.30, 0), Vector3(0, 0.44, 0), 0.095, 0.066, 14, Color(0.85, 0.85, 0.85))
		tube("flat", Vector3(0, 0.44, 0), Vector3(0, 0.66, 0), 0.066, 0.02, 14, Color(0.80, 0.14, 0.02))
		box("flat", Vector3.ZERO, Vector3(0.38, 0.04, 0.38), 1.0, Color(0.03, 0.03, 0.03))
		_loose(_take(), Vector3(6.9 - i * 0.55, 0.02, 56.5 + i * 2.1), Vector3(0.34, 0.62, 0.34), 3.0)
	buf = keep
	# مسقف باص ومصطبات
	var b := Vector3(HALF + 2.3, KERB, -28.0)
	for z in [-1.9, 1.9]:
		for x in [-0.6, 0.6]:
			tube("steel", b + Vector3(x, 0, z), b + Vector3(x, 2.4, z), 0.04, 0.04, 8, Color(0.10, 0.11, 0.12))
	box("steel", b + Vector3(0, 2.4, 0), Vector3(1.7, 0.09, 4.4), 2.0, Color(0.13, 0.15, 0.17), true)
	quad("glass", b + Vector3(0.6, 0.35, -1.85), b + Vector3(0.6, 0.35, 1.85), b + Vector3(0.6, 2.2, 1.85), b + Vector3(0.6, 2.2, -1.85), 1.0, Color(2, 2.2, 2.4), Vector3(-1, 0, 0))
	quad("glass", b + Vector3(0.61, 0.35, -1.85), b + Vector3(0.61, 0.35, 1.85), b + Vector3(0.61, 2.2, 1.85), b + Vector3(0.61, 2.2, -1.85), 1.0, Color(2, 2.2, 2.4), Vector3(1, 0, 0))
	hard(b + Vector3(0.6, 1.2, 0), Vector3(0.1, 2.4, 3.8))
	for q in [b + Vector3(0.25, 0, 0), Vector3(-HALF - 2.6, KERB, 36), Vector3(-HALF - 2.6, KERB, -74)]:
		for k in 3:
			box("curb", q + Vector3(-0.17 + k * 0.17, 0.44, 0), Vector3(0.14, 0.05, 1.9), 1.0, Color(0.42, 0.25, 0.14))
		for z in [-0.7, 0.7]:
			box("steel", q + Vector3(0, 0, z), Vector3(0.44, 0.44, 0.07), 1.0, Color(0.07, 0.07, 0.08))
		hard(q + Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 1.9))
		skirt(q.x - 0.25, q.z - 0.95, q.x + 0.25, q.z + 0.95, KERB, 0.35)
	# مطبّات وحافة نزول: منحدر خشب للقفز
	var rp := Vector3(-3.9, 0, 96.0)
	var pts := PackedVector3Array([rp + Vector3(-1.5, 0, -2.6), rp + Vector3(1.5, 0, -2.6), rp + Vector3(1.5, 0, 2.6), rp + Vector3(-1.5, 0, 2.6), rp + Vector3(1.5, 0.85, 2.6), rp + Vector3(-1.5, 0.85, 2.6)])
	quad("curb", pts[0], pts[1], pts[4], pts[5], 1.4, Color(0.55, 0.40, 0.26), Vector3.UP)
	quad("curb", pts[2], pts[3], pts[5], pts[4], 1.4, Color(0.40, 0.30, 0.2), Vector3(0, 0, 1))
	tri("curb", pts[1], pts[2], pts[4], Vector3.RIGHT, 1.4, [Color(0.4, 0.3, 0.2), Color(0.4, 0.3, 0.2), Color(0.4, 0.3, 0.2)])
	tri("curb", pts[0], pts[3], pts[5], Vector3.LEFT, 1.4, [Color(0.4, 0.3, 0.2), Color(0.4, 0.3, 0.2), Color(0.4, 0.3, 0.2)])
	var cv := ConvexPolygonShape3D.new()
	cv.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = cv
	body.add_child(cs)


func _loose(m: ArrayMesh, at: Vector3, z: Vector3, kg: float) -> RigidBody3D:
	var n := RigidBody3D.new()
	n.mass = kg
	n.collision_layer = 4
	n.collision_mask = 1 | 2 | 4
	n.can_sleep = true
	var mi := MeshInstance3D.new()
	mi.mesh = m
	n.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = z
	cs.shape = bs
	cs.position.y = z.y / 2.0
	n.add_child(cs)
	n.position = at
	add_child(n)
	return n


# ---------- البعيد ----------
func _far() -> void:
	# تلال ناعمة حوالين الشارع
	var q: Array = _b("ground")
	var st: float = 26.0
	for i in range(-24, 24):
		for j in range(-26, 26):
			var a := Vector2(i * st, j * st)
			if absf(a.x + st / 2.0) < WIDE - 20.0 and absf(a.y + st / 2.0) < LEN - 30.0:
				continue
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p: Vector2 = a + Vector2(k[0], k[1]) * st
				var h: float = hill(p)
				var n := Vector3(hill(p - Vector2(8, 0)) - hill(p + Vector2(8, 0)), 16.0, hill(p - Vector2(0, 8)) - hill(p + Vector2(0, 8))).normalized()
				var gr: float = clampf(0.75 + 0.25 * sin(p.x * 0.03) * cos(p.y * 0.023), 0.0, 1.0)
				_v(q, Vector3(p.x, h, p.y), n, p / 9.0, Color(0.80, 0.88, 0.62).lerp(Color(1.0, 0.95, 0.78), gr), Vector3.RIGHT)
	# عمارات بعيدة بالضباب
	for i in 12:
		var a2: float = -0.62 + i * 0.115
		var d: float = rng.randf_range(430, 560)
		var c := Vector3(sin(a2) * d, 0, cos(a2) * d)
		var h3: float = rng.randf_range(26, 58) + (24.0 if i % 5 == 2 else 0.0)
		var w: float = rng.randf_range(20, 38)
		var tone := Color(0.26, 0.33, 0.42) * rng.randf_range(0.85, 1.2)
		box("flat", c, Vector3(w, h3, 24), 18.0, tone)
		var y: float = 5.0
		while y < h3 - 3.0:
			quad("flat", c + Vector3(-w / 2.0 + 1.5, y, -12.2), c + Vector3(w / 2.0 - 1.5, y, -12.2), c + Vector3(w / 2.0 - 1.5, y + 1.9, -12.2), c + Vector3(-w / 2.0 + 1.5, y + 1.9, -12.2), 1.0, tone * 0.62, Vector3(0, 0, -1))
			y += 4.2


func hill(p: Vector2) -> float:
	var d: float = Vector2(maxf(0.0, absf(p.x) - WIDE), maxf(0.0, absf(p.y) - LEN + 4.0)).length()
	if d <= 0.0:
		return -0.5
	var n: float = 0.55 + 0.32 * sin(p.x * 0.017 + 1.3) * cos(p.y * 0.013) + 0.22 * sin(p.x * 0.031 - p.y * 0.024 + 2.0) + 0.12 * sin(p.y * 0.051 + p.x * 0.02)
	return -0.1 + maxf(0.06, n) * (smoothstep(0.0, 150.0, d) * 21.0 + smoothstep(140.0, 380.0, d) * 26.0)


# ---------- النبات ----------
func _card(m: String, c: Vector3, x: Vector3, y: Vector3, n: Vector3, col: Color, sw: float) -> void:
	var q: Array = _b(m)
	var k := Color(col.r, col.g, col.b, sw)
	var p: Array = [c - x - y, c + x - y, c + x + y, c - x + y]
	var u: Array = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		_v(q, p[i], n, u[i], k, x.normalized())


func _tree(seed_v: int, tall: float, wide: float) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	buf = {}
	var bark := Color(0.30, 0.23, 0.17)
	var top := Vector3(r.randf_range(-0.3, 0.3), tall * 0.45, r.randf_range(-0.3, 0.3))
	tube("curb", Vector3(0, -0.2, 0), top * 0.5, 0.21, 0.16, 9, bark, 1.0)
	tube("curb", top * 0.5, top, 0.16, 0.13, 9, bark, 1.0)
	var mid := Vector3(0, tall * 0.68, 0)
	for i in 6:
		var a: float = TAU * i / 6.0 + r.randf_range(-0.3, 0.3)
		tube("curb", top, mid + Vector3(cos(a) * wide * 0.55, r.randf_range(-0.2, 0.9), sin(a) * wide * 0.55), 0.09, 0.03, 6, bark, 1.0)
	for i in 34:
		var v := Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized()
		var rad: float = r.randf_range(0.55, 0.92)
		var p: Vector3 = mid + v * Vector3(wide, tall * 0.29, wide) * rad
		var b := Basis(Quaternion(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * TAU))
		var sz: float = wide * r.randf_range(0.42, 0.60)
		var lit: float = 0.62 + 0.42 * clampf(v.y * 0.5 + 0.5, 0.0, 1.0) * rad + r.randf_range(-0.06, 0.06)
		_card("leaf", p, b.x * sz, b.y * sz, (v + Vector3(0, 0.35, 0)).normalized(), Color(lit, lit, lit * 0.92), 0.7)
	return _take()


func _palm(seed_v: int, h: float) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	buf = {}
	var bend: float = r.randf_range(0.3, 1.0)
	var p := Vector3(0, -0.2, 0)
	for i in 14:
		var t: float = (i + 1) / 14.0
		var q := Vector3(bend * t * t, h * t, 0)
		tube("curb", p, q, 0.21 - 0.07 * t + 0.02, 0.21 - 0.07 * t - 0.02, 10, Color(0.40, 0.32, 0.23) * r.randf_range(0.85, 1.1), 0.8)
		p = q
	for i in 36:
		var a: float = TAU * i / 36.0 * 7.0 + r.randf_range(-0.15, 0.15)
		var up: float = lerpf(1.25, -0.75, i / 35.0)
		var d := Vector3(cos(a), 0, sin(a))
		var side: Vector3 = d.cross(Vector3.UP)
		var c: Vector3 = p
		var l: float = r.randf_range(2.7, 3.5)
		var an: float = up
		var old: bool = i > 30
		var col := Color(0.95, 1.0, 0.9) if not old else Color(1.5, 1.15, 0.75)
		var qb: Array = _b("frond")
		for k in 5:
			var n: Vector3 = c + (d * cos(an) + Vector3.UP * sin(an)) * l / 5.0
			var nor: Vector3 = (Vector3.UP * cos(an) - d * sin(an)).normalized()
			var u0: float = k / 5.0
			var u1: float = (k + 1) / 5.0
			var w: float = 0.40
			for s in [-1.0, 1.0]:
				# نصين ينزلون شوي مثل حرف V
				var o0: Vector3 = side * s * w - nor * 0.22
				var v0: float = 0.5 + 0.5 * s
				var pts: Array = [[c, u0, 0.5], [n, u1, 0.5], [n + o0, u1, v0], [c, u0, 0.5], [n + o0, u1, v0], [c + o0, u0, v0]]
				for z in pts:
					_v(qb, z[0], (nor + side * s * 0.4).normalized(), Vector2(z[1], z[2]), Color(col.r, col.g, col.b, u1), d)
			c = n
			an -= 0.24 + 0.10 * k
	return _take()


func _many(m: ArrayMesh, all: Array, far: float = 0.0, sh: bool = true, near: float = 0.0) -> void:
	var g: Dictionary = {}
	for t in all:
		var k := Vector2i(int(floorf(t.origin.x / 40.0)), int(floorf(t.origin.z / 40.0)))
		if not g.has(k):
			g[k] = []
		g[k].append(t)
	for k in g:
		var l: Array = g[k]
		var c := Vector3((k.x + 0.5) * 40.0, 0, (k.y + 0.5) * 40.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, Transform3D(l[i].basis, l[i].origin - c))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = c
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = far
		n.visibility_range_begin = near
		add_child(n)


func _tf(p: Vector3, k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k), p)


func _plants() -> void:
	var a: Array = [[], []]
	var pa: Array = [[], []]
	var nt: int = 0
	for s in [-1.0, 1.0]:
		var z: float = -LEN + 20.0
		var i: int = 0
		while z < LEN - 12.0:
			if absf(z) > 17.0:
				var at := Vector3(s * (HALF + WALK + rng.randf_range(2.0, 4.0)), KERB, z + rng.randf_range(-2, 2))
				if i % 3 == 1:
					pa[i % 2].append(_tf(at, rng.randf_range(0.9, 1.15)))
				else:
					a[1 if nt % 4 == 1 else 0].append(_tf(at, rng.randf_range(0.8, 1.15)))
					nt += 1
				_post(at)
			i += 1
			z += rng.randf_range(12.0, 19.0)
		for k in 26:
			var q := Vector3(s * rng.randf_range(40, 74), KERB, rng.randf_range(-LEN, LEN))
			if absf(q.z) > 14.0:
				(pa[k % 2] if k % 3 == 0 else a[1 if k % 9 == 1 else 0]).append(_tf(q, rng.randf_range(0.8, 1.5)))
	for k in 90:
		var hp := Vector2(rng.randf_range(-300, 300), rng.randf_range(-420, 420))
		if hill(hp) > 1.0:
			a[0].append(_tf(Vector3(hp.x, hill(hp) - 0.2, hp.y), rng.randf_range(0.7, 1.7)))
	for i in 2:
		for q in [0, 1]:
			var near: Array = []
			for t in a[i]:
				if (absf(t.origin.x) < 38.0) == (q == 0):
					near.append(t)
			# القريب كامل، والبعيد بدون أغصان وبدون ظل
			if q == 0:
				_many(props.mesh(["oak", "jaca"][i]), near, 85.0, true)
			_many(props.mesh(["oak", "jaca"][i], 1), near, 0.0, false, 85.0 if q == 0 else 0.0)
	_many(_palm(2, 8.5), pa[0])
	_many(_palm(4, 10.5), pa[1])
	# شجيرات يم البيوت
	buf = {}
	for i in 9:
		var v := Vector3(rng.randfn(), absf(rng.randfn()) * 0.8, rng.randfn()).normalized()
		var b := Basis(Quaternion(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf() * TAU))
		_card("bush", v * 0.38 + Vector3(0, 0.3, 0), b.x * 0.5, b.y * 0.5, (v + Vector3.UP * 0.4).normalized(), Color(0.9, 0.9, 0.85) * (0.7 + 0.4 * v.y), 0.4)
	var bm: ArrayMesh = _take()
	var bl: Array = []
	for i in 90:
		var s2: float = 1.0 if i % 2 == 0 else -1.0
		var q2 := Vector3(s2 * (HALF + WALK + rng.randf_range(6.2, 8.2)), KERB, rng.randf_range(-LEN + 10, LEN - 10))
		if absf(q2.z) > 16.0 and _free(q2, 0.5):
			bl.append(_tf(q2, rng.randf_range(0.7, 1.25)))
	_many(bm, bl)
	# عشب يابس
	buf = {}
	var gms: Array = []
	for v in 4:
		buf = {}
		for k in 2:
			var d := Vector3(cos(k * 1.57 + v), 0, sin(k * 1.57 + v))
			_card("grass", Vector3(0, 0.22, 0), d * 0.30, Vector3(0, 0.24, 0), Vector3.UP, Color(1, 1, 1), 0.5)
		var uv: PackedVector2Array = buf["grass"][2]
		for k in uv.size():
			uv[k] = uv[k] * 0.496 + Vector2(v % 2, v / 2) * 0.5 + Vector2(0.002, 0.002)
		buf["grass"][2] = uv
		gms.append(_take())
	for part in 8:
		var gl: Array = []
		for i in 420:
			var s3: float = 1.0 if part % 2 == 0 else -1.0
			var z0: float = -LEN + (part / 2) * LEN * 0.5
			var q3 := Vector3(s3 * (HALF + WALK + 0.15 + pow(rng.randf(), 1.8) * 28.0), KERB, z0 + rng.randf() * LEN * 0.5)
			if absf(q3.z) > CROSS + 4.5 and _free(q3, 0.32):
				gl.append(_tf(q3, rng.randf_range(0.5, 1.25)))
		for v in 4:
			var part_l: Array = []
			for i in range(v, gl.size(), 4):
				part_l.append(gl[i])
			_many(gms[v], part_l, 58.0, false)


# ماكو بناية أو حايط بهاي النقطة
func _free(p: Vector3, r: float) -> bool:
	for q in paved:
		if p.x > q[0] - r and p.x < q[1] + r and p.z > q[2] - r and p.z < q[3] + r:
			return false
	for c in body.get_children():
		var sh: Shape3D = c.shape
		if sh is BoxShape3D and c.position.y + sh.size.y * 0.5 > KERB + 0.1:
			var d: Vector3 = (p - c.position).abs()
			if d.x < sh.size.x * 0.5 + r and d.z < sh.size.z * 0.5 + r:
				return false
	return true


func _post(at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.2
	cy.height = 6.0
	cs.shape = cy
	cs.position = at + Vector3(0, 3, 0)
	body.add_child(cs)
