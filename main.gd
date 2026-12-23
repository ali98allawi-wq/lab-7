extends Node3D
# مزاد السيارات - المدينة، السواقة، الطقس، الشخصية، الجوع والعطش، الأصوات

const City = preload("res://city.gd")
const Cars = preload("res://cars.gd")
const Nav = preload("res://nav.gd")
const MapView = preload("res://map_view.gd")
const IconPad = preload("res://icon_pad.gd")
const Profile = preload("res://profile.gd")
const Sounds = preload("res://sounds.gd")
const Menus = preload("res://menus.gd")
const Trade = preload("res://trade.gd")
const Updater = preload("res://updater.gd")
const Net = preload("res://net.gd")
const Version = preload("res://version.gd")
const MEN := ["علي", "كرار", "مصطفى", "حسين", "سيف", "أحمد", "حيدر", "يوسف", "مهدي", "عباس", "عمر", "ليث", "أبو جاسم", "أبو سجاد"]
const WOMEN := ["زهراء", "نور", "فاطمة", "رقية", "شهد", "مريم", "تبارك", "سارة", "أم حسن", "أم علي", "دعاء", "هدى"]
const C := 140.0
const SAVE := "user://save.json"
const DAY_HOUR := 60.0  # كل ساعة باللعبة = دقيقة حقيقية
const QUALITY := [
	{"n": "خفيف", "far": 300.0, "det": 120.0, "cars": 7, "ped": 2, "scale": 0.7},
	{"n": "متوسط", "far": 400.0, "det": 190.0, "cars": 11, "ped": 4, "scale": 0.85},
	{"n": "عالي", "far": 520.0, "det": 300.0, "cars": 14, "ped": 6, "scale": 1.0},
]
# dark = تعتيم السماء، far = نسبة الرؤية، grip = تماسك الشارع
const WEATHER := [
	{"n": "صافي", "far": 1.0, "dark": 0.0, "grip": 1.0, "tint": "ffffff", "mix": 0.0, "rain": false},
	{"n": "غائم", "far": 0.85, "dark": 0.35, "grip": 1.0, "tint": "a9b4ba", "mix": 0.65, "rain": false},
	{"n": "ممطر", "far": 0.6, "dark": 0.5, "grip": 0.72, "tint": "7f8f99", "mix": 0.8, "rain": true},
	{"n": "عاصفة ترابية", "far": 0.32, "dark": 0.3, "grip": 0.92, "tint": "c98f4e", "mix": 0.9, "rain": false},
	{"n": "ضباب", "far": 0.25, "dark": 0.15, "grip": 0.95, "tint": "d5dcde", "mix": 0.85, "rain": false},
]

const FACADE_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night = 0.0;
void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	vec2 id = floor(UV) + floor(COLOR.rg * 40.0);
	float r = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float lit = step(0.55, r);
	if (UV.y < 0.0) { lit = 1.8; }
	EMISSION = vec3(1.0, 0.72, 0.32) * (1.0 - t.a) * lit * night * 0.9;
}
"
const SKY_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 top : source_color;
uniform vec3 hor : source_color;
uniform vec3 sun_dir;
uniform float stars = 0.0;
uniform float disc = 1.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	vec3 c = mix(hor, top, smoothstep(0.02, 0.55, d.y));
	float s = dot(d, normalize(sun_dir));
	c += vec3(1.0, 0.85, 0.5) * smoothstep(0.9972, 0.9985, s) * disc;
	c += vec3(0.5, 0.35, 0.15) * pow(max(s, 0.0), 24.0) * 0.5 * disc;
	float m = dot(d, normalize(vec3(-sun_dir.x, -sun_dir.y, -sun_dir.z)));
	c = mix(c, vec3(0.9, 0.93, 1.0), smoothstep(0.9978, 0.9988, m) * stars);
	vec2 g = vec2(atan(d.x, d.z) * 40.0, d.y * 60.0);
	vec2 id = floor(g);
	float r = fract(sin(dot(id, vec2(41.3, 289.1))) * 24634.63);
	c += vec3(1.0) * step(0.965, r) * smoothstep(0.22, 0.05, length(fract(g) - 0.5)) * stars * smoothstep(0.05, 0.3, d.y);
	ALBEDO = c;
}
"

# الحالة
var garage: Array = []
var cur: int = 0
var car_x: float = 0.0
var car_z: float = 0.0
var car_h: float = 0.0
var me_x: float = 0.0
var me_z: float = 0.0
var me_h: float = 0.0
var in_car: bool = false
var hour: float = 8.0
var weather: int = 0
var weather_left: float = 200.0
var quality: int = 1

# اللاعب
var pname: String = "لاعب"
var gender: String = "m"
var skin: String = "d99a68"
var wear: Dictionary = {"shirt": "red", "pants": "dark", "head": "short"}
var owned: Array = []
var bag: Dictionary = {}
var visited: Array = []
var cash: int = 20000  # بالألف دينار
var level: int = 1
var xp: float = 0.0
var hunger: float = 100.0
var thirst: float = 100.0
var km: float = 0.0
var is_new: bool = true

# إعدادات التحكم
var joy_float: bool = false
var joy_size: float = 1.0
var radio_on: bool = false
var set_tab: String = "net"
var show_fps: bool = true

# الحركة
var v: float = 0.0
var steer: float = 0.0
var cam_h: float = 0.0
var yaw: float = 0.0
var yaw_hold: float = 0.0
var cam_d: float = 7.0
var spin: float = 0.0
var walk_t: float = 0.0
var hit_cd: float = 0.0
var tm: float = 0.0
var tick: float = 0.0
var save_t: float = 0.0
var sky_t: float = 0.0
var ready_ok: bool = false

# العناصر
var font: Font
var mat: ShaderMaterial
var city: City
var cars: Cars
var nav: Nav
var env: Environment
var sun: DirectionalLight3D
var sky: MeshInstance3D
var sky_mat: ShaderMaterial
var cam: Camera3D
var rain: CPUParticles3D
var beam: SpotLight3D
var car_node: Node3D
var me_node: Node3D
var arrows: MultiMesh
var traffic: Array = []
var peds: Array = []
var map_tex: ImageTexture
var near_place: Dictionary = {}
var cur_far: float = 400.0
var cur_tint: Color = Color.WHITE
var cur_mix: float = 0.0
var cur_dark: float = 0.0

# الواجهة
var ui: Control
var mini: MapView
var info: Label
var clock: Label
var nav_box: Panel
var nav_lbl: Label
var speed_lbl: Label
var toast_lbl: Label
var toast_t: float = 0.0
var load_box: ColorRect
var load_lbl: Label
var stick: Panel
var knob: Panel
var b_gas: IconPad
var b_brake: IconPad
var b_horn: IconPad
var b_radio: IconPad
var profile: Profile
var sounds: Sounds
var menus: Menus
var trade: Trade
var updater: Updater
var net: Net
var net_box: VBoxContainer
var upd_lbl: Label
var upd_row: HBoxContainer
var upd_state: String = ""
var b_fuel: IconPad
var empty_t: float = 0.0
var wear_t: float = 0.0
var stick_c: Vector2 = Vector2.ZERO
var step_n: int = 0
var last_w: float = 0.0
var b_enter: Panel
var b_place: Panel
var b_set: IconPad
var dialog: Control
var stick_id: int = -1
var gas_id: int = -1
var brake_id: int = -1
var look_id: int = -1
var joy: Vector2 = Vector2.ZERO


func _ready() -> void:
	font = load("res://font.ttf")
	sounds = Sounds.new()
	add_child(sounds)
	sounds.setup()
	updater = Updater.new()
	add_child(updater)
	updater.changed.connect(_upd_show)
	_make_materials()
	_make_world()
	_make_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_build()


