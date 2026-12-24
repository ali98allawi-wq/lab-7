extends Node3D
# احتفال الجامع: صور وأضوية وأعلام، ناس تهوس وتچوبي، ودي جي يشغل أغاني من الموبايل.
# مناسبة مؤقتة: إذا انطلب إلغاؤها نشيل هذا الملف وسطر تشغيله من main.gd

const Buf = preload("res://meshbuf.gd")
const People = preload("res://people.gd")
const BULB := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying float ph;
void vertex() { ph = fract(sin(dot(floor(VERTEX.xz * 1.7), vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() { ALBEDO = COLOR.rgb * (0.55 + 0.6 * step(0.5, fract(TIME * 0.7 + ph))); }
"
# گد الناس حسب الجودة: دائرة الهوسة، بالنص، المصفگين، الچوبي، المصورين، النساء، طاولة الحلويات، المشاة
const COUNT := [[7, 1, 3, 0, 1, 2, 0, 1], [9, 2, 5, 3, 2, 3, 1, 2], [10, 2, 7, 5, 3, 4, 2, 4]]
const DJ := Vector2(-15.5, 10.5)
const SEE := 125.0

var game: Variant = null
var o0: Vector3 = Vector3.ZERO
var folk: Array = []
var todo: Array = []
var chk: float = 0.0
var live: bool = false
# ضوين دافيين بالليل
var lamps: Array = []
var q0: int = -1


func setup() -> void:
	o0 = Vector3(game.City.MOSQUE.x, 0.0, game.City.MOSQUE.y)
	position = o0
	_deco()


func dj_at() -> Vector2:
	return Vector2(o0.x + DJ.x, o0.z + DJ.y)


# يم طاولة الدي جي
func near() -> Dictionary:
	if game.in_car or game.pos2().distance_to(dj_at() + Vector2(0, 3.0)) > 4.2:
		return {}
	return {"act": "dj", "t": "شغّل أغاني" if not game.music.dj_on() else "الدي جي"}


# ============ الزينة ============

func _string(b: Buf, l: Buf, p: Vector3, q: Vector3, sag: float, n: int, sz: float) -> void:
	var pp := p
	for i in n + 1:
		var t: float = float(i) / n
		var c: Vector3 = p.lerp(q, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		if i > 0:
			b.bar(pp, c, 0.05, "24353a")
		l.box(c.x, c.y - sz * 1.1, c.z, sz, sz, sz, ["ffd75e", "7dff9a", "ffffff", "7dff9a"][i % 4])
		pp = c


func _deco() -> void:
	var b := Buf.new()
	var l := Buf.new()
	# أرضية الساحة
	for i in range(-9, 10):
		for j in 4:
			if (i + j) % 2 == 0:
				b.box(i * 5.6, 0.10, 6.5 + j * 5.6, 5.6, 0.02, 5.6, "dbd3c1")
	for s in [-1.0, 1.0]:
		_string(b, l, Vector3(s * 32, 26.5, 4.6), Vector3(s * 7, 13.6, 1.6), 3.2, 26, 0.26)
		_string(b, l, Vector3(s * 32, 20, 5), Vector3(s * 7, 12, 1.6), 2.4, 24, 0.24)
		_string(b, l, Vector3(s * 31.5, 14, 5), Vector3(s * 30, 6.6, 18), 1.0, 14, 0.2)
		_string(b, l, Vector3(s * 30, 6.6, 18), Vector3(s * 30, 6.6, 26), 0.4, 8, 0.2)
		for z in [18.0, 26.0]:
			b.cyl(s * 30, 0, z, 0.13, 0.1, 6.7, 6, "33505a")
			_solid(s * 30, z, 0.2)
	# إطارين الصور
	for q in [[-1.0, "res://feast1.img"], [1.0, "res://feast2.img"]]:
		var img := Image.new()
		if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(q[1])) != OK:
			continue
		img.generate_mipmaps()
		var h: float = 8.6
		var w: float = h * img.get_width() / img.get_height()
		var x: float = float(q[0]) * 17.4
		b.box(x, 1.25, 0.18, w + 0.7, h + 0.7, 0.3, "d9a93a")
		b.box(x, 1.48, 0.3, w + 0.24, h + 0.24, 0.12, "0d3b2c")
		for e in [-0.3, 0.3]:
			b.box(x + e * w, 1.6 + h + 0.55, 0.8, 0.35, 0.25, 0.5, "2b3b40")
			l.box(x + e * w, 1.6 + h + 0.50, 0.8, 0.28, 0.06, 0.4, "fff1c4")
		var pic := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(w, h)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.albedo_color = Color(0.92, 0.92, 0.92)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		qm.material = m
		pic.mesh = qm
		pic.position = Vector3(x, 1.6 + h / 2.0, 0.42)
		pic.visibility_range_end = 330.0
		add_child(pic)
	# اللافتة فوگ الباب
	b.box(0, 11.35, 1.4, 9.4, 1.5, 0.16, "d9a93a")
	b.box(0, 11.45, 1.5, 9.1, 1.3, 0.14, "0f6b3c")
	var t := Label3D.new()
	t.text = "مولد مبارك"
	t.font = game.font
	t.font_size = 128
	t.outline_size = 0
	t.pixel_size = 0.0082
	t.modulate = Color("fff4d2")
	t.double_sided = false
	t.position = Vector3(0, 12.1, 1.6)
	t.visibility_range_end = 200.0
	add_child(t)
	# أعلام فوگ السطح
	for i in 6:
		var x: float = [-27.0, -22.6, -12.3, 12.3, 22.6, 27.0][i]
		var c := Color(["1f8f4d", "f4f1e8", "1f8f4d", "1f8f4d", "f4f1e8", "1f8f4d"][i])
		b.cyl(x, 11.0, -0.8, 0.07, 0.05, 4.2, 5, "c9ced0")
		for k in 5:
			var a := Vector3(x + 0.05 + k * 0.42, 13.6, -0.8 + sin(k * 1.2 + i) * 0.16)
			var d := Vector3(x + 0.05 + (k + 1) * 0.42, 13.57, -0.8 + sin((k + 1) * 1.2 + i) * 0.16)
			b.quad(a, d, d + Vector3(0, 1.4, 0), a + Vector3(0, 1.4, 0), c)
	# منصة الدي جي والسماعات
	b.box(DJ.x, 0.10, DJ.y, 7.4, 0.5, 4.2, "26343a")
	b.box(DJ.x, 0.60, DJ.y + 1, 3.6, 1.0, 0.9, "12302f")
	l.box(DJ.x, 0.70, DJ.y + 1.46, 3.4, 0.8, 0.04, "1fae7c")
	b.box(DJ.x, 1.60, DJ.y + 1, 3.7, 0.08, 1.0, "e8ecec")
	for s in [-1.0, 1.0]:
		b.cyl(DJ.x + s * 0.95, 1.68, DJ.y + 1, 0.36, 0.36, 0.05, 16, "15191b")
		l.cyl(DJ.x + s * 0.95, 1.73, DJ.y + 1, 0.12, 0.12, 0.02, 10, "ffc93c")
		var x: float = DJ.x + s * 4.9
		b.box(x, 0.10, DJ.y + 0.6, 1.5, 2.7, 1.2, "14191b")
		for r in [[0.85, 0.52], [2.0, 0.42]]:
			for i in 16:
				var a0: float = TAU * i / 16.0
				var a1: float = TAU * (i + 1) / 16.0
				for k in [[1.0, 1.215, "4b5b61"], [0.4, 1.235, "0b0e0f"]]:
					var o := Vector3(x, r[0], DJ.y + float(k[1]))
					var rr: float = float(r[1]) * float(k[0])
					b.tri(o, o + Vector3(cos(a0), sin(a0), 0) * rr, o + Vector3(cos(a1), sin(a1), 0) * rr, Color(k[2]))
		_block(x, DJ.y + 0.6, 1.6, 1.3)
	b.box(DJ.x, 1.68, DJ.y + 1, 0.7, 0.09, 0.6, "31464d")
	_block(DJ.x, DJ.y, 7.4, 4.2)
	# طاولة الحلويات
	b.box(16.5, 0.1, 10.5, 5, 0.95, 1.3, "f4f1e8")
	b.box(16.5, 1.05, 10.5, 5.1, 0.05, 1.4, "1f8f4d")
	for i in 7:
		b.cyl(14.6 + i * 0.64, 1.10, 10.5 + (0.2 if i % 2 == 1 else -0.2), 0.24, 0.18, 0.12 + 0.05 * (i % 3), 8, ["e8b93c", "d98a3a", "f4f1e8"][i % 3])
	_block(16.5, 10.5, 5.1, 1.4)
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh(game.mat)
	mi.visibility_range_end = 330.0
	add_child(mi)
	var bs := Shader.new()
	bs.code = BULB
	var bm := ShaderMaterial.new()
	bm.shader = bs
	var li := MeshInstance3D.new()
	li.mesh = l.mesh(bm)
	li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	li.visibility_range_end = 330.0
	add_child(li)


func _night() -> void:
	var want: bool = live and game.quality > 0 and game.dark > 0.25
	if want and lamps.is_empty():
		for x in [-13.0, 13.0]:
			var o := OmniLight3D.new()
			o.position = Vector3(x, 8.5, 17.0)
			o.omni_range = 26.0
			o.omni_attenuation = 0.9
			o.light_color = Color("ffd9a0")
			o.light_specular = 0.0
			add_child(o)
			lamps.append(o)
	elif not want and not lamps.is_empty():
		for o in lamps:
			o.queue_free()
		lamps = []
	for o in lamps:
		o.light_energy = 3.0 * game.dark


func _solid(x: float, z: float, r: float) -> void:
	game.city.pole(o0.x + x, o0.z + z, r)


func _block(x: float, z: float, w: float, d: float) -> void:
	game.city.add_col(10, 3, o0.x + x - w / 2.0, o0.z + z - d / 2.0, o0.x + x + w / 2.0, o0.z + z + d / 2.0)


# ============ الناس ============

func _fill() -> void:
	var c: Array = COUNT[clampi(game.quality, 0, 2)]
	var k: float = game.gfx_crowd() if game.gfx.has("crowd") else 1.0
	var n: Array = []
	for i in c.size():
		n.append(roundi(float(c[i]) * k))
	todo = [["dj", DJ.x, DJ.y, 0.0, 0.0]]
	var ce := Vector2(0, 17.5)
	for i in n[0]:
		var a: float = TAU * i / maxf(1.0, n[0])
		todo.append(["hosa", ce.x + sin(a) * 3.9, ce.y + cos(a) * 3.9, a + PI, i * 0.03])
	for i in n[1]:
		todo.append(["hosa", [-0.9, 1.0][i % 2], ce.y + [0.4, -0.5][i % 2], i * 2.0, 0.1])
	for i in n[2]:
		var a: float = PI * (0.62 + 0.76 * i / maxf(1.0, float(n[2] - 1)))
		var p := Vector2(sin(a) * 7.4, ce.y + cos(a) * 6.5)
		todo.append(["clap", p.x, p.y, atan2(ce.x - p.x, ce.y - p.y), i * 0.21])
	for i in n[3]:
		todo.append(["chobi", 9.9 + i * 1.17, 17.6 + 0.036 * i * i, -0.25, 0.0])
	for i in n[4]:
		var p: Vector2 = [Vector2(-5.6, 23.6), Vector2(4.4, 24.0), Vector2(7.8, 22.8)][i % 3]
		todo.append(["film", p.x, p.y, atan2(ce.x - p.x, ce.y - p.y), i * 0.7])
	for i in n[5]:
		var p: Vector2 = [Vector2(19.5, 20.4), Vector2(20.8, 21.4), Vector2(21.9, 20.4), Vector2(20.8, 19.2)][i % 4]
		todo.append([["clap", "film", "talk", "clap"][i % 4], p.x, p.y, atan2(4.0 - p.x, 15.0 - p.y), i * 0.4, "f"])
	for i in n[6]:
		todo.append([["idle", "talk"][i % 2], [15.8, 15.2][i % 2], [9.2, 12.1][i % 2], [0.0, PI][i % 2], 0.3])
	for i in n[7]:
		todo.append(["walk", -24.0 + i * 15.0, [26.0, 27.2, 6.0, 4.6][i % 4], PI / 2.0 if i % 2 == 0 else -PI / 2.0, i * 0.5])
	for i in todo.size():
		todo[i].append(i)


func _spawn(q: Array) -> void:
	var fem: bool = q[5] is String
	var id: int = int(q[-1])
	var l: Dictionary
	if fem:
		l = People.look("f", ["e9bd98", "cf9a72"][id % 2], {"shirt": People.shirts("f")[id % People.shirts("f").size()][0], "pants": "dark", "cover": ["hijab", "hijab2", "hijab3"][id % 3], "glass": "none"}, {})
	else:
		# عدد محدود من الوجوه حتى ما تنترس الذاكرة
		l = People.seeded(9100 + id, "m")
		l["av"] = ["m1", "m4", "m6", "m8", "m10", "m13", "m3", "m11"][id % 8]
	l["watch"] = false
	var h: Node3D = game.cars.person(l)
	h.ease = 0.033
	h.style = id
	h.position = Vector3(q[1], 0.12 + (0.5 if q[0] == "dj" else 0.0), q[2])
	h.rotation.y = q[3]
	h.beat = float(q[4])
	add_child(h)
	var f: Dictionary = {"g": h, "k": q[0], "x": o0.x + float(q[1]), "z": o0.z + float(q[2]), "d": 1.0 if float(q[3]) > 0.0 else -1.0, "id": id}
	if q[0] != "walk" and q[0] != "dj":
		var v := Vector3(f["x"], f["z"], 0.24)
		var k: int = floori(v.x / 10.0) * 10000 + floori(v.y / 10.0)
		if not game.city.poles.has(k):
			game.city.poles[k] = []
		game.city.poles[k].append(v)
		f["pk"] = k
		f["pv"] = v
	folk.append(f)


func _clear() -> void:
	todo = []
	for f in folk:
		if f.has("pk"):
			game.city.poles[f["pk"]].erase(f["pv"])
		f["g"].queue_free()
	folk = []


# الي يمشون، حتى ما نخترقهم
func walkers() -> Array:
	return folk.filter(func(f: Dictionary) -> bool: return f["k"] == "walk")


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	chk -= dt
	if chk <= 0.0:
		chk = 0.6
		var d: float = Vector2(game.cam.global_position.x - o0.x, game.cam.global_position.z - o0.z - 15.0).length()
		var want: bool = d < (SEE if not live else SEE + 35.0) and game.mode == "play"
		if want != live or (live and q0 != game.quality):
			_clear()
			live = want
			q0 = game.quality
			if live:
				_fill()
		_night()
	# شخص بكل إطار حتى ما تتعلگ اللعبة
	if not todo.is_empty():
		_spawn(todo.pop_front())
	if not live:
		return
	var on: bool = game.music.dj_on()
	for f in folk:
		var h: Node3D = f["g"]
		match f["k"]:
			"hosa":
				if on:
					h.dance_on(0)
				else:
					h.state("talk" if f["id"] % 3 == 0 else "idle")
			"chobi":
				if on:
					h.dance_on(3)
				else:
					h.state("idle")
			"film":
				if on:
					h.dance_on(14)
				else:
					h.dance_on(6)
			"clap":
				h.state("clap" if on else ("talk" if f["id"] % 2 == 0 else "idle"))
			"dj":
				if on:
					h.dance_on(1)
				else:
					h.state("idle")
			"walk":
				var x: float = h.position.x + dt * 1.25 * f["d"]
				if absf(x) > 27.0:
					f["d"] = -signf(x)
				h.position.x = x
				h.rotation.y = lerp_angle(h.rotation.y, PI / 2.0 * f["d"], minf(1.0, dt * 5.0))
				f["x"] = o0.x + x
				h.state("walk")
			_:
				h.state(f["k"])
