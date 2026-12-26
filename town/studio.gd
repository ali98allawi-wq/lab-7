extends Node3D
# غرف العرض: كراج مضوّي للسيارات، وغرفة ملابس. تنبني تحت المدينة ونشوفها من القوائم

const DEEP := Vector3(0, -430, 0)
var game: Node = null
var kind: String = ""
var n: Node3D = null
var env: Environment = null
var old_env: Environment = null
var on: bool = false
var mats: Dictionary = {}


func _m(hex: String, rough: float = 0.6, glow: float = 0.0, metal: float = 0.0) -> StandardMaterial3D:
	var k: String = "%s%.2f%.1f%.1f" % [hex, rough, glow, metal]
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(hex)
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = Color(hex)
			m.emission_energy_multiplier = glow
		mats[k] = m
	return mats[k]


func _box(at: Vector3, z: Vector3, m: Material, yw: float = 0.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = z
	b.material = m
	return _put(b, at, Vector3(0, yw, 0))


func _put(b: Mesh, at: Vector3, r: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = b
	i.position = at
	i.rotation = r
	n.add_child(i)
	return i


func _cyl(at: Vector3, r: float, h: float, m: Material, r2: float = -1.0, seg: int = 40) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0.0 else r2
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 0
	c.material = m
	return _put(c, at)


func _omni(at: Vector3, c: String, e: float, r: float) -> void:
	var o := OmniLight3D.new()
	o.position = at
	o.light_color = Color(c)
	o.light_energy = e
	o.omni_range = r
	o.shadow_enabled = false
	n.add_child(o)


func _spot(at: Vector3, to: Vector3, c: String, e: float, ang: float) -> void:
	var o := SpotLight3D.new()
	o.light_color = Color(c)
	o.light_energy = e
	o.spot_range = 12.0
	o.spot_angle = ang
	o.shadow_enabled = true
	o.shadow_blur = 1.6
	n.add_child(o)
	o.look_at_from_position(at, to, Vector3.FORWARD)


# گاع لامعة ببلاطات كبيرة
func _floor(z: Vector2, a: String, b: String, cell: float) -> void:
	var s := Shader.new()
	s.code = "shader_type spatial;\nuniform vec3 a : source_color;\nuniform vec3 b : source_color;\nuniform float cell = 1.2;\nvarying vec3 w;\nvoid vertex() { w = VERTEX; }\nvoid fragment() { vec2 q = w.xz / cell; vec2 f = abs(fract(q) - 0.5); float l = smoothstep(0.488, 0.496, max(f.x, f.y)); float h = fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 43758.5); ALBEDO = mix(a * (0.93 + 0.14 * h), b, l); ROUGHNESS = mix(0.16 + 0.06 * h, 0.7, l); SPECULAR = 0.6; }"
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("a", Color(a))
	m.set_shader_parameter("b", Color(b))
	m.set_shader_parameter("cell", cell)
	var p := PlaneMesh.new()
	p.size = z
	p.material = m
	_put(p, Vector3.ZERO)


var got: Dictionary = {}


func _build(k: String) -> void:
	if n != null:
		n.visible = false
	kind = k
	if got.has(k):
		n = got[k][0]
		env = got[k][1]
		return
	n = Node3D.new()
	add_child(n)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b0d11")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	if k == "garage":
		_garage()
	else:
		_ward()
	var rp := ReflectionProbe.new()
	rp.size = Vector3(17, 5.2, 27)
	rp.position = Vector3(0, 2.0, 0)
	rp.origin_offset = Vector3(0, -0.6, 0)
	rp.interior = true
	rp.box_projection = true
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.intensity = 0.75
	n.add_child(rp)
	got[k] = [n, env]


func _garage() -> void:
	env.ambient_light_color = Color("c4d2e2")
	env.ambient_light_energy = 0.85
	_floor(Vector2(17, 26), "565d66", "2a2e34", 1.7)
	var wall := _m("4c5560", 0.8)
	var dark := _m("23282f", 0.6)
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 8.4, 2.6, 2.2), Vector3(0.2, 5.4, 21.4), wall)
		_box(Vector3(0, 2.6, -8.4 if s < 0.0 else 12.8), Vector3(17, 5.4, 0.2), wall)
		_box(Vector3(s * 8.25, 0.55, 2.2), Vector3(0.12, 1.1, 21.2), dark)
		_box(Vector3(s * 8.18, 1.14, 2.2), Vector3(0.05, 0.05, 21.2), _m("ffb531", 0.5, 2.2))
	_box(Vector3(0, 0.55, -8.25), Vector3(16.8, 1.1, 0.12), dark)
	_box(Vector3(0, 1.14, -8.18), Vector3(16.8, 0.05, 0.05), _m("ffb531", 0.5, 2.2))
	_box(Vector3(0, 4.25, 2.2), Vector3(17, 0.2, 21.4), dark)
	# أضوية السقف: خلية نحل
	var led := BoxMesh.new()
	led.size = Vector3(1.12, 0.05, 0.075)
	led.material = _m("f2f7ff", 0.5, 4.2)
	var l: Array[Transform3D] = []
	for i in range(-3, 4):
		for j in range(-2, 3):
			var c := Vector3(float(i) * 1.95, 4.10, float(j) * 2.25 + (1.125 if posmod(i, 2) == 1 else 0.0))
			for q in 3:
				var a: float = PI / 3.0 * float(q) + PI / 6.0
				l.append(Transform3D(Basis(Vector3.UP, PI / 2.0 - a), c + Vector3(cos(a), 0, sin(a)) * 1.125))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = led
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	n.add_child(mi)
	# منصة السيارة وحلقتها
	_cyl(Vector3(0, 0.03, 0), 3.35, 0.06, _m("22262c", 0.35))
	var t := TorusMesh.new()
	t.inner_radius = 3.33
	t.outer_radius = 3.41
	t.rings = 72
	t.ring_segments = 6
	t.material = _m("ffb531", 0.5, 2.6)
	_put(t, Vector3(0, 0.05, 0))
	# دواليب العدد
	for i in 4:
		var x: float = -5.7 + float(i) * 1.5
		_box(Vector3(x, 0.62, -7.75), Vector3(1.42, 1.1, 0.75), _m("a3231f" if i % 2 == 0 else "262b32", 0.35))
		for d in 4:
			_box(Vector3(x, 0.24 + float(d) * 0.26, -7.36), Vector3(1.22, 0.03, 0.03), _m("c9ced4", 0.3, 0.0, 0.8))
	_box(Vector3(-3.45, 1.2, -7.75), Vector3(6.1, 0.07, 0.85), _m("8a6a45", 0.6))
	_box(Vector3(-3.45, 2.35, -8.22), Vector3(5.8, 1.5, 0.06), _m("39414b", 0.8))
	for i in 9:
		var h: float = [0.55, 0.4, 0.62, 0.35, 0.5, 0.7, 0.42, 0.58, 0.38][i]
		_box(Vector3(-5.9 + float(i) * 0.61, 2.75 - h / 2.0, -8.16), Vector3(0.07, h, 0.04), _m("d3d8dd", 0.3, 0.0, 0.8))
		_box(Vector3(-5.9 + float(i) * 0.61, 2.72 - h, -8.15), Vector3(0.13, 0.16, 0.05), _m(["c8261c", "ffb531", "2f6fd0"][i % 3], 0.5))
	# تايرات مرصوصة
	var ty := TorusMesh.new()
	ty.inner_radius = 0.20
	ty.outer_radius = 0.37
	ty.rings = 28
	ty.ring_segments = 10
	ty.material = _m("17181a", 0.9)
	for s in 3:
		for i in 4 - s % 2:
			var o := _put(ty, Vector3(2.4 + float(s) * 0.92, 0.12 + float(i) * 0.235, -7.55 + float(s % 2) * 0.12))
			o.scale = Vector3(1, 1.35, 1)
			_cyl(o.position, 0.2, 0.17, _m("b9bfc6", 0.3, 0.0, 0.9), -1.0, 20)
	# باب الكراج
	for i in 9:
		_box(Vector3(5.9, 0.28 + float(i) * 0.42, -8.2), Vector3(3.7, 0.38, 0.1), _m("4a525c", 0.45, 0.0, 0.4))
	# براميل
	for q in [[-7.4, -5.9, "2f6fd0"], [-7.5, -5.1, "c9851a"], [7.5, -5.4, "2f6fd0"]]:
		_cyl(Vector3(q[0], 0.46, q[1]), 0.3, 0.92, _m(q[2], 0.4), -1.0, 24)
		for y in [0.3, 0.62]:
			_cyl(Vector3(q[0], y, q[1]), 0.315, 0.03, _m(q[2], 0.4), -1.0, 24)
	_spot(Vector3(1.6, 3.95, 3.0), Vector3(0, 0.4, 0), "ffffff", 6.5, 52.0)
	_omni(Vector3(-4.4, 3.4, 3.6), "dce9ff", 3.2, 10.0)
	_omni(Vector3(4.6, 3.4, 4.0), "fff1dc", 3.2, 10.0)
	_omni(Vector3(0, 3.0, -5.0), "ffd9a0", 3.0, 9.5)