func _build() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	city = City.new(self, mat, font)
	cars = Cars.new(mat)
	city.build_ground()
	for i in City.NX:
		for j in City.NZ:
			city.build_cell(i, j)
			if j % 4 == 3:
				load_lbl.text = "نبني بغداد... %d%%" % int(100.0 * (i * City.NZ + j) / (City.NX * City.NZ))
				await get_tree().process_frame
	map_tex = city.map_image()
	nav = Nav.new(city)
	menus = Menus.new()
	menus.game = self
	trade = Trade.new()
	trade.game = self
	net = Net.new()
	net.name = "Net"
	net.game = self
	add_child(net)
	net.changed.connect(_net_show)
	var home: Dictionary = city.places[0]
	car_x = home["x"] + 4.0
	car_z = home["z"]
	me_x = home["x"] + 1.0
	me_z = home["z"] - 6.0
	_load()
	if garage.is_empty():
		var first: Dictionary = trade.new_car("hatch", 0.6, 0.7)
		first["c"] = "ffb11f"
		first["paid"] = 4500
		garage.append(first)
	cur = clampi(cur, 0, garage.size() - 1)
	_make_car()
	# سيارات معروضة برّه المعارض
	for p in city.places:
		if p["ty"] == "show":
			for i in 3:
				var dm: Node3D = cars.make(Cars.KINDS[(i * 2 + 1) % 6], Cars.COLORS[(i * 2 + 3) % 7], true)
				var dz: float = p["j"] * C + 66.0 + i * 13.0
				dm.position = Vector3(p["x"] + 36.0, 0.1, dz)
				dm.rotation.y = -1.2
				add_child(dm)
				city.add_col(p["i"], p["j"], p["x"] + 33.5, dz - 2.0, p["x"] + 38.5, dz + 2.0)
	_make_me()
	sounds.apply()
	for i in 14:
		var m: Node3D = cars.make(Cars.KINDS[i % 6], Cars.COLORS[(i * 3) % 7], true)
		add_child(m)
		traffic.append({"m": m, "x": -9999.0, "z": 0.0, "a": 0, "b": 0, "d": 0, "t": 0.0, "s": 0.0, "mx": randf_range(9, 15), "on": true})
	var looks: Array = [
		{"g": "m", "shirt": "1f7fd1", "pants": "33505a", "skin": "c98a58", "style": "short", "hc": "231815"},
		{"g": "f", "shirt": "8a4fd0", "pants": "5b2f96", "skin": "e0a878", "style": "hijab", "hc": "6d38b0"},
		{"g": "m", "shirt": "f4f1e8", "pants": "f4f1e8", "skin": "b97a4a", "style": "shemagh", "hc": "f4f1e8"},
		{"g": "f", "shirt": "1fa56b", "pants": "2c3a42", "skin": "e0a878", "style": "long", "hc": "3a2218"},
		{"g": "m", "shirt": "ffb11f", "pants": "1c2a30", "skin": "d99a68", "style": "cap", "hc": "e8432e"},
		{"g": "f", "shirt": "20292e", "pants": "20292e", "skin": "f0c9a0", "style": "hijab", "hc": "20292e"},
	]
	var men: Array = MEN.duplicate()
	var women: Array = WOMEN.duplicate()
	men.shuffle()
	women.shuffle()
	for k in 6:
		var q: Node3D = cars.person(looks[k])
		add_child(q)
		var tag := Label3D.new()
		tag.text = men.pop_back() if looks[k]["g"] == "m" else women.pop_back()
		tag.font = font
		tag.font_size = 56
		tag.outline_size = 16
		tag.outline_modulate = Color(0.03, 0.2, 0.25, 0.9)
		tag.pixel_size = 0.006
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.2, 0)
		tag.visibility_range_end = 38.0
		q.add_child(tag)
		peds.append({"m": q, "x": -9999.0, "z": 0.0, "d": 1.0, "s": randf_range(1.1, 1.7), "p": float(k), "on": true})
	cam_h = heading()
	set_quality(quality)
	for t in traffic:
		if t["on"]:
			_spawn(t, 40.0)
	_go_place("auction")
	_sky_update(1.0)
	mini.game = self
	profile.game = self
	load_box.visible = false
	ready_ok = true
	print("READY build ", Version.BUILD)
	# وصلنا للعبة بسلام: التحديث المركّب سليم
	if FileAccess.file_exists("user://boot_try"):
		DirAccess.remove_absolute("user://boot_try")
	_layout()
	if is_new:
		menus.open_character()
	else:
		toast("هلا %s! النسخة %s" % [pname, Version.NAME])


func _make_materials() -> void:
	# نقشة الشبابيك. الشفافية تحدد الزجاج الي يضوي بالليل
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	img.fill_rect(Rect2i(14, 12, 36, 38), Color("d9d2c6"))
	var g := Color("3f7486")
	g.a = 0.0
	img.fill_rect(Rect2i(17, 15, 30, 32), g)
	var g2 := Color("79b4c0")
	g2.a = 0.0
	img.fill_rect(Rect2i(17, 15, 30, 12), g2)
	img.fill_rect(Rect2i(31, 15, 2, 32), Color("d9d2c6"))
	img.generate_mipmaps()
	var sh := Shader.new()
	sh.code = FACADE_SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("night", 0.0)


func _make_world() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f3dcb4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 1.0
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.3
	cam.far = 620.0
	add_child(cam)
	cam.make_current()
	var sm := SphereMesh.new()
	sm.radius = 560.0
	sm.height = 1120.0
	sm.radial_segments = 24
	sm.rings = 12
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = sh
	sm.material = sky_mat
	sky = MeshInstance3D.new()
	sky.mesh = sm
	sky.extra_cull_margin = 2000.0
	add_child(sky)
	# المطر
	rain = CPUParticles3D.new()
	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.7, 0.025)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.8, 0.9, 1.0, 0.45)
	drop.material = dm
	rain.mesh = drop
	rain.amount = 260
	rain.lifetime = 0.7
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(16, 1, 16)
	rain.direction = Vector3(0, -1, 0)
	rain.spread = 2.0
	rain.gravity = Vector3(0, -10, 0)
	rain.initial_velocity_min = 18.0
	rain.initial_velocity_max = 22.0
	rain.emitting = false
	add_child(rain)
	# ضوء السيارة
	beam = SpotLight3D.new()
	beam.spot_range = 38.0
	beam.spot_angle = 38.0
	beam.light_energy = 6.0
	beam.light_color = Color("fff0c9")
	beam.shadow_enabled = false
	beam.visible = false
	add_child(beam)
	# أسهم الطريق
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		for p in [Vector3(0, 0, 1.5), Vector3(s * 1.7, 0, -0.4), Vector3(s * 1.7, 0, -1.6), Vector3(0, 0, 1.5), Vector3(s * 1.7, 0, -1.6), Vector3(0, 0, 0.3)]:
			st.add_vertex(p)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = Color("ffc93c")
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	am.disable_fog = true
	st.set_material(am)
	arrows = MultiMesh.new()
	arrows.transform_format = MultiMesh.TRANSFORM_3D
	arrows.mesh = st.commit()
	arrows.instance_count = 16
	arrows.visible_instance_count = 0
	var ai := MultiMeshInstance3D.new()
	ai.multimesh = arrows
	ai.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(6000, 40, 6000))
	add_child(ai)


# ============ الواجهة ============

