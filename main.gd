extends Node3D
# مزاد السيارات - المدينة، السواقة، الطقس، الشخصية، الجوع والعطش، الأصوات

const City = preload("res://city.gd")
const Rides = preload("res://rides.gd")
const Scene = preload("res://scene.gd")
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
const People = preload("res://people.gd")
const Shops = preload("res://shops.gd")
const Cart = preload("res://cart.gd")
const Wash = preload("res://wash.gd")
const Store = preload("res://store.gd")
const Music = preload("res://music.gd")
const Jobs = preload("res://jobs.gd")
const M3d = preload("res://m3d.gd")
const Art = preload("res://art.gd")
const Splash = preload("res://splash.gd")
const Hotel = preload("res://hotel.gd")
const Bubble = preload("res://bubble.gd")
const Buddy = preload("res://buddy.gd")
const Crowd = preload("res://crowd.gd")
const Human = preload("res://human.gd")
const Talk = preload("res://talk.gd")
const MeshBuf = preload("res://meshbuf.gd")
const MEN := ["علي", "كرار", "مصطفى", "حسين", "سيف", "أحمد", "حيدر", "يوسف", "مهدي", "عباس", "عمر", "ليث", "أبو جاسم", "أبو سجاد"]
const WOMEN := ["زهراء", "نور", "فاطمة", "رقية", "شهد", "مريم", "تبارك", "سارة", "أم حسن", "أم علي", "دعاء", "هدى"]
const C := 140.0
const SHOW := Vector2(1330.0, 796.0)  # مكان عرض الشخصية بقائمة البدء
const PANEL := Color("0e2a33")
const CARD := Color("16404d")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
const LINE := Color("245563")
const DAY_HOUR := 60.0  # كل ساعة باللعبة = دقيقة حقيقية
const SMOOTH_SHADER := "
shader_type canvas_item;
render_mode unshaded;
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 m = texture(TEXTURE, UV).rgb;
	float nw = lum(texture(TEXTURE, UV + vec2(-0.5, -0.5) * px).rgb);
	float ne = lum(texture(TEXTURE, UV + vec2(0.5, -0.5) * px).rgb);
	float sw = lum(texture(TEXTURE, UV + vec2(-0.5, 0.5) * px).rgb);
	float se = lum(texture(TEXTURE, UV + vec2(0.5, 0.5) * px).rgb);
	float lm = lum(m);
	float lo = min(lm, min(min(nw, ne), min(sw, se)));
	float hi = max(lm, max(max(nw, ne), max(sw, se)));
	vec3 o = m;
	if (hi - lo > max(0.03, hi * 0.1)) {
		vec2 d = vec2(-((nw + ne) - (sw + se)), (nw + sw) - (ne + se));
		float rd = max((nw + ne + sw + se) * 0.03125, 0.0078125);
		float k = 1.0 / (min(abs(d.x), abs(d.y)) + rd);
		d = clamp(d * k, vec2(-8.0), vec2(8.0)) * px;
		vec3 a = 0.5 * (texture(TEXTURE, UV + d * (1.0 / 3.0 - 0.5)).rgb + texture(TEXTURE, UV + d * (2.0 / 3.0 - 0.5)).rgb);
		vec3 b = a * 0.5 + 0.25 * (texture(TEXTURE, UV + d * -0.5).rgb + texture(TEXTURE, UV + d * 0.5).rgb);
		float lb = lum(b);
		o = (lb < lo || lb > hi) ? a : b;
	}
	COLOR = vec4(o, 1.0);
}
"
var smooth_mat: ShaderMaterial
# التنعيم على الجودة الخفيفة بس إذا الجهاز مرتاح
var fps_ok: bool = false
const QUALITY := [
	{"n": "خفيف", "far": 300.0, "det": 120.0, "cars": 8, "ped": 5, "near": 0.0, "scale": 0.7},
	{"n": "متوسط", "far": 400.0, "det": 190.0, "cars": 12, "ped": 8, "near": 26.0, "scale": 0.85},
	{"n": "عالي", "far": 520.0, "det": 300.0, "cars": 14, "ped": 10, "near": 40.0, "scale": 1.0},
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
var car_gy: float = 0.0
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
var skin: String = "cf9a72"
var wear: Dictionary = People.default_wear("m")
var face: Dictionary = People.default_face("m")
var owned: Array = []
var bag: Dictionary = {}
var visited: Array = []
var cash: int = 20000  # بالألف دينار
var level: int = 1
var xp: float = 0.0
var hunger: float = 100.0
var thirst: float = 100.0
var km: float = 0.0

# إعدادات التحكم
var made: bool = false
var joy_float: bool = false
var joy_size: float = 1.0
var radio_on: bool = false
var set_tab: String = "play"

# وين إحنا: قائمة البدء لو داخل اللعب
var mode: String = "menu"
var solo: bool = true
var world: Dictionary = {}
var pid: String = ""
var last_slot: String = "solo"
var auto_q: bool = true
var fps_t: float = 0.0
var fps_low: float = 0.0
var last_fog: int = -1
var dark: float = 0.0
var rain_a: float = 0.0
var rained: bool = false
var day_due: bool = false
var rain_mat: StandardMaterial3D

# حركات اللاعب
var me_pose: String = ""
var me_act: String = ""
var me_act_t: float = 0.0
var me_say_t: float = 0.0
var me_lbl: Label3D
var me_path: Array = []
var me_after: Callable = Callable()
var me_wait: float = 0.0
var me_seat: Dictionary = {}
var turn: Dictionary = {}
var plate: Node3D
var hunger_add: float = 0.0
var thirst_add: float = 0.0
var spray_id: int = -1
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
var load_art: Splash
var stick: Panel
var knob: Panel
var b_gas: IconPad
var b_brake: IconPad
var b_horn: IconPad
var b_radio: IconPad
var b_up: IconPad
var b_down: IconPad
var profile: Profile
var sounds: Sounds
var menus: Menus
var trade: Trade
var updater: Updater
var net: Net
var shops: Shops
var cart: Cart
var wash: Wash
var music: Music
var jobs: Jobs
var crowd: Crowd
var buddy: Buddy
# الركض التلقائي: العصا انسحبت لفوگ وانقفلت
var run_lock: bool = false
var lock_near: bool = false
var b_lock: IconPad
var rides: Rides
var scene: Scene
var b_skip: IconPad
var b_tow: IconPad
# ستيرن السيارات وأسهم الماطور
var b_wheel: IconPad
var b_dir: Array = []
var wheel_id: int = -1
var wheel_a: float = 0.0
var wheel_p: float = 0.0
var dir_id: int = -1
var dir_v: Vector2 = Vector2.ZERO
var yaw_r: float = 0.0
# رفع التاير الأمامي والوقوف على الماطور
var lift: float = 0.0
var stand: float = 0.0
# الرقص
var b_dance: IconPad
var b_copy: IconPad
var dance_box: Panel
var dance_with: int = 0
const DANCES := [["هوسة", "hosa"], ["هز الچتف", "shake"], ["نزول للگاع", "bow"], ["چوبي", "chobi"], ["يدخن مهموم", "cig"], ["گعدة حزينة", "sad"]]
# أيقونة زر المكان حسب الي نسويه
const ACT_ICON := {"fuel": "pump", "hint": "getout", "hotel": "bed", "hotel_bed": "bed", "hotel_up": "up", "hotel_down": "down", "hotel_phone": "phone", "hotel_wake": "stand", "lot": "tag", "skip": "skip", "stand": "stand", "tow_call": "truck", "wash_go": "hose", "wash_tide": "hose", "wash_water": "hose", "garage": "car", "auction": "gavel", "show": "car", "fix": "wrench", "paint": "paint", "tune": "tune", "food": "food", "market": "bag", "clothes": "shirt", "barber_m": "cut", "barber_f": "cut", "boat": "boat", "boat_with": "boat", "cab_in": "taxi", "ride_skip": "skip", "ride_out": "skip", "ride_go": "boat"}
const TURN := 2.1
var bubbles: Bubble
var me_v: float = 0.0
var me_lean: float = 0.0
var run_on: bool = false
var me_steps: int = 0
var hotel: Hotel
# كم يوم مضى بهذا العالم
var days: int = 0
# كم سيارة وشخص ينشافون حسب الجودة، ومسافة السيارات الكاملة التفاصيل
var show_cars: int = 14
var show_peds: int = 10
var near_cars: float = 34.0
# الصعود والنزول: باب، ومكان الشخص بين الوقوف والكرسي
var door_k: float = 0.0
var seat_k: float = 0.0
var brake_k: float = 0.0
var near_gate: int = 0
var ent: Dictionary = {}
var slip: float = 0.0
var last_v: float = 0.0
var pas_door: float = 0.0
var rpm: float = 0.5
var b_chat: IconPad
var b_job: IconPad
var chat_lbl: Label
var chat_list: Array = []
var pas_lbl: Label3D
var pas_t: float = 0.0
var menu_ui: Control
var hud: Array = []
var task_lbl: Label
var b_spray: IconPad
var b_hand: IconPad
var focus: Dictionary = {}
var dlg_side: bool = false
var dlg_close: Callable = Callable()
var fc_pos: Vector3 = Vector3.ZERO
var fc_at: Vector3 = Vector3.ZERO
var fc_k: float = 0.0
var fc_yaw: float = 0.0
var menu_light: OmniLight3D
var sv: SubViewport
var view: TextureRect
var heal_t: float = 0.0
var gfx_seen: int = -1
var gfx_told: bool = false
# الأزرار: المكان الأصلي، وتعديل اللاعب {s حجم، x و y إزاحة}
var pads: Dictionary = {}
var pad_cfg: Dictionary = {}
var pad_all: float = 1.0
var edit_on: bool = false
var edit_car: bool = true
var edit_sel: String = ""
var edit_id: int = -1
var edit_lbl: Label
var edit_box: Panel
var edit_mark: Panel
var menu_panel: Panel
# فحص الشاشة: 0 كلشي شغال، 1 بدون أضوية إضافية، 2 وبدون إزاحة العدسة
var gfx_safe: int = 0
var gfx_ok: bool = false
var gfx_busy: bool = false
var gfx_t: float = 0.0
var gfx_note: String = ""
var near_act: Dictionary = {}
var world_nm: String = ""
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
var b_enter: IconPad
var b_place: IconPad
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
	get_tree().quit_on_go_back = false
	# بجهاز لغته عربي المحرك يقلب مكان أي نافذة قبل ما تنضاف للشاشة فتطلع برّه.
	# النصوص كلها مكتوبة عدنا، فنثبت اللغة حتى تصير الأماكن نفسها بكل الأجهزة
	TranslationServer.set_locale("en")
	# لا تشغّل msaa_3d: على أندرويد ينرسم المشهد فوق الواجهة ببعض كروت الشاشة وتختفي القوائم
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	randomize()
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
	# اللعبة الجديدة: مرة وحدة نشيل الحفظ القديم، وننزّل المجسمات إذا ناقصة
	Store.fresh_start()
	var need: Array = Art.missing()
	if not need.is_empty():
		_boot_ok()
		var dl := Art.new()
		dl.font = font
		load_box.add_child(dl)
		dl.start(need)
		await dl.finished
	city = City.new(self, mat, font)
	cars = Cars.new(mat)
	city.build_ground()
	for i in City.NX:
		for j in City.NZ:
			city.build_cell(i, j)
			if j % 4 == 3:
				_progress(0.65 * (i * City.NZ + j) / (City.NX * City.NZ))
				await get_tree().process_frame
	city.finish()
	sounds.setup()
	await get_tree().process_frame
	map_tex = city.map_image()
	nav = Nav.new(city)
	menus = Menus.new()
	menus.game = self
	trade = Trade.new()
	trade.game = self
	cart = Cart.new()
	cart.game = self
	shops = Shops.new()
	shops.game = self
	add_child(shops)
	var pn: int = 0
	for p in city.places:
		pn += 1
		if p.has("in"):
			shops.prep(p)
			_progress(0.68 + 0.3 * pn / city.places.size())
			await get_tree().process_frame
	wash = Wash.new()
	wash.game = self
	add_child(wash)
	wash.setup()
	music = Music.new()
	music.name = "Music"
	music.game = self
	add_child(music)
	music.setup()
	jobs = Jobs.new()
	jobs.game = self
	add_child(jobs)
	crowd = Crowd.new()
	crowd.name = "Crowd"
	crowd.game = self
	add_child(crowd)
	crowd.setup()
	rides = Rides.new()
	rides.name = "Rides"
	rides.game = self
	add_child(rides)
	rides.setup()
	scene = Scene.new()
	scene.game = self
	add_child(scene)
	hotel = Hotel.new()
	hotel.name = "Hotel"
	hotel.game = self
	add_child(hotel)
	net = Net.new()
	net.name = "Net"
	net.game = self
	# سيارات الباقين تتحرك قبل الكاميرا، حتى الراكب ما يرجف
	net.process_priority = -1
	add_child(net)
	buddy = Buddy.new()
	buddy.name = "Buddy"
	buddy.game = self
	add_child(buddy)
	buddy.setup()
	net.changed.connect(_net_show)
	_load_settings()
	_fresh()
	apply_state(_last_state())
	_near_car()
	_make_car()
	_make_me()
	sounds.apply()
	for i in 14:
		var tk: String = Cars.TRAFFIC[i][0]
		var m: Node3D = cars.make(tk, Cars.TRAFFIC[i][1], true)
		add_child(m)
		m.visible = false
		var slot: Dictionary = {"id": -1, "k": tk, "m": m, "x": -9999.0, "z": -9999.0, "h": 0.0, "s": 0.0, "spin": 0.0, "snap": true}
		traffic.append(slot)
		if i % 4 == 3:
			_progress(0.98)
			await get_tree().process_frame
	for k in 10:
		var fem: bool = k % 5 == 1 or k % 5 == 3
		var q: Node3D = cars.person(People.seeded(900 + k, "f" if fem else "m"))
		add_child(q)
		q.visible = false
		var nm: String = (WOMEN if fem else MEN)[(k * 5 + 2) % (WOMEN if fem else MEN).size()]
		q.add_child(make_tag(nm, 2.2, Color.WHITE, 0.006, 38.0))
		var bub: Label3D = bubbles.track(make_tag("", 2.12, Color("ffe49a"), 0.0068, 40.0))
		q.add_child(bub)
		peds.append({"id": -1, "m": q, "fem": fem, "n": nm, "x": -9999.0, "z": -9999.0, "h": 0.0, "hold": 0.0, "snap": true, "say": 0.0, "cd": 0.0, "lbl": bub})
	cam_h = heading()
	set_quality(quality)
	M3d.let_go()
	mini.game = self
	profile.game = self
	to_menu()
	load_box.visible = false
	# الصورة ما نحتاجها بعد، نفرّغ ذاكرتها
	load_art.queue_free()
	ready_ok = true
	print("READY build ", Version.BUILD)
	_boot_ok()
	_layout()


# وصلنا للعبة بسلام: التحديث المركّب سليم
func _boot_ok() -> void:
	if FileAccess.file_exists("user://boot_try"):
		DirAccess.remove_absolute("user://boot_try")


# نسخة قريبة بسايقها وتايراتها تلف. الجودة الخفيفة ما تحتاجها
func _traffic_full(i: int) -> void:
	var tk: String = Cars.TRAFFIC[i][0]
	var full: Node3D = cars.model(tk, Cars.TRAFFIC[i][1], 1)
	var dn: Node3D = cars.person(People.seeded(500 + i, "m"))
	dn.fixed_lod = 2
	dn._set_lod(2)
	dn.state("drive")
	dn.lean = Cars.DATA[tk]["rec"]
	full.get_meta("hull").add_child(dn)
	var sw: Node3D = full.get_meta("sw")[0]
	dn.set_meta("h", [sw.position + Vector3(0.15, 0.02, -0.1), sw.position + Vector3(-0.15, 0.02, -0.1)])
	dn.set_meta("p", [])
	cars._sit_at(dn, Cars.v3(Cars.DATA[tk]["seat"]), 0.93)
	full.set_meta("driver", dn)
	full.visible = false
	add_child(full)
	traffic[i]["full"] = full


func _progress(k: float) -> void:
	load_art.progress(k)


func make_tag(t: String, y: float, col: Color, px: float, far: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = font
	l.font_size = 56
	l.outline_size = 16
	l.outline_modulate = Color(0.03, 0.16, 0.2, 0.92)
	l.modulate = col
	l.pixel_size = px
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, y, 0)
	l.visibility_range_end = far
	l.visibility_range_begin = 1.4
	return l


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
	# المدينة بطبقة منفصلة، وشاشة اللعبة نفسها بيها رسم ثنائي بس: صورة المدينة وفوقها الأزرار.
	# هيچ ما يكدر كرت الشاشة يرسم المدينة فوق القوائم مهما كان نوعه
	sv = SubViewport.new()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.world_3d = get_viewport().find_world_3d()
	sv.handle_input_locally = false
	sv.size = Vector2i(1280, 720)
	add_child(sv)
	sv.add_child(cam)
	cam.make_current()
	get_viewport().disable_3d = true
	var back := CanvasLayer.new()
	back.layer = -5
	add_child(back)
	view = TextureRect.new()
	view.texture = sv.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.layout_direction = Control.LAYOUT_DIRECTION_LTR
	# الحواف: نمسح الدرج على حدود السيارات والبنايات بالصورة النهائية
	var fs := Shader.new()
	fs.code = SMOOTH_SHADER
	smooth_mat = ShaderMaterial.new()
	smooth_mat.shader = fs
	back.add_child(view)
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
	rain_mat = dm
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
	bubbles = Bubble.new()
	bubbles.game = self
	me_lbl = bubbles.track(make_tag("", 2.0, Color.WHITE, 0.0052, 60.0))
	add_child(me_lbl)
	pas_lbl = bubbles.track(make_tag("", 2.2, Color("ffe49a"), 0.0058, 60.0))
	add_child(pas_lbl)
	menu_light = OmniLight3D.new()
	menu_light.omni_range = 11.0
	menu_light.light_energy = 0.9
	menu_light.light_color = Color("fff0d8")
	menu_light.position = Vector3(SHOW.x + 2.5, 3.4, SHOW.y - 4.5)
	menu_light.visible = false
	add_child(menu_light)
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


func _line(parent: Node) -> void:
	var c := ColorRect.new()
	c.color = LINE
	c.custom_minimum_size = Vector2(0, 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func _hbox(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	return h


func _grid(parent: Node, n: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = n
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	return g


# قائمة تنزلق باللمس
func _scroll(parent: Node) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v1 := VBoxContainer.new()
	v1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v1.add_theme_constant_override("separation", 10)
	sc.add_child(v1)
	return v1


func _edit(parent: Node, t: String, mx: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.max_length = mx
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 60)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_override("font", font)
	e.add_theme_font_size_override("font_size", 27)
	e.add_theme_color_override("font_color", TXT)
	e.add_theme_color_override("font_placeholder_color", Color(SUB, 0.6))
	var st: StyleBoxFlat = _style(Color("0b2229"), 12, 2)
	st.border_color = LINE
	e.add_theme_stylebox_override("normal", st)
	var sf: StyleBoxFlat = _style(Color("0b2229"), 12, 2)
	sf.border_color = GOLD
	e.add_theme_stylebox_override("focus", sf)
	parent.add_child(e)
	return e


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


# زر أيقونة ملوّن. cap: كتابة صغيرة تحته للي يحتاج اسم أو سعر
func _ctx(kind: String, col: Color, z: float, cap: bool) -> IconPad:
	var p: IconPad = _icon(kind, Vector2(z, z))
	p.tone = col
	var l: Label = _label(p, "", 19, Color.WHITE)
	var bs: StyleBoxFlat = _style(Color("0b2f38"), 9)
	bs.content_margin_left = 10
	bs.content_margin_right = 10
	l.add_theme_stylebox_override("normal", bs)
	l.visible = false
	p.set_meta("cap", cap)
	return p


func _cap(p: IconPad, t: String) -> void:
	var l: Label = p.get_child(0)
	if l.text == t:
		return
	l.text = t
	l.visible = p.get_meta("cap") and t != ""
	l.size = Vector2.ZERO
	l.size = l.get_minimum_size()
	l.position = Vector2((p.size.x - l.size.x) / 2.0, p.size.y + 3.0)


# قائمة الرقصات: تفتح من أيقونة الرقص على اليمين
func _dance_menu() -> void:
	dance_box = Panel.new()
	var ps: StyleBoxFlat = _style(Color(PANEL, 0.96), 18, 2)
	ps.border_color = LINE
	dance_box.add_theme_stylebox_override("panel", ps)
	dance_box.size = Vector2(300, 440)
	dance_box.visible = false
	ui.add_child(dance_box)
	var y: float = 10.0
	for g0 in [["رقص", 0, 4], ["حزين", 4, 6]]:
		var hd: Label = _label(dance_box, g0[0], 21, GOLD)
		hd.position = Vector2(14, y)
		hd.size = Vector2(272, 30)
		y += 32.0
		for i in range(g0[1], g0[2]):
			var di: int = i
			var n: int = i - int(g0[1])
			var b: Button = _button(dance_box, "", CARD, func() -> void:
				if me_pose == "d%d" % di:
					dance_box.visible = false
					stop_dance()
				else:
					start_dance(di))
			b.size = Vector2(132, 104)
			b.position = Vector2(154.0 - (n % 2) * 140.0, y + floorf(n / 2.0) * 112.0)
			var ic: IconPad = IconPad.new()
			ic.kind = DANCES[i][1]
			ic.bare = true
			ic.tone = CARD
			ic.size = Vector2(72, 72)
			ic.position = Vector2(30, 2)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
			var l: Label = _label(b, DANCES[i][0], 18, Color.WHITE)
			l.position = Vector2(0, 74)
			l.size = Vector2(132, 26)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		y += ceilf((int(g0[2]) - int(g0[1])) / 2.0) * 112.0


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
	# جهاز لغته عربي يقلب أماكن النوافذ ويطلعها برّه الشاشة. الأماكن ثابتة عدنا،
	# والقوائم الي تحتاج يمين لليسار نحددها وحدها
	ui.layout_direction = Control.LAYOUT_DIRECTION_LTR
	layer.add_child(ui)
	var deep := Color("083f4a")
	mini = MapView.new()
	mini.size = Vector2(210, 210)
	mini.clip_contents = true
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bubbles)
	bubbles.setup()
	ui.add_child(mini)
	profile = Profile.new()
	profile.size = Vector2(330, 112)
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(profile)
	b_set = _icon("gear", Vector2(64, 64))
	clock = _label(ui, "", 26, Color.WHITE)
	clock.add_theme_stylebox_override("normal", _style(deep, 14))
	clock.size = Vector2(210, 56)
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
	b_up = _icon("louder", Vector2(68, 68))
	b_down = _icon("quieter", Vector2(68, 68))
	b_hand = _icon("hand", Vector2(68, 68))
	b_chat = _icon("chat", Vector2(64, 64))
	b_job = _icon("job", Vector2(64, 64))
	chat_lbl = _label(ui, "", 20, TXT)
	chat_lbl.position = Vector2(24, 214)
	chat_lbl.size = Vector2(330, 120)
	chat_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	chat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.12, 0.15, 0.95))
	chat_lbl.add_theme_constant_override("outline_size", 8)
	b_spray = _icon("spray", Vector2(130, 130))
	b_spray.visible = false
	task_lbl = _label(ui, "", 25, GOLD)
	task_lbl.add_theme_stylebox_override("normal", _style(Color(PANEL, 0.92), 14))
	task_lbl.size = Vector2(530, 52)
	task_lbl.visible = false
	b_enter = _ctx("getin", Color("d9860a"), 104.0, false)
	b_place = _ctx("bag", Color("e8432e"), 100.0, true)
	b_tow = _ctx("tie", Color("0c8f92"), 92.0, false)
	b_lock = _icon("run", Vector2(76, 76))
	b_wheel = _icon("wheel", Vector2(236, 236))
	b_wheel.pivot_offset = Vector2(118, 118)
	for q in ["left", "right", "lift", "stand"]:
		b_dir.append(_icon(q, Vector2(84, 84)))
	b_dance = _icon("dance", Vector2(68, 68))
	b_copy = _ctx("copy", Color("8a3fb0"), 100.0, true)
	_dance_menu()
	hud = [mini, profile, b_set, clock, info, nav_box, speed_lbl, stick, knob, b_gas, b_brake, b_horn, b_fuel, b_radio, b_up, b_down, b_enter, b_place, b_hand, b_spray, b_chat, b_job, chat_lbl, task_lbl, b_tow, b_lock, b_wheel, b_dance, b_copy] + b_dir
	_make_pads()
	b_skip = _ctx("skip", Color("0b2f38"), 88.0, true)
	b_skip.visible = false
	toast_lbl = _label(ui, "", 26, Color.WHITE)
	toast_lbl.add_theme_stylebox_override("normal", _style(Color("0b2f38"), 14))
	toast_lbl.size = Vector2(600, 60)
	toast_lbl.visible = false
	menu_ui = Control.new()
	menu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_ui.visible = false
	ui.add_child(menu_ui)
	load_box = ColorRect.new()
	load_box.color = deep
	ui.add_child(load_box)
	load_art = Splash.new()
	load_box.add_child(load_art)
	load_art.setup(font)
	load_art.say("جاري البدء...")
	load_art.progress(0.0)


func _layout() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	ui.size = s
	_view_size()
	load_box.size = s
	info.position = Vector2(s.x - 380, 94)
	clock.position = Vector2(s.x - 540, 24)
	nav_box.position = Vector2(24, 128)
	_stick_home()
	_place_pads()
	task_lbl.position = Vector2(356, 84)
	toast_lbl.position = Vector2(s.x / 2 - 300, 136)
	dance_box.position = Vector2(s.x - 560, maxf(8.0, s.y - 460))
	_knob()
	# الكيبورد يغير الارتفاع بس، فما نسد النافذة
	if dialog != null and absf(s.x - last_w) > 2.0:
		if cart.active():
			cart.finish()
		else:
			close_now()
	last_w = s.x
	if mode == "menu" and ready_ok and dialog == null:
		_menu_show()


# at: br يمين جوّه، bc النص جوّه، top فوق. on: car بالسيارة، foot مشي، all دائماً
func _make_pads() -> void:
	pads = {
		"gas": {"n": b_gas, "t": "البانزين", "at": "br", "x": 146, "y": 214, "on": "car"},
		"brake": {"n": b_brake, "t": "البريك", "at": "br", "x": 316, "y": 142, "on": "car"},
		"horn": {"n": b_horn, "t": "الهورن", "at": "br", "x": 316, "y": 222, "on": "car"},
		"radio": {"n": b_radio, "t": "الموسيقى", "at": "br", "x": 234, "y": 222, "on": "car"},
		"louder": {"n": b_up, "t": "علّي الصوت", "at": "br", "x": 398, "y": 222, "on": "car"},
		"quieter": {"n": b_down, "t": "نصّي الصوت", "at": "br", "x": 480, "y": 222, "on": "car"},
		"chat": {"n": b_chat, "t": "الدردشة", "at": "tr", "x": 612, "y": 20, "on": "all"},
		"job": {"n": b_job, "t": "الشغل", "at": "tr", "x": 686, "y": 20, "on": "all"},
		"hand": {"n": b_hand, "t": "السلام", "at": "br", "x": 92, "y": 92, "on": "foot"},
		"dance": {"n": b_dance, "t": "الرقص", "at": "br", "x": 172, "y": 92, "on": "foot"},
		"copy": {"n": b_copy, "t": "اركص مثل", "at": "br", "x": 440, "y": 270, "on": "foot"},
		"spray": {"n": b_spray, "t": "رش الصوندة", "at": "br", "x": 160, "y": 230, "on": "foot"},
		"enter": {"n": b_enter, "t": "اصعد وانزل", "at": "br", "x": 142, "y": 336, "on": "all"},
		"place": {"n": b_place, "t": "زر المحلات", "at": "br", "x": 300, "y": 388, "on": "all"},
		"tow": {"n": b_tow, "t": "زر الحبل", "at": "br", "x": 136, "y": 446, "on": "all"},
		"speed": {"n": speed_lbl, "t": "عدّاد السرعة", "at": "bc", "x": 115, "y": 90, "on": "car"},
		"fuel": {"n": b_fuel, "t": "عدّاد البانزين", "at": "bc", "x": 115, "y": 128, "on": "car"},
		"map": {"n": mini, "t": "الخريطة", "at": "tr", "x": 234, "y": 20, "on": "all"},
		"gear": {"n": b_set, "t": "الإعدادات", "at": "tr", "x": 314, "y": 20, "on": "all"},
		"me": {"n": profile, "t": "ملفك", "at": "tl", "x": 16, "y": 10, "on": "all"},
	}
	for k in pads:
		pads[k]["z"] = pads[k]["n"].size


func _place_pads() -> void:
	var s: Vector2 = ui.size
	for k in pads:
		var q: Dictionary = pads[k]
		var c: Dictionary = pad_cfg.get(k, {})
		var one: float = float(c.get("s", 1.0))
		var a: float = pad_all if (q["at"] == "br" or q["at"] == "bc") else 1.0
		var p := Vector2(q["x"], q["y"])
		match q["at"]:
			"br":
				p = s - p * a
			"bc":
				p = Vector2(s.x / 2.0 - p.x * a, s.y - p.y * a)
			"tr":
				p.x = s.x - p.x
		var z: Vector2 = q["z"]
		# يكبر ويصغر من نصه، ويبقى دائماً جوّه الشاشة
		p += z * a * (1.0 - one) / 2.0 + Vector2(float(c.get("x", 0.0)), float(c.get("y", 0.0)))
		var full: Vector2 = z * a * one
		q["n"].scale = Vector2(a * one, a * one)
		q["n"].position = p.clamp(Vector2.ZERO, (s - full).max(Vector2.ZERO))


# ============ ترتيب الأزرار ============

func open_edit() -> void:
	_open("ترتيب الأزرار", false, _edit_done)
	for q in dialog.get_children():
		dialog.remove_child(q)
		q.queue_free()
	dialog.color = Color(0.02, 0.1, 0.13, 0.45)
	# الأزرار فوق الخلفية المعتمة
	ui.move_child(dialog, 0)
	edit_on = true
	edit_id = -1
	edit_car = in_car or mode == "menu"
	edit_sel = "gas" if edit_car else "hand"
	edit_mark = Panel.new()
	var ms: StyleBoxFlat = _style(Color(1, 0.8, 0.2, 0.12), 14, 4)
	ms.border_color = GOLD
	edit_mark.add_theme_stylebox_override("panel", ms)
	edit_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(edit_mark)
	edit_box = Panel.new()
	var ps: StyleBoxFlat = _style(Color(PANEL, 0.97), 18, 2)
	ps.border_color = LINE
	edit_box.add_theme_stylebox_override("panel", ps)
	ui.add_child(edit_box)
	edit_box.size = Vector2(600, 246)
	edit_box.position = Vector2(ui.size.x / 2.0 - 330.0, 118)
	var box := VBoxContainer.new()
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	box.add_theme_constant_override("separation", 8)
	edit_box.add_child(box)
	_label(box, "المس الزر حتى تختاره، واسحبه حتى تغيّر مكانه", 20, SUB)
	var r1: HBoxContainer = _hbox(box)
	_button(r1, "+", TEAL, _edit_size.bind(0.1))
	edit_lbl = _label(r1, "", 24, GOLD)
	edit_lbl.custom_minimum_size = Vector2(270, 0)
	_button(r1, "-", LINE, _edit_size.bind(-0.1))
	var r2: HBoxContainer = _hbox(box)
	_button(r2, "أزرار السيارة", Color.WHITE, _edit_group.bind(true))
	_button(r2, "أزرار المشي", Color.WHITE, _edit_group.bind(false))
	var r3: HBoxContainer = _hbox(box)
	_button(r3, "تم", TEAL, _edit_done)
	_button(r3, "رجّع الأصلي", RED, func() -> void:
		pad_cfg = {}
		pad_all = 1.0
		_place_pads()
		_edit_show())
	for q in r2.get_children() + r3.get_children() + r1.get_children():
		if q is Button:
			q.custom_minimum_size.y = 50
	_edit_show()


func _edit_group(car: bool) -> void:
	edit_car = car
	edit_sel = "gas" if car else "hand"
	_edit_show()


func _edit_has(k: String) -> bool:
	return pads[k]["on"] == "all" or (pads[k]["on"] == "car") == edit_car


func _edit_size(d: float) -> void:
	if not pad_cfg.has(edit_sel):
		pad_cfg[edit_sel] = {"s": 1.0, "x": 0.0, "y": 0.0}
	pad_cfg[edit_sel]["s"] = snappedf(clampf(float(pad_cfg[edit_sel]["s"]) + d, 0.5, 2.0), 0.1)
	_place_pads()
	_edit_show()


func _edit_show() -> void:
	for q in hud:
		q.visible = false
	for k in pads:
		pads[k]["n"].visible = _edit_has(k)
	speed_lbl.text = "0 كم/س"
	var n: Control = pads[edit_sel]["n"]
	edit_lbl.text = "%s  %d%%" % [pads[edit_sel]["t"], roundi(float(pad_cfg.get(edit_sel, {}).get("s", 1.0)) * 100.0)]
	var r: Rect2 = n.get_global_rect().grow(6.0)
	edit_mark.position = r.position
	edit_mark.size = r.size


func _edit_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == edit_id:
				edit_id = -1
			return
		if edit_id >= 0 or edit_box.get_global_rect().has_point(event.position):
			return
		# الأصغر أول حتى ينختار الزر الي فوق
		var best: float = 1e9
		for k in pads:
			var r: Rect2 = pads[k]["n"].get_global_rect().grow(8.0)
			if _edit_has(k) and r.has_point(event.position) and r.get_area() < best:
				best = r.get_area()
				edit_sel = k
				edit_id = event.index
		_edit_show()
	elif event is InputEventScreenDrag and event.index == edit_id:
		if not pad_cfg.has(edit_sel):
			pad_cfg[edit_sel] = {"s": 1.0, "x": 0.0, "y": 0.0}
		var n: Control = pads[edit_sel]["n"]
		var was: Vector2 = n.position
		var c: Dictionary = pad_cfg[edit_sel]
		c["x"] = float(c["x"]) + event.relative.x
		c["y"] = float(c["y"]) + event.relative.y
		_place_pads()
		# عند حافة الشاشة ما تتجمع إزاحة زايدة
		var over: Vector2 = event.relative - (n.position - was)
		c["x"] = float(c["x"]) - over.x
		c["y"] = float(c["y"]) - over.y
		_edit_show()


func _edit_close() -> void:
	if not edit_on:
		return
	edit_on = false
	edit_id = -1
	for q in [edit_box, edit_mark]:
		if is_instance_valid(q):
			q.queue_free()


func _edit_done() -> void:
	_edit_close()
	_save_settings()
	set_tab = "ctl"
	open_settings()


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
	b_lock.scale = k
	b_lock.position = stick_c - Vector2(38, 190) * joy_size
	if b_lock.lit != (run_lock or lock_near):
		b_lock.lit = run_lock or lock_near
		b_lock.queue_redraw()
	_lock_show()


# عصا للماشي، ستيرن للسيارة، وأسهم للماطور والبايسكل
func _ctl_show() -> void:
	var on: bool = mode == "play" and dialog == null and not scene.on
	var two: bool = Cars.TWO.has(my_car()["k"]) if not garage.is_empty() else false
	stick.visible = on and not in_car and not buddy.on() and not rides.on_boat()
	knob.visible = stick.visible
	b_wheel.visible = on and in_car and not two
	var k := Vector2(joy_size, joy_size)
	var c := Vector2(60.0 + 118.0 * joy_size, ui.size.y - 36.0 - 118.0 * joy_size)
	b_wheel.scale = k
	b_wheel.position = c - Vector2(118, 118)
	for i in 4:
		b_dir[i].visible = on and in_car and two
		b_dir[i].scale = k
		b_dir[i].position = c + [Vector2(-88, 0), Vector2(88, 0), Vector2(0, -88), Vector2(0, 88)][i] * joy_size - Vector2(42, 42) * joy_size
	if dance_box.visible and (not on or not _can_dance()):
		dance_box.visible = false


func _wheel_c() -> Vector2:
	return Vector2(60.0 + 118.0 * joy_size, ui.size.y - 36.0 - 118.0 * joy_size)


func _dir(p: Vector2) -> void:
	var d: Vector2 = (p - _wheel_c()) / (88.0 * joy_size)
	dir_v = Vector2(signf(d.x) if absf(d.x) > 0.42 else 0.0, signf(d.y) if absf(d.y) > 0.42 else 0.0)


# الستيرن يرجع وحده لما تشيل إيدك، والأسهم تلف بالتدريج مو دفعة وحدة
func _steering(dt: float) -> void:
	if not in_car or dialog != null:
		wheel_id = -1
		dir_id = -1
		wheel_a = 0.0
		dir_v = Vector2.ZERO
		lift = move_toward(lift, 0.0, dt * 3.0)
		stand = move_toward(stand, 0.0, dt * 3.0)
		return
	if Cars.TWO.has(my_car()["k"]):
		joy.x = move_toward(joy.x, dir_v.x, dt * (2.6 if dir_v.x != 0.0 else 5.0))
		lift = move_toward(lift, 1.0 if dir_v.y < 0.0 and v > 2.0 else 0.0, dt * (1.9 if dir_v.y < 0.0 else 2.6))
		stand = move_toward(stand, 1.0 if dir_v.y > 0.0 and v > 0.5 else 0.0, dt * 2.8)
		for i in 4:
			var l: bool = [dir_v.x < 0.0, dir_v.x > 0.0, dir_v.y < 0.0, dir_v.y > 0.0][i]
			if b_dir[i].lit != l:
				b_dir[i].lit = l
				b_dir[i].queue_redraw()
	else:
		if wheel_id < 0:
			wheel_a *= exp(-dt * 7.0)
		joy.x = clampf(wheel_a / TURN, -1.0, 1.0)
		if absf(b_wheel.ang - wheel_a) > 0.004 or b_wheel.down != (wheel_id >= 0):
			b_wheel.ang = wheel_a
			b_wheel.down = wheel_id >= 0
			b_wheel.queue_redraw()


# ============ الرقص ============

func _can_dance() -> bool:
	return not in_car and buddy.st == "" and not rides.on_boat() and wash.hold == "" and me_path.is_empty() and ent.is_empty() and not hotel.sleeping and (me_pose == "" or me_pose.begins_with("d"))


func start_dance(i: int, who: int = 0) -> void:
	dance_box.visible = false
	if not _can_dance():
		return
	me_act_t = 0.0
	if not me_pose.begins_with("d"):
		me_node.beat = 0.0
	me_pose = "d%d" % i
	dance_with = who
	run_lock = false


func stop_dance() -> void:
	if me_pose.begins_with("d"):
		me_pose = ""
	dance_with = 0


# أقرب لاعب يركص يمي
func dancer() -> int:
	var best: int = 0
	var bd: float = 6.0
	for id in net.players:
		var s: PackedFloat32Array = net.players[id]["s"]
		if s.size() < 19 or s[3] > 0.5 or int(s[9]) < 4:
			continue
		var d: float = pos2().distance_to(Vector2(s[0], s[1]))
		if d < bd:
			bd = d
			best = id
	return best


# أركص وياه: نفس رقصته ونفس الدگة، وإذا بدّل أبدّل وياه
func _follow_dance(dt: float) -> void:
	if dance_with == 0:
		return
	if not net.players.has(dance_with) or not me_pose.begins_with("d"):
		stop_dance()
		return
	var q: Dictionary = net.players[dance_with]
	if int(q["s"][9]) < 4 or pos2().distance_to(Vector2(q["s"][0], q["s"][1])) > 12.0:
		stop_dance()
		return
	me_pose = "d%d" % (int(q["s"][9]) - 4)
	var off: float = q["me"].beat - me_node.beat
	me_node.beat += off if absf(off) > 0.4 else off * minf(1.0, dt * 4.0)


func _lock_show() -> void:
	_ctl_show()
	b_lock.visible = mode == "play" and dialog == null and (run_lock or (stick_id >= 0 and _can_lock()))


# الركض التلقائي للماشي بس
func _can_lock() -> bool:
	return not in_car and not buddy.on() and me_pose == "" and not hotel.sleeping


func _unlock() -> void:
	run_lock = false
	lock_near = false
	joy = Vector2.ZERO
	_knob()


func toast(t: String) -> void:
	toast_lbl.text = t
	toast_lbl.visible = true
	toast_t = 3.0
	_toast_place()


# فوق النوافذ دائماً، وبالنص الفاضي إذا القائمة مفتوحة باليمين
func _toast_place() -> void:
	toast_lbl.move_to_front()
	toast_lbl.position.x = ui.size.x * (0.25 if dialog != null and dlg_side else 0.5) - 300.0


func _button(parent: Node, txt: String, col0: Color, cb: Callable) -> Button:
	var col: Color = CARD if col0 == Color.WHITE else col0
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("disabled", _style(Color("1b333b"), 12))
	b.add_theme_color_override("font_disabled_color", Color("6d8a90"))
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, _style(col.darkened(0.2) if st == "pressed" else col, 12))
	for cn in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(cn, Color("0b2f38") if col.get_luminance() > 0.5 else Color.WHITE)
	b.pressed.connect(func() -> void:
		sounds.hit("click"))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func close_dialog() -> void:
	if trade != null and trade.busy():
		toast("أنت المتصدر، كمّل المزاد")
		return
	trade._unstage()
	close_now()


