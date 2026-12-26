extends Node3D
# غرفة الفندق: تنبني تحت المدينة وتظهر من يدخلها اللاعب

const M3d = preload("res://m3d.gd")
const DEEP := Vector3(0, -300, 0)
var game: Node = null
var built: int = -1
var src: String = "res://data/room%d.bin"
var n: Node3D = null
var back: Dictionary = {}
var env0: Environment = null
var env1: Environment = null
var num: int = 0
# زيارة عرض: يشوف الغرفة بس، ما ينام
var visit: bool = false
var spawn := Vector3(0.2, 0.02, 1.6)
var face: float = PI


func _box(at: Vector3, z: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = z
	c.shape = s
	b.add_child(c)
	b.position = at
	n.add_child(b)


# الطوابق 1 و2 غرفة كلاسيكية، و3 و4 غرفة سودة فخمة
func _build(kind: int) -> void:
	built = kind
	if n != null:
		n.queue_free()
	n = Node3D.new()
	n.position = DEEP
	add_child(n)
	if not _from_file(kind) and not _from_file(3 - kind):
		_plain()
	built = kind
	env1 = Environment.new()
	env1.background_mode = Environment.BG_COLOR
	env1.background_color = Color("9db7cf")
	env1.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env1.ambient_light_color = Color("fff1e0")
	env1.ambient_light_energy = 0.62
	env1.tonemap_mode = Environment.TONE_MAPPER_ACES
	env1.tonemap_exposure = 0.95
	env1.tonemap_white = 5.0


# الغرفة الجاهزة room.bin: مجسم وخاماته بملف واحد
# القراءة وفك الصور بخيط ثاني، تبدي من تنفتح صفحة الفندق
var jobs: Dictionary = {}


func warm(kind: int) -> void:
	if jobs.has(kind) or built == kind:
		return
	var o: Dictionary = {}
	var p: String = src % kind
	jobs[kind] = [WorkerThreadPool.add_task(func() -> void: _read(p, o)), o]


static func _read(p: String, o: Dictionary) -> void:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return
	var hl: int = f.get_32()
	var h: Variant = JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	if not (h is Dictionary):
		return
	var b: PackedByteArray = f.get_buffer(int(h["z"])).decompress(int(h["r"]), FileAccess.COMPRESSION_DEFLATE)
	var im: Array[Image] = []
	for q in h["img"]:
		var i := Image.new()
		if i.load_webp_from_buffer(b.slice(int(q[0]), int(q[0]) + int(q[1]))) != OK:
			return
		i.convert(Image.FORMAT_RGBA8)
		i.generate_mipmaps()
		im.append(i)
	o["h"] = h
	o["b"] = b
	o["im"] = im


func _from_file(kind: int) -> bool:
	built = -1
	warm(kind)
	var w: Array = jobs[kind]
	WorkerThreadPool.wait_for_task_completion(w[0])
	jobs.erase(kind)
	built = kind
	if not w[1].has("im"):
		return false
	var h: Dictionary = w[1]["h"]
	var b: PackedByteArray = w[1]["b"]
	var im: Array[Image] = w[1]["im"]
	var ta := Texture2DArray.new()
	if ta.create_from_images(im) != OK:
		return false
	var fl: int = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for s in h["s"]:
		var o: int = int(s["o"])
		var nv: int = int(s["nv"])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = b.slice(o + nv * 12, o + nv * 24).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = b.slice(o + nv * 24, o + nv * 32).to_vector2_array()
		a[Mesh.ARRAY_CUSTOM0] = b.slice(o + nv * 32, o + nv * 36)
		a[Mesh.ARRAY_CUSTOM1] = b.slice(o + nv * 36, o + nv * 40)
		a[Mesh.ARRAY_INDEX] = b.slice(int(s["i"][0]), int(s["i"][0]) + int(s["i"][1]) * 12).to_int32_array()
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl)
		var m := ShaderMaterial.new()
		m.shader = game.world.mat["c" if s["a"] == "c" else "s"].shader
		m.set_shader_parameter("tex", ta)
		am.surface_set_material(0, m)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		n.add_child(mi)
	for q in h["box"]:
		_box(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]))
	spawn = Vector3(h["at"][0], h["at"][1], h["at"][2])
	face = float(h["at"][3])
	_lights([Vector3(0, 2.4, 1.2), Vector3(-0.6, 2.2, -1.4)])
	return true


func _lights(l: Array) -> void:
	for p in l:
		var o := OmniLight3D.new()
		o.position = p
		o.light_color = Color("ffe2ba")
		o.light_energy = 1.5
		o.omni_range = 7.5
		o.shadow_enabled = false
		n.add_child(o)