func _ward() -> void:
	env.background_color = Color("181410")
	env.ambient_light_color = Color("fff0de")
	env.ambient_light_energy = 0.58
	_floor(Vector2(11, 11), "8d7f70", "5d5348", 1.15)
	var wall := _m("cfc4b4", 0.9)
	var wood := _m("5b4030", 0.55)
	var gold := _m("c9a25a", 0.3, 0.0, 0.8)
	for s in [-1.0, 1.0]:
		_box(Vector3(s * 5.4, 1.9, 0), Vector3(0.2, 4.0, 11), wall)
	_box(Vector3(0, 1.9, -4.4), Vector3(11, 4.0, 0.2), wall)
	_box(Vector3(0, 1.9, 5.4), Vector3(11, 4.0, 0.2), wall)
	_box(Vector3(0, 3.95, 0), Vector3(11, 0.2, 11), _m("efe7da", 0.9))
	# أضلاع خشب على الحايط
	var rb := BoxMesh.new()
	rb.size = Vector3(0.07, 3.8, 0.07)
	rb.material = wood
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = rb
	mm.instance_count = 74
	for i in 74:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-5.2 + float(i) * 0.1425, 1.9, -4.27)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	n.add_child(mi)
	# خانات مضوية بيها أطقم معلقة
	var pg: Script = load("res://pages.gd")
	var ks: Array = ["x7c", "x6d", "x12", "x4", "x9b", "x10"]
	for i in 6:
		var x: float = -4.35 + float(i) * 1.74
		_box(Vector3(x, 1.55, -4.16), Vector3(1.42, 2.7, 0.1), _m("e9dfd0", 0.9))
		_box(Vector3(x, 2.93, -3.93), Vector3(1.5, 0.06, 0.56), wood)
		_box(Vector3(x, 0.2, -3.93), Vector3(1.5, 0.4, 0.56), wood)
		for s in [-0.74, 0.74]:
			_box(Vector3(x + s, 1.55, -3.93), Vector3(0.05, 2.75, 0.56), wood)
		_box(Vector3(x, 2.87, -3.74), Vector3(1.38, 0.03, 0.05), _m("fff3da", 0.5, 3.6))
		_box(Vector3(x, 2.62, -3.93), Vector3(1.4, 0.03, 0.03), gold)
		var q := QuadMesh.new()
		q.size = Vector2(1.95, 1.95)
		var m := StandardMaterial3D.new()
		m.albedo_texture = pg.tex(ks[i])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.roughness = 0.9
		q.material = m
		_put(q, Vector3(x, 1.52, -3.9))
	# ستاند ملابس على الجوانب
	for s in [-1.0, 1.0]:
		for z in [-1.6, 1.4]:
			_box(Vector3(s * 4.5, 1.5, z), Vector3(0.04, 0.04, 2.3), gold)
			for e in [-1.1, 1.1]:
				_box(Vector3(s * 4.5, 0.75, z + e), Vector3(0.04, 1.5, 0.04), gold)
			for i in 11:
				var c: String = ["22304a", "6b1a28", "e8e8e6", "3a4a3a", "8b9096", "c3ad8a", "1d1f23", "2a57a5", "a02025", "5b6340", "d9d2c4"][(i * 3 + int(z * 10.0)) % 11]
				_box(Vector3(s * 4.5, 1.08, z - 1.0 + float(i) * 0.2), Vector3(0.5, 0.74, 0.07), _m(c, 0.95), 0.12 * sin(float(i) * 2.1))
	# كنبة وطاولة
	_cyl(Vector3(-3.0, 0.24, -2.3), 0.52, 0.42, _m("7a2f34", 0.85), 0.5)
	_cyl(Vector3(3.1, 0.24, -2.4), 0.52, 0.42, _m("7a2f34", 0.85), 0.5)
	# المنصة
	_cyl(Vector3(0, 0.05, 0), 0.92, 0.10, _m("f0e9dd", 0.35), 0.9)
	var t := TorusMesh.new()
	t.inner_radius = 0.90
	t.outer_radius = 0.95
	t.rings = 64
	t.ring_segments = 6
	t.material = _m("ffe1ac", 0.5, 2.8)
	_put(t, Vector3(0, 0.03, 0))
	for x in [-2.6, 0.0, 2.6]:
		_box(Vector3(x, 3.83, -0.4), Vector3(0.09, 0.05, 6.4), _m("fff6e6", 0.5, 3.4))
	_spot(Vector3(1.0, 3.7, 2.4), Vector3(0, 0.9, 0), "fff4e4", 4.2, 36.0)
	_omni(Vector3(-1.6, 2.3, 3.2), "f4f1ff", 2.4, 7.0)
	_omni(Vector3(0.6, 2.9, -2.4), "ffe2b4", 1.6, 6.5)


func show_kind(k: String) -> void:
	if kind != k:
		_build(k)
	position = DEEP
	n.visible = true
	if on:
		game.room._we().environment = env
		return
	on = true
	old_env = game.room._we().environment
	game.room._we().environment = env
	game.world.sun.visible = false


func hide_all() -> void:
	if not on:
		return
	on = false
	n.visible = false
	game.room._we().environment = old_env
	game.world.sun.visible = true