func close_now() -> void:
	_edit_close()
	if dialog != null:
		dialog.queue_free()
		dialog = null
	focus = {}
	dlg_side = false
	_toast_place()
	if mode == "menu":
		_menu_show()
		_save_settings()
	else:
		_hud()
	_save()


# نافذة. side = نص الشاشة اليمين، واللعب يبقى ظاهر باليسار والكاميرا على الهدف
func _open(title: String, side: bool = false, closer: Callable = Callable(), foc: Dictionary = {}) -> VBoxContainer:
	if dialog != null:
		dialog.queue_free()
	run_lock = false
	lock_near = false
	joy = Vector2.ZERO
	stick_id = -1
	gas_id = -1
	brake_id = -1
	look_id = -1
	spray_id = -1
	wash.spraying = false
	v = 0.0
	_stick_home()
	_knob()
	menu_ui.visible = false
	dlg_close = closer if closer.is_valid() else close_dialog
	dlg_side = side
	if side and focus.is_empty():
		fc_pos = cam.position
		fc_at = cam.position - cam.global_basis.z * 6.0
		fc_yaw = 0.0
	focus = foc if side else {}
	if side and foc.is_empty():
		focus = {"t": "me", "d": 4.0, "h": 1.7, "yaw": 0.3, "look": 1.1}
	if side and str(focus.get("t")) == "me" and in_car and mode == "play":
		focus = {"t": "car", "d": 7.4, "h": 2.4, "yaw": 0.7, "look": 0.8}
	if side and focus.has("face"):
		me_h = focus["face"]
	var s: Vector2 = ui.size
	var back := ColorRect.new()
	back.color = Color(0.02, 0.1, 0.13, 0.0 if side else 0.78)
	back.size = s
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE if side else Control.MOUSE_FILTER_STOP
	ui.add_child(back)
	dialog = back
	_hud()
	_toast_place()
	var p := Panel.new()
	var ps: StyleBoxFlat = _style(Color(PANEL, 0.96), 20, 2)
	ps.border_color = LINE
	p.add_theme_stylebox_override("panel", ps)
	back.add_child(p)
	if side:
		p.position = Vector2(s.x * 0.5, 14)
		p.size = Vector2(s.x * 0.5 - 14, s.y - 28)
	else:
		p.position = Vector2(40, 24)
		p.size = s - Vector2(80, 48)
	var box := VBoxContainer.new()
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	box.add_theme_constant_override("separation", 9)
	p.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var t: Label = _label(head, title, 31, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	var cb: Button = _button(head, "رجوع", LINE, func() -> void:
		dlg_close.call())
	cb.size_flags_horizontal = Control.SIZE_SHRINK_END
	cb.custom_minimum_size = Vector2(120, 50)
	_line(box)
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
	_button(list, "اطلب تكسي", TEAL, rides.open)
	_button(list, "إلغاء الوجهة", LINE, func() -> void:
		nav.clear()
		close_dialog())
	_button(list, "رجّع السيارة للشارع" if in_car else "جيب سيارتي يمّي", LINE, _rescue)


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
	if buddy.st != "":
		close_dialog()
		toast("انزل من سيارة صاحبك أول")
		return
	var s: Dictionary = nav.snap_road(p.x, p.y)
	car_x = s["p"].x
	car_z = s["p"].y
	v = 0.0
	close_dialog()


# ============ الإعدادات ============

func open_settings() -> void:
	var box: VBoxContainer = _open("الإعدادات")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var rail := VBoxContainer.new()
	rail.custom_minimum_size = Vector2(230, 0)
	rail.add_theme_constant_override("separation", 8)
	row.add_child(rail)
	var tabs: Array = [["draw", "الرسم"], ["ctl", "التحكم"], ["snd", "الأصوات"], ["upd", "التحديث"]]
	if mode == "play":
		tabs = [["play", "اللعب"], ["net", "العالم"]] + tabs
	elif set_tab == "play" or set_tab == "net":
		set_tab = "draw"
	for q in tabs:
		var id: String = q[0]
		_button(rail, q[1], GOLD if set_tab == id else Color.WHITE, func() -> void:
			set_tab = id
			open_settings())
	var sep := ColorRect.new()
	sep.color = LINE
	sep.custom_minimum_size = Vector2(2, 0)
	row.add_child(sep)
	var pg: VBoxContainer = _scroll(row)
	match set_tab:
		"play":
			_label(pg, "لعب فردي، محد يدخل عليك" if solo else "عالم %s" % world.get("name", ""), 28, TXT)
			_label(pg, "كل شي ينحفظ وحده", 21, SUB)
			_line(pg)
			_button(pg, "القائمة الرئيسية", TEAL, func() -> void:
				close_now()
				to_menu())
			_button(pg, "الخروج من اللعبة", Color.WHITE, func() -> void:
				_ask_exit(open_settings))
			if solo:
				_line(pg)
				_label(pg, "يمسح سياراتك وفلوسك ومستواك باللعب الفردي. شخصيتك تبقى.", 21, SUB)
				_button(pg, "بدء من جديد", RED, func() -> void:
					_confirm("متأكد تبدأ من جديد؟", "كل تقدمك باللعب الفردي ينمسح وما يرجع.", "اي، ابدأ من جديد", _restart, open_settings))
		"net":
			net_box = VBoxContainer.new()
			net_box.add_theme_constant_override("separation", 12)
			pg.add_child(net_box)
			_net_show()
		"draw":
			_label(pg, "جودة الرسم", 26, TXT)
			var r1: HBoxContainer = _hbox(pg)
			_button(r1, "تلقائي", GOLD if auto_q else Color.WHITE, func() -> void:
				auto_q = true
				open_settings())
			for i in 3:
				var qi: int = i
				_button(r1, QUALITY[i]["n"], GOLD if (i == quality and not auto_q) else Color.WHITE, func() -> void:
					auto_q = false
					set_quality(qi)
					open_settings())
			_label(pg, "هسه شغالة على: %s" % QUALITY[quality]["n"], 21, SUB)
			_label(pg, "خفيف للأجهزة الضعيفة: ناس وسيارات أقل ومؤثرات أبسط. عالي للأجهزة القوية.", 21, SUB).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_line(pg)
			if gfx_note != "":
				_label(pg, "كرت الشاشة: " + gfx_note, 19, SUB)
			_button(pg, "اخفي عدّاد السرعة FPS" if show_fps else "اظهر عدّاد السرعة FPS", Color.WHITE, func() -> void:
				show_fps = not show_fps
				open_settings())
		"ctl":
			_label(pg, "عصا التحكم", 26, TXT)
			var r2: HBoxContainer = _hbox(pg)
			_button(r2, "ثابتة بمكانها", Color.WHITE if joy_float else GOLD, func() -> void:
				joy_float = false
				_knob()
				open_settings())
			_button(r2, "تطلع وين ما تلمس", GOLD if joy_float else Color.WHITE, func() -> void:
				joy_float = true
				_knob()
				open_settings())
			_line(pg)
			_stepper(pg, "حجم العصا", joy_size, 0.7, 1.6, func(x: float) -> void:
				joy_size = x
				_stick_home()
				_knob())
			_line(pg)
			_label(pg, "أزرار اللعب", 26, TXT)
			_stepper(pg, "حجم كل الأزرار", pad_all, 0.7, 1.5, func(x: float) -> void:
				pad_all = x
				_place_pads())
			_button(pg, "تعديل كل زر: الحجم والمكان", TEAL, open_edit)
		"snd":
			for q in [["fx", "المؤثرات والسيارة"], ["people", "همهمة ومشي الناس"], ["music", "الموسيقى والراديو"]]:
				var ch: String = q[0]
				_stepper(pg, q[1], sounds.vol[ch], 0.0, 1.0, func(x: float) -> void:
					sounds.vol[ch] = x
					sounds.apply())
				_line(pg)
		"upd":
			_label(pg, "النسخة %s (رقم %d)" % [Version.NAME, Version.BUILD], 28, TXT)
			upd_lbl = _label(pg, "", 24, TXT)
			upd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			upd_lbl.custom_minimum_size = Vector2(0, 150)
			upd_row = _hbox(pg)
			upd_state = ""
			_upd_show()
			if FileAccess.file_exists("user://update_status"):
				_label(pg, "عند الفتح: " + FileAccess.get_file_as_string("user://update_status"), 19, SUB)


func _confirm(t: String, sub: String, yes: String, cb: Callable, back_cb: Callable) -> void:
	var box: VBoxContainer = _open("تأكيد", false, back_cb)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	_label(box, t, 38, TXT)
	_label(box, sub, 24, SUB)
	var r1: HBoxContainer = _hbox(box)
	_button(r1, yes, RED, cb)
	_button(r1, "لا، رجوع", TEAL, back_cb)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp2)