# غرفة بسيطة إذا الملف مو موجود
func _plain() -> void:
	var w: float = 6.2
	var d: float = 7.4
	var h: float = 3.0
	var put := func(at: Vector3, z: Vector3, c: Color, r: float, solid: bool) -> void:
		var m := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = z
		var sm := StandardMaterial3D.new()
		sm.albedo_color = c
		sm.roughness = r
		bx.material = sm
		m.mesh = bx
		m.position = at
		n.add_child(m)
		if solid:
			_box(at, z)
	put.call(Vector3(0, -0.1, 0), Vector3(w, 0.2, d), Color("7b5a3c"), 0.5, true)
	put.call(Vector3(0, h + 0.1, 0), Vector3(w, 0.2, d), Color("f2efe9"), 0.9, true)
	for s in [-1.0, 1.0]:
		put.call(Vector3(s * (w / 2.0 + 0.1), h / 2.0, 0), Vector3(0.2, h, d), Color("d9d2c5"), 0.9, true)
		put.call(Vector3(0, h / 2.0, s * (d / 2.0 + 0.1)), Vector3(w, h, 0.2), Color("cfc6b6"), 0.9, true)
	put.call(Vector3(0, 0.006, 0.2), Vector3(3.6, 0.012, 4.2), Color("8f8577"), 1.0, false)
	put.call(Vector3(-1.75, 0.22, -1.2), Vector3(2.5, 0.44, 2.0), Color("3b2a20"), 0.6, true)
	put.call(Vector3(-1.65, 0.55, -1.2), Vector3(2.3, 0.26, 1.9), Color("f4f2ee"), 0.95, true)
	put.call(Vector3(-1.2, 0.70, -1.2), Vector3(1.3, 0.06, 1.94), Color("24435f"), 0.95, false)
	put.call(Vector3(-3.02, 0.95, -1.2), Vector3(0.12, 1.2, 2.2), Color("5a4030"), 0.6, false)
	for s in [-0.45, 0.45]:
		put.call(Vector3(-2.55, 0.76, -1.2 + s), Vector3(0.42, 0.16, 0.62), Color("ffffff"), 0.95, false)
	for s in [-1.0, 1.0]:
		put.call(Vector3(-2.75, 0.28, -1.2 + s * 1.38), Vector3(0.5, 0.56, 0.46), Color("4a3526"), 0.5, true)
	put.call(Vector3(2.75, 0.4, -1.0), Vector3(0.55, 0.8, 2.4), Color("4a3526"), 0.5, true)
	put.call(Vector3(3.0, 1.55, -1.0), Vector3(0.06, 0.95, 1.65), Color("0c0e10"), 0.15, false)
	put.call(Vector3(2.3, 0.24, 2.3), Vector3(1.1, 0.48, 1.9), Color("5e6b63"), 0.9, true)
	put.call(Vector3(2.75, 0.6, 2.3), Vector3(0.24, 0.6, 1.9), Color("5e6b63"), 0.9, true)
	put.call(Vector3(0, 1.05, 3.68), Vector3(1.0, 2.1, 0.06), Color("5a4030"), 0.5, false)
	put.call(Vector3(0, 1.6, -3.68), Vector3(3.4, 1.9, 0.05), Color("a9cbe6"), 0.1, false)
	for s in [-1.0, 1.0]:
		put.call(Vector3(s * 2.05, 1.55, -3.58), Vector3(0.75, 2.5, 0.12), Color("b8a88a"), 1.0, false)
	spawn = Vector3(0.3, 0.02, 2.6)
	face = PI
	_lights([Vector3(0, 2.6, 0.8), Vector3(-1.5, 2.3, -1.6)])


func enter(s: Dictionary, no: int, v: bool = false) -> void:
	num = no
	visit = v
	game.ui.dark(("عرض غرفة %d" if v else "غرفة %d") % no, func() -> void:
		var kind: int = 1 if no < 300 else 2
		if built != kind:
			_build(kind)
		n.visible = true
		back = s
		env0 = game.world.env
		_we().environment = env1
		game.world.sun.visible = false
		game.mode = "room"
		game.me.reset()
		game.me.visible = true
		game.me.global_position = DEEP + spawn
		game.me.yaw = face
		game.me.rotation.y = face
		game.cy = face
		game.piv = game.me.global_position + Vector3(0, 1.5, 0)
		game.pad.room = true
		game.dist = 2.0
		game.cp = -0.12
		game.lift = 0.0
		game.pad.clear())


func _we() -> WorldEnvironment:
	for c in game.world.get_children():
		if c is WorldEnvironment:
			return c
	return null


func leave() -> void:
	game.ui.dark("", func() -> void:
		_we().environment = env0
		game.world.sun.visible = true
		if n != null:
			n.visible = false
		game.pad.room = false
		game.mode = "walk"
		game.put_me(Vector3(back["p"][0], 0.2, back["p"][1]), float(back["yaw"]))
		game.spot_skip = game.world.J["spot"].find(back))


# النوم: يرجع الدم وتمشي الساعة
func sleep() -> void:
	if visit:
		game.ui.toast("هاي زيارة عرض. أجّر الغرفة حتى تنام بيها")
		return
	game.ui.dark("نمت زين", func() -> void:
		var h: float = game.world.hour
		var to: float = 7.0 if h > 7.0 else h + 4.0
		if to < h:
			game.S["day"] = int(game.S["day"]) + 1
			game._new_day()
		game.world.hour = to
		game.S["hp"] = 100.0
		game.set_weather("clear")
		game.save())


func step(_dt: float) -> void:
	pass