func _style(col: Color, r: int, border: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(r)
	s.set_border_width_all(border)
	s.border_color = Color(1, 1, 1, 0.75)
	return s


func _label(parent: Node, txt: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _pad(txt: String, col: Color, sz: Vector2, r: int, fs: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(col, r, 3))
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	if txt != "":
		var l: Label = _label(p, txt, fs, Color.WHITE)
		l.size = sz
	return p


func _icon(kind: String, sz: Vector2) -> IconPad:
	var p: IconPad = IconPad.new()
	p.kind = kind
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	return p


func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var deep := Color("083f4a")
	mini = MapView.new()
	mini.size = Vector2(210, 210)
	mini.clip_contents = true
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(mini)
	profile = Profile.new()
	profile.size = Vector2(330, 112)
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(profile)
	b_set = _icon("gear", Vector2(64, 64))
	clock = _label(ui, "", 26, Color.WHITE)
	clock.add_theme_stylebox_override("normal", _style(deep, 14))
	clock.size = Vector2(290, 56)
	info = _label(ui, "", 20, Color.WHITE)
	info.add_theme_stylebox_override("normal", _style(Color(deep, 0.8), 10))
	info.size = Vector2(130, 34)
	nav_box = _pad("", deep, Vector2(290, 78), 16, 24)
	nav_lbl = _label(nav_box, "", 20, Color.WHITE)
	nav_lbl.size = nav_box.size
	speed_lbl = _label(ui, "", 40, Color.WHITE)
	speed_lbl.add_theme_stylebox_override("normal", _style(deep, 16))
	speed_lbl.size = Vector2(230, 70)
	stick = _pad("", Color(deep, 0.55), Vector2(200, 200), 100, 20)
	knob = _pad("", Color.WHITE, Vector2(84, 84), 42, 20)
	b_gas = _icon("gas", Vector2(112, 190))
	b_brake = _icon("brake", Vector2(150, 118))
	b_horn = _icon("horn", Vector2(68, 68))
	b_fuel = _icon("fuel", Vector2(230, 32))
	b_radio = _icon("radio", Vector2(68, 68))
	b_enter = _pad("اصعد", Color("d9860a"), Vector2(200, 76), 20, 32)
	b_place = _pad("ادخل", Color("e8432e"), Vector2(400, 76), 20, 28)
	toast_lbl = _label(ui, "", 26, Color.WHITE)
	toast_lbl.add_theme_stylebox_override("normal", _style(Color("0b2f38"), 14))
	toast_lbl.size = Vector2(600, 60)
	toast_lbl.visible = false
	load_box = ColorRect.new()
	load_box.color = deep
	ui.add_child(load_box)
	load_lbl = _label(load_box, "نبني بغداد...", 44, Color("ffc93c"))


func _layout() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	ui.size = s
	load_box.size = s
	load_lbl.size = s
	mini.position = Vector2(s.x - 234, 20)
	b_set.position = Vector2(s.x - 314, 20)
	info.position = Vector2(s.x - 380, 94)
	clock.position = Vector2(s.x - 620, 24)
	profile.position = Vector2(16, 10)
	nav_box.position = Vector2(24, 128)
	speed_lbl.position = Vector2(s.x / 2 - 115, s.y - 90)
	_stick_home()
	b_gas.position = Vector2(s.x - 146, s.y - 214)
	b_brake.position = Vector2(s.x - 316, s.y - 142)
	b_fuel.position = Vector2(s.x / 2 - 115, s.y - 128)
	b_horn.position = Vector2(s.x - 316, s.y - 222)
	b_radio.position = Vector2(s.x - 234, s.y - 222)
	b_enter.position = Vector2(s.x - 234, s.y - 312)
	b_place.position = Vector2(s.x - 434, s.y - 402)
	toast_lbl.position = Vector2(s.x / 2 - 300, 136)
	_knob()
	# الكيبورد يغير الارتفاع بس، فما نسد النافذة
	if dialog != null and absf(s.x - last_w) > 2.0:
		dialog.queue_free()
		dialog = null
	last_w = s.x


func _stick_home() -> void:
	stick_c = Vector2(50.0 + 100.0 * joy_size, ui.size.y - 40.0 - 100.0 * joy_size)


func _knob() -> void:
	var k := Vector2(joy_size, joy_size)
	stick.scale = k
	knob.scale = k
	stick.position = stick_c - Vector2(100, 100) * joy_size
	knob.position = stick_c + (joy * 70.0 - Vector2(42, 42)) * joy_size
	var a: float = 0.4 if (joy_float and stick_id < 0) else 1.0
	stick.modulate.a = a
	knob.modulate.a = a


func toast(t: String) -> void:
	toast_lbl.text = t
	toast_lbl.visible = true
	toast_t = 3.0


func _button(parent: Node, txt: String, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("disabled", _style(Color("c3d3d0"), 12))
	b.add_theme_color_override("font_disabled_color", Color("4a6468"))
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, _style(col.darkened(0.2) if st == "pressed" else col, 12))
	for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(cn, Color("0b2f38") if col.get_luminance() > 0.55 else Color.WHITE)
	b.pressed.connect(func() -> void:
		sounds.hit("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func close_dialog() -> void:
	if trade != null and trade.busy():
		toast("أنت المتصدر، كمّل المزاد")
		return
	if dialog != null:
		dialog.queue_free()
		dialog = null
	_save()


func _open(title: String) -> VBoxContainer:
	if dialog != null:
		dialog.queue_free()
	joy = Vector2.ZERO
	stick_id = -1
	gas_id = -1
	brake_id = -1
	look_id = -1
	v = 0.0
	_stick_home()
	_knob()
	var s: Vector2 = ui.size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.17, 0.2, 0.75)
	back.size = s
	ui.add_child(back)
	dialog = back
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(Color("e2f6f1"), 22))
	p.position = Vector2(40, 24)
	p.size = s - Vector2(80, 48)
	back.add_child(p)
	var box := VBoxContainer.new()
	box.position = Vector2(20, 14)
	box.size = p.size - Vector2(40, 28)
	box.add_theme_constant_override("separation", 10)
	p.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var cb: Button = _button(head, "إغلاق", Color("e8432e"), close_dialog)
	cb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cb.custom_minimum_size = Vector2(140, 56)
	var t: Label = _label(head, title, 34, Color("0b2f38"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box


func open_map() -> void:
	var box: VBoxContainer = _open("الخريطة")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var m: MapView = MapView.new()
	m.full = true
	m.game = self
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.clip_contents = true
	row.add_child(m)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(330, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for p in city.places:
		var d: float = pos2().distance_to(Vector2(p["x"], p["z"])) / 1000.0
		var on: bool = nav.target.get("id", "") == p["id"]
		var id: String = p["id"]
		_button(list, "%s  %.1f كم" % [p["n"], d], Color("ffc93c") if on else Color.WHITE, func() -> void:
			_go_place(id)
			close_dialog()
			toast("اتبع الأسهم الصفرة"))
	_button(list, "إلغاء الوجهة", Color("c9dcd9"), func() -> void:
		nav.clear()
		close_dialog())
	_button(list, "رجّع السيارة للشارع" if in_car else "جيب سيارتي يمّي", Color("c9dcd9"), _rescue)


func map_tap(w: Vector2) -> void:
	for p in city.places:
		if w.distance_to(Vector2(p["x"], p["z"])) < 75.0:
			_go_place(p["id"])
			open_map()
			return
	nav.set_point(w.x, w.y)
	nav.update(pos2())
	open_map()


func _go_place(id: String) -> void:
	for p in city.places:
		if p["id"] == id:
			nav.set_place(p)
	nav.update(pos2())


func _rescue() -> void:
	var p: Vector2 = pos2()
	var s: Dictionary = nav.snap_road(p.x, p.y)
	car_x = s["p"].x
	car_z = s["p"].y
	v = 0.0
	close_dialog()


func open_settings() -> void:
	var box: VBoxContainer = _open("الإعدادات")
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for q in [["net", "اللعب سوا"], ["draw", "الرسم"], ["ctl", "التحكم"], ["snd", "الأصوات"], ["sky", "الوقت والطقس"], ["upd", "التحديث"]]:
		var id: String = q[0]
		_button(tabs, q[1], Color("ffc93c") if set_tab == id else Color.WHITE, func() -> void:
			set_tab = id
			open_settings())
	var ink := Color("0b2f38")
	match set_tab:
		"net":
			net_box = VBoxContainer.new()
			net_box.add_theme_constant_override("separation", 12)
			box.add_child(net_box)
			_net_show()
		"draw":
			_label(box, "جودة الرسم", 26, ink)
			var r1 := HBoxContainer.new()
			box.add_child(r1)
			for i in 3:
				var qi: int = i
				_button(r1, QUALITY[i]["n"], Color("ffc93c") if i == quality else Color.WHITE, func() -> void:
					set_quality(qi)
					open_settings())
			var r5 := HBoxContainer.new()
			box.add_child(r5)
			_button(r5, "اخفي عدّاد FPS" if show_fps else "اظهر عدّاد FPS", Color.WHITE, func() -> void:
				show_fps = not show_fps
				info.visible = show_fps
				open_settings())
		"ctl":
			_label(box, "عصا التحكم", 26, ink)
			var r2 := HBoxContainer.new()
			box.add_child(r2)
			_button(r2, "ثابتة بمكانها", Color.WHITE if joy_float else Color("ffc93c"), func() -> void:
				joy_float = false
				_knob()
				open_settings())
			_button(r2, "تطلع وين ما تلمس", Color("ffc93c") if joy_float else Color.WHITE, func() -> void:
				joy_float = true
				_knob()
				open_settings())
			_stepper(box, "حجم العصا", joy_size, 0.7, 1.6, func(x: float) -> void:
				joy_size = x
				_stick_home()
				_knob())
		"snd":
			_stepper(box, "المؤثرات والسيارة", sounds.vol["fx"], 0.0, 1.0, func(x: float) -> void:
				sounds.vol["fx"] = x
				sounds.apply())
			_stepper(box, "كلام ومشي الناس", sounds.vol["people"], 0.0, 1.0, func(x: float) -> void:
				sounds.vol["people"] = x
				sounds.apply())
			_stepper(box, "الموسيقى والراديو", sounds.vol["music"], 0.0, 1.0, func(x: float) -> void:
				sounds.vol["music"] = x
				sounds.apply())
		"upd":
			_label(box, "النسخة %s (رقم %d)" % [Version.NAME, Version.BUILD], 28, ink)
			upd_lbl = _label(box, "", 24, ink)
			upd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			upd_lbl.custom_minimum_size = Vector2(0, 150)
			upd_row = HBoxContainer.new()
			upd_row.add_theme_constant_override("separation", 14)
			box.add_child(upd_row)
			upd_state = ""
			_upd_show()
			if FileAccess.file_exists("user://update_status"):
				_label(box, "عند الفتح: " + FileAccess.get_file_as_string("user://update_status"), 19, ink)
		"sky":
			_label(box, "للتجربة فقط", 24, ink)
			var r3 := HBoxContainer.new()
			box.add_child(r3)
			for q in [["الصبح", 8.0], ["الظهر", 13.0], ["الغروب", 18.2], ["الليل", 22.0]]:
				var h: float = q[1]
				_button(r3, q[0], Color.WHITE, func() -> void:
					hour = h
					close_dialog())
			var r4 := HBoxContainer.new()
			box.add_child(r4)
			for i in WEATHER.size():
				var wi: int = i
				_button(r4, WEATHER[i]["n"], Color("ffc93c") if i == weather else Color.WHITE, func() -> void:
					weather = wi
					weather_left = 240.0
					close_dialog())


func _net_show() -> void:
	if not is_instance_valid(net_box) or not net_box.is_inside_tree():
		return
	for q in net_box.get_children():
		q.queue_free()
	var ink := Color("0b2f38")
	if net.note != "":
		_label(net_box, net.note, 28, ink)
	match net.state:
		"off":
			var h: Label = _label(net_box, "واحد يفتح هوتسبوت والباقين يتصلون بيه، أو كلكم على نفس الواي فاي. ما يحتاج إنترنت، ولازم نفس نسخة اللعبة.", 22, ink)
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var r := HBoxContainer.new()
			net_box.add_child(r)
			_button(r, "افتح غرفة", Color("e8432e"), net.host)
			_button(r, "دوّر على غرفة", Color("0c8f92"), net.search)
		"host", "client":
			var names: String = pname + " (أنت)"
			for id in net.players:
				names += "، " + net.players[id]["n"]
			_label(net_box, "اللاعبين: " + names, 24, ink)
			if net.state == "host":
				_label(net_box, "عنوان غرفتك: " + " أو ".join(PackedStringArray(net.addresses())), 22, ink)
			_button(net_box, "سد الغرفة" if net.state == "host" else "اطلع من الغرفة", Color("e8432e"), func() -> void:
				net.leave("طلعت من الغرفة"))
		"search":
			for ip in net.rooms:
				var at: String = ip
				var m: Dictionary = net.rooms[ip]
				if m["b"] != Version.BUILD:
					_label(net_box, "غرفة %s: نسختها تختلف، حدّثوا اللعبة" % m["n"], 22, ink)
				else:
					_button(net_box, "ادخل غرفة %s  (%d لاعبين)" % [m["n"], m["c"]], Color("e8432e"), func() -> void:
						net.join(at))
			_label(net_box, "ما طلعت الغرفة؟ اكتب عنوانها الظاهر عند صاحبك:", 22, ink)
			var row := HBoxContainer.new()
			net_box.add_child(row)
			var e := LineEdit.new()
			e.placeholder_text = "192.168.43.1"
			e.custom_minimum_size = Vector2(420, 62)
			e.alignment = HORIZONTAL_ALIGNMENT_CENTER
			e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
			e.add_theme_font_size_override("font_size", 28)
			row.add_child(e)
			_button(row, "ادخل بالعنوان", Color("0c8f92"), func() -> void:
				net.join(e.text.strip_edges()))
			_button(row, "وقّف", Color("c9dcd9"), func() -> void:
				net.leave(""))
		_:
			_button(net_box, "إلغاء", Color("c9dcd9"), func() -> void:
				net.leave(""))


# يحدّث تبويب التحديث بدون إعادة بناء النافذة
func _upd_show() -> void:
	if not is_instance_valid(upd_lbl) or not upd_lbl.is_inside_tree():
		return
	upd_lbl.text = updater.text if updater.text != "" else "اضغط الزر، ويبقى يدوّر لما يلگى جواب"
	if updater.state == upd_state:
		return
	upd_state = updater.state
	for q in upd_row.get_children():
		q.queue_free()
	if OS.has_feature("editor"):
		upd_lbl.text = "أنت تشغّلها من Godot. التحديث هنا بأمر mazad."
		return
	match upd_state:
		"search":
			_button(upd_row, "وقّف الفحص", Color("c9dcd9"), updater.stop)
		"found":
			_button(upd_row, "نزّل التحديث", Color("e8432e"), updater.download)
		"load":
			pass
		"ready":
			_button(upd_row, "سد اللعبة هسه", Color("e8432e"), func() -> void:
				_save()
				get_tree().quit())
		_:
			_button(upd_row, "فحص التحديث", Color("0c8f92"), updater.start)


# سطر بزر ناقص وزر زائد
func _stepper(box: VBoxContainer, title: String, val: float, lo: float, hi: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var t: Label = _label(row, title, 26, Color("0b2f38"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, "-", Color.WHITE, func() -> void:
		cb.call(snappedf(maxf(lo, val - 0.1), 0.1))
		open_settings())
	var n: Label = _label(row, "%d%%" % roundi(val * 100.0), 28, Color("0b2f38"))
	n.custom_minimum_size = Vector2(120, 0)
	_button(row, "+", Color.WHITE, func() -> void:
		cb.call(snappedf(minf(hi, val + 0.1), 0.1))
		open_settings())


func set_quality(q: int) -> void:
	quality = q
	var d: Dictionary = QUALITY[q]
	get_viewport().scaling_3d_scale = d["scale"]
	cam.far = 620.0
	for n in city.detail_nodes:
		n.visibility_range_end = d["det"] + 100.0
	for n in city.cell_nodes:
		n.visibility_range_end = d["far"] + 130.0
	for i in traffic.size():
		traffic[i]["on"] = i < d["cars"]
		traffic[i]["m"].visible = traffic[i]["on"]
		if not traffic[i]["on"]:
			traffic[i]["x"] = -9999.0
	for i in peds.size():
		peds[i]["on"] = i < d["ped"]
		peds[i]["m"].visible = peds[i]["on"]


# ============ اللمس ============

func _hit_ctl(c: Control, p: Vector2) -> bool:
	return c.visible and c.get_global_rect().grow(10.0).has_point(p)


func _input(event: InputEvent) -> void:
	if not ready_ok or dialog != null:
		return
	if event is InputEventScreenTouch:
		var i: int = event.index
		var p: Vector2 = event.position
		if event.pressed:
			if _hit_ctl(mini, p):
				open_map.call_deferred()
			elif _hit_ctl(b_set, p):
				open_settings.call_deferred()
			elif _hit_ctl(profile, p):
				menus.open_profile.call_deferred()
			elif in_car and _hit_ctl(b_horn, p):
				sounds.hit("horn")
				net.horn()
			elif in_car and _hit_ctl(b_radio, p):
				radio_on = not radio_on
				b_radio.lit = radio_on
				b_radio.queue_redraw()
				toast("الراديو شغال" if radio_on else "الراديو مطفي")
			elif _hit_ctl(b_place, p):
				_enter_place.call_deferred()
			elif _hit_ctl(b_enter, p):
				_toggle_car()
			elif in_car and _hit_ctl(b_gas, p):
				gas_id = i
			elif in_car and _hit_ctl(b_brake, p):
				brake_id = i
			elif stick_id < 0 and _stick_zone(p):
				stick_id = i
				if joy_float:
					stick_c = p
				_stick(p)
			elif look_id < 0:
				look_id = i
		else:
			if i == stick_id:
				stick_id = -1
				joy = Vector2.ZERO
				_stick_home()
				_knob()
			if i == gas_id:
				gas_id = -1
			if i == brake_id:
				brake_id = -1
			if i == look_id:
				look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			_stick(event.position)
		elif event.index == look_id:
			yaw -= event.relative.x * 0.006
			yaw_hold = 1.2


func _stick_zone(p: Vector2) -> bool:
	if joy_float:
		return p.x < ui.size.x * 0.45 and p.y > ui.size.y * 0.3
	return p.distance_to(stick_c) < 150.0 * joy_size


func _stick(p: Vector2) -> void:
	joy = ((p - stick_c) / (70.0 * joy_size)).limit_length(1.0)
	_knob()


func _enter_place() -> void:
	if near_place.is_empty():
		return
	trade.pick = {}
	if not visited.has(near_place["id"]):
		visited.append(near_place["id"])
		add_xp(40.0)
	match near_place["ty"]:
		"home":
			trade.open_garage()
		"auction":
			trade.open_auction()
		"show":
			trade.open_show()
		"fuel":
			trade.open_fuel()
		"fix":
			trade.open_fix()
		"paint":
			trade.open_paint()
		"wash":
			trade.open_wash()
		"tune":
			trade.open_tune()
		"food":
			menus.open_food()
		"market":
			menus.open_market()
		"clothes":
			menus.open_clothes(true)
		_:
			toast("%s: ينفتح بالمرحلة الجاية" % near_place["n"])


func money(k: int) -> String:
	if k >= 1000:
		var t: String = "%.2f" % (k / 1000.0)
		return t.rstrip("0").rstrip(".") + " مليون"
	return "%d ألف" % k


func pay(k: int) -> bool:
	if k > cash:
		toast("رصيدك ما يكفي")
		return false
	cash -= k
	sounds.hit("cash")
	profile.queue_redraw()
	return true


func eat(it: Dictionary) -> void:
	hunger = clampf(hunger + it["h"], 0.0, 100.0)
	thirst = clampf(thirst + it["t"], 0.0, 100.0)
	sounds.hit("eat")
	profile.queue_redraw()


func xp_need() -> float:
	return 100.0 + (level - 1) * 60.0


func add_xp(a: float) -> void:
	xp += a
	while xp >= xp_need():
		xp -= xp_need()
		level += 1
		cash += 250
		sounds.hit("level")
		toast("صعدت للمستوى %d! هديتك 250 ألف" % level)
	profile.queue_redraw()


func _make_me() -> void:
	if me_node != null:
		me_node.queue_free()
	me_node = cars.person(menus.look())
	add_child(me_node)
	if car_node != null:
		_make_car()
	else:
		net.push_card()
	profile.queue_redraw()


func _toggle_car() -> void:
	if in_car:
		if absf(v) > 3.0:
			toast("وقّف السيارة أول")
			return
		in_car = false
		sounds.hit("door")
		var q: Vector3 = _hit(car_x + cos(car_h) * 2.3, car_z - sin(car_h) * 2.3, 0.5)
		me_x = car_x + cos(car_h) * 2.3 + q.x
		me_z = car_z - sin(car_h) * 2.3 + q.y
		me_h = car_h
	else:
		in_car = true
		sounds.hit("door")
		v = 0.0
	gas_id = -1
	brake_id = -1
	yaw = 0.0
	tick = 0.0
	_save()


# ============ الحركة ============

func pos2() -> Vector2:
	return Vector2(car_x, car_z) if in_car else Vector2(me_x, me_z)


func heading() -> float:
	return car_h if in_car else me_h


func my_car() -> Dictionary:
	return garage[cur]


# يبدل السيارة الي برّه، والثانية تروح للكراج
func swap_car(i: int) -> void:
	cur = clampi(i, 0, garage.size() - 1)
	var p: Dictionary = near_place if not near_place.is_empty() else city.places[0]
	car_x = p["x"]
	car_z = p["z"]
	car_h = 0.0
	if not in_car and Vector2(me_x - car_x, me_z - car_z).length() < 2.5:
		me_x = car_x + 2.8
		me_z = car_z
	_make_car()


func _make_car() -> void:
	if car_node != null:
		car_node.queue_free()
	car_node = cars.make_player(my_car(), menus.look())
	add_child(car_node)
	car_node.get_meta("driver").visible = in_car
	net.push_card()
	v = 0.0


# يرجع (دفع x، دفع z، هل صار تصادم)
func _hit(x: float, z: float, r: float) -> Vector3:
	var px: float = x
	var pz: float = z
	var h: float = 0.0
	var ci: int = floori(x / C)
	var cj: int = floori(z / C)
	for a in range(ci - 1, ci + 2):
		for b in range(cj - 1, cj + 2):
			var list: Array = city.cols.get(a * 100 + b, [])
			for q in list:
				var e: Vector2 = q.end
				var nx: float = clampf(px, q.position.x, e.x)
				var nz: float = clampf(pz, q.position.y, e.y)
				var dx: float = px - nx
				var dz: float = pz - nz
				var d2: float = dx * dx + dz * dz
				if d2 >= r * r:
					continue
				h = 1.0
				if d2 > 0.000001:
					var l: float = sqrt(d2)
					px = nx + dx / l * r
					pz = nz + dz / l * r
				else:
					var m0: float = px - q.position.x
					var m1: float = e.x - px
					var m2: float = pz - q.position.y
					var m3: float = e.y - pz
					var mn: float = minf(minf(m0, m1), minf(m2, m3))
					if mn == m0:
						px = q.position.x - r
					elif mn == m1:
						px = e.x + r
					elif mn == m2:
						pz = q.position.y - r
					else:
						pz = e.y + r
	if px < -10.0 or px > City.WX + 10.0 or pz < -10.0 or pz > City.WZ + 10.0:
		h = 1.0
		px = clampf(px, -10.0, City.WX + 10.0)
		pz = clampf(pz, -10.0, City.WZ + 10.0)
	return Vector3(px - x, pz - z, h)


func _process(delta: float) -> void:
	if toast_t > 0.0:
		toast_t -= delta
		if toast_t <= 0.0:
			toast_lbl.visible = false
	if not ready_ok:
		return
	var dt: float = minf(delta, 0.05)
	tm += dt
	hit_cd -= dt
	if dialog == null:
		hour = fposmod(hour + dt / DAY_HOUR, 24.0)
		weather_left -= dt
		if weather_left <= 0.0 and net.state != "client":
			weather = [0, 0, 0, 1, 1, 2, 2, 3, 4].pick_random()
			weather_left = randf_range(150, 300)
			toast("الطقس: " + WEATHER[weather]["n"])
		if in_car:
			_drive(dt)
		else:
			_walk(dt)
		_traffic(dt)
		_peds(dt)
		_needs(dt)
	_view(dt)
	_sound(dt)
	trade.tick(dt)
	sky_t -= dt
	if sky_t <= 0.0:
		sky_t = 0.1
		_sky_update(0.1)
	tick -= dt
	if tick <= 0.0:
		tick = 0.2
		_slow()
	save_t += dt
	if save_t > 5.0:
		save_t = 0.0
		_save()
	mini.queue_redraw()


func _needs(dt: float) -> void:
	var h0: float = hunger
	var t0: float = thirst
	hunger = maxf(0.0, hunger - dt * 100.0 / 1500.0)
	thirst = maxf(0.0, thirst - dt * 100.0 / 1080.0)
	if h0 >= 20.0 and hunger < 20.0:
		toast("جعت! روح للمطعم أو السوبرماركت")
	if t0 >= 20.0 and thirst < 20.0:
		toast("عطشت! اشتري شي تشربه")


func _sound(_dt: float) -> void:
	var on: bool = dialog == null
	var gas: bool = gas_id >= 0
	sounds.level("engine", (0.6 if gas else 0.32) if (in_car and on) else 0.0, 0.7 + absf(v) / 20.0)
	sounds.level("radio", 0.8 if (in_car and radio_on) else 0.0)
	sounds.level("rain", (0.45 if in_car else 0.75) if WEATHER[weather]["rain"] else 0.0)
	var night: bool = hour > 20.0 or hour < 6.0
	sounds.level("city", (0.12 if night else 0.3) * (0.5 if in_car else 1.0))
	var best: float = 999.0
	var p: Vector2 = pos2()
	for q in peds:
		if q["on"]:
			best = minf(best, p.distance_to(Vector2(q["x"], q["z"])))
	sounds.level("people", clampf(1.0 - best / 22.0, 0.0, 1.0) * (0.25 if in_car else 0.7))


func _drive(dt: float) -> void:
	var c: Dictionary = my_car()
	var d: Dictionary = Cars.DATA[c["k"]]
	var grip: float = WEATHER[weather]["grip"]
	var power: float = 0.62 + 0.38 * c["e"]
	var mx: float = d["mx"] / 3.6 * power * (0.88 if int(c["m"]["h"]) == 3 else 1.0)
	if c["f"] <= 0.0:
		mx = 6.0
		empty_t -= dt
		if empty_t <= 0.0:
			empty_t = 9.0
			toast("خلص البانزين! السيارة تمشي ببطء، روح للمحطة")
	var ds: float = absf(v) * dt
	c["f"] = maxf(0.0, c["f"] - ds / 9000.0)
	c["d"] = maxf(0.0, c["d"] - ds / 14000.0)
	c["e"] = maxf(0.05, c["e"] - ds / 400000.0)
	var gas: bool = gas_id >= 0
	var brake: bool = brake_id >= 0
	steer += (clampf(joy.x * 1.1, -1.0, 1.0) - steer) * minf(1.0, dt * 7.0)
	if gas:
		v += (14.0 if v < 0.0 else (4.0 + d["mx"] / 26.0) * power * maxf(0.0, 1.0 - v / mx)) * grip * dt
	elif not brake:
		v = move_toward(v, 0.0, 2.6 * dt)
	if brake:
		v -= (17.0 * grip if v > 0.3 else 6.0) * dt
	v = clampf(v, -7.0, maxf(mx, v - 6.0 * dt))
	car_h -= steer * clampf(v / 7.0, -1.0, 1.0) * (1.75 / (1.0 + absf(v) * 0.034)) * lerpf(0.8, 1.0, grip) * dt
	var fx: float = sin(car_h)
	var fz: float = cos(car_h)
	km += absf(v) * dt / 1000.0
	if km >= 1.0:
		km -= 1.0
		add_xp(10.0)
	car_x += fx * v * dt
	car_z += fz * v * dt
	for o in [1.25, -1.25]:
		var q: Vector3 = _hit(car_x + fx * o, car_z + fz * o, 1.05)
		if q.z > 0.0:
			car_x += q.x
			car_z += q.y
			var l: float = maxf(Vector2(q.x, q.y).length(), 0.0001)
			var im: float = absf((q.x * fx + q.y * fz) / l) * absf(v)
			if im > 12.0 and hit_cd < 0.0:
				toast("ضربة قوية!")
			if im > 4.0 and hit_cd < 0.0:
				hit_cd = 0.6
				c["b"] = maxf(0.05, c["b"] - im * 0.0035)
				sounds.hit("hit", clampf(1.4 - im / 30.0, 0.7, 1.3))
			v *= 0.25 if im > 3.0 else 0.97
	for t in traffic:
		var dx: float = car_x - t["x"]
		var dz: float = car_z - t["z"]
		var l2: float = sqrt(dx * dx + dz * dz)
		if l2 < 3.0:
			l2 = maxf(l2, 0.01)
			car_x = t["x"] + dx / l2 * 3.0
			car_z = t["z"] + dz / l2 * 3.0
			if absf(v) > 4.0 and hit_cd < 0.0:
				hit_cd = 0.6
				c["b"] = maxf(0.05, c["b"] - absf(v) * 0.0025)
				sounds.hit("hit", 1.1)
			v *= 0.5
			t["s"] = 0.0
	for o2 in net.car_spots():
		var gap := Vector2(car_x - o2.x, car_z - o2.y)
		if gap.length() < 2.9:
			gap = gap.normalized() * 2.9 if gap.length() > 0.01 else Vector2(2.9, 0)
			car_x = o2.x + gap.x
			car_z = o2.y + gap.y
			if absf(v) > 5.0 and hit_cd < 0.0:
				hit_cd = 0.6
				sounds.hit("hit", 1.0)
			v *= 0.6
	spin += v * dt / float(car_node.get_meta("r"))
	var wheels: Array = car_node.get_meta("wheels")
	for i in wheels.size():
		wheels[i][1].rotation.x = spin
		if i < 2:
			wheels[i][0].rotation.y = -steer * 0.45


func _walk(dt: float) -> void:
	var l: float = joy.length()
	if l > 0.15:
		var q: float = cam_h + atan2(-joy.x, -joy.y)
		var sp: float = 6.2 * minf(1.0, l) * (0.6 if (hunger <= 0.0 or thirst <= 0.0) else 1.0)
		me_h = lerp_angle(me_h, q, minf(1.0, dt * 10.0))
		me_x += sin(q) * sp * dt
		me_z += cos(q) * sp * dt
		walk_t += dt * sp * 2.1
		if int(walk_t / PI) != step_n:
			step_n = int(walk_t / PI)
			sounds.hit("step1" if step_n % 2 == 0 else "step2", randf_range(0.9, 1.1))
		Cars.walk(me_node, walk_t, 0.75)
	else:
		Cars.walk(me_node, 0.0, 0.0)
	var p: Vector3 = _hit(me_x, me_z, 0.45)
	me_x += p.x
	me_z += p.y
	for o in [1.2, -1.2]:
		var a := Vector2(car_x + sin(car_h) * o, car_z + cos(car_h) * o)
		var b := Vector2(me_x, me_z) - a
		var bl: float = b.length()
		if bl < 1.45 and bl > 0.01:
			b = b / bl * 1.45 + a
			me_x = b.x
			me_z = b.y


func _spawn(t: Dictionary, far: float) -> void:
	var p: Vector2 = pos2()
	for n in 30:
		var a: int = clampi(roundi(p.x / C) + randi_range(-3, 3), 0, City.NX)
		var b: int = clampi(roundi(p.y / C) + randi_range(-3, 3), 0, City.NZ)
		var k: int = randi() % 4
		var f: Vector2i = City.D4[k]
		if not city.is_open(a, b, a + f.x, b + f.y):
			continue
		var s: float = randf_range(20, 110)
		var x: float = a * C + f.x * s - f.y * 4.0
		var z: float = b * C + f.y * s + f.x * 4.0
		if p.distance_to(Vector2(x, z)) < far:
			continue
		var busy: bool = false
		for o in traffic:
			if o["m"] != t["m"] and absf(o["x"] - x) < 12.0 and absf(o["z"] - z) < 12.0:
				busy = true
		if busy:
			continue
		t["a"] = a
		t["b"] = b
		t["d"] = k
		t["t"] = s
		t["x"] = x
		t["z"] = z
		t["s"] = t["mx"]
		t["m"].rotation.y = atan2(f.x, f.y)
		return


func _traffic(dt: float) -> void:
	var p: Vector2 = pos2()
	for t in traffic:
		if not t["on"]:
			continue
		if p.distance_to(Vector2(t["x"], t["z"])) > 400.0:
			_spawn(t, 170.0)
			continue
		var f: Vector2i = City.D4[t["d"]]
		var stop: bool = _blocked(t, f, car_x, car_z) or _blocked(t, f, me_x, me_z)
		if not stop:
			for o in traffic:
				if o["m"] != t["m"] and _blocked(t, f, o["x"], o["z"]):
					stop = true
					break
		t["s"] += ((0.0 if stop else t["mx"]) - t["s"]) * minf(1.0, dt * (5.0 if stop else 1.0))
		t["t"] += t["s"] * dt
		if t["t"] >= C - 4.0:
			var a: int = t["a"] + f.x
			var b: int = t["b"] + f.y
			var opts: Array = []
			for k in 4:
				if k != (t["d"] + 2) % 4 and city.is_open(a, b, a + City.D4[k].x, b + City.D4[k].y):
					opts.append(k)
			t["a"] = a
			t["b"] = b
			t["d"] = opts.pick_random() if not opts.is_empty() else (t["d"] + 2) % 4
			t["t"] = 4.0
			f = City.D4[t["d"]]
		var tx: float = t["a"] * C + f.x * t["t"] - f.y * 4.0
		var tz: float = t["b"] * C + f.y * t["t"] + f.x * 4.0
		var m: float = minf(1.0, dt * 3.2 * t["s"] / t["mx"])
		var dx: float = (tx - t["x"]) * m
		var dz: float = (tz - t["z"]) * m
		t["x"] += dx
		t["z"] += dz
		var node: Node3D = t["m"]
		if absf(dx) + absf(dz) > 0.01:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(dx, dz), minf(1.0, dt * 7.0))
		node.position = Vector3(t["x"], 0, t["z"])


func _blocked(t: Dictionary, f: Vector2i, x: float, z: float) -> bool:
	var dx: float = x - t["x"]
	var dz: float = z - t["z"]
	var a: float = dx * f.x + dz * f.y
	return a > 0.0 and a < 10.0 and absf(dx * f.y - dz * f.x) < 2.3


func _peds(dt: float) -> void:
	var p: Vector2 = pos2()
	for q in peds:
		if not q["on"]:
			continue
		if p.distance_to(Vector2(q["x"], q["z"])) > 190.0:
			var i: int = clampi(roundi(p.x / C) + randi_range(0, 1), 1, City.NX)
			var j: int = clampi(roundi(p.y / C) + randi_range(-1, 1), 0, City.NZ)
			if i - 1 == City.RI:
				continue
			q["d"] = 1.0 if randf() < 0.5 else -1.0
			q["x"] = (i - 1) * C + randf_range(20, 120)
			q["z"] = j * C + (9.9 if (j == 0 or (j < City.NZ and randf() < 0.5)) else -9.9)
			q["m"].position = Vector3(q["x"], 0.02, q["z"])
		q["x"] += q["d"] * q["s"] * dt
		var m: float = fposmod(q["x"], C)
		if m < 12.0 or m > C - 12.0:
			q["d"] = 1.0 if m < C / 2.0 else -1.0
		q["p"] += dt * q["s"] * 4.0
		Cars.walk(q["m"], q["p"], 0.5)
		var oz: float = 0.0
		if in_car and Vector2(q["x"] - car_x, q["z"] - car_z).length() < 4.5:
			oz = 2.5 if q["z"] > car_z else -2.5
		var node: Node3D = q["m"]
		node.position = Vector3(q["x"], 0.02, lerpf(node.position.z, q["z"] + oz, minf(1.0, dt * 8.0)))
		node.rotation.y = PI / 2.0 if q["d"] > 0.0 else -PI / 2.0


func _view(dt: float) -> void:
	car_node.position = Vector3(car_x, 0, car_z)
	car_node.rotation = Vector3(0, car_h, steer * minf(1.0, absf(v) / 20.0) * 0.05 if in_car else 0.0)
	me_node.visible = not in_car
	car_node.get_meta("driver").visible = in_car
	me_node.position = Vector3(me_x, 0.02, me_z)
	me_node.rotation.y = me_h
	yaw_hold -= dt
	if in_car:
		cam_h = lerp_angle(cam_h, car_h, minf(1.0, dt * 4.0))
		if yaw_hold < 0.0:
			yaw *= 1.0 - minf(1.0, dt * 2.5)
	else:
		cam_h += yaw
		yaw = 0.0
		if joy.length() > 0.15 and joy.y < 0.3:
			cam_h = lerp_angle(cam_h, me_h, minf(1.0, dt * 0.9))
	var p: Vector2 = pos2()
	var want: float = 7.6 + absf(v) * 0.05 if in_car else 5.2
	var h: float = 3.8 if in_car else 2.9
	var a: float = cam_h + yaw
	var dir := Vector2(sin(a), cos(a))
	var q: Vector2 = p - dir * want
	for i in 8:
		if _hit(q.x, q.y, 0.6).z == 0.0:
			break
		q = q.lerp(p, 0.18)
	cam_d += (q.distance_to(p) - cam_d) * minf(1.0, dt * 9.0)
	q = p - dir * cam_d
	cam.position = Vector3(q.x, h + (want - cam_d) * 0.35, q.y)
	cam.look_at(Vector3(p.x + dir.x * 3.0, 1.3 if in_car else 1.5, p.y + dir.y * 3.0), Vector3.UP)
	sky.position = Vector3(q.x, 0, q.y)
	rain.position = Vector3(p.x + dir.x * 8.0, 13.0, p.y + dir.y * 8.0)
	beam.position = Vector3(car_x + sin(car_h) * 2.2, 0.9, car_z + cos(car_h) * 2.2)
	beam.rotation = Vector3(-0.1, car_h + PI, 0)
	var n: int = 0
	for i in 16:
		var s: Array = nav.along(7.0 + i * 8.0 + fmod(tm * 7.0, 8.0))
		if s.is_empty():
			break
		arrows.set_instance_transform(n, Transform3D(Basis(Vector3.UP, s[1]), Vector3(s[0].x, 0.32, s[0].y)))
		n += 1
	arrows.visible_instance_count = n
	speed_lbl.text = "%d كم/س" % roundi(absf(v) * 3.6)
	b_gas.set_down(gas_id >= 0)
	b_brake.set_down(brake_id >= 0)


# ============ السماء والطقس ============

func _sky_update(dt: float) -> void:
	var w: Dictionary = WEATHER[weather]
	var k: float = 1.0 if dt >= 1.0 else minf(1.0, dt * 0.8)
	cur_far += (QUALITY[quality]["far"] * w["far"] - cur_far) * k
	cur_mix += (w["mix"] - cur_mix) * k
	cur_dark += (w["dark"] - cur_dark) * k
	cur_tint = cur_tint.lerp(Color(w["tint"]), k)
	# ارتفاع الشمس: شروق 6 وغروب 18:30
	var ang: float = (hour - 6.0) / 12.5 * PI
	if hour > 18.5 or hour < 6.0:
		ang = PI + fposmod(hour - 18.5, 24.0) / 11.5 * PI
	var up: float = sin(ang)
	var day: float = smoothstep(-0.12, 0.3, up)
	var dusk: float = clampf(1.0 - absf(up) * 3.2, 0.0, 1.0)
	var night: float = 1.0 - day
	var top: Color = Color("0a1230").lerp(Color("1c9fc0"), day)
	var hor: Color = Color("1a2748").lerp(Color("f3dcb4"), day)
	hor = hor.lerp(Color("ff9a5c"), dusk * 0.75)
	top = top.lerp(Color("5b4a8a"), dusk * 0.4)
	var tint: Color = cur_tint * lerpf(0.16, 1.0, day)
	tint.a = 1.0
	top = top.lerp(tint, cur_mix)
	hor = hor.lerp(tint, cur_mix)
	var sd := Vector3(cos(ang), up, 0.35).normalized()
	sky_mat.set_shader_parameter("top", top)
	sky_mat.set_shader_parameter("hor", hor)
	sky_mat.set_shader_parameter("sun_dir", sd)
	sky_mat.set_shader_parameter("stars", night * (1.0 - cur_mix))
	sky_mat.set_shader_parameter("disc", (1.0 - cur_mix) * smoothstep(-0.1, 0.05, up))
	env.background_color = hor
	env.fog_light_color = hor
	env.fog_depth_end = cur_far
	env.fog_depth_begin = cur_far * 0.25
	env.ambient_light_color = Color("7f95d8").lerp(Color("eef4ff"), day)
	env.ambient_light_energy = lerpf(0.16, 0.5, day)
	var ld: Vector3 = sd if up > 0.0 else -sd
	ld.y = maxf(ld.y, 0.25)
	sun.look_at_from_position(ld * 10.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("9fb4ff").lerp(Color("ffe6b8"), day).lerp(Color("ffb070"), dusk * day)
	sun.light_energy = lerpf(0.08, 0.62, day) * (1.0 - cur_dark)
	mat.set_shader_parameter("night", clampf(night * 1.1 + cur_dark * 0.4, 0.0, 1.0))
	beam.visible = in_car and (night > 0.4 or cur_far < QUALITY[quality]["far"] * 0.5)
	rain.emitting = w["rain"]


# أشياء ما تحتاج كل إطار
func _slow() -> void:
	var p: Vector2 = pos2()
	if nav.update(p):
		add_xp(25.0)
		toast("وصلت: " + nav.target["n"])
		nav.clear()
	near_place = {}
	for q in city.places:
		if p.distance_to(Vector2(q["x"], q["z"])) < 8.0:
			near_place = q
	b_place.visible = not near_place.is_empty() and absf(v) < 4.0
	if not near_place.is_empty():
		b_place.get_child(0).text = "ادخل " + near_place["n"]
	b_enter.visible = (in_car and absf(v) < 3.0) or (not in_car and p.distance_to(Vector2(car_x, car_z)) < 4.6)
	b_enter.get_child(0).text = "انزل" if in_car else "اصعد"
	b_gas.visible = in_car
	b_brake.visible = in_car
	b_horn.visible = in_car
	b_fuel.visible = in_car
	var mc: Dictionary = my_car()
	b_fuel.value = mc["f"]
	b_fuel.queue_redraw()
	b_radio.visible = in_car
	profile.queue_redraw()
	speed_lbl.visible = in_car
	var mn: int = int(fmod(hour, 1.0) * 60.0)
	clock.text = "%02d:%02d  %s" % [int(hour), mn, WEATHER[weather]["n"]]
	info.text = "FPS %d" % Engine.get_frames_per_second()
	_nav_text()


func _dist_text(d: float) -> String:
	return "%.1f كم" % (d / 1000.0) if d > 950.0 else "%d م" % maxi(10, roundi(d / 10.0) * 10)


func _nav_text() -> void:
	nav_box.visible = nav.path.size() > 1
	if not nav_box.visible:
		return
	var a: Vector2 = nav.path[0]
	var b: Vector2 = nav.path[1]
	var l: float = a.distance_to(b)
	var d: Vector2 = (b - a) / maxf(l, 0.01)
	var t: String = "امشي عدل"
	if in_car and d.dot(Vector2(sin(car_h), cos(car_h))) < -0.5 and l > 12.0:
		t = "لف وارجع"
	elif nav.path.size() > 2:
		var k: float = d.cross(nav.path[2] - b)
		if absf(k) > 5.0:
			t = ("يمين" if k > 0.0 else "يسار") + (" بعد " + _dist_text(l) if l > 25.0 else " هسه")
	nav_lbl.text = "%s\n%s، %s" % [t, nav.target["n"], _dist_text(nav.length)]


# ============ الحفظ ============

func _save() -> void:
	if not ready_ok:
		return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"cars": garage, "cur": cur, "cx": car_x, "cz": car_z, "ch": car_h, "x": me_x, "z": me_z, "h": me_h, "in": in_car, "hour": hour, "w": weather, "q": quality,
		"name": pname, "g": gender, "skin": skin, "wear": wear, "owned": owned, "bag": bag, "seen": visited, "cash": cash, "lvl": level, "xp": xp, "hun": hunger, "thi": thirst, "jf": joy_float, "js": joy_size, "radio": radio_on, "fps": show_fps, "vol": sounds.vol}))


func _load() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (d is Dictionary):
		return
	for q in d.get("cars", []):
		if q is Dictionary:
			garage.append(trade.fix(q))
	cur = int(d.get("cur", 0))
	car_x = float(d.get("cx", car_x))
	car_z = float(d.get("cz", car_z))
	car_h = float(d.get("ch", 0.0))
	me_x = float(d.get("x", me_x))
	me_z = float(d.get("z", me_z))
	me_h = float(d.get("h", 0.0))
	in_car = bool(d.get("in", false))
	hour = float(d.get("hour", 8.0))
	weather = clampi(int(d.get("w", 0)), 0, WEATHER.size() - 1)
	quality = clampi(int(d.get("q", 1)), 0, 2)
	is_new = not d.has("name")
	pname = str(d.get("name", pname))
	gender = str(d.get("g", gender))
	skin = str(d.get("skin", skin))
	var wd: Dictionary = d.get("wear", {})
	for k in wear:
		wear[k] = str(wd.get(k, wear[k]))
	owned = d.get("owned", [])
	bag = d.get("bag", {})
	visited = d.get("seen", [])
	cash = int(d.get("cash", cash))
	level = maxi(1, int(d.get("lvl", 1)))
	xp = float(d.get("xp", 0.0))
	hunger = float(d.get("hun", 100.0))
	thirst = float(d.get("thi", 100.0))
	joy_float = bool(d.get("jf", false))
	joy_size = clampf(float(d.get("js", 1.0)), 0.7, 1.6)
	radio_on = bool(d.get("radio", false))
	b_radio.lit = radio_on
	show_fps = bool(d.get("fps", true))
	info.visible = show_fps
	var vd: Dictionary = d.get("vol", {})
	for k in sounds.vol:
		sounds.vol[k] = clampf(float(vd.get(k, sounds.vol[k])), 0.0, 1.0)