func _ask_exit(back_cb: Callable) -> void:
	_confirm("تطلع من اللعبة؟", "كل شي محفوظ.", "اي، اطلع", func() -> void:
		_save()
		_save_settings()
		get_tree().quit(), back_cb)


func _net_show() -> void:
	if not is_instance_valid(net_box) or not net_box.is_inside_tree():
		return
	for q in net_box.get_children():
		q.queue_free()
	if net.note != "":
		_label(net_box, net.note, 26, GOLD)
	match net.state:
		"host", "client":
			_label(net_box, "عالم %s" % net.wname, 30, TXT)
			_line(net_box)
			var names: String = pname + " (أنت)"
			for id in net.players:
				names += "، " + net.players[id]["n"]
			_label(net_box, "الموجودين هسه: " + names, 23, TXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var h: Label = _label(net_box, "صاحبك يدخل من بدء ثم دوّر على عوالم قريبة. لازم على نفس الواي فاي أو الهوتسبوت، وما يحتاج إنترنت.", 21, SUB)
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if net.state == "host" and not net.addresses().is_empty():
				_label(net_box, "عنوان عالمك: " + " أو ".join(PackedStringArray(net.addresses())), 21, SUB)
		"search":
			for ip in net.rooms:
				var at: String = ip
				var m: Dictionary = net.rooms[ip]
				if m["b"] != Version.BUILD:
					_label(net_box, "عالم %s: نسخته تختلف، حدّثوا اللعبة" % m["wn"], 22, TXT)
				else:
					_button(net_box, "دخول عالم %s  (%s، %d لاعبين)" % [m["wn"], m["n"], m["c"]], RED, func() -> void:
						net.join(at))
			_line(net_box)
			_label(net_box, "ما طلع العالم؟ اكتب العنوان الي يظهر عند صاحبك:", 21, SUB)
			var row: HBoxContainer = _hbox(net_box)
			var e: LineEdit = _edit(row, "", 15)
			e.placeholder_text = "192.168.43.1"
			e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
			_button(row, "دخول", TEAL, func() -> void:
				net.join(e.text.strip_edges()))
		"off":
			if mode == "play":
				_label(net_box, "أنت بلعب فردي. حتى تلعب ويه أصحابك ارجع للقائمة الرئيسية وادخل عالم." if solo else "الاتصال مقطوع، ولعبك محفوظ بالعالم.", 23, TXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			else:
				_button(net_box, "دوّر مرة ثانية", TEAL, net.search)
		_:
			_label(net_box, "لحظات...", 22, SUB)


# ============ قائمة البدء ============

func to_menu() -> void:
	_save()
	mode = "menu"
	toast_lbl.visible = false
	world = {}
	net.leave("")
	wash.stop()
	jobs.stop()
	music.stop()
	chat_list = []
	_chat_show()
	shops.clear()
	_stand_up()
	hotel.reset()
	rides.reset()
	scene.stop()
	_near_car()
	nav.clear()
	hour = 16.6
	weather = 0
	rain_a = 0.0
	_sky_update(1.0)
	fc_k = 1.0
	_view(1.0)
	fc_pos = Vector3.ZERO
	_menu_show()


# المحفوظ بغرفة الفندق يبين بالقائمة يم سيارته
func _near_car() -> void:
	if me_x > City.WX + 200.0:
		me_x = car_x + 2.6
		me_z = car_z
		me_h = 0.0


func _menu_show() -> void:
	_hud()
	menu_ui.visible = mode == "menu"
	if mode != "menu":
		return
	for q in menu_ui.get_children():
		q.queue_free()
	var s: Vector2 = ui.size
	menu_ui.size = s
	var p := Panel.new()
	var ps: StyleBoxFlat = _style(Color(PANEL, 0.9), 26, 2)
	ps.border_color = LINE
	p.add_theme_stylebox_override("panel", ps)
	menu_ui.add_child(p)
	p.position = Vector2(s.x * 0.55, s.y * 0.13)
	p.size = Vector2(s.x * 0.4, s.y * 0.74)
	menu_panel = p
	var box := VBoxContainer.new()
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 26)
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	_label(box, "مزاد السيارات", 56, GOLD)
	_label(box, "هلا %s" % pname if made else "أهلاً بيك ببغداد", 25, TXT)
	_line(box)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	var b: Button = _button(box, "بدء", RED, func() -> void:
		if made:
			start_panel()
		else:
			menus.open_character(func() -> void:
				made = true
				_save_settings()
				start_panel()))
	b.custom_minimum_size.y = 100
	b.add_theme_font_size_override("font_size", 42)
	var r1: HBoxContainer = _hbox(box)
	_button(r1, "الإعدادات", Color.WHITE, open_settings).custom_minimum_size.y = 74
	_button(r1, "تغيير الشخصية", Color.WHITE, func() -> void:
		menus.open_character()).custom_minimum_size.y = 74
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp2)
	_line(box)
	_label(box, "النسخة %s" % Version.NAME, 19, SUB)


# فحص على جهاز اللاعب نفسه: هل القائمة فعلاً مرسومة فوق المشهد؟
# إذا لا، نطفي المؤثرات الي ممكن تخفيها وحدة وحدة ونفحص مرة ثانية
func _gfx_check() -> void:
	gfx_busy = true
	await RenderingServer.frame_post_draw
	gfx_busy = false
	if mode != "menu" or dialog != null or not is_instance_valid(menu_panel):
		return
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		gfx_ok = true
		return
	var k: Vector2 = Vector2(img.get_size()) / ui.size
	var r: Rect2 = menu_panel.get_global_rect()
	var seen: int = 0
	for y in [0.3, 0.5, 0.8]:
		var at := Vector2i((r.position + Vector2(13.0, r.size.y * float(y))) * k)
		if img.get_pixelv(at.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).get_luminance() < 0.32:
			seen += 1
	gfx_seen = seen
	var gpu: String = RenderingServer.get_video_adapter_name()
	if seen == 3:
		gfx_ok = true
		gfx_note = "%s، سليم%s" % [gpu, "" if gfx_safe == 0 else "، وضع آمن %d" % gfx_safe]
		_save_settings()
	elif gfx_safe < 2:
		gfx_safe += 1
	else:
		gfx_ok = true
		gfx_note = "%s، القائمة ما ترتسم" % gpu
		# نافذة من النظام نفسه، تظهر حتى لو رسم اللعبة بيه مشكلة
		if not gfx_told:
			gfx_told = true
			_native("القائمة ما ترتسم بهذا الجهاز", "صوّر هاي النافذة ودزها حتى ينحل:\n" + _info(), ["تم"], func(_i: int) -> void:
				pass)
	print("GFX ", gfx_note, " seen=", seen, " safe=", gfx_safe)


# معلومات قصيرة تنفع بحل أي مشكلة بالشاشة
func _info() -> String:
	var r := Rect2()
	if is_instance_valid(menu_panel):
		r = menu_panel.get_global_rect()
	return "%s (%d) %s\nwin %s ui %s view %s\nmenu %s %s\nseen %d safe %d q %d mode %s dlg %s" % [Version.NAME, Version.BUILD, RenderingServer.get_video_adapter_name(), get_window().size, ui.size, sv.size, menu_ui.is_visible_in_tree(), r, gfx_seen, gfx_safe, quality, mode, dialog != null]


func _native(t: String, body: String, btns: Array, cb: Callable) -> bool:
	if not OS.has_feature("android") or not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG):
		return false
	return DisplayServer.dialog_show(t, body, PackedStringArray(btns), func(i: int) -> void:
		cb.call_deferred(i)) == OK


# كل نص ثانية: القائمة لازم تكون موجودة وظاهرة وجوّه الشاشة، وإلا تنبني من جديد
func _heal(dt: float) -> void:
	heal_t += dt
	if heal_t < 0.5:
		return
	heal_t = 0.0
	var good: bool = is_instance_valid(menu_panel) and menu_panel.is_visible_in_tree()
	if good:
		good = Rect2(Vector2.ZERO, ui.size).encloses(menu_panel.get_global_rect())
	if not good or ui.size != get_viewport().get_visible_rect().size:
		_layout()
		_menu_show()


func _menu_open(t: String, closer: Callable) -> VBoxContainer:
	return _open(t, true, closer, {"t": "me", "d": 5.6, "h": 1.75, "yaw": 0.16, "look": 1.25})


func start_panel() -> void:
	var box: VBoxContainer = _scroll(_menu_open("بدء اللعب", close_now))
	var sd: Dictionary = Store.read(Store.SOLO)
	_label(box, "لعب فردي", 27, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(box, "وحدك، محد يدخل عليك" if sd.is_empty() else "المستوى %d، رصيدك %s" % [int(sd.get("lvl", 1)), money(int(sd.get("cash", 0)))], 21, SUB).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_button(box, "لعب جديد" if sd.is_empty() else "كمّل لعبك", RED, func() -> void:
		world = {}
		net.leave("")
		_begin()).custom_minimum_size.y = 72
	if not sd.is_empty():
		var rs: Button = _button(box, "بدء من جديد", LINE, func() -> void:
			_confirm("متأكد تبدأ من جديد؟", "كل تقدمك باللعب الفردي ينمسح وما يرجع. شخصيتك تبقى.", "اي، ابدأ من جديد", _restart, start_panel))
		rs.custom_minimum_size.y = 48
		rs.add_theme_font_size_override("font_size", 20)
	_line(box)
	_label(box, "العوالم، تلعب ويه أصحابك", 27, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for w in Store.worlds():
		var wd: Dictionary = w
		var row: HBoxContainer = _hbox(box)
		var who: Array = []
		for k in wd["members"]:
			who.append(str(wd["members"][k].get("n", "")))
		var b: Button = _button(row, "دخول عالم %s\n%s" % [wd["name"], "، ".join(PackedStringArray(who.slice(0, 4)))], TEAL, func() -> void:
			_enter_world(wd))
		b.custom_minimum_size.y = 74
		b.add_theme_font_size_override("font_size", 22)
		var x: Button = _button(row, "حذف", LINE, func() -> void:
			_confirm("تحذف عالم %s؟" % wd["name"], "ينحذف من جهازك بس، وتقدمك بيه يروح.", "اي، احذفه", func() -> void:
				Store.drop(Store.world_path(wd["id"]))
				start_panel(), start_panel))
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.custom_minimum_size = Vector2(96, 74)
	var r1: HBoxContainer = _hbox(box)
	_button(r1, "سوي عالم جديد", Color.WHITE, _new_world_panel)
	_button(r1, "دوّر على عوالم قريبة", Color.WHITE, _near_panel)
	var h: Label = _label(box, "العالم يبقى محفوظ عند كل واحد دخله، وأي واحد منكم يكدر يفتحه حتى لو صاحبه مو موجود. اللعب سوا على نفس الواي فاي أو الهوتسبوت.", 19, SUB)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _new_world_panel() -> void:
	var box: VBoxContainer = _menu_open("عالم جديد", start_panel)
	_label(box, "اسم العالم", 24, SUB)
	var e: LineEdit = _edit(box, "", 18)
	e.placeholder_text = "عالم " + pname
	_button(box, "افتح العالم", RED, func() -> void:
		var nm: String = e.text.strip_edges()
		var w: Dictionary = Store.new_world(nm if nm != "" else pname, pname)
		Store.save_world(w)
		_enter_world(w)).custom_minimum_size.y = 74


func _near_panel() -> void:
	world = {}
	net.search()
	_wait_panel("عوالم قريبة")


func _wait_panel(t: String) -> void:
	var box: VBoxContainer = _menu_open(t, func() -> void:
		world = {}
		net.leave("")
		start_panel())
	net_box = _scroll(box)
	_net_show()


func _enter_world(w: Dictionary) -> void:
	world = w
	_wait_panel("عالم " + str(w["name"]))
	net.enter(w["id"], w["name"])


# محد فاتح العالم: إحنا نفتحه
func world_open() -> void:
	if mode == "menu" and not world.is_empty():
		_begin()


func world_info() -> Dictionary:
	return {"b": Version.BUILD, "id": world.get("id", ""), "name": world.get("name", ""), "by": world.get("by", ""), "hour": hour, "w": weather, "lot": trade.lot_seed, "sold": trade.lot_sold, "days": days, "hotel": hotel.rooms}


# دخلنا عالم فاتحه غيرنا: ينحفظ عدنا ونبدي
func world_joined(d: Dictionary) -> void:
	var id: String = net.wid
	if not Store.ok_id(id):
		net.leave("العالم مو صالح")
		return
	if mode == "menu":
		world = Store.world(id)
		if world.is_empty():
			world = Store.new_world(net.wname, str(d.get("by", "")).substr(0, 14), id)
		_begin()
	var was: Dictionary = hotel.rooms
	var was_now: float = hotel.now()
	days = maxi(0, int(d.get("days", 0)))
	hour = fposmod(float(d.get("hour", hour)), 24.0)
	weather = clampi(int(d.get("w", 0)), 0, WEATHER.size() - 1)
	trade.lot_seed = absi(int(d.get("lot", 0)))
	trade.lot_sold = []
	for i in d.get("sold", []):
		trade.lot_sold.append(clampi(int(i), 0, 17))
	shops.clear()
	hotel.joined(d.get("hotel", {}), was, was_now)


func member(id: String, nm: String, lvl: int) -> void:
	if not world.is_empty() and id != "" and world["members"].size() < 60:
		world["members"][id] = {"n": nm, "lvl": lvl}


# يبدي اللعب بالحفظ الفردي أو بالعالم
func _begin() -> void:
	solo = world.is_empty()
	var st: Dictionary = Store.read(Store.SOLO) if solo else world["state"]
	_fresh()
	apply_state(st)
	if not solo:
		hour = float(world.get("hour", 8.0))
		weather = clampi(int(world.get("weather", 0)), 0, WEATHER.size() - 1)
		trade.lot_seed = int(world.get("lot", 1))
		trade.lot_sold = []
		for i in world.get("sold", []):
			trade.lot_sold.append(int(i))
		days = maxi(0, int(world.get("days", 0)))
		hotel.rooms = hotel.clean(world.get("hotel", {}))
		member(pid, pname, level)
	mode = "play"
	last_slot = "solo" if solo else str(world["id"])
	if dialog != null:
		dialog.queue_free()
		dialog = null
	focus = {}
	dlg_side = false
	menu_ui.visible = false
	weather_left = randf_range(200, 380)
	shops.clear()
	nav.clear()
	ent = {}
	seat_k = 0.0
	door_k = 0.0
	slip = 0.0
	_make_car()
	_make_me()
	cam_h = heading()
	yaw = 0.0
	crowd.reset()
	if st.is_empty():
		_go_place("auction")
	hotel.restore()
	_sky_update(1.0)
	_slow()
	_hud()
	_save_settings()
	_save()
	net.push_card()
	toast("هلا %s! %s" % [pname, "اتبع الأسهم الصفرة للمزاد" if st.is_empty() else ("لعب فردي" if solo else "عالم " + world["name"])])


func _restart() -> void:
	Store.drop(Store.SOLO)
	if dialog != null:
		dialog.queue_free()
		dialog = null
	world = {}
	wash.stop()
	jobs.stop()
	_stand_up()
	_begin()


# بداية من الصفر: سيارة وحدة ورصيد البداية
func _fresh() -> void:
	var home: Dictionary = city.places[0]
	garage = []
	var c: Dictionary = trade.new_car("sedan", 0.75, 0.85)
	c["c"] = "c9ced2"
	c["paid"] = 8000
	garage.append(c)
	cur = 0
	car_x = home["x"] + 3.0
	car_z = home["z"] + 12.0
	car_h = 0.0
	me_x = home["x"] - 1.0
	me_z = home["z"] + 12.0
	me_h = 0.0
	in_car = false
	v = 0.0
	hour = 8.0
	days = 0
	hotel.rooms = {}
	hotel.reset()
	rides.reset()
	scene.stop()
	weather = 0
	bag = {}
	visited = []
	cash = 20000
	level = 1
	xp = 0.0
	hunger = 100.0
	thirst = 100.0
	radio_on = false
	b_radio.lit = false
	jobs.stat = {"taxi": 0, "food": 0, "sum": 0}
	trade.stock = []
	trade.lot = {}
	trade.au = {}
	trade.talk = {}
	trade.lot_seed = randi() % 100000
	trade.lot_sold = []


# ترتيب شنو ينشاف من الأزرار
func _hud() -> void:
	var show: bool = mode == "play" and dialog == null and not scene.on
	for q in hud:
		q.visible = show
	profile.visible = mode == "play" and not scene.on
	info.visible = show_fps and show
	_lock_show()
	if show:
		_slow()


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
			_button(upd_row, "وقّف الفحص", LINE, updater.stop)
		"found":
			_button(upd_row, "نزّل التحديث", Color("e8432e"), updater.download)
		"load":
			pass
		"ready":
			_button(upd_row, "سد اللعبة هسه", Color("e8432e"), func() -> void:
				_save()
				get_tree().quit())
		_:
			_button(upd_row, "فحص التحديث", TEAL, updater.start)


# سطر بزر ناقص وزر زائد
func _stepper(box: VBoxContainer, title: String, val: float, lo: float, hi: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var t: Label = _label(row, title, 26, TXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, "+", TEAL, func() -> void:
		cb.call(snappedf(minf(hi, val + 0.1), 0.1))
		open_settings())
	var n: Label = _label(row, "%d%%" % roundi(val * 100.0), 28, GOLD)
	n.custom_minimum_size = Vector2(120, 0)
	_button(row, "-", LINE, func() -> void:
		cb.call(snappedf(maxf(lo, val - 0.1), 0.1))
		open_settings())


# دقة رسم المدينة حسب الجودة. الأزرار تبقى دائماً بدقة الشاشة الكاملة
func _view_size() -> void:
	view.size = get_viewport().get_visible_rect().size
	var px: Vector2 = Vector2(get_window().size) * float(QUALITY[quality]["scale"])
	sv.size = Vector2i(maxi(64, int(px.x)), maxi(64, int(px.y)))


func set_quality(q: int) -> void:
	quality = q
	var d: Dictionary = QUALITY[q]
	_view_size()
	cam.far = 620.0
	for n in city.detail_nodes:
		n.visibility_range_end = d["det"] + 100.0
	for n in city.cell_nodes:
		n.visibility_range_end = d["far"] + 130.0
	show_cars = d["cars"]
	show_peds = d["ped"]
	near_cars = d["near"]
	view.material = smooth_mat if q > 0 or fps_ok else null
	if near_cars > 0.0:
		for i in traffic.size():
			if not traffic[i].has("full"):
				_traffic_full(i)
		M3d.let_go()
	Human.bias = 1 if q == 0 else 0
	var lv: int = 0 if q == 2 else 1
	if cars.lite != lv:
		cars.lite = lv
		if car_node != null:
			show_car(my_car())


# ============ اللمس ============

func _hit_ctl(c: Control, p: Vector2) -> bool:
	return c.visible and c.get_global_rect().grow(10.0).has_point(p)


func _input(event: InputEvent) -> void:
	if not ready_ok:
		return
	if edit_on:
		_edit_input(event)
		return
	if dialog != null or mode == "menu":
		# سحب على النص الفاضي يدوّر الكاميرا حول اللاعب أو السيارة
		if event is InputEventScreenDrag and (dlg_side or dialog == null) and event.position.x < ui.size.x * 0.5:
			fc_yaw -= event.relative.x * 0.008
		return
	if scene.on:
		if event is InputEventScreenTouch and event.pressed and _hit_ctl(b_skip, event.position):
			scene.skip()
		return
	if event is InputEventScreenTouch:
		var i: int = event.index
		var p: Vector2 = event.position
		if event.pressed:
			if _hit_ctl(dance_box, p):
				return
			if _hit_ctl(mini, p):
				open_map.call_deferred()
			elif _hit_ctl(b_set, p):
				open_settings.call_deferred()
			elif _hit_ctl(profile, p):
				menus.open_profile.call_deferred()
			elif in_car and _hit_ctl(b_horn, p):
				sounds.hit("horn")
				net.horn()
			elif _hit_ctl(b_radio, p):
				music.open.call_deferred()
			elif _hit_ctl(b_up, p):
				music.louder(0.1)
			elif _hit_ctl(b_down, p):
				music.louder(-0.1)
			elif _hit_ctl(b_chat, p):
				open_chat.call_deferred()
			elif _hit_ctl(b_job, p):
				jobs.open.call_deferred()
			elif _hit_ctl(b_spray, p):
				spray_id = i
			elif _hit_ctl(b_hand, p):
				hello()
			elif _hit_ctl(b_place, p):
				_enter_place.call_deferred()
			elif _hit_ctl(b_tow, p):
				buddy.tap()
			elif _hit_ctl(b_enter, p):
				_toggle_car()
			elif _hit_ctl(b_dance, p):
				dance_box.visible = not dance_box.visible
				dance_box.move_to_front()
			elif _hit_ctl(b_copy, p):
				var w0: int = dancer()
				if w0 != 0:
					start_dance(int(net.players[w0]["s"][9]) - 4, w0)
			elif in_car and b_wheel.visible and wheel_id < 0 and p.distance_to(_wheel_c()) < 150.0 * joy_size:
				wheel_id = i
				wheel_p = (p - _wheel_c()).angle()
			elif in_car and b_dir[0].visible and dir_id < 0 and p.distance_to(_wheel_c()) < 175.0 * joy_size:
				dir_id = i
				_dir(p)
			elif in_car and _hit_ctl(b_gas, p):
				gas_id = i
			elif in_car and _hit_ctl(b_brake, p):
				brake_id = i
			elif stick_id < 0 and stick.visible and _stick_zone(p):
				stick_id = i
				if joy_float:
					stick_c = p
				_stick(p)
			elif look_id < 0:
				look_id = i
		else:
			if i == stick_id:
				stick_id = -1
				run_lock = lock_near and _can_lock()
				lock_near = false
				joy = Vector2(0, -1) if run_lock else Vector2.ZERO
				_stick_home()
				_knob()
			if i == wheel_id:
				wheel_id = -1
			if i == dir_id:
				dir_id = -1
				dir_v = Vector2.ZERO
			if i == gas_id:
				gas_id = -1
			if i == brake_id:
				brake_id = -1
			if i == look_id:
				look_id = -1
			if i == spray_id:
				spray_id = -1
	elif event is InputEventScreenDrag:
		if event.index == stick_id:
			_stick(event.position)
		elif event.index == wheel_id:
			var wd: Vector2 = event.position - _wheel_c()
			if wd.length() > 26.0:
				wheel_a = clampf(wheel_a + wrapf(wd.angle() - wheel_p, -PI, PI), -TURN, TURN)
				wheel_p = wd.angle()
		elif event.index == dir_id:
			_dir(event.position)
		elif event.index == look_id:
			yaw -= event.relative.x * 0.006
			yaw_hold = 1.2


func _stick_zone(p: Vector2) -> bool:
	if joy_float:
		return p.x < ui.size.x * 0.45 and p.y > ui.size.y * 0.3
	return p.distance_to(stick_c) < 150.0 * joy_size


func _stick(p: Vector2) -> void:
	var raw: Vector2 = (p - stick_c) / (70.0 * joy_size)
	joy = raw.limit_length(1.0)
	run_lock = false
	lock_near = _can_lock() and raw.y < -1.65 and absf(raw.x) < 1.2
	_knob()


func visit(id: String) -> void:
	if not visited.has(id):
		visited.append(id)
		add_xp(40.0)


func _enter_place() -> void:
	if near_act.is_empty() or dialog != null:
		return
	trade.pick = {}
	var a: String = near_act["act"]
	if a.begins_with("job_"):
		jobs.act(a)
		return
	if a.begins_with("boat") or a.begins_with("ride_") or a == "cab_in":
		rides.act(a)
		return
	if a.begins_with("wash_") or a == "hint":
		wash.act(a)
		return
	sounds.hit("click")
	if a.begins_with("hotel"):
		hotel.act(a)
		return
	match a:
		"tow_call":
			buddy.call_truck()
		"garage":
			trade.g_pick = cur
			trade.open_garage()
		"auction":
			trade.open_auction()
		"show":
			trade.open_show()
		"lot":
			trade.open_lot(near_act["q"])
		"fuel":
			visit(near_place["id"])
			trade.open_fuel()
		"fix":
			trade.open_fix()
		"paint":
			trade.open_paint()
		"tune":
			trade.open_tune()
		"food":
			menus.open_food()
		"market":
			menus.open_market()
		"clothes":
			menus.open_clothes()
		"barber_m":
			menus.open_barber(true)
		"barber_f":
			menus.open_barber(false)
		"skip":
			if turn.has("men") and shops.bt.has(turn["men"]):
				shops.bt[turn["men"]]["left"] = 0.0
				crowd.chair(turn["men"], "skip")
		"stand":
			me_wait = 0.0


# ============ حركات اللاعب: سلام، كعدة، أكل، انتظار ============

func act_me(act: String, t: String) -> void:
	me_act = act
	me_act_t = 2.4
	me_say_t = 3.0
	me_lbl.text = t
	sounds.hum(gender == "f", 0.0, t, pname)
	net.say(act, t)


func hello() -> void:
	if me_act_t > 0.5:
		return
	act_me("wave", ["السلام عليكم", "هلا شباب", "شلونكم؟", "الله بالخير"].pick_random())
	greeted(pos2(), pname, gender == "f")


# واحد سلّم: القريبين يردون
func greeted(at: Vector2, from: String, fem: bool) -> void:
	shops.hello(at, from, fem)
	for q in peds:
		if q["id"] >= 0 and Vector2(q["x"], q["z"]).distance_to(at) < 10.0:
			_ped_say(q, Talk.one(Talk.BACK, q["fem"], fem, from))


func _ped_say(q: Dictionary, t: String) -> void:
	crowd.ped_talk(q["id"], t)
	ped_bubble(q, t)


func ped_bubble(q: Dictionary, t: String) -> void:
	q["lbl"].text = t
	q["say"] = maxf(2.6, t.length() * 0.09)
	q["cd"] = 25.0
	sounds.hum(q["fem"], pos2().distance_to(Vector2(q["x"], q["z"])), t, q["n"])


# كلام الراكب فوق السيارة
func car_say(nm: String, t: String, fem: bool) -> void:
	pas_lbl.text = nm + ": " + t
	pas_t = 4.5
	sounds.hum(fem, 0.0, t, nm)


# ============ الدردشة ============

func chat_log(nm: String, t: String) -> void:
	chat_list.append({"t": nm + ": " + t, "life": 16.0})
	while chat_list.size() > 5:
		chat_list.pop_front()
	_chat_show()


func _chat_show() -> void:
	var l: Array = []
	for q in chat_list:
		l.append(q["t"])
	chat_lbl.text = "\n".join(PackedStringArray(l))


func open_chat() -> void:
	_open("", false, close_now)
	for q in dialog.get_children():
		dialog.remove_child(q)
		q.queue_free()
	dialog.color = Color(0, 0, 0, 0.25)
	# الدنيا تبقى تمشي وأنت تكتب
	dlg_side = true
	# الشريط فوق حتى ما يغطيه كيبورد الجهاز
	var p := Panel.new()
	var ps: StyleBoxFlat = _style(Color(PANEL, 0.97), 18, 2)
	ps.border_color = LINE
	p.add_theme_stylebox_override("panel", ps)
	dialog.add_child(p)
	p.position = Vector2(ui.size.x * 0.5 - 440.0, 10)
	p.size = Vector2(880, 150)
	var box := VBoxContainer.new()
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	p.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	var r: HBoxContainer = _hbox(box)
	var e: LineEdit = _edit(r, "", 80)
	e.size_flags_stretch_ratio = 5.0
	e.placeholder_text = "اكتب، والناس القريبين يجاوبوك"
	e.text_submitted.connect(func(t: String) -> void:
		send_chat(t))
	_button(r, "دز", RED, func() -> void:
		send_chat(e.text))
	_button(r, "سد", LINE, close_now)
	var r2: HBoxContainer = _hbox(box)
	for t in ["السلام عليكم", "شلونكم؟", "وين المطعم؟", "تعالوا يمي", "مع السلامة"]:
		var tx: String = t
		var b: Button = _button(r2, t, Color.WHITE, func() -> void:
			send_chat(tx))
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 20)
	e.grab_focus.call_deferred()


func send_chat(raw: String) -> void:
	var t: String = raw.replace("\n", " ").strip_edges().substr(0, 80)
	close_now()
	if t == "":
		return
	me_act = "talk"
	me_act_t = 2.0
	me_say_t = 6.0
	me_lbl.text = t
	sounds.hum(gender == "f", 0.0, t, pname)
	net.chat(t)
	chat_log(pname, t)
	await get_tree().create_timer(1.3).timeout
	if mode == "play":
		_answer(t)


# أقرب شخص يجاوب، وإذا سألته عن محل يحطلك الطريق
func _answer(t: String) -> void:
	var at: Vector2 = pos2()
	var c: Dictionary = {"hour": hour, "weather": weather, "ty": "", "place": "", "dist": ""}
	var who: Dictionary = {}
	var kind: String = ""
	if jobs.st == "ride" and in_car:
		who = jobs.npc
		kind = "ride"
	else:
		who = shops.nearest(at, 8.0)
		kind = "shop"
		if who.is_empty():
			var best: float = 8.0
			for q in peds:
				var d: float = at.distance_to(Vector2(q["x"], q["z"]))
				if q["id"] >= 0 and d < best:
					best = d
					who = q
					kind = "ped"
	if who.is_empty():
		return
	var ty: String = Talk.place_in(t)
	if ty != "":
		var near_d: float = 1e9
		var to: Dictionary = {}
		for p in city.places:
			var d: float = at.distance_to(Vector2(p["x"], p["z"]))
			if (p["ty"] == ty or p["id"] == ty) and d < near_d:
				near_d = d
				to = p
		if not to.is_empty():
			c["place"] = to["n"]
			c["dist"] = _dist_text(near_d)
	if kind == "shop" and shops.inside:
		c["ty"] = shops.cur["p"]["ty"]
	# كلامي يختفي حتى يبين الجواب
	me_say_t = 0.0
	me_lbl.text = ""
	c["name"] = who["n"]
	var fem: bool = who["fem"] if kind == "ped" else Shops.fem_of(who)
	var a: String = Talk.reply(t, fem, gender == "f", pname, c)
	if c["place"] != "" and a.contains(c["dist"]) and not jobs.active():
		for p in city.places:
			if p["n"] == c["place"]:
				_go_place(p["id"])
	if kind == "ride":
		car_say(who["n"], a, fem)
	elif kind == "ped":
		_ped_say(who, a)
	else:
		shops.say(who, a, "" if who.has("sit") else "talk")
	chat_log(who["n"], a)


# ارتفاع الأرض: الشارع، ساحات المحلات، أرضيات المحلات، الحدائق
func ground_y(p: Vector2) -> float:
	if p.x > City.RX0 - 1.5 and p.x < City.RX1 + 1.5 and city.pier_at(p) >= 0:
		return 0.23
	for q in city.places:
		if absf(p.x - q["x"]) < 48.0 and p.y < q["j"] * C + 127.0:
			if q.has("in") and q["in"].has_point(p):
				return 0.15
			if p.y > q["j"] * C + 45.5:
				return 0.12
	var i: int = floori(p.x / C)
	var j: int = floori(p.y / C)
	if city.parks.has(i * 100 + j) and Rect2(i * C + 13.0, j * C + 13.0, 114.0, 114.0).has_point(p):
		return 0.16
	return 0.0


# غرف الفندق مكانها برّه المدينة، وعلى الخريطة تبين بمكان الفندق
func map_pos(p: Vector2) -> Vector2:
	if p.x < City.WX + 200.0 or hotel == null:
		return p
	var h: Dictionary = hotel.place()
	return Vector2(h["x"], h["z"] - 8.0)


# النوم يخلي الوقت يصير الصبح
func skip_to(h: float) -> void:
	if hour >= h:
		days += 1
		day_due = true
	hour = h
	if weather == 4:
		weather = 0
	_sky_update(1.0)


func foot_y(p: Vector2, ps: String) -> float:
	if p.x > City.WX + 200.0:
		return 0.03
	if p.x > City.RX0 and p.x < City.RX1 and city.on_water(p):
		return Rides.DECK
	if ps == "sit" or ps == "eat":
		return sit_y(p.x, p.y)
	return maxf(0.02, ground_y(p) - 0.01)


func _stand_up() -> void:
	me_pose = ""
	me_path = []
	me_after = Callable()
	me_wait = 0.0
	turn = {}
	if not me_seat.is_empty():
		me_seat["by"] = null
		# كرسي المطعم نگوم من وراه، وكرسي الانتظار من كدامه
		me_z = float(me_seat["z"]) + cos(me_seat["h"]) * (1.3 if me_seat.has("men") else -0.95)
		me_seat = {}
	if is_instance_valid(plate):
		plate.queue_free()
	plate = null
	hunger = clampf(hunger + hunger_add, 0.0, 100.0)
	thirst = clampf(thirst + thirst_add, 0.0, 100.0)
	hunger_add = 0.0
	thirst_add = 0.0


# يمشي لطاولة فاضية ويكعد ياكل
func dine(h: float, t: float, cols: Array) -> void:
	hunger_add = h
	thirst_add = t
	var s: Dictionary = shops.free_seat("seats")
	if s.is_empty() or not s.has("tx"):
		sounds.hit("eat")
		_stand_up()
		return
	s["by"] = "me"
	var off: float = -cos(s["h"]) * 0.95
	var cx: float = shops.cur["x"]
	me_path = [[cx + (2.5 if s["x"] > cx else -2.5), me_z], [cx + (2.5 if s["x"] > cx else -2.5), s["z"] + off], [s["x"], s["z"] + off], [s["x"], s["z"]]]
	me_after = func() -> void:
		me_seat = s
		me_h = s["h"]
		me_pose = "eat"
		me_wait = 9.0
		var o := MeshBuf.new()
		o.cyl(0, 0, 0, 0.24, 0.26, 0.02, 14, "ffffff")
		for i in mini(cols.size(), 3):
			o.dome((i - (mini(cols.size(), 3) - 1) / 2.0) * 0.15, 0.01, 0, 0.09, 8, 4, cols[i], true)
		plate = Node3D.new()
		var mi := MeshInstance3D.new()
		mi.mesh = o.mesh(mat)
		plate.add_child(mi)
		plate.position = Vector3(s["tx"], 0.87, s["tz"])
		add_child(plate)


# الحلاق: اكعد بالانتظار لحد ما يجي دورك
func wait_turn(men: bool) -> void:
	if not shops.bt.has(men):
		return
	var st: Dictionary = shops.bt[men]
	var s: Dictionary = shops.free_seat("wait", men)
	# إذا لاعب ثاني يدير المحل الدور يجي منه، فدائماً نكعد بالانتظار أول
	var free: bool = not shops.mirror and st["client"].is_empty() and not st["coming"] and st["line"].is_empty()
	if not free and s.is_empty():
		toast("كراسي الانتظار مليانة، ارجع بعد شوية")
		return
	if free:
		st["me"] = true
		st["line"].append(0)
		turn = {"men": men, "st": "go"}
		_to_chair(men)
		return
	st["me"] = true
	st["left"] = clampf(st["left"], 5.0, 9.0)
	if shops.mirror:
		crowd.chair(men, "wait")
	elif not st["line"].has(0):
		st["line"].append(0)
	s["by"] = "me"
	turn = {"men": men, "st": "walk"}
	shops.tell(st["by"], ["هلا {n}، <اكعد/اكعدي> لحظة ويجي <دورك/دورج>"], "talk")
	me_path = [[s["x"], float(s["z"]) - 1.4], [s["x"], s["z"]]]
	me_after = func() -> void:
		me_seat = s
		me_h = s["h"]
		me_pose = "sit"
		turn["st"] = "wait"


func _to_chair(men: bool) -> void:
	if not shops.bt.has(men) or shops.cur.is_empty() or shops.cur["p"]["ty"] != "barber":
		_stand_up()
		return
	var ch: Dictionary = shops.bt[men]["chair"]
	if not me_seat.is_empty():
		me_seat["by"] = null
		me_seat = {}
	me_pose = ""
	turn = {"men": men, "st": "go"}
	me_path = [[me_x, minf(me_z, float(shops.cur["z1"]) - 3.8)], [ch["x"] + 1.3, float(ch["z"]) + 2.6], [ch["x"] + 1.0, ch["z"]]]
	me_after = func() -> void:
		me_x = ch["x"]
		me_z = ch["z"]
		me_h = PI
		me_pose = "sit"
		turn["st"] = "chair"
		menus.barber_cart(men)


func leave_chair(men: bool) -> void:
	me_pose = ""
	me_x += 1.1
	me_z += 1.6
	turn = {}
	shops.next_client(men)


# يرجع true إذا اللاعب مشغول بحركة تلقائية
# صوت الخطوة لما القدم تلمس الگاع فعلاً، وحسب الأرضية
func _step_sound() -> void:
	if me_node.steps == me_steps:
		return
	me_steps = me_node.steps
	var kind: String = "road"
	if shops.inside or hotel.in_room():
		kind = "tile"
	elif ground_y(pos2()) > 0.155:
		kind = "grass"
	sounds.step(kind, clampf(me_v / 6.0, 0.25, 1.0))


func _auto(dt: float) -> bool:
	if not me_path.is_empty():
		var q: Array = me_path[0]
		var d := Vector2(q[0] - me_x, q[1] - me_z)
		var l: float = d.length()
		if l < 0.1:
			me_path.pop_front()
			if me_path.is_empty() and me_after.is_valid():
				var cb: Callable = me_after
				me_after = Callable()
				cb.call()
			return true
		# المكان بعيد يستعجل بنفس سرعة الركض جوّه المحلات، ويوصل مشي عادي
		var far: float = l
		for i in range(1, me_path.size()):
			far += Vector2(me_path[i][0] - me_path[i - 1][0], me_path[i][1] - me_path[i - 1][1]).length()
		me_v = move_toward(me_v, 3.4 if far > 4.0 else 1.7, dt * 6.0)
		var st: float = minf(l, me_v * dt)
		me_x += d.x / l * st
		me_z += d.y / l * st
		me_h = lerp_angle(me_h, atan2(d.x, d.y), minf(1.0, dt * 10.0))
		Cars.walk(me_node, 0.0, 0.6)
		_step_sound()
		return true
	if me_pose == "eat":
		Cars.pose(me_node, "eat", tm)
		var was: float = me_wait
		me_wait -= dt
		var k: float = minf(1.0, dt / 6.0)
		hunger = minf(100.0, hunger + hunger_add * k)
		thirst = minf(100.0, thirst + thirst_add * k)
		hunger_add *= 1.0 - k
		thirst_add *= 1.0 - k
		if int(was / 2.2) != int(me_wait / 2.2):
			sounds.hit("eat", randf_range(0.9, 1.1))
		if me_wait <= 0.0 or (joy.length() > 0.5 and me_wait < 7.5):
			_stand_up()
			toast("بالعافية! الشبع %d%%" % int(hunger))
		return true
	if me_pose == "sit":
		Cars.pose(me_node, "sit", tm)
		if turn.get("st", "") == "wait":
			var men: bool = turn["men"]
			if not shops.bt.has(men) or joy.length() > 0.6:
				_stand_up()
				shops.next_client(men)
			elif shops.my_turn(men):
				turn["st"] = "called"
				me_wait = 1.6
				shops.tell(shops.bt[men]["by"], ["<تفضل/تفضلي> {n}، <دورك/دورج>"], "wave")
		elif turn.get("st", "") == "called":
			me_wait -= dt
			if me_wait <= 0.0:
				_to_chair(turn["men"])
		return true
	return false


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
	me_node.position = Vector3(me_x, foot_y(Vector2(me_x, me_z), me_pose), me_z)
	me_node.rotation.y = me_h
	if car_node != null and in_car:
		_make_car()
	else:
		net.push_card()
	profile.queue_redraw()


func _toggle_car() -> void:
	if run_lock:
		_unlock()
	if buddy.press():
		return
	if me_pose == "sit" or me_pose == "eat" or not me_path.is_empty() or not ent.is_empty():
		return
	yaw = 0.0
	if in_car:
		if absf(v) > 3.0:
			toast("وقّف السيارة أول")
			return
		v = 0.0
		slip = 0.0
		gas_id = -1
		brake_id = -1
		var to: Vector2 = _door_spot()
		var q: Vector3 = _hit(to.x, to.y, 0.4, 1)
		ent = {"st": "out", "t": 0.0, "x": to.x + q.x, "z": to.y + q.y}
		sounds.hit("door", 1.25)
		return
	_enter_car()


# ============ الحركة ============

func pos2() -> Vector2:
	if mode == "menu":
		return SHOW
	return Vector2(car_x, car_z) if in_car else Vector2(me_x, me_z)


func heading() -> float:
	return car_h if in_car else me_h


func my_car() -> Dictionary:
	return garage[cur]


# يبدل السيارة الي برّه، والثانية تروح للكراج
func take_car(i: int, at: Vector2 = Vector2.ZERO, h: float = 0.0) -> void:
	cur = clampi(i, 0, garage.size() - 1)
	var q: Vector2 = at
	if q == Vector2.ZERO:
		var p: Dictionary = shops.cur.get("p", city.places[0])
		q = Vector2(p["x"], p["z"] + 9.0)
	car_x = q.x
	car_z = q.y
	car_h = h
	if not in_car and Vector2(me_x - car_x, me_z - car_z).length() < 2.6:
		me_x = car_x + 1.6 + float(Cars.DATA[my_car()["k"]]["w"])
		me_z = car_z
	_make_car()


# يعرض السيارة بشكل ثاني للتجربة بدون ما يحفظ
func show_car(c: Dictionary) -> void:
	if car_node != null:
		car_node.queue_free()
	var cc: Dictionary = c.duplicate()
	cc["job"] = jobs.sign_of()
	cc["pas"] = jobs.rider()
	car_node = cars.make_player(cc, menus.look())
	car_node.set_meta("tone", c["c"])
	add_child(car_node)
	car_node.get_meta("driver").visible = in_car
	car_node.position = Vector3(car_x, car_gy, car_z)
	car_node.rotation.y = car_h


func _make_car() -> void:
	show_car(my_car())
	net.push_card()
	v = 0.0
	buddy.fit()


# يرجع (دفع x، دفع z، هل صار تصادم). who: 0 كاميرا، 1 لاعب، 2 سيارة
func _hit(x: float, z: float, r: float, who: int = 0) -> Vector3:
	var px: float = x
	var pz: float = z
	var h: float = 0.0
	var ci: int = floori(x / C)
	var cj: int = floori(z / C)
	for a in range(ci - 1, ci + 2):
		for b in range(cj - 1, cj + 2):
			var list: Array = city.cols.get(a * 100 + b, [])
			if who > 0:
				list = list + city.props.get(a * 100 + b, [])
			if who == 2:
				list = list + city.car_block.get(a * 100 + b, [])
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
	if px > City.WX + 200.0:
		return Vector3(px - x, pz - z, h)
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
	if mode == "play" and (dialog == null or dlg_side or not net.players.is_empty()):
		var h0: float = hour
		hour = fposmod(hour + dt / DAY_HOUR, 24.0)
		_weather(dt)
		# يوم جديد: سيارات جديدة بالمعارض
		if hour < h0 and net.state != "client":
			day_due = true
			days += 1
		if day_due and dialog == null:
			day_due = false
			trade.new_day(trade.lot_seed + 1)
			net.new_day(trade.lot_seed)
		_steering(dt)
		_follow_dance(dt)
		if scene.on:
			pass
		elif rides.step(dt):
			if dialog == null:
				_needs(dt)
		elif buddy.step(dt):
			if dialog == null:
				_needs(dt)
		elif _entering(dt):
			pass
		elif dialog == null:
			if in_car:
				_drive(dt)
			elif not _auto(dt):
				_walk(dt)
			_needs(dt)
			wash.spraying = spray_id >= 0 and wash.hold != ""
		elif me_pose.begins_with("d") and me_act_t <= 0.0:
			me_node.dance_on(int(me_pose.substr(1)))
		elif not in_car:
			Cars.pose(me_node, me_act if me_act_t > 0.0 else (me_pose if me_pose != "" else "idle"), tm)
		# سيارتي مسحوبة وأنا برّاها: الحبل يسحبها وحدها
		if buddy.towed() and not (in_car and dialog == null and ent.is_empty()):
			_drive(dt)
		crowd.update(dt)
		crowd.move_guests(dt)
		_peds(dt)
		shops.update(dt)
		hotel.update(dt)
		wash.update(dt)
		jobs.update(dt)
		rides.update(dt)
		if hotel.in_room():
			shops.inside = true
		if pas_t > 0.0:
			pas_t -= dt
			if pas_t <= 0.0:
				pas_lbl.text = ""
		var gone: int = chat_list.size()
		for q in chat_list.duplicate():
			q["life"] -= dt
			if q["life"] <= 0.0:
				chat_list.erase(q)
		if chat_list.size() != gone:
			_chat_show()
	elif mode == "menu":
		crowd.update(dt)
		_peds(dt)
		if me_act_t <= 0.0 and fmod(tm, 9.0) < 0.05:
			me_act = ["wave", "talk", "clap"].pick_random()
			me_act_t = 2.2
		Cars.pose(me_node, me_act if me_act_t > 0.0 else "idle", tm)
		if dialog == null:
			_heal(dt)
		if not gfx_ok and not gfx_busy and dialog == null:
			gfx_t += dt
			if gfx_t > 0.6:
				gfx_t = 0.0
				_gfx_check()
	me_act_t = maxf(0.0, me_act_t - dt)
	if me_say_t > 0.0:
		me_say_t -= dt
		if me_say_t <= 0.0:
			me_lbl.text = ""
	_view(dt)
	hotel.late()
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


# الطقس وحده: صحو طويل، غيم قبل المطر، ضباب بالصبح بس، تراب بالظهر والعصر
func _weather(dt: float) -> void:
	if net.state == "client":
		return
	weather_left -= dt
	if weather == 4 and hour > 9.3:
		weather_left = 0.0
	if weather_left > 0.0:
		return
	match weather:
		0:
			var now: int = int(Time.get_ticks_msec() / 1000.0)
			if hour > 5.0 and hour < 7.8 and randf() < 0.35 and (last_fog < 0 or now - last_fog > 2400):
				last_fog = now
				weather = 4
				weather_left = randf_range(80, 130)
			elif hour > 11.0 and hour < 17.5 and randf() < 0.2:
				weather = 3
				weather_left = randf_range(80, 140)
			elif randf() < 0.45:
				weather = 1
				rained = false
				weather_left = randf_range(70, 130)
			else:
				weather_left = randf_range(200, 360)
		1:
			if not rained and randf() < 0.55:
				weather = 2
				weather_left = randf_range(90, 180)
			else:
				weather = 0
				weather_left = randf_range(320, 600)
		2:
			weather = 1
			rained = true
			weather_left = randf_range(50, 80)
		_:
			weather = 0
			weather_left = randf_range(320, 600)


func _period() -> String:
	if hour < 4.0:
		return "الليل"
	if hour < 6.0:
		return "الفجر"
	if hour < 11.0:
		return "الصبح"
	if hour < 15.0:
		return "الظهر"
	if hour < 18.0:
		return "العصر"
	if hour < 20.0:
		return "المغرب"
	return "الليل"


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
	var on: bool = dialog == null and mode == "play"
	var gas: bool = gas_id >= 0
	var k: String = my_car()["k"]
	var fr: float = clampf(absf(v if in_car else buddy.speed()) * 3.6 / float(Cars.DATA[k]["mx"]), 0.0, 1.0)
	var gs: Array = [0.0, 0.13, 0.27, 0.44, 0.64, 1.01]
	var gi: int = 0
	while gi < 4 and fr >= gs[gi + 1]:
		gi += 1
	var rev: float = 0.55 + 0.75 * (fr - gs[gi]) / (gs[gi + 1] - gs[gi]) + gi * 0.07 if absf(v if in_car else buddy.speed()) > 0.6 else 0.45
	rpm = lerpf(rpm, rev, minf(1.0, _dt * 7.0))
	if buddy.st == "sit" and buddy.live():
		k = buddy.kind()
	sounds.level("engine", (0.6 if gas else 0.32) if ((in_car or buddy.st == "sit") and on and k != "bike") else (0.34 if rides.bst == "go" and on else 0.0), (1.2 if rides.on_boat() else 1.35 if Cars.TWO.has(k) else (0.62 if Cars.DATA[k]["l"] > 3.0 else 0.85)) * (0.55 + rpm))
	sounds.level("radio", 0.8 * music.from_car() if (radio_on and not music.on and mode == "play") else 0.0)
	sounds.level("spray", 0.75 if (wash.spraying and wash.hold == "water") else 0.0)
	sounds.level("foam", 0.8 if (wash.spraying and wash.hold == "foam") else 0.0)
	sounds.level("rain", (0.4 if in_car or shops.inside else 0.75) * rain_a)
	var night: bool = hour > 20.0 or hour < 6.0
	sounds.level("city", (0.12 if night else 0.3) * (0.5 if in_car else 1.0))


func _drive(dt: float) -> void:
	var c: Dictionary = my_car()
	var d: Dictionary = Cars.DATA[c["k"]]
	var grip: float = WEATHER[weather]["grip"]
	var power: float = 0.62 + 0.38 * c["e"]
	var mx: float = d["mx"] / 3.6 * power * (0.88 if int(c["m"]["h"]) == 3 else 1.0)
	var hung: bool = buddy.towed()
	var mine: bool = in_car and dialog == null and ent.is_empty()
	if c["f"] <= 0.0:
		mx = 6.0
		empty_t -= dt
		if empty_t <= 0.0 and not hung:
			empty_t = 14.0
			toast("خلص البانزين! اطلب سطحة أو خلي صاحبك يسحبك")
	if buddy.pulling():
		# وراه سيارة: أثقل وأهدأ
		power *= 0.85 if c["k"] == "semi" else 0.6
		mx = minf(mx, 19.5)
	var ds: float = absf(v) * dt if not hung else 0.0
	if c["k"] == "bike":
		c["f"] = 1.0
	else:
		c["f"] = maxf(0.0, c["f"] - ds / (18000.0 if Cars.TWO.has(c["k"]) else 9000.0))
	c["d"] = maxf(0.0, c["d"] - ds / 14000.0)
	c["e"] = maxf(0.05, c["e"] - ds / 400000.0)
	var gas: bool = gas_id >= 0 and mine
	var brake: bool = brake_id >= 0 and mine
	var jx: float = joy.x if mine else 0.0
	if buddy.held() or jobs.busy():
		# صاحبك يصعد أو ينزل
		gas = false
		brake = false
		v = 0.0
		slip = 0.0
	# بداية ناعمة: ربع لفة تعطي أقل من ربع استدارة
	var wheel: float = signf(jx) * pow(absf(jx), 1.25)
	if hung:
		# الحبل يوجّه السيارة، واللاعب يگدر يعدّل عليه
		wheel = clampf(buddy.drag(dt) * (1.0 - absf(jx) * 0.6) + wheel * 0.5, -1.0, 1.0)
		mx = maxf(mx, 26.0)
		gas = false
	# الستيرن أبطأ بالسرعة العالية
	steer += (wheel - steer) * minf(1.0, dt * lerpf(10.0, 6.5, clampf(absf(v) / 40.0, 0.0, 1.0)))
	if gas:
		# عزم قوي بالبداية ويخف كل ما تقرب من السرعة القصوى
		var k: float = maxf(0.0, 1.0 - pow(maxf(v, 0.0) / mx, 1.6))
		v += (15.0 if v < 0.0 else float(d["acc"]) * 1.45 * power * k * lerpf(0.75, 1.0, grip)) * dt
	elif not brake:
		# سحب الماطور والهوا
		v = move_toward(v, 0.0, (1.1 + v * v * 0.0011) * dt)
	if brake:
		v -= (15.5 * grip if v > 0.3 else 5.0) * dt
	brake_k = 1.0 if brake and v > -0.2 else 0.0
	v = clampf(v, -7.0, maxf(mx, v - 6.0 * dt))
	# زاوية التايرات تقل بالسرعة، والاستدارة محدودة بتماسك الشارع
	var two: bool = Cars.TWO.has(c["k"])
	var base: float = float(d["l"]) * (1.28 if not two else 1.35)
	# أقصى استدارة بهذي السرعة: من زاوية التاير بالبطيء، ومن تماسك الشارع بالسريع.
	# الستيرن يقسمها بالتساوي، فكل درجة لفة تفرق وما يصير فجأة
	var lim: float = 11.5 * lerpf(0.65, 1.0, grip) / maxf(absf(v), 3.0)
	var top: float = minf(absf(v) * tan(0.62) / base, lim)
	yaw_r += (steer * top * signf(v) - yaw_r) * minf(1.0, dt * 9.0)
	var yr: float = yaw_r
	var dh: float = -yr * dt
	car_h += dh
	# السرعة تبقى باتجاهها القديم، والتايرات ترجعها: هذا هو الانزلاق
	var nv: float = v * cos(dh) - slip * sin(dh)
	slip = slip * cos(dh) - v * sin(dh)
	v = nv
	var hold: float = (8.5 if not brake else 5.0) * grip * grip / (1.0 + absf(v) * 0.028)
	slip *= exp(-hold * dt)
	if absf(slip) < 0.02:
		slip = 0.0
	var fx: float = sin(car_h)
	var fz: float = cos(car_h)
	km += absf(v) * dt / 1000.0
	if km >= 1.0:
		km -= 1.0
		add_xp(10.0)
	# يمين السيارة هو (cos, -sin) والانزلاق عليه
	car_x += (fx * v + fz * slip) * dt
	car_z += (fz * v - fx * slip) * dt
	Cars.sway(car_node, (v - last_v) / maxf(dt, 0.001), v * yr, dt)
	last_v = v
	var hl: float = d["l"]
	var hw: float = d["w"]
	var off: float = d.get("off", 0.0)
	var spots: Array = [hl - hw + off, -hl + hw + off]
	if hl > 3.0:
		spots.append(0.0)
	for o in spots:
		var q: Vector3 = _hit(car_x + fx * o, car_z + fz * o, hw + 0.05, 2)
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
				jobs.bump(im)
				sounds.hit("hit", clampf(1.4 - im / 30.0, 0.7, 1.3))
			v *= 0.25 if im > 3.0 else 0.97
			slip *= 0.5
	for t in traffic:
		if t["id"] < 0:
			continue
		var td: Dictionary = Cars.DATA[t["k"]]
		if _car_touch(hl, hw, off, t["x"], t["z"], t["h"], td["l"], td["w"]):
			if absf(v) > 4.0 and hit_cd < 0.0:
				hit_cd = 0.6
				c["b"] = maxf(0.05, c["b"] - absf(v) * 0.0025)
				jobs.bump(absf(v))
				sounds.hit("hit", 1.1)
			v *= 0.45
			crowd.car_hit(t["id"])
	for b in net.car_boxes():
		if _car_touch(hl, hw, off, b[0], b[1], b[2], b[3], b[4]):
			if absf(v) > 5.0 and hit_cd < 0.0:
				hit_cd = 0.6
				sounds.hit("hit", 1.0)
			v *= 0.6
	spin += v * dt / float(car_node.get_meta("r"))


# تصادم سيارتين: كل وحدة ثلاث دوائر على طولها. يدفع سيارتي ويرجع true إذا لمست
func _car_touch(hl: float, hw: float, off: float, x: float, z: float, h: float, l2: float, w2: float) -> bool:
	if absf(x - car_x) > hl + l2 + 1.0 or absf(z - car_z) > hl + l2 + 1.0:
		return false
	var hitd: bool = false
	for a in [1.0, 0.0, -1.0]:
		for b in [1.0, 0.0, -1.0]:
			var ax: float = car_x + sin(car_h) * (a * (hl - hw) + off)
			var az: float = car_z + cos(car_h) * (a * (hl - hw) + off)
			var bx: float = x + sin(h) * b * (l2 - w2)
			var bz: float = z + cos(h) * b * (l2 - w2)
			var g := Vector2(ax - bx, az - bz)
			var m: float = g.length()
			var need: float = hw + w2
			if m < need:
				g = g / m if m > 0.01 else Vector2(1, 0)
				car_x += g.x * (need - m)
				car_z += g.y * (need - m)
				hitd = true
	return hitd


# ============ الصعود والنزول ============

# نقطة الكرسي بالعالم لأي سيارة
func seat_point(n: Node3D, k: String) -> Vector3:
	var s: Array = Cars.DATA[k].get("seat", [0.0, 0.95, -0.3])
	return n.to_global(Vector3(s[0], maxf(0.0, float(s[1]) - 0.55), float(s[2]) + 0.05))


# نقطة حول السيارة: a يمين السيارة سالب ويسارها موجب، b لكدام
func car_spot(a: float, b: float) -> Array:
	return [car_x + cos(car_h) * a + sin(car_h) * b, car_z - sin(car_h) * a + cos(car_h) * b]


# نقطة الوقوف يم باب السايق
func _door_spot() -> Vector2:
	var d: Dictionary = Cars.DATA[my_car()["k"]]
	var side: float = d["side"]
	var z: float = float(d.get("seat", [0, 0, -0.3])[2]) + 0.1
	return Vector2(car_x + cos(car_h) * side + sin(car_h) * z, car_z - sin(car_h) * side + cos(car_h) * z)


func _enter_car() -> void:
	var d: Dictionary = Cars.DATA[my_car()["k"]]
	var to: Vector2 = _door_spot()
	var rel := Vector2(me_x - car_x, me_z - car_z)
	var lx: float = rel.x * cos(car_h) - rel.y * sin(car_h)
	var lz: float = rel.x * sin(car_h) + rel.y * cos(car_h)
	me_path = []
	# إذا بالجهة الثانية يدور حول السيارة
	if lx < 0.4:
		var ez: float = (float(d["l"]) + 0.8) * (1.0 if lz >= 0.0 else -1.0)
		for e in [-float(d["side"]) + 0.2, float(d["side"])]:
			me_path.append([car_x + cos(car_h) * e + sin(car_h) * ez, car_z - sin(car_h) * e + cos(car_h) * ez])
	me_path.append([to.x, to.y])
	ent = {"st": "go", "t": 0.0}
	me_after = func() -> void:
		ent = {"st": "in", "t": 0.0, "x": me_x, "z": me_z}


# مراحل الحركة: باب ينفتح، الشخص يكعد، الباب ينسد. والنزول بالعكس
func _entering(dt: float) -> bool:
	if ent.is_empty():
		return false
	var two: bool = Cars.TWO.has(my_car()["k"])
	if ent["st"] == "go":
		return false
	ent["t"] += dt
	var t: float = ent["t"]
	v = 0.0
	me_v = 0.0
	# يواجه الباب من برّه
	var to: float = atan2(car_x - me_x, car_z - me_z)
	if ent["st"] == "in":
		var tk: Dictionary = Cars.times(car_node.get_meta("driver"))
		var t0: float = tk["a"]
		var t1: float = t0 + float(tk["d"])
		if seat_k <= 0.0:
			me_h = lerp_angle(me_h, car_h + 0.5 * wrapf(to - car_h, -PI, PI) if two else to, minf(1.0, dt * 9.0))
		me_node.grab = not two and t > 0.12 and t < 0.36
		if not two and t > 0.3 and door_k == 0.0 and t < t0:
			door_k = 1.0
			sounds.hit("door", 1.25)
		seat_k = clampf((t - t0) / (t1 - t0), 0.0, 1.0)
		if t > t1 and not in_car:
			in_car = true
			seat_k = 0.0
			door_k = 0.0
			gas_id = -1
			brake_id = -1
			tick = 0.0
			me_node.off_board()
			ent["shut"] = 0.38
		if ent.has("shut"):
			ent["shut"] = float(ent["shut"]) - dt
			seat_k = 0.0
			if ent["shut"] <= 0.0:
				if not two:
					sounds.hit("door")
				ent = {}
				_save()
		return true
	var o0: float = 0.1 if two else 0.45
	var o1: float = o0 + float(Cars.times(car_node.get_meta("driver"))["d"])
	if in_car:
		door_k = 0.0 if two else 1.0
		if t > o0:
			in_car = false
			me_x = ent["x"]
			me_z = ent["z"]
			me_h = car_h
			seat_k = 1.0
			tick = 0.0
	if not in_car:
		seat_k = clampf(1.0 - (t - o0) / (o1 - o0), 0.0, 1.0)
		if seat_k <= 0.0 and not two:
			# يلتفت ويسد الباب بإيده
			me_node.grab = t < o1 + 0.32
			me_h = lerp_angle(me_h, atan2(car_x - me_x, car_z - me_z) , minf(1.0, dt * 9.0))
			if t > o1 + 0.3 and door_k > 0.0:
				door_k = 0.0
				ent["snd"] = 0.36
		if ent.has("snd"):
			ent["snd"] = float(ent["snd"]) - dt
			if ent["snd"] <= 0.0:
				sounds.hit("door")
				ent.erase("snd")
	if t > (o1 + 0.05 if two else o1 + 0.75):
		ent = {}
		seat_k = 0.0
		door_k = 0.0
		me_node.off_board()
		_save()
	return true


func _walk(dt: float) -> void:
	var l: float = joy.length()
	if hotel.sleeping or hotel.busy:
		l = 0.0
	var hungry: bool = hunger <= 0.0 or thirst <= 0.0
	var want: float = 0.0
	if l > 0.15:
		if me_pose.begins_with("d"):
			stop_dance()
		# دفعة خفيفة مشي، وللآخر ركض
		run_on = l > (0.68 if run_on else 0.8)
		want = lerpf(0.9, 1.75, clampf(l / 0.75, 0.0, 1.0))
		if me_pose == "hold":
			want = 1.7 * l
		elif run_on:
			want = 3.3 if hungry else (3.4 if shops.inside else 6.0)
		var q: float = cam_h + atan2(-joy.x, -joy.y)
		var df: float = wrapf(q - me_h, -PI, PI)
		me_h = lerp_angle(me_h, q, 1.0 - exp(-dt * (6.5 if me_v > 3.0 else 10.0)))
		me_lean = lerpf(me_lean, clampf(-df * me_v * 0.045, -0.16, 0.16), minf(1.0, dt * 6.0))
		# الي يباوع لورا يلف أول وبعدين يمشي
		want *= clampf(1.25 - absf(df) * 0.45, 0.25, 1.0)
	else:
		run_on = false
		me_lean = lerpf(me_lean, 0.0, minf(1.0, dt * 8.0))
	me_v = move_toward(me_v, want, dt * (7.5 if want > me_v else 13.0))
	if me_v > 0.08:
		me_x += sin(me_h) * me_v * dt
		me_z += cos(me_h) * me_v * dt
		Cars.walk(me_node, 0.0, 0.75, me_pose == "hold")
		_step_sound()
	elif me_act_t > 0.0:
		Cars.pose(me_node, me_act, tm)
	elif me_pose.begins_with("d"):
		me_node.dance_on(int(me_pose.substr(1)))
	else:
		Cars.pose(me_node, me_pose if me_pose != "" else "idle", tm)
	var p: Vector3 = _hit(me_x, me_z, 0.4, 1)
	me_x += p.x
	me_z += p.y
	var cd: Dictionary = Cars.DATA[my_car()["k"]]
	_push_out(car_x, car_z, car_h, cd["l"], cd["w"])
	for t in traffic:
		if t["id"] >= 0 and absf(t["x"] - me_x) < 6.0 and absf(t["z"] - me_z) < 6.0:
			var td: Dictionary = Cars.DATA[t["k"]]
			_push_out(t["x"], t["z"], t["h"], td["l"], td["w"])
	for b in net.car_boxes():
		_push_out(b[0], b[1], b[2], b[3], b[4])


# مستطيل السيارة يدفع اللاعب برّه
func _push_out(x: float, z: float, h: float, l: float, w: float) -> void:
	var dx: float = me_x - x
	var dz: float = me_z - z
	var a: float = dx * cos(h) - dz * sin(h)
	var b: float = dx * sin(h) + dz * cos(h)
	var pa: float = w + 0.32 - absf(a)
	var pb: float = l + 0.32 - absf(b)
	if pa <= 0.0 or pb <= 0.0:
		return
	if pa < pb:
		a += pa * (1.0 if a >= 0.0 else -1.0)
	else:
		b += pb * (1.0 if b >= 0.0 else -1.0)
	me_x = x + a * cos(h) + b * sin(h)
	me_z = z - a * sin(h) + b * cos(h)


# كلام الناس بالشارع. مشيهم يجي من crowd
func _peds(dt: float) -> void:
	var p: Vector2 = pos2()
	for q in peds:
		if q["id"] < 0:
			continue
		q["cd"] = maxf(0.0, q["cd"] - dt)
		if q["say"] > 0.0:
			q["say"] = float(q["say"]) - dt
			if q["say"] <= 0.0:
				q["lbl"].text = ""
		q["m"].state("wave" if q["hold"] > 1.0 else ("talk" if q["hold"] > 0.0 else "walk"))


# ارتفاع الشخص على الكرسي
func sit_y(_x: float, _z: float) -> float:
	return 0.05


# كاميرا العرض: الهدف بالنص اليسار والقائمة باليمين
func _focus_view(dt: float) -> void:
	var f: Dictionary = focus
	if f.is_empty():
		f = {"t": "me", "d": 5.6, "h": 1.75, "yaw": 0.16, "look": 1.25}
	var at: Vector3 = Vector3.ZERO
	var h: float = 0.0
	if f["t"] is Vector3:
		at = f["t"]
	elif str(f["t"]) == "car":
		at = Vector3(car_x, 0.0, car_z)
		h = car_h
	elif mode == "menu":
		at = Vector3(SHOW.x, 0.12, SHOW.y)
		h = PI
	else:
		at = me_node.position
		h = me_h
	if mode == "menu":
		me_node.visible = true
		me_node.position = Vector3(SHOW.x, 0.12, SHOW.y)
		me_node.rotation.y = PI
		car_node.position = Vector3(SHOW.x + 1.6, 0.12, SHOW.y + 4.4)
		car_node.rotation = Vector3(0, PI - 0.75, 0)
		car_node.get_meta("driver").visible = false
		rain.emitting = false
		arrows.visible_instance_count = 0
		beam.visible = false
	var a: float = h + float(f["yaw"]) + fc_yaw
	var goal: Vector3 = at + Vector3(sin(a) * f["d"], f["h"], cos(a) * f["d"])
	var k: float = 1.0 - exp(-6.0 * dt)
	var aim: Vector3 = at + Vector3(0, f["look"], 0)
	if fc_pos == Vector3.ZERO or fc_pos.distance_to(goal) > 60.0:
		fc_pos = goal
		fc_at = aim
	fc_pos = fc_pos.lerp(goal, k)
	fc_at = fc_at.lerp(aim, k)
	fc_k = move_toward(fc_k, 1.0, dt * 3.0)
	cam.position = fc_pos
	cam.look_at(fc_at, Vector3.UP)
	var half: float = 0.3 * tan(deg_to_rad(30.0))
	if gfx_safe >= 2:
		cam.set_perspective(60.0, 0.3, 620.0)
		cam.h_offset = half / 0.3 * ui.size.x / maxf(ui.size.y, 1.0) * 0.5 * float(f["d"]) * smoothstep(0.0, 1.0, fc_k)
		return
	cam.set_frustum(half * 2.0, Vector2(half * ui.size.x / maxf(ui.size.y, 1.0) * 0.5 * smoothstep(0.0, 1.0, fc_k), 0.0), 0.3, 620.0)


# الكاميرا جوّه سيارة عالية؟ نقربها من اللاعب بدل ما تشوف من داخلها
func _cam_in_car(q: Vector2, y: float, rider: bool) -> bool:
	var l: Array = [[car_x, car_z, car_h, my_car()["k"]]]
	if rider or buddy.st == "go":
		var cn: Node3D = buddy.car_node()
		l.append([cn.position.x, cn.position.z, cn.rotation.y, buddy.kind()])
	for e in l:
		var d: Dictionary = Cars.DATA[e[3]]
		if float(d.get("top", 1.0)) + 0.25 < y:
			continue
		var dx: float = q.x - float(e[0])
		var dz: float = q.y - float(e[1])
		var a: float = dx * cos(e[2]) - dz * sin(e[2])
		var b: float = dx * sin(e[2]) + dz * cos(e[2])
		if absf(a) < float(d["w"]) + 0.45 and absf(b) < float(d["l"]) + 0.45:
			return true
	return false


func _view(dt: float) -> void:
	car_gy = lerpf(car_gy, ground_y(Vector2(car_x, car_z)), minf(1.0, dt * 12.0))
	car_node.position = Vector3(car_x, car_gy, car_z)
	car_node.rotation = Vector3(0, car_h, Cars.roll(car_node, spin, steer, v, in_car or buddy.towed()))
	var dn: String = Cars.door_name(car_node, true)
	var my_door: float = 0.0 if buddy.on() else door_k
	for q0 in car_node.get_meta("doors", {}):
		Cars.door(car_node, q0, 0.0)
	if dn != "":
		Cars.door(car_node, dn, maxf(my_door, pas_door if dn == Cars.door_name(car_node, false) else 0.0))
		var pd: String = Cars.door_name(car_node, false)
		if pd != "" and pd != dn:
			Cars.door(car_node, pd, pas_door)
	Cars.lights(car_node, dark if in_car else 0.0, brake_k if in_car else 0.0)
	if (not in_car or dialog != null) and not buddy.towed():
		Cars.sway(car_node, 0.0, 0.0, dt)
	me_node.visible = not in_car
	car_node.get_meta("driver").visible = in_car
	var rider: bool = buddy.on()
	if not rider or seat_k <= 0.0:
		me_node.position = Vector3(me_x, foot_y(Vector2(me_x, me_z), me_pose), me_z)
		me_node.scale = Vector3.ONE
	if rider:
		if seat_k <= 0.0:
			me_node.rotation = Vector3(0.0, me_h, 0.0)
			me_node.state("idle")
	elif not ent.is_empty() and ent["st"] != "go" and not in_car:
		if seat_k > 0.0:
			me_node.board(car_node.get_meta("driver"), seat_k, me_node.position, me_h)
		else:
			me_node.scale = Vector3.ONE
			me_node.rotation = Vector3(0.0, me_h, 0.0)
			me_node.state("idle")
	elif not hotel.sleeping:
		me_node.rotation = Vector3(0.0, me_h, me_lean)
	Cars.stunt(car_node, lift, stand)
	buddy.place(dt)
	rides.view(dt)
	Cars.door_step(car_node, dt)
	if dn != "":
		# الإيد تبقى على يدة الباب طول ما هو يتحرك
		var hn: Vector3 = Cars.hand_on(car_node, dn)
		car_node.get_meta("driver").reach = hn if in_car else Vector3.INF
		if not rider:
			me_node.reach = hn if not ent.is_empty() and seat_k < 0.12 else Vector3.INF
	me_lbl.position = Vector3(me_x, 2.05, me_z) if not in_car else Vector3(car_x, 3.0, car_z)
	if rider:
		me_lbl.position = me_node.position + Vector3(0, 1.9, 0)
	pas_lbl.position = Vector3(car_x, 2.9, car_z)
	me_lbl.visible = focus.is_empty() or str(focus.get("t")) == "me"
	menu_light.visible = mode == "menu" and gfx_safe < 1
	sky.position = Vector3(cam.position.x, 0, cam.position.z)
	if mode == "menu" or not focus.is_empty():
		_focus_view(dt)
		return
	if fc_k > 0.0:
		fc_k = 0.0
		cam.h_offset = 0.0
		cam.set_perspective(60.0, 0.3, 620.0)
	if scene.on:
		scene.view(dt)
		return
	yaw_hold -= dt
	# راكب ويه صاحبي: الكاميرا مثل السايق بس على سيارته
	var ride: bool = in_car or (rider and buddy.st == "sit")
	var rv: float = v if in_car else (buddy.speed() if ride else 0.0)
	var rk: String = my_car()["k"] if not rider else buddy.kind()
	var by: Node3D = null
	if ride:
		cam_h = lerp_angle(cam_h, heading(), 1.0 - exp(-dt * 4.6))
		if yaw_hold < 0.0:
			yaw *= 1.0 - minf(1.0, dt * 2.5)
	else:
		cam_h += yaw
		yaw = 0.0
		if not ent.is_empty():
			by = car_node
		elif buddy.st == "go" or buddy.st == "in" or buddy.st == "out":
			by = buddy.car_node()
		if by != null and yaw_hold < 0.0:
			# الكاميرا تلف لورا من جهة الباب حتى تبين الحركة كاملة
			var bs: float = 1.0 if (me_x - by.position.x) * cos(by.rotation.y) - (me_z - by.position.z) * sin(by.rotation.y) > 0.0 else -1.0
			cam_h = lerp_angle(cam_h, by.rotation.y - bs * (0.75 if float(Cars.DATA[rk]["l"]) < 3.0 else 1.15), minf(1.0, dt * 3.2))
		if rides.bst == "go" and yaw_hold < 0.0:
			cam_h = lerp_angle(cam_h, rides.bh, minf(1.0, dt * 1.2))
		if joy.length() > 0.15 and joy.y < 0.3:
			cam_h = lerp_angle(cam_h, me_h, minf(1.0, dt * 0.9))
	var p: Vector2 = pos2()
	var cl: float = Cars.DATA[rk]["l"]
	var bt: bool = rides.on_boat()
	var want: float = 6.8 if bt else 3.6 + cl * 1.75 + absf(rv) * 0.045 if ride else (3.2 if shops.inside or hotel.in_room() else 4.3)
	if by != null and cl > 3.0:
		want = 6.4
	var h: float = 3.1 if bt else 1.75 + cl * 0.55 if ride else (2.1 if shops.inside or hotel.in_room() else 2.3)
	var a: float = cam_h + yaw
	var dir := Vector2(sin(a), cos(a))
	var q: Vector2 = p - dir * want
	for i in 8:
		if bt or _hit(q.x, q.y, 0.6).z == 0.0 and (ride or not _cam_in_car(q, h, rider)):
			break
		q = q.lerp(p, 0.18)
	cam_d += (q.distance_to(p) - cam_d) * minf(1.0, dt * 9.0)
	q = p - dir * cam_d
	cam.position = Vector3(q.x, h + (want - cam_d) * 0.35, q.y)
	cam.look_at(Vector3(p.x + dir.x * 3.0, 1.05 if ride else 1.35, p.y + dir.y * 3.0), Vector3.UP)
	# إحساس السرعة
	cam.fov = lerpf(cam.fov, 60.0 + (clampf(absf(rv) / 60.0, 0.0, 1.0) * 14.0 if ride else 0.0), minf(1.0, dt * 3.0))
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
	speed_lbl.text = "%d كم/س" % roundi(absf(rv) * 3.6)
	b_gas.set_down(gas_id >= 0)
	b_brake.set_down(brake_id >= 0)
	b_spray.set_down(wash.spraying)


# ============ السماء والطقس ============

func _sky_update(dt: float) -> void:
	var w: Dictionary = WEATHER[weather]
	var k: float = 1.0 if dt >= 1.0 else minf(1.0, dt * 0.11)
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
	cars.sky(top, hor)
	env.fog_light_color = hor
	env.fog_depth_end = cur_far
	env.fog_depth_begin = cur_far * 0.25
	env.ambient_light_color = Color("7f95d8").lerp(Color("eef4ff"), day)
	env.ambient_light_energy = lerpf(0.27, 0.5, day)
	var ld: Vector3 = sd if up > 0.0 else -sd
	ld.y = maxf(ld.y, 0.25)
	sun.look_at_from_position(ld * 10.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("9fb4ff").lerp(Color("ffe6b8"), day).lerp(Color("ffb070"), dusk * day)
	sun.light_energy = lerpf(0.08, 0.62, day) * (1.0 - cur_dark)
	mat.set_shader_parameter("night", clampf(night * 1.1 + cur_dark * 0.4, 0.0, 1.0))
	beam.visible = in_car and (night > 0.4 or cur_far < QUALITY[quality]["far"] * 0.5)
	rain_a = (1.0 if w["rain"] else 0.0) if dt >= 1.0 else move_toward(rain_a, 1.0 if w["rain"] else 0.0, dt / 14.0)
	rain_mat.albedo_color.a = 0.45 * rain_a
	rain.emitting = rain_a > 0.05 and mode == "play"
	rain.visible = not shops.inside
	dark = night
	if shops.inside:
		# المحلات مضوية من جوّه حتى بالليل
		env.ambient_light_color = env.ambient_light_color.lerp(Color("fff1dc"), night)
		env.ambient_light_energy = maxf(env.ambient_light_energy, 0.46)


# أشياء ما تحتاج كل إطار
func _slow() -> void:
	if mode == "menu":
		return
	var p: Vector2 = pos2()
	if nav.update(map_pos(p)) and nav.target.get("job", false):
		nav.clear()
	elif not nav.target.is_empty() and p.distance_to(nav.target["p"]) < 9.0:
		add_xp(25.0)
		toast("وصلت: " + nav.target["n"])
		nav.clear()
	near_place = {}
	for q in city.places:
		if q["ty"] == "fuel" and p.distance_to(Vector2(q["x"], q["z"])) < 8.0:
			near_place = q
	near_act = {}
	buddy.look()
	var fr: Dictionary = buddy.find()
	var rn: Dictionary = rides.near()
	if not rn.is_empty():
		near_act = rn
	elif buddy.st != "" or rides.on_boat():
		pass
	elif me_pose == "eat":
		near_act = {"act": "stand", "t": "گوم من الطاولة"}
	elif turn.get("st", "") == "wait":
		near_act = {"act": "skip", "t": "تخطي الانتظار"}
	elif not hotel.near.is_empty():
		near_act = hotel.near
	elif not me_path.is_empty() or me_pose == "sit":
		near_act = {}
	elif not shops.near.is_empty():
		near_act = shops.near
	elif not wash.near.is_empty():
		near_act = wash.near
	elif not jobs.near().is_empty():
		near_act = jobs.near()
	elif not near_place.is_empty() and (in_car or Vector2(car_x - near_place["x"], car_z - near_place["z"]).length() < 12.0):
		near_act = {"act": "fuel", "t": "عبّي بانزين"}
	elif not buddy.rescue().is_empty():
		near_act = {"act": "tow_call", "t": "اطلب سطحة، %s" % money(int(buddy.rescue()["cost"]))}
	_auto_quality()
	var show: bool = mode == "play" and dialog == null and not scene.on
	if not show:
		return
	b_place.visible = not near_act.is_empty() and absf(v) < 4.0
	if not near_act.is_empty():
		_cap(b_place, near_act["t"])
		b_place.set_kind(ACT_ICON.get(near_act["act"], "tag"))
	task_lbl.text = wash.text() if wash.active() else (rides.text() if rides.text() != "" else jobs.text())
	b_job.lit = jobs.active()
	b_job.queue_redraw()
	b_radio.lit = radio_on or music.on
	b_radio.queue_redraw()
	task_lbl.visible = task_lbl.text != ""
	b_spray.visible = wash.hold != ""
	b_hand.visible = not in_car and (me_pose == "" or me_pose.begins_with("d")) and wash.hold == "" and (not buddy.on() or buddy.st == "sit")
	b_dance.visible = _can_dance() and not hotel.busy
	if b_dance.lit != me_pose.begins_with("d"):
		b_dance.lit = me_pose.begins_with("d")
		b_dance.queue_redraw()
	var dw: int = dancer() if _can_dance() and dance_with == 0 else 0
	b_copy.visible = dw != 0
	if dw != 0:
		_cap(b_copy, "اركص مثل " + net.players[dw]["n"])
	b_tow.visible = buddy.button() != ""
	if b_tow.visible:
		b_tow.get_child(0).text = buddy.button()
		b_tow.set_kind("tie" if buddy.button() == "اربط الحبل" else "untie")
	if run_lock and not _can_lock():
		_unlock()
	_lock_show()
	b_enter.visible = ent.is_empty() and not rides.on_boat() and ((in_car and absf(v) < 3.0) or (not in_car and me_pose == "" and me_path.is_empty() and p.distance_to(Vector2(car_x, car_z)) < 2.4 + float(Cars.DATA[my_car()["k"]]["l"])))
	b_enter.get_child(0).text = "انزل" if in_car else ("اركب" if Cars.TWO.has(my_car()["k"]) else "اصعد")
	if buddy.st != "":
		b_enter.visible = buddy.st == "sit" and (absf(buddy.speed()) < 3.0 or rides.cst == "ride") or buddy.st == "go"
		b_enter.get_child(0).text = "انزل" if buddy.st == "sit" else "الغي"
	elif not fr.is_empty() and float(fr["d"]) <= p.distance_to(Vector2(car_x, car_z)):
		b_enter.visible = true
		b_enter.get_child(0).text = "اركب وياه" if not net.players[fr["id"]]["fem"] else "اركب وياها"
	var et: String = b_enter.get_child(0).text
	b_enter.set_kind("getout" if et == "انزل" else ("cross" if et == "الغي" else ("getin" if et == "اصعد" or et == "اركب وياه" or et == "اركب وياها" else "ride")))
	b_gas.visible = in_car
	b_brake.visible = in_car
	b_horn.visible = in_car
	b_fuel.visible = in_car and my_car()["k"] != "bike"
	var mc: Dictionary = my_car()
	b_fuel.value = mc["f"]
	b_fuel.queue_redraw()
	b_radio.visible = in_car and mc["k"] != "bike"
	b_up.visible = b_radio.visible and music.has()
	b_down.visible = b_up.visible
	profile.queue_redraw()
	speed_lbl.visible = in_car or buddy.st == "sit"
	var mn: int = int(fmod(hour, 1.0) * 60.0)
	clock.text = "%02d:%02d  %s" % [int(hour), mn, _period()]
	info.text = "FPS %d" % Engine.get_frames_per_second()
	_nav_text()


# وضع تلقائي: إذا اللعبة ثكلت ننزل درجة
func _auto_quality() -> void:
	if not auto_q or mode != "play" or quality == 0:
		fps_low = 0.0
		return
	fps_t += 0.2
	if fps_t < 6.0:
		return
	fps_low = fps_low + 0.2 if Engine.get_frames_per_second() < 34 else maxf(0.0, fps_low - 0.4)
	if fps_low > 5.0:
		fps_low = 0.0
		fps_t = 0.0
		set_quality(quality - 1)
		toast("خففنا الرسم حتى تبقى اللعبة سلسة")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and ready_ok:
		if dialog != null:
			dlg_close.call()
		elif mode == "play":
			set_tab = "play"
			open_settings()
		elif not _native("تطلع من اللعبة؟", "كل شي محفوظ.\n\n" + _info(), ["اي، اطلع", "لا"], func(i: int) -> void:
			if i == 0:
				_save_settings()
				get_tree().quit()):
			_ask_exit(close_now)
	elif what == NOTIFICATION_APPLICATION_PAUSED and ready_ok:
		_save()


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

func state() -> Dictionary:
	return {"cars": garage, "cur": cur, "cx": car_x, "cz": car_z, "ch": car_h, "x": rides.safe().x, "z": rides.safe().y, "h": me_h, "in": in_car, "hour": hour, "w": weather, "bag": bag, "seen": visited, "cash": cash, "lvl": level, "xp": xp, "hun": hunger, "thi": thirst, "radio": radio_on, "lot": trade.lot_seed, "sold": trade.lot_sold, "jobs": jobs.stat, "days": days, "hotel": hotel.rooms, "map": City.MAP}


func _save() -> void:
	if not ready_ok or mode != "play":
		return
	if solo:
		Store.write(Store.SOLO, state())
	else:
		world["state"] = state()
		world["hour"] = hour
		world["weather"] = weather
		world["lot"] = trade.lot_seed
		world["sold"] = trade.lot_sold
		world["days"] = days
		world["hotel"] = hotel.rooms
		member(pid, pname, level)
		Store.save_world(world)
	_save_settings()


func _save_settings() -> void:
	Store.write(Store.SET, {"pid": pid, "made": made, "last": last_slot, "q": quality, "aq": auto_q, "gfx2": gfx_safe if (gfx_ok and gfx_seen == 3) else 0, "pads": pad_cfg, "pall": pad_all, "jf": joy_float, "js": joy_size, "fps": show_fps, "vol": sounds.vol, "who": {"name": pname, "g": gender, "skin": skin, "wear": wear, "face": face, "owned": owned}})


# حالة آخر لعب، حتى تظهر آخر سيارة بالقائمة
func _last_state() -> Dictionary:
	if last_slot != "solo":
		var w: Dictionary = Store.world(last_slot)
		if not w.is_empty():
			return w.get("state", {})
	return Store.read(Store.SOLO)


# النهر صار أعرض: الي چان بالجهة الثانية ينتقل وياها، وكل واحد ينحط على أقرب شارع
func _old_map() -> void:
	if car_x > 1050.0:
		car_x += 140.0
	if me_x > City.WX + 200.0:
		me_h = 0.0
	else:
		if me_x > 1050.0:
			me_x += 140.0
		var a: Vector2 = nav.snap_road(me_x, me_z)["p"]
		me_x = a.x + 3.0
		me_z = a.y + 3.0
	var b: Vector2 = nav.snap_road(car_x, car_z)["p"]
	car_x = b.x
	car_z = b.y


func apply_state(d: Dictionary) -> void:
	if d.is_empty():
		return
	var list: Array = []
	for q in d.get("cars", []):
		if q is Dictionary:
			list.append(trade.fix(q))
	if not list.is_empty():
		garage = list
	cur = clampi(int(d.get("cur", 0)), 0, garage.size() - 1)
	car_x = float(d.get("cx", car_x))
	car_z = float(d.get("cz", car_z))
	car_h = float(d.get("ch", 0.0))
	me_x = float(d.get("x", me_x))
	me_z = float(d.get("z", me_z))
	me_h = float(d.get("h", 0.0))
	if int(d.get("map", 1)) < City.MAP:
		_old_map()
	in_car = bool(d.get("in", false))
	hour = fposmod(float(d.get("hour", 8.0)), 24.0)
	weather = clampi(int(d.get("w", 0)), 0, WEATHER.size() - 1)
	days = maxi(0, int(d.get("days", 0)))
	hotel.rooms = hotel.clean(d.get("hotel", {}))
	bag = d.get("bag", {})
	visited = d.get("seen", [])
	cash = int(d.get("cash", cash))
	# خيار كشف السقف انشال لأنه ما چان يغيّر شي: نرجّع فلوس الي اشتراه
	for q in garage:
		if q["own"].has("o1"):
			q["own"].erase("o1")
			q["m"]["o"] = 0
			q["paid"] = maxi(0, int(q["paid"]) - 1500)
			cash += 1500
	level = maxi(1, int(d.get("lvl", 1)))
	xp = float(d.get("xp", 0.0))
	hunger = float(d.get("hun", 100.0))
	thirst = float(d.get("thi", 100.0))
	radio_on = bool(d.get("radio", false))
	var jd: Dictionary = d.get("jobs", {})
	for k in jobs.stat:
		jobs.stat[k] = int(jd.get(k, 0))
	b_radio.lit = radio_on
	trade.lot_seed = int(d.get("lot", trade.lot_seed))
	trade.lot_sold = []
	for i in d.get("sold", []):
		trade.lot_sold.append(int(i))


# إعدادات الجهاز وشخصية اللاعب. وينقل الحفظ القديم أول مرة
func _load_settings() -> void:
	var d: Dictionary = Store.read(Store.SET)
	if d.is_empty() and FileAccess.file_exists(Store.OLD):
		var o: Dictionary = Store.read(Store.OLD)
		if not o.is_empty():
			d = _from_old(o)
			Store.write(Store.SOLO, o)
	pid = str(d.get("pid", ""))
	if not Store.ok_id(pid):
		pid = Store.new_id()
	made = bool(d.get("made", false))
	last_slot = str(d.get("last", "solo"))
	quality = clampi(int(d.get("q", 1)), 0, 2)
	auto_q = bool(d.get("aq", true))
	gfx_safe = clampi(int(d.get("gfx2", 0)), 0, 2)
	pad_all = clampf(float(d.get("pall", 1.0)), 0.7, 1.5)
	pad_cfg = {}
	var pd: Variant = d.get("pads", {})
	if pd is Dictionary:
		for k in pd:
			if pads.has(k) and pd[k] is Dictionary:
				pad_cfg[k] = {"s": clampf(float(pd[k].get("s", 1.0)), 0.5, 2.0), "x": float(pd[k].get("x", 0.0)), "y": float(pd[k].get("y", 0.0))}
	joy_float = bool(d.get("jf", false))
	joy_size = clampf(float(d.get("js", 1.0)), 0.7, 1.6)
	show_fps = bool(d.get("fps", true))
	var vd: Dictionary = d.get("vol", {})
	for k in sounds.vol:
		sounds.vol[k] = clampf(float(vd.get(k, sounds.vol[k])), 0.0, 1.0)
	var w: Dictionary = d.get("who", {})
	pname = str(w.get("name", pname))
	gender = "f" if str(w.get("g", "m")) == "f" else "m"
	skin = str(w.get("skin", skin))
	wear = People.default_wear(gender)
	face = People.default_face(gender)
	var wd: Dictionary = w.get("wear", {})
	for k in wear:
		wear[k] = str(wd.get(k, wear[k]))
	var fd: Dictionary = w.get("face", {})
	for k in face:
		face[k] = str(fd.get(k, face[k]))
	owned = w.get("owned", [])


# لاعب من النسخة 1.0 يكمّل بشخصيته وفلوسه وسياراته
func _from_old(o: Dictionary) -> Dictionary:
	var g: String = str(o.get("g", "m"))
	var ow: Dictionary = o.get("wear", {})
	var hd: String = str(ow.get("head", "short"))
	var w: Dictionary = {"shirt": str(ow.get("shirt", "red")), "pants": str(ow.get("pants", "dark")), "cover": "none", "glass": "none"}
	var f: Dictionary = People.default_face(g)
	if ["cap", "shemagh"].has(hd) and g == "m":
		w["cover"] = hd
	elif hd.begins_with("hijab") and g == "f":
		w["cover"] = hd
	elif hd == "long" or hd == "short":
		f["hair"] = hd if g == "m" else "long"
	var own: Array = []
	for k in o.get("owned", []):
		own.append(str(k).replace("head:", "cover:"))
	return {"made": o.has("name"), "q": o.get("q", 1), "aq": false, "jf": o.get("jf", false), "js": o.get("js", 1.0), "fps": o.get("fps", true), "vol": o.get("vol", {}), "who": {"name": o.get("name", pname), "g": g, "skin": o.get("skin", skin), "wear": w, "face": f, "owned": own}}
