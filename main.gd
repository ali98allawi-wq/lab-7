extends Node3D
# المدينة، السواقة، الطقس، الشخصية، والأصوات

const City = preload("res://city.gd")
const Rides = preload("res://rides.gd")
const Account = preload("res://account.gd")
const Posts = preload("res://posts.gd")
const Ships = preload("res://ships.gd")
const Spots = preload("res://spots.gd")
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
const Front = preload("res://front.gd")
const Maker = preload("res://maker.gd")
const Thumb = preload("res://thumb.gd")
const Kit = preload("res://kit.gd")
const Feast = preload("res://feast.gd")
const JoyPad = preload("res://joypad.gd")
const Life = preload("res://life.gd")
const Tasks = preload("res://tasks.gd")
const Panels = preload("res://panel.gd")
const Options = preload("res://options.gd")
const Deal = preload("res://deal.gd")
const Dial = preload("res://dial.gd")
const Ring = preload("res://ring.gd")
const Park = preload("res://park.gd")
const MEN := ["علي", "كرار", "مصطفى", "حسين", "سيف", "أحمد", "حيدر", "يوسف", "مهدي", "عباس", "عمر", "ليث", "أبو جاسم", "أبو سجاد"]
const WOMEN := ["زهراء", "نور", "فاطمة", "رقية", "شهد", "مريم", "تبارك", "سارة", "أم حسن", "أم علي", "دعاء", "هدى"]
const C := 140.0
const KM := 0.857
const SHOW := Vector2(2279.2, 1376.0)  # مكان عرض الشخصية بقائمة البدء
const PANEL := Color("0e2a33")
const CARD := Color("16404d")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
const LINE := Color("245563")
const DAY_HOUR := 360.0  # 10 ساعات باللعبة = ساعة حقيقية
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
	{"n": "خفيف", "far": 270.0, "det": 95.0, "cars": 8, "ped": 5, "near": 0.0, "scale": 0.7},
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
var km: float = 0.0

# إعدادات التحكم
var made: bool = false
var joy_float: bool = true
var joy_size: float = 1.0
var radio_on: bool = false
var radio_st: int = 0
# المحرك: طفاه اللاعب؟ وشكد باقي حتى يهدأ بعد التشغيل
var eng_off: bool = false
var eng_t: float = 0.0
var skid_cd: float = 0.0
var boom_t: float = 8.0
# اللايت: 0 وحده حسب الليل، 1 مشغول، 2 مطفي
var light_on: int = 0
# دخل من القائمة: الرجوع يرجعه للقائمة
var menu_sub: bool = false
var radio_auto: bool = false
var chat_off: bool = false
var names_on: bool = true
var red_on: bool = true
var arrows_on: bool = true
var vibrate: bool = true
# 0 ستيرن، 1 سهمين، 2 عصا
var steer_kind: int = 1
var sens: Vector2 = Vector2.ONE
# تعديلات اللاعب فوگ الجودة: far, scale, crowd, smooth, near
var gfx: Dictionary = {}
var age: int = 22
# حركة الوگوف: رقمها، شكد صار واگف، وتشغيلها من الملف
var idle_i: int = 0
var still: float = 0.0
var idle_show: float = 0.0
var fresh: bool = false
# مكان عرض الشخصية وهي مو باللعب
var stage_p: Vector2 = SHOW
var stage_h: float = PI
var front: Front
var maker: Maker
var thumb: Thumb
var kit: Kit
var life: Life
var tasks: Tasks
var panels: Panels
var options: Options
var deal: Deal
var tilt: float = 0.0
var cam_kind: int = 0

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
var plate: Node3D
var heal_add: float = 0.0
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
# رموز اخفاها اللاعب من الخريطة
var map_hide: Array = []
# القسم المفتوح بلوحة الخريطة
var map_open: int = 0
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
var dial: Dial
var toast_lbl: Label
var toast_t: float = 0.0
var load_box: ColorRect
var load_art: Splash
var stick: Control
var knob: Control
var b_gas: IconPad
var b_brake: IconPad
var b_horn: IconPad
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
var ships: Ships
var spots: Spots
var posts: Posts
var account: Account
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
var b_copy: IconPad
var dance_with: int = 0
const DANCES := [["هوسة", "hosa"], ["هز الچتف", "shake"], ["نزول للگاع", "bow"], ["چوبي", "chobi"], ["يدخن مهموم", "cig"], ["گعدة حزينة", "sad"]]
# أيقونة زر المكان حسب الي نسويه
const ACT_ICON := {"fuel": "pump", "hint": "getout", "hotel": "bed", "hotel_bed": "bed", "hotel_up": "up", "hotel_down": "down", "hotel_phone": "phone", "hotel_wake": "stand", "lot": "tag", "skip": "skip", "stand": "stand", "tow_call": "truck", "wash_go": "hose", "wash_tide": "hose", "wash_water": "hose", "garage": "car", "auction": "gavel", "show": "car", "fix": "wrench", "paint": "paint", "tune": "tune", "food": "food", "market": "bag", "clothes": "shirt", "deal_see": "car", "deal_on": "tag", "deal_off": "cross", "clinic_heal": "band", "clinic_new": "face", "job_taxi": "taxi", "job_food": "pack", "boat": "boat", "boat_with": "boat", "cab_in": "taxi", "dj": "dj", "ride_skip": "skip", "ride_out": "skip", "ride_go": "boat"}
const TURN := 2.1
var bubbles: Bubble
var me_v: float = 0.0
var me_lean: float = 0.0
var run_on: bool = false
var me_steps: int = 0
var hopping: bool = false
# ارتفاعي فوگ الگاع لما أصعد على سيارة، وسرعة النزول
# ارتفاع الگاع تحتي، وارتفاعي فوگها
var me_g: float = 0.0
var me_y: float = 0.0
# أعلى نقطة من بدت الطيحة
var me_top: float = 0.0
var car_rx: float = 0.0
var car_rz: float = 0.0
var sea_t: float = 0.0
# التسلق: فاضي = ما يتسلق
var climb: Dictionary = {}
var vault: bool = false
# لحظة وگوف فوگ الجدار بعد التسلق
var perch: float = 0.0
var cam_side: float = 0.0
var low_k: float = 0.0
var sea_k: float = 0.0
var sea_cd: float = 0.0
var me_vy: float = 0.0
var cam_y: float = 0.0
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
var feast: Feast
var world_nm: String = ""
var upd_lbl: Label
var upd_row: HBoxContainer
var upd_state: String = ""
var b_side: IconPad
var b_jump: IconPad
var side_id: int = -1
var park: Park
var slow_t: float = 0.0
var empty_t: float = 0.0
var wear_t: float = 0.0
var stick_c: Vector2 = Vector2.ZERO
var step_n: int = 0
var last_w: float = 0.0
var b_enter: IconPad
var b_place: IconPad
var b_menu: IconPad
var b_bag: IconPad
var b_bell: IconPad
var b_list: IconPad
var b_book: IconPad
var b_dots: IconPad
var b_cam: IconPad
var cash_box: Panel
var cash_lbl: Label
var chat_box: Panel
var big_lbl: Label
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
	front = Front.new()
	front.game = self
	maker = Maker.new()
	maker.game = self
	kit = Kit.new()
	kit.game = self
	life = Life.new()
	life.game = self
	tasks = Tasks.new()
	tasks.game = self
	panels = Panels.new()
	panels.game = self
	options = Options.new()
	options.game = self
	updater = Updater.new()
	add_child(updater)
	updater.changed.connect(_upd_show)
	_make_materials()
	_make_world()
	_make_ui()
	get_viewport().size_changed.connect(_layout)
	life.setup()
	_layout()
	_build()


func _build() -> void:
	# اللوگو يكمل حركته قبل ما يبدي الشغل الثگيل
	while load_art.left() > 0.7:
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
	var steps: Array = city.steps()
	for i in steps.size():
		var stp: Callable = steps[i]
		stp.call()
		_progress(0.65 * (i + 1) / steps.size())
		await get_tree().process_frame
	sounds.setup()
	await get_tree().process_frame
	feast = Feast.new()
	feast.game = self
	add_child(feast)
	feast.setup()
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
	ships = Ships.new()
	ships.game = self
	ships.name = "Ships"
	add_child(ships)
	ships.setup()
	spots = Spots.new()
	spots.game = self
	add_child(spots)
	spots.setup()
	posts = Posts.new()
	posts.game = self
	add_child(posts)
	posts.setup()
	account = Account.new()
	account.game = self
	account.name = "Account"
	add_child(account)
	account.setup()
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
	deal = Deal.new()
	park = Park.new()
	park.game = self
	add_child(park)
	deal.name = "Deal"
	deal.game = self
	add_child(deal)
	thumb = Thumb.new()
	thumb.game = self
	add_child(thumb)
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
	Human.wall = _hit
	Human.Ragdoll.ground = ground_y
	Human.Ragdoll.folk = _folk
	park.setup()
	set_quality(quality)
	M3d.let_go()
	mini.game = self
	profile.game = self
	while load_art.left() > 0.0:
		await get_tree().process_frame
	to_menu()
	load_box.visible = false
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
	env.fog_depth_curve = 0.6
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
	cam.far = 4200.0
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
	sm.radius = 3900.0
	sm.height = 7800.0
	sm.radial_segments = 24
	sm.rings = 12
	var sh := Shader.new()
	sh.code = SKY_SHADER
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = sh
	sm.material = sky_mat
	sky = MeshInstance3D.new()
	sky.mesh = sm
	sky.extra_cull_margin = 9000.0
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
	p.set_meta("tint", col)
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
	var deep := Color("0f1418")
	mini = MapView.new()
	mini.size = Vector2(226, 148)
	mini.clip_contents = true
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bubbles)
	bubbles.setup()
	ui.add_child(mini)
	profile = Profile.new()
	profile.size = Vector2(250, 66)
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(profile)
	b_menu = _icon("burger", Vector2(58, 58))
	b_bag = _icon("pack", Vector2(58, 58))
	b_bell = _icon("bell", Vector2(58, 58))
	b_list = _icon("list", Vector2(58, 58))
	b_book = _icon("book", Vector2(58, 58))
	b_dots = _icon("dots", Vector2(66, 66))
	b_cam = _icon("cam", Vector2(56, 56))
	cash_box = _pad("", Color(deep, 0.6), Vector2(232, 44), 12, 22)
	cash_lbl = _label(cash_box, "", 24, GOLD)
	cash_lbl.size = cash_box.size
	chat_box = _pad("", Color(deep, 0.55), Vector2(380, 56), 12, 20)
	var hint: Label = _label(chat_box, "اكتب رسالتك", 21, Color(1, 1, 1, 0.6))
	hint.size = Vector2(364, 56)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock = _label(ui, "", 20, Color.WHITE)
	clock.add_theme_stylebox_override("normal", _style(Color(deep, 0.6), 8))
	clock.size = Vector2(150, 36)
	info = _label(ui, "", 18, Color.WHITE)
	info.add_theme_stylebox_override("normal", _style(Color(deep, 0.7), 8))
	info.size = Vector2(90, 28)
	nav_box = _pad("", Color(deep, 0.62), Vector2(252, 70), 4, 24)
	var ns: StyleBoxFlat = _style(Color(deep, 0.62), 4)
	ns.border_color = GOLD
	ns.border_width_left = 7
	nav_box.add_theme_stylebox_override("panel", ns)
	nav_lbl = _label(nav_box, "", 18, Color.WHITE)
	nav_lbl.size = nav_box.size
	dial = Dial.new()
	dial.size = Vector2(300, 84)
	dial.game = self
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dial)
	for i in 2:
		var jp: Control = JoyPad.new()
		jp.ball = i == 1
		jp.size = Vector2(84, 84) if i == 1 else Vector2(200, 200)
		jp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(jp)
		if i == 0:
			stick = jp
		else:
			knob = jp
	b_gas = _icon("gas", Vector2(136, 136))
	b_brake = _icon("brake", Vector2(104, 104))
	b_side = _icon("side", Vector2(72, 72))
	b_jump = _icon("jump", Vector2(72, 72))
	b_horn = _icon("horn", Vector2(66, 66))
	b_hand = _icon("hand", Vector2(124, 124))
	b_chat = _icon("chat", Vector2(56, 56))
	chat_lbl = _label(ui, "", 20, TXT)
	chat_lbl.size = Vector2(440, 96)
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
	b_enter = _ctx("door", Color("d9860a"), 72.0, false)
	b_place = _ctx("bag", Color("e8432e"), 92.0, true)
	b_tow = _ctx("tie", Color("0c8f92"), 76.0, false)
	b_lock = _icon("runner", Vector2(76, 76))
	b_wheel = _icon("wheel", Vector2(236, 236))
	b_wheel.pivot_offset = Vector2(118, 118)
	for q in ["left", "right", "lift", "stand"]:
		b_dir.append(_icon(q, Vector2(96, 96)))
	b_copy = _ctx("copy", Color("8a3fb0"), 84.0, true)
	hud = [mini, profile, b_menu, b_bag, b_bell, b_list, b_book, b_dots, b_cam, cash_box, chat_box, clock, info, nav_box, dial, stick, knob, b_gas, b_brake, b_side, b_jump, b_horn, b_enter, b_place, b_hand, b_spray, b_chat, chat_lbl, task_lbl, b_tow, b_lock, b_wheel, b_copy] + b_dir
	for q in [b_gas, b_brake, b_side, b_jump, b_horn, b_enter, b_place, b_hand, b_spray, b_tow, b_lock, b_copy, b_dots] + b_dir:
		q.round = true
	_make_pads()
	b_skip = _ctx("skip", Color("0b2f38"), 88.0, true)
	b_skip.visible = false
	toast_lbl = _label(ui, "", 26, Color.WHITE)
	toast_lbl.add_theme_stylebox_override("normal", _style(Color("0b2f38"), 14))
	toast_lbl.size = Vector2(600, 60)
	toast_lbl.visible = false
	big_lbl = _label(ui, "", 120, GOLD)
	big_lbl.add_theme_color_override("font_outline_color", Color("0b2f38"))
	big_lbl.add_theme_constant_override("outline_size", 26)
	big_lbl.size = Vector2(700, 180)
	big_lbl.modulate.a = 0.0
	menu_ui = Control.new()
	menu_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_ui.visible = false
	ui.add_child(menu_ui)
	load_box = ColorRect.new()
	load_box.color = Color("0b0c10")
	ui.add_child(load_box)
	load_art = Splash.new()
	load_box.add_child(load_art)
	load_art.setup(font)
	load_art.say("")
	load_art.progress(0.0)


func _layout() -> void:
	var s: Vector2 = get_viewport().get_visible_rect().size
	ui.size = s
	_view_size()
	load_box.size = s
	info.position = Vector2(8, s.y - 32)
	clock.position = Vector2(s.x - 170, 132)
	cash_box.position = Vector2(s.x - 252, 82)
	nav_box.position = Vector2(20, 226)
	chat_box.position = Vector2(326, 16)
	chat_lbl.position = Vector2(266, 78)
	_stick_home()
	_place_pads()
	task_lbl.position = Vector2(s.x / 2 - 265, 178)
	toast_lbl.position = Vector2(s.x / 2 - 300, 236)
	big_lbl.position = Vector2(s.x / 2 - 350, s.y * 0.32)
	_knob()
	# الكيبورد يغير الارتفاع بس، فما نسد النافذة
	if dialog != null and absf(s.x - last_w) > 2.0:
		if cart.active():
			cart.finish()
		else:
			close_now()
	last_w = s.x
	if mode == "menu" and ready_ok and dialog == null and not front.busy():
		_menu_show()


# at: br يمين جوّه، bc النص جوّه، top فوق. on: car بالسيارة، foot مشي، all دائماً
func _make_pads() -> void:
	pads = {
		"gas": {"n": b_gas, "t": "البانزين", "at": "br", "x": 256, "y": 278, "on": "car"},
		"brake": {"n": b_brake, "t": "البريك والرجوع", "at": "br", "x": 330, "y": 146, "on": "car"},
		"side": {"n": b_side, "t": "الهندبريك", "at": "br", "x": 354, "y": 236, "on": "car"},
		"jump": {"n": b_jump, "t": "القفز", "at": "br", "x": 96, "y": 164, "on": "foot"},
		"horn": {"n": b_horn, "t": "الهورن", "at": "bc", "x": 262, "y": 92, "on": "car"},
		"chat": {"n": b_chat, "t": "الدردشة", "at": "tl", "x": 264, "y": 16, "on": "all"},
		"menu": {"n": b_menu, "t": "القائمة", "at": "tr", "x": 78, "y": 14, "on": "all"},
		"bag": {"n": b_bag, "t": "الجنطة", "at": "tr", "x": 146, "y": 14, "on": "all"},
		"bell": {"n": b_bell, "t": "الإشعارات", "at": "tr", "x": 214, "y": 14, "on": "all"},
		"list": {"n": b_list, "t": "المهمات", "at": "tr", "x": 282, "y": 14, "on": "all"},
		"book": {"n": b_book, "t": "الدليل", "at": "tr", "x": 350, "y": 14, "on": "all"},
		"dots": {"n": b_dots, "t": "الأصدقاء والحركات", "at": "br", "x": 180, "y": 370, "on": "all"},
		"cam": {"n": b_cam, "t": "الكاميرا", "at": "bl", "x": 20, "y": 102, "on": "all"},
		"hand": {"n": b_hand, "t": "السلام", "at": "br", "x": 250, "y": 272, "on": "foot"},
		"copy": {"n": b_copy, "t": "اركص مثل", "at": "br", "x": 380, "y": 240, "on": "foot"},
		"spray": {"n": b_spray, "t": "رش الصوندة", "at": "br", "x": 400, "y": 170, "on": "foot"},
		"enter": {"n": b_enter, "t": "باب السيارة", "at": "br", "x": 96, "y": 250, "on": "all"},
		"place": {"n": b_place, "t": "زر المحلات", "at": "br", "x": 330, "y": 404, "on": "all"},
		"tow": {"n": b_tow, "t": "زر الحبل", "at": "br", "x": 186, "y": 460, "on": "all"},
		"speed": {"n": dial, "t": "عدّاد السرعة", "at": "bc", "x": 150, "y": 92, "on": "car"},
		"map": {"n": mini, "t": "الخريطة", "at": "tl", "x": 26, "y": 14, "on": "all"},
		"me": {"n": profile, "t": "المستوى والدم", "at": "tl", "x": 8, "y": 148, "on": "all"},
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
			"bl":
				p.y = s.y - p.y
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
	dial.kmh = 0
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
	options.tab = "ctl"
	open_settings()


func _stick_home() -> void:
	stick_c = Vector2(100.0 + 105.0 * joy_size, ui.size.y - 48.0 - 105.0 * joy_size)


func _knob() -> void:
	var k := Vector2(joy_size, joy_size)
	stick.scale = k
	knob.scale = k
	stick.position = stick_c - Vector2(100, 100) * joy_size
	knob.position = stick_c + (joy * 70.0 - Vector2(42, 42)) * joy_size
	# العصا مخفية لحد ما تنلمس
	var a: float = 0.0 if (joy_float and stick_id < 0) else 1.0
	knob.set_hot(stick_id >= 0 and joy_run())
	stick.modulate.a = a
	knob.modulate.a = a
	b_lock.scale = k
	b_lock.position = stick_c - Vector2(38, 190) * joy_size
	if b_lock.lit != (run_lock or lock_near):
		b_lock.lit = run_lock or lock_near
		b_lock.queue_redraw()
	_lock_show()


# مسحوبة لفوگ كلها: يركض
func joy_run() -> bool:
	return joy.y < -0.78 and _can_lock()


# عصا للماشي، ستيرن للسيارة، وأسهم للماطور والبايسكل
func _ctl_show() -> void:
	var on: bool = mode == "play" and dialog == null and not scene.on and not front.busy() and not life.busy() and cam_kind != 3
	var two: bool = Cars.TWO.has(my_car()["k"]) if not garage.is_empty() else false
	# الماطور دائماً أسهم. السيارة حسب اختيار اللاعب
	var sk: int = 1 if two else steer_kind
	stick.visible = on and (not in_car or sk == 2) and not buddy.on() and not rides.on_boat()
	knob.visible = stick.visible
	b_wheel.visible = on and in_car and sk == 0
	var k := Vector2(joy_size, joy_size)
	var c := Vector2(94.0 + 122.0 * joy_size, ui.size.y - 40.0 - 122.0 * joy_size)
	b_wheel.scale = k
	b_wheel.position = c - Vector2(118, 118)
	for i in 4:
		b_dir[i].visible = on and in_car and sk == 1 and (two or i < 2)
		b_dir[i].scale = k
		b_dir[i].position = c + [Vector2(-86, 0), Vector2(86, 0), Vector2(0, -88), Vector2(0, 88)][i] * joy_size - Vector2(48, 48) * joy_size


func _wheel_c() -> Vector2:
	return Vector2(94.0 + 122.0 * joy_size, ui.size.y - 40.0 - 122.0 * joy_size)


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
	if Cars.TWO.has(my_car()["k"]) or steer_kind == 1:
		var tw: bool = Cars.TWO.has(my_car()["k"])
		joy.x = move_toward(joy.x, dir_v.x, dt * (2.6 if dir_v.x != 0.0 else 5.0))
		lift = move_toward(lift, 1.0 if tw and dir_v.y < 0.0 and v > 2.0 else 0.0, dt * (1.9 if dir_v.y < 0.0 else 2.6))
		stand = move_toward(stand, 1.0 if tw and dir_v.y > 0.0 and v > 0.5 else 0.0, dt * 2.8)
		for i in 4:
			var l: bool = [dir_v.x < 0.0, dir_v.x > 0.0, dir_v.y < 0.0, dir_v.y > 0.0][i]
			b_dir[i].set_down(l)
	elif steer_kind == 0:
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
	if not _can_dance():
		return
	me_act_t = 0.0
	if not me_pose.begins_with("d"):
		me_node.beat = 0.0
	me_pose = "d%d" % i
	dance_with = who
	run_lock = false
	if i < 4:
		tasks.did("dance")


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
		if s.size() < 19 or s[3] > 0.5 or int(s[9]) < 4 or int(s[9]) > 9:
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
	if int(q["s"][9]) < 4 or int(q["s"][9]) > 9 or pos2().distance_to(Vector2(q["s"][0], q["s"][1])) > 12.0:
		stop_dance()
		return
	me_pose = "d%d" % (int(q["s"][9]) - 4)
	var off: float = q["me"].beat - me_node.beat
	me_node.beat += off if absf(off) > 0.4 else off * minf(1.0, dt * 4.0)


func _lock_show() -> void:
	_ctl_show()
	b_lock.visible = mode == "play" and dialog == null and (run_lock or (stick_id >= 0 and joy_run()))


# الركض التلقائي للماشي بس
func _can_lock() -> bool:
	return not in_car and not buddy.on() and me_pose == "" and not hotel.sleeping


func _unlock() -> void:
	run_lock = false
	lock_near = false
	joy = Vector2.ZERO
	_stick_home()
	_knob()


func toast(t: String) -> void:
	toast_lbl.text = t
	toast_lbl.visible = true
	toast_t = 3.0
	_toast_place()


# فوق النوافذ دائماً، وبالنص الفاضي إذا القائمة مفتوحة باليمين
func _toast_place() -> void:
	toast_lbl.move_to_front()
	var sd: bool = dialog != null and dlg_side
	toast_lbl.position = Vector2(ui.size.x * (0.25 if sd else 0.5) - 300.0, ui.size.y - 86.0 if sd else 236.0)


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
	menu_sub = false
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
	side_id = -1
	look_id = -1
	spray_id = -1
	wash.spraying = false
	v = 0.0
	_stick_home()
	_knob()
	menu_ui.visible = false
	dlg_close = closer if closer.is_valid() else close_dialog
	if menu_sub and (not closer.is_valid() or closer == close_now):
		dlg_close = panels.menu
	dlg_side = side
	if side and focus.is_empty():
		fc_pos = cam.position
		fc_at = cam.position - cam.global_basis.z * 6.0
		fc_yaw = 0.0
	focus = foc if side else {}
	if side and foc.is_empty() and mode == "menu":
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
		# عرضها 41% من الشاشة، والشخص يبقى مبين كامل على اليسار
		var pw: float = s.x * 0.41
		var ks: float = pw / (s.x * 0.5 - 14.0)
		p.position = Vector2(s.x - pw - 14.0, 14)
		p.size = Vector2(s.x * 0.5 - 14.0, (s.y - 28.0) / ks)
		p.scale = Vector2(ks, ks)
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
	box.visible = false
	var pg: Panel = box.get_parent()
	pg.position = Vector2.ZERO
	pg.size = ui.size
	pg.add_theme_stylebox_override("panel", _style(MapView.SEA, 0))
	var m: MapView = MapView.new()
	m.full = true
	m.game = self
	m.clip_contents = true
	pg.add_child(m)
	m.position = Vector2.ZERO
	m.size = ui.size
	# سهم الرجوع والعنوان فوگ يسار
	var bk: Button = _mini(pg, "left", "map_back")
	bk.position = Vector2(18, 16)
	bk.size = Vector2(50, 50)
	bk.get_child(0).size = Vector2(36, 36)
	bk.get_child(0).position = Vector2(7, 7)
	bk.pressed.connect(func() -> void:
		dlg_close.call())
	var tl: Label = _label(pg, "الخريطة", 26, Color.WHITE)
	tl.position = Vector2(82, 16)
	tl.size = Vector2(160, 50)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.add_theme_constant_override("outline_size", 8)
	tl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.07, 0.8))
	# اللوحة على اليمين: أقسام تنفتح وتنسد
	var side := Panel.new()
	var ps: StyleBoxFlat = _style(Color(0.06, 0.10, 0.12, 0.90), 14)
	side.add_theme_stylebox_override("panel", ps)
	pg.add_child(side)
	side.size = Vector2(ui.size.x * 0.26, ui.size.y * 0.81)
	side.position = Vector2(ui.size.x - side.size.x - 16.0, 16.0)
	var col := VBoxContainer.new()
	col.layout_direction = Control.LAYOUT_DIRECTION_RTL
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	side.add_child(col)
	var list: VBoxContainer = _scroll(col)
	list.add_theme_constant_override("separation", 5)
	for pt in MapView.PARTS:
		var nm: String = pt[0]
		var h: Button = _button(list, "", Color("1c3a44"), func() -> void:
			pass)
		h.name = "sec_" + str(pt[1])
		h.custom_minimum_size.y = 46
		h.layout_direction = Control.LAYOUT_DIRECTION_LTR
		var hl: Label = _label(h, nm, 20, GOLD)
		hl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ar: IconPad = IconPad.new()
		ar.kind = "up" if map_open == pt[1] else "down"
		ar.bare = true
		ar.fit = true
		ar.size = Vector2(22, 22)
		ar.position = Vector2(12, 12)
		ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ar)
		var sec := VBoxContainer.new()
		sec.add_theme_constant_override("separation", 3)
		sec.visible = map_open == pt[1]
		list.add_child(sec)
		h.pressed.connect(func() -> void:
			sec.visible = not sec.visible
			map_open = pt[1] if sec.visible else -1
			ar.set_kind("up" if sec.visible else "down"))
		for i in range(pt[1], pt[2]):
			_map_row(sec, m, MapView.KEYS[i])
	_button(col, "اطلب تكسي", TEAL, rides.open).custom_minimum_size.y = 46


func _map_row(sec: Node, m: MapView, q: Array) -> void:
	var g: String = q[0]
	var r := HBoxContainer.new()
	r.custom_minimum_size = Vector2(0, 42)
	r.add_theme_constant_override("separation", 6)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	sec.add_child(r)
	var ic: IconPad = IconPad.new()
	ic.kind = q[1]
	ic.bare = true
	ic.fit = true
	MapView.dress(ic, q)
	ic.custom_minimum_size = Vector2(34, 34)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(ic)
	var l: Label = _label(r, str(q[3]) + ("  (قريباً)" if MapView.SOON.has(g) else ""), 16, TXT if not map_hide.has(g) else Color(SUB, 0.5))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	var eye: Button = _mini(r, "eyeoff" if map_hide.has(g) else "eye", "eye_" + g)
	eye.pressed.connect(func() -> void:
		if map_hide.has(g):
			map_hide.erase(g)
		else:
			map_hide.append(g)
		var ek: IconPad = eye.get_child(0)
		ek.set_kind("eyeoff" if map_hide.has(g) else "eye")
		l.add_theme_color_override("font_color", TXT if not map_hide.has(g) else Color(SUB, 0.5))
		m.refresh())
	var pin: Button = _mini(r, "pin", "pin_" + g)
	m.pins[g] = [pin, pin.get_child(0)]
	pin.pressed.connect(func() -> void:
		m.go_near(g))


# زر صغير بأيقونة
func _mini(parent: Node, ic: String, nm: String) -> Button:
	var b: Button = _button(parent, "", Color("245563"), func() -> void:
		pass)
	b.name = nm
	b.custom_minimum_size = Vector2(40, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var k: IconPad = IconPad.new()
	k.kind = ic
	k.bare = true
	k.fit = true
	k.tone = Color("245563")
	k.size = Vector2(28, 28)
	k.position = Vector2(6, 6)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(k)
	return b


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
	options.open()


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


# ============ قائمة البدء ============

func to_menu() -> void:
	_save()
	deal.reset()
	life.reset()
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
	hour = 17.2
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
	if mode == "menu":
		front.menu()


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
	front.clear()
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
	toast("هلا %s! %s" % [pname, "اتبع الأسهم الصفرة للمزاد" if st.is_empty() else "نورت المدينة"])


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
	life.reset()
	kit.has = false
	kit.cans = 0
	tasks.load_from({})
	panels.notes = []
	panels.fresh_n = 0
	radio_on = false
	jobs.stat = {"taxi": 0, "food": 0, "sum": 0}
	trade.stock = []
	trade.lot = {}
	trade.au = {}
	trade.talk = {}
	trade.lot_seed = randi() % 100000
	trade.lot_sold = []


# ترتيب شنو ينشاف من الأزرار
func _hud() -> void:
	var show: bool = mode == "play" and dialog == null and not scene.on and not front.busy() and cam_kind != 3
	# قائمة جانبية مفتوحة: الخريطة والدردشة والمهمة تبقى مبينة على اليسار
	var half: bool = mode == "play" and dialog != null and dlg_side and focus.is_empty() and not scene.on and not front.busy() and cam_kind != 3
	for q in hud:
		q.visible = show or half and (q == mini or q == profile or q == chat_box or q == b_chat or q == chat_lbl or q == task_lbl and task_lbl.text != "")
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


# دقة رسم المدينة حسب الجودة. الأزرار تبقى دائماً بدقة الشاشة الكاملة
func _view_size() -> void:
	view.size = get_viewport().get_visible_rect().size
	var px: Vector2 = Vector2(get_window().size) * gfx_scale()
	sv.size = Vector2i(maxi(64, int(px.x)), maxi(64, int(px.y)))


func set_quality(q: int) -> void:
	quality = q
	Human.bias = 1 if q == 0 else 0
	var lv: int = 0 if q == 2 else 1
	if cars.lite != lv:
		cars.lite = lv
		if car_node != null:
			show_car(my_car())
	gfx_apply()


# الأفضل لهذا الجهاز: حسب آخر جودة نزل إلها التلقائي
func best_q() -> int:
	var ram: float = float(OS.get_memory_info().get("physical", 0)) / 1073741824.0
	if ram > 0.0 and ram < 4.5:
		return 0
	return 1 if ram < 7.5 else 2


# أعلى شي يسمح بيه الشريط، حتى الجهاز الضعيف ما ينخنگ
func gfx_max() -> Dictionary:
	return [{"far": 420.0, "scale": 0.85}, {"far": 540.0, "scale": 1.0}, {"far": 600.0, "scale": 1.0}][maxi(quality, best_q())]


func gfx_far() -> float:
	return clampf(float(gfx.get("far", QUALITY[quality]["far"])), 180.0, gfx_max()["far"])


func gfx_scale() -> float:
	return clampf(float(gfx.get("scale", QUALITY[quality]["scale"])), 0.5, 1.0)


func gfx_crowd() -> float:
	return clampf(float(gfx.get("crowd", [0.55, 0.85, 1.0][quality])), 0.2, 1.0)


func gfx_apply() -> void:
	var d: Dictionary = QUALITY[quality]
	_view_size()
	var fr: float = gfx_far()
	city.ranges(fr, float(d["det"]))
	show_cars = roundi(14.0 * gfx_crowd()) if gfx.has("crowd") else int(d["cars"])
	show_peds = roundi(10.0 * gfx_crowd()) if gfx.has("crowd") else int(d["ped"])
	near_cars = float(d["near"])
	if gfx.has("near"):
		near_cars = maxf(near_cars, 26.0) if gfx["near"] else 0.0
	view.material = smooth_mat if gfx.get("smooth", quality > 0 or fps_ok) else null
	if near_cars > 0.0:
		for i in traffic.size():
			if not traffic[i].has("full"):
				_traffic_full(i)
		M3d.let_go()


# ============ اللمس ============

func _hit_ctl(c: Control, p: Vector2) -> bool:
	return c.visible and c.get_global_rect().grow(10.0).has_point(p)


func _input(event: InputEvent) -> void:
	if not ready_ok:
		return
	if front.busy() or life.out > 0.0:
		return
	if edit_on:
		_edit_input(event)
		return
	if cam_kind == 3 and mode == "play" and dialog == null and event is InputEventScreenTouch and event.pressed:
		# بدون أزرار: أول لمسة ترجّعها
		cam_kind = 0
		_hud()
		return
	if dialog != null or mode == "menu":
		# سحب على النص الفاضي يدوّر الكاميرا حول اللاعب أو السيارة
		if event is InputEventScreenDrag and (dlg_side or dialog == null) and (dialog == null or event.position.x < ui.size.x * 0.57):
			if mode == "play" and focus.is_empty():
				yaw -= event.relative.x * 0.006 * sens.x
				tilt = clampf(tilt + event.relative.y * 0.005 * sens.y, -0.75, 1.2)
				yaw_hold = 1.2
			else:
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
			for q in pads:
				if pads[q]["n"] is IconPad and _hit_ctl(pads[q]["n"], p):
					pads[q]["n"].press()
					break
			if _hit_ctl(mini, p):
				open_map.call_deferred()
			elif _hit_ctl(b_menu, p):
				panels.menu.call_deferred()
			elif _hit_ctl(b_bag, p):
				panels.bag.call_deferred()
			elif _hit_ctl(b_bell, p):
				panels.inbox.call_deferred()
			elif _hit_ctl(b_list, p):
				panels.tasks.call_deferred()
			elif _hit_ctl(b_book, p):
				panels.guide.call_deferred()
			elif _hit_ctl(b_dots, p):
				_open_ring.call_deferred("")
			elif _hit_ctl(b_cam, p):
				_next_cam()
			elif dial.hit(p) == 0:
				dial.press(0)
				_use_can()
			elif dial.hit(p) == 1:
				dial.press(1)
				_use_tools()
			elif b_jump.visible and _hit_ctl(b_jump, p):
				_hop()
			elif _hit_ctl(profile, p):
				panels.profile.call_deferred()
			elif in_car and _hit_ctl(b_horn, p):
				sounds.hit("horn")
				net.horn()
			elif _hit_ctl(b_chat, p) or _hit_ctl(chat_box, p):
				open_chat.call_deferred()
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
			elif in_car and _hit_ctl(b_side, p):
				side_id = i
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
				if not run_lock:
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
			if i == side_id:
				side_id = -1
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
			yaw -= event.relative.x * 0.006 * sens.x
			tilt = clampf(tilt + event.relative.y * 0.005 * sens.y, -0.75, 1.2)
			yaw_hold = 1.2


func _open_ring(kind: String = "") -> void:
	if (dialog != null and kind == "") or mode != "play":
		return
	if dialog != null:
		dialog.queue_free()
	sounds.hit("click")
	run_lock = false
	var b := ColorRect.new()
	b.color = Color(0, 0, 0, 0.12)
	b.size = ui.size
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(b)
	dialog = b
	dlg_side = false
	dlg_close = close_now
	focus = {}
	var r := Ring.new()
	r.game = self
	r.mode = kind
	r.size = ui.size
	b.add_child(r)
	r.setup()
	_hud()


func _use_can() -> void:
	if kit.can_button():
		kit.pour()
	elif kit.cans > 0:
		toast("عندك %d دبة، تستعملها لما يخلص البانزين" % kit.cans)
	else:
		toast("ما عندك دبات. تنباع بمحطات البانزين")


func _use_tools() -> void:
	if absf(v) > 2.0:
		toast("وقّف السيارة أول حتى تصلحها")
	elif kit.have("tools") > 0:
		kit.use("tools")
	else:
		toast("ما عندك عدة تصليح. تنباع عند الفيتر حمودي بلايس")


# مفتاح السيارة: يشغّل المحرك أو يطفيه
func engine(on: bool) -> void:
	var k: String = my_car()["k"]
	if k == "bike":
		return
	if on:
		if my_car()["f"] <= 0.0:
			toast("ماكو بانزين، المحرك ما يشتغل")
			return
		eng_off = false
		eng_t = 1.3
		sounds.hit("start2" if k in ["super", "race", "gt", "roadster", "tour", "chopper"] else "start1", 0.82 if float(Cars.DATA[k]["l"]) > 3.0 else (1.15 if Cars.TWO.has(k) else 1.0))
	else:
		eng_off = true
		sounds.hit("stop")


func engine_on() -> bool:
	return not eng_off and my_car()["f"] > 0.0 and my_car()["k"] != "bike"


func lamp() -> float:
	return 0.0 if light_on == 2 else (maxf(dark, 0.9) if light_on == 1 else dark)


func toggle_light() -> void:
	light_on = 2 if lamp() > 0.3 else 1
	sounds.hit("switch")
	toast("اللايت مشغول" if light_on == 1 else "اللايت مطفي")
	_sky_update(0.0)


func _can_hop() -> bool:
	return not in_car and absf(me_vy) < 0.1 and ent.is_empty() and buddy.st == "" and not rides.on_boat() and wash.hold == "" and me_path.is_empty() and not hotel.sleeping and not hotel.busy and not life.busy() and (me_pose == "" or me_pose.begins_with("d")) and me_node.hop_t < 0.0


# يركض: قفزة لگدام. واگف: بمكانه وإيديه فوگ
func _hop() -> void:
	if not _can_hop():
		return
	stop_dance()
	still = 0.0
	idle_show = 0.0
	me_act_t = 0.0
	var fn: float = city.fence_at(me_x, me_z, me_h, me_abs()) if me_x < City.WX else 0.0
	if fn > 0.0:
		# قفزة فوگ حافة السطح
		me_y = 0.03
		me_vy = sqrt(2.0 * 9.8 * (fn + 0.32))
		me_v = maxf(me_v, 2.8)
		vault = true
	elif (me_v > 1.2 or joy.length() > 0.3) and _grab_edge():
		sounds.hit("jump")
		return
	me_node.hop(me_v > 2.6)
	sounds.hit("jump")
	hopping = true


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
	tasks.did("place", 1.0, id)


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
	if a.begins_with("deal_"):
		deal.act(a, int(near_act.get("id", 0)))
		return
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
			maker.open("shop")
		"dj":
			music.open()
		"clinic_heal":
			menus.open_clinic()
		"clinic_new":
			maker.open("buy")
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


# الشخص الي أباوع عليه وهو گدامي: من الشارع، المحل، أو لاعب
func _facing() -> Dictionary:
	var p: Vector2 = pos2()
	var best: Dictionary = {}
	var top: float = 1000.0
	var l: Array = []
	for q in peds:
		if q["id"] >= 0:
			l.append({"ty": "ped", "q": q, "x": q["x"], "z": q["z"]})
	for n in shops.cur.get("npcs", []) + jobs.people():
		if is_instance_valid(n["g"]) and n["g"].visible:
			l.append({"ty": "npc", "q": n, "x": n["x"], "z": n["z"]})
	for id in net.players:
		var w: Vector2 = net.where(id)
		l.append({"ty": "player", "q": net.players[id], "x": w.x, "z": w.y})
	for e in l:
		var d := Vector2(float(e["x"]) - p.x, float(e["z"]) - p.y)
		var r: float = d.length()
		if r > 6.0 or r < 0.05:
			continue
		var to: float = atan2(d.x, d.y)
		# وين تباوع الكاميرا، أو وين وجه اللاعب
		var off: float = minf(absf(angle_difference(cam_h + yaw, to)), absf(angle_difference(me_h, to)) + 0.12)
		if off > 0.75:
			continue
		var k: float = off * 4.0 + r * 0.45
		if k < top:
			top = k
			best = e
	return best


func hello() -> void:
	if me_act_t > 0.5:
		return
	var e: Dictionary = _facing()
	var t: String = ["السلام عليكم", "هلا بيك", "شلونك؟", "الله بالخير"].pick_random()
	if e.get("ty", "") == "player":
		t = "السلام عليكم " + str(e["q"]["n"])
	elif e.is_empty():
		t = "السلام عليكم"
	act_me("wave", t)
	if e.is_empty():
		return
	tasks.did("hello")
	if not in_car and not me_pose.begins_with("d"):
		me_h = atan2(float(e["x"]) - me_x, float(e["z"]) - me_z)
	# بس هو يرد. اللاعب الحقيقي يرد بنفسه
	var fem: bool = gender == "f"
	if e["ty"] == "ped":
		_ped_say(e["q"], Talk.one(Talk.BACK, e["q"]["fem"], fem, pname))
	elif e["ty"] == "npc":
		shops.say(e["q"], Talk.one(Talk.BACK, shops.fem_of(e["q"]), fem, pname), "wave")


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
	# آخر ثلاث رسائل
	chat_lbl.text = "\n".join(PackedStringArray(l.slice(-3))) if not chat_off else ""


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
func ground_y(p: Vector2, y: float = INF) -> float:
	if p.x > City.WX + 200.0:
		return 0.03
	var b: float = city.floor_y(p.x, p.y, y)
	if posts != null and not posts.down.is_empty():
		b += posts.lift(p.x, p.y)
	return maxf(b, ships.floor_y(p.x, p.y, y)) if ships != null and y != INF else b


# ميلان السيارة على الأرض: صعود ونزول وجنب
func lean(x: float, z: float, y: float, h: float, l: float) -> Vector3:
	if x > City.WX + 200.0:
		return Vector3(0, h, 0)
	var s: float = sin(h)
	var c: float = cos(h)
	var a: float = ground_y(Vector2(x + s * l * 0.6, z + c * l * 0.6), y + 0.9)
	var b: float = ground_y(Vector2(x - s * l * 0.6, z - c * l * 0.6), y + 0.9)
	var e: float = city.floor_y(x + c * 0.8, z - s * 0.8, y + 0.9)
	var f: float = city.floor_y(x - c * 0.8, z + s * 0.8, y + 0.9)
	return Vector3(clampf(-atan2(a - b, l * 1.2), -0.75, 0.75), h, clampf(atan2(e - f, 1.6), -0.6, 0.6))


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


func foot_y(p: Vector2, ps: String, y: float = INF) -> float:
	if p.x > City.WX + 200.0:
		return 0.03
	if ps == "sit" or ps == "eat":
		return sit_y(p.x, p.y)
	return ground_y(p, y)


# ارتفاع رجلي الحقيقي
func me_abs() -> float:
	return me_g + me_y


func _stand_up() -> void:
	me_pose = ""
	me_path = []
	me_after = Callable()
	me_wait = 0.0
	if not me_seat.is_empty():
		me_seat["by"] = null
		# كرسي المطعم نگوم من وراه
		me_z = float(me_seat["z"]) - cos(me_seat["h"]) * 0.95
		me_seat = {}
	if is_instance_valid(plate):
		plate.queue_free()
	plate = null
	if heal_add > 0.0:
		life.heal(heal_add)
	heal_add = 0.0


# يمشي لطاولة فاضية ويكعد ياكل
func dine(h: float, cols: Array) -> void:
	heal_add = h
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


# يرجع true إذا اللاعب مشغول بحركة تلقائية
# صوت الخطوة لما القدم تلمس الگاع فعلاً، وحسب الأرضية
func _step_sound() -> void:
	if me_node.steps == me_steps:
		return
	me_steps = me_node.steps
	# بالهوا ماكو خطوات
	if me_node.hop_t >= 0.0 or hopping:
		return
	var kind: String = "road"
	if shops.inside or hotel.in_room():
		kind = "tile"
	elif me_abs() > -900.0 and city.soil(me_x, me_z) > 0:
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
		life.heal(heal_add * k)
		heal_add *= 1.0 - k
		if int(was / 2.2) != int(me_wait / 2.2):
			sounds.hit("eat", randf_range(0.9, 1.1))
		if me_wait <= 0.0 or (joy.length() > 0.5 and me_wait < 7.5):
			_stand_up()
			toast("بالعافية! الدم صار %d%%" % roundi(life.blood))
		return true
	if me_pose == "sit":
		Cars.pose(me_node, "sit", tm)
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


func xp_need() -> float:
	return 150.0 + (level - 1) * 110.0


# الشغلات الجانبية (محلات، مشي بالسيارة) نص خبرة. المهمات تحسبها jobs وحدها
func add_xp(a: float, full: bool = false) -> void:
	xp += a if full else a * 0.5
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
	me_g = foot_y(Vector2(me_x, me_z), me_pose, me_abs() + 0.3 if me_g > 0.5 else INF)
	me_node.position = Vector3(me_x, me_abs(), me_z)
	me_node.rotation.y = me_h
	if car_node != null and in_car:
		_make_car()
	else:
		net.push_card()
	profile.queue_redraw()


func _toggle_car() -> void:
	if run_lock:
		_unlock()
	if buddy.press() or life.busy():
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
	var pn: int = park.near()
	if pn >= 0:
		park.swap(pn)
	elif Vector2(me_x - car_x, me_z - car_z).length() > 9.0:
		return
	_enter_car()


# ============ الحركة ============

func pos2() -> Vector2:
	if mode == "menu":
		return stage_p
	return Vector2(car_x, car_z) if in_car else Vector2(me_x, me_z)


# وضعية اللاعب مثل ما يشوفها الباقين
func pose_now() -> String:
	if life.down > RISE or life.out > 3.5:
		return "down"
	if me_node.hop_t >= 0.0:
		return "j1" if me_node.hop_run else "j0"
	if me_pose == "" and (still > 4.0 or idle_show > 0.0):
		return "i%d" % idle_i
	return me_pose


# باقي هالكد من وقت الوگعة: يبدي يگوم
const RISE := 2.7


func _lie() -> void:
	me_v = 0.0
	me_pose = ""
	if life.down > RISE or life.out > 3.5:
		me_node.state("down")
		return
	if me_node.rag != null and me_node.rag.up < 0.0:
		# يگوم من المكان الي وصله جسمه، مو من مكان الضربة
		var r: Array = me_node.rag.rise()
		var q: Vector3 = _hit(r[0].x, r[0].y, 0.4, 1)
		me_x = r[0].x + q.x
		me_z = r[0].y + q.y
		me_h = r[1]
	me_node.state("idle")


# كلمة كبيرة بنص الشاشة
func big(t: String) -> void:
	big_lbl.text = t
	big_lbl.modulate.a = 1.0
	big_lbl.move_to_front()


func note(t: String, go: String = "") -> void:
	panels.note(t, go)


func clock_text() -> String:
	return "%02d:%02d  %s" % [int(hour), int(fmod(hour, 1.0) * 60.0), _period()]


# زر الكاميرا: عادية، بعيدة، قريبة، وبدون أزرار للتصوير
func _next_cam() -> void:
	cam_kind = (cam_kind + 1) % 4
	if cam_kind == 3:
		toast("بدون أزرار، المس الشاشة حتى ترجع")
	else:
		toast(["الكاميرا عادية", "الكاميرا بعيدة", "الكاميرا قريبة"][cam_kind])
	_hud()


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
	cc["load"] = jobs.crate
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
func _hit(x: float, z: float, r: float, who: int = 0, y: float = NAN) -> Vector3:
	var px: float = x
	var pz: float = z
	var h: float = 0.0
	if x > City.WX + 200.0:
		y = 0.0
	elif is_nan(y):
		y = me_abs() if who == 1 else car_gy if who == 2 and absf(x - car_x) + absf(z - car_z) < 9.0 else city.floor_y(x, z)
	if ships != null and who != 2:
		var sp: Vector3 = ships.push(px, pz, r, y, who == 0)
		px += sp.x
		pz += sp.y
		h = sp.z
	var ci: int = floori(x / C)
	var cj: int = floori(z / C)
	for a in range(ci - 1, ci + 2):
		for b in range(cj - 1, cj + 2):
			if y > 5.0 and who > 0:
				continue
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
	# البنايات والأسيجة المايلة: ندور بس يمنا
	var bl: Variant = city.obb_h.get(floori(px / City.HASH) * 4096 + floori(pz / City.HASH))
	if bl != null:
		var ob: PackedFloat32Array = city.obb
		var tall: float = 0.2 if who == 0 else 1.7
		for n in bl:
			var k: int = n * 8
			if who == 1 and y > ob[k + 7] - 0.3 and y < ob[k + 7] + 0.4 and city.fence.has(n):
				# واگف على السطح: الحافة تمنعه يوگع وهو يمشي، بس القفزة تعبر
				var fx: float = px - ob[k]
				var fz: float = pz - ob[k + 1]
				var fu: float = fx * ob[k + 4] - fz * ob[k + 5]
				var fw: float = fx * ob[k + 5] + fz * ob[k + 4]
				if absf(fu) < ob[k + 2] and absf(fw) < ob[k + 3]:
					var cu: float = clampf(fu, -ob[k + 2] + 0.24 + r, ob[k + 2] - 0.24 - r)
					var cw: float = clampf(fw, -ob[k + 3] + 0.24 + r, ob[k + 3] - 0.24 - r)
					if cu != fu or cw != fw:
						h = 1.0
						px = ob[k] + cu * ob[k + 4] + cw * ob[k + 5]
						pz = ob[k + 1] - cu * ob[k + 5] + cw * ob[k + 4]
				continue
			if y > ob[k + 7] - 0.42 or y + tall < ob[k + 6]:
				continue
			var dx: float = px - ob[k]
			var dz: float = pz - ob[k + 1]
			var c: float = ob[k + 4]
			var s: float = ob[k + 5]
			var u: float = dx * c - dz * s
			var w: float = dx * s + dz * c
			var hx: float = ob[k + 2]
			var hz: float = ob[k + 3]
			var qx: float = clampf(u, -hx, hx)
			var qz: float = clampf(w, -hz, hz)
			var ex: float = u - qx
			var ez: float = w - qz
			var d2: float = ex * ex + ez * ez
			if d2 >= r * r:
				continue
			h = 1.0
			if d2 > 0.000001:
				var l: float = sqrt(d2)
				u = qx + ex / l * r
				w = qz + ez / l * r
			elif hx - absf(u) < hz - absf(w):
				u = (hx + r) * (1.0 if u >= 0.0 else -1.0)
			else:
				w = (hz + r) * (1.0 if w >= 0.0 else -1.0)
			px = ob[k] + u * c + w * s
			pz = ob[k + 1] - u * s + w * c
	if who > 0 and y < city.land_y(px, pz) + 3.5:
		# جذوع الشجر والنخل وأعمدة الضوا: دوائر صغيرة محفوظة بمربعات 10 متر
		var gx: int = floori(px / 10.0)
		var gz: int = floori(pz / 10.0)
		for a in range(gx - 1, gx + 2):
			for b in range(gz - 1, gz + 2):
				var lp: Variant = city.poles.get(a * 10000 + b)
				if lp == null:
					continue
				for q in lp:
					var dx: float = px - q.x
					var dz: float = pz - q.y
					var rr: float = r + q.z
					var d2: float = dx * dx + dz * dz
					if d2 < rr * rr:
						var l: float = maxf(sqrt(d2), 0.001)
						px = q.x + dx / l * rr
						pz = q.y + dz / l * rr
						h = 1.0
	if px > City.WX + 200.0:
		return Vector3(px - x, pz - z, h)
	if (px < -10.0 or px > City.WX + 10.0 or pz < City.NORTH or pz > City.WZ + 10.0) and (ships == null or ships.on < 0):
		h = 1.0
		px = clampf(px, -10.0, City.WX + 10.0)
		pz = clampf(pz, City.NORTH, City.WZ + 10.0)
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
	if me_node != null:
		me_node.calm = mode == "menu" or dialog != null
	idle_show = maxf(0.0, idle_show - dt)
	front.step(dt)
	life.update(dt)
	big_lbl.modulate.a = move_toward(big_lbl.modulate.a, 0.0, dt * 0.9)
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
		ships.update(dt)
		_steering(dt)
		_follow_dance(dt)
		if scene.on:
			pass
		elif life.busy() and not in_car:
			_lie()
		elif rides.step(dt):
			pass
		elif buddy.step(dt):
			pass
		elif _entering(dt):
			pass
		elif _climb_step(dt):
			pass
		elif dialog == null:
			if in_car:
				_drive(dt)
			elif not _auto(dt):
				_walk(dt)
			wash.spraying = spray_id >= 0 and wash.hold != ""
		elif me_pose.begins_with("d") and me_act_t <= 0.0:
			me_node.dance_on(int(me_pose.substr(1)))
		elif not in_car and maker.on():
			pass
		elif not in_car and idle_show > 0.0:
			me_node.dance_on(6 + idle_i)
		elif not in_car:
			Cars.pose(me_node, me_act if me_act_t > 0.0 else (me_pose if me_pose != "" else "idle"), tm)
		if not scene.on:
			_push_people()
		_height(dt)
		_sea_step(dt)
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
		if maker.on():
			if maker.tab != "move":
				Cars.pose(me_node, "idle", tm)
		else:
			if me_act_t <= 0.0 and fmod(tm, 13.0) < 0.05:
				me_act = "wave"
				me_act_t = 2.2
			if me_act_t > 0.0:
				Cars.pose(me_node, me_act, tm)
			else:
				me_node.dance_on(6 + idle_i)
		if dialog == null and not front.busy():
			_heal(dt)
		if not gfx_ok and not gfx_busy and dialog == null and not front.busy():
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
		if mode == "play" and net.online():
			_unstack_car()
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


func _sound(_dt: float) -> void:
	var on: bool = dialog == null and mode == "play"
	var gas: bool = gas_id >= 0 and not eng_off
	var k: String = my_car()["k"]
	eng_t = maxf(0.0, eng_t - _dt)
	var sp: float = absf(v if in_car else buddy.speed())
	var fr: float = clampf(sp * 3.6 / float(Cars.DATA[k]["mx"]), 0.0, 1.0)
	var gs: Array = [0.0, 0.13, 0.27, 0.44, 0.64, 1.01]
	var gi: int = 0
	while gi < 4 and fr >= gs[gi + 1]:
		gi += 1
	var rev: float = 0.55 + 0.75 * (fr - gs[gi]) / (gs[gi + 1] - gs[gi]) + gi * 0.07 if sp > 0.6 else 0.45
	rpm = lerpf(rpm, rev, minf(1.0, _dt * 7.0))
	if buddy.st == "sit" and buddy.live():
		k = buddy.kind()
	var run: bool = ((in_car and engine_on() and eng_t <= 0.0) or buddy.st == "sit") and on and k != "bike"
	var big: bool = float(Cars.DATA[k]["l"]) > 3.0
	var two: bool = Cars.TWO.has(k)
	# الواگف صوت مسجل، وكل ما يسرع يدخل عليه صوت الدورات
	var move: float = 1.0 if two else clampf((sp - 0.4) / 6.0, 0.35 if gas else 0.0, 1.0)
	sounds.level("engine", (0.55 if gas else 0.3) * move if run else (0.34 if rides.bst == "go" and on else 0.0), (1.2 if rides.on_boat() else 1.35 if two else (0.62 if big else 0.85)) * (0.55 + rpm))
	sounds.level("idle", (0.6 - 0.35 * move) if run and not two and not big else 0.0, 0.82 + rpm * 0.55)
	sounds.level("truck", (0.62 - 0.3 * move) if run and big else 0.0, 0.8 + rpm * 0.4)
	sounds.level("radio", 0.8 * music.from_car() if (radio_on and not music.on and mode == "play") else 0.0)
	sounds.level("menu", 0.55 if mode == "menu" and not maker.on() else 0.0)
	sounds.level("spray", 0.75 if (wash.spraying and wash.hold == "water") else 0.0)
	sounds.level("foam", 0.8 if (wash.spraying and wash.hold == "foam") else 0.0)
	var closed: float = 0.4 if in_car or shops.inside else 1.0
	sounds.level("rain", 0.75 * closed * rain_a)
	var night: bool = hour > 20.0 or hour < 6.0
	var out: float = 1.0 if mode == "play" else 0.0
	sounds.level("city", (0.12 if night else 0.3) * (0.5 if in_car or shops.inside else 1.0) * out)
	sounds.level("night", (0.42 if night else 0.0) * closed * (1.0 - rain_a) * out)
	# النهر ينسمع كل ما تقرب من ضفته
	sounds.level("river", sea_k * 0.5 * closed * out)
	# رعد ويه المطر، كل مرة صوت
	if rain_a > 0.6 and mode == "play":
		boom_t -= _dt
		if boom_t <= 0.0:
			boom_t = randf_range(14.0, 34.0)
			sounds.hit("thunder%d" % randi_range(1, 3), randf_range(0.9, 1.05))


func _drive(dt: float) -> void:
	var c: Dictionary = my_car()
	var d: Dictionary = Cars.DATA[c["k"]]
	var grip: float = WEATHER[weather]["grip"]
	var power: float = 0.62 + 0.38 * c["e"]
	var mx: float = d["mx"] / 3.6 * power * (0.88 if int(c["m"]["h"]) == 3 else 1.0)
	var hung: bool = buddy.towed()
	var mine: bool = in_car and dialog == null and ent.is_empty()
	var dead: bool = c["f"] <= 0.0
	if dead:
		empty_t -= dt
		if empty_t <= 0.0 and not hung and in_car:
			empty_t = 14.0
			toast("خلص البانزين وانطفى المحرك! " + ("اضغط أيقونة البانزين" if kit.cans > 0 else "اطلب سطحة أو خلي صاحبك يسحبك"))
	elif c["b"] <= 0.06:
		# السيارة متهلهلة: تمشي على كيف لحد ما تتصلح
		mx = minf(mx, 7.0)
		slow_t -= dt
		if slow_t <= 0.0 and in_car and not hung:
			slow_t = 16.0
			toast("السيارة تعبانة وتمشي على كيف. " + ("اضغط أيقونة التصليح" if kit.have("tools") > 0 else "روح للفيتر أو اشتري عدة تصليح"))
	if buddy.pulling():
		# وراه سيارة: أثقل وأهدأ
		power *= 0.85 if c["k"] == "semi" else 0.6
		mx = minf(mx, 19.5)
	var ds: float = absf(v) * dt if not hung else 0.0
	if c["k"] == "bike":
		c["f"] = 1.0
	elif not eng_off:
		c["f"] = maxf(0.0, c["f"] - ds / (90000.0 if Cars.TWO.has(c["k"]) else 75000.0))
	c["d"] = maxf(0.0, c["d"] - ds / 14000.0)
	c["e"] = maxf(0.05, c["e"] - ds / 400000.0)
	var off: bool = eng_off and c["k"] != "bike"
	var gas: bool = gas_id >= 0 and mine and not dead and not off
	var brake: bool = brake_id >= 0 and mine and (not (dead or off) or v > 0.0)
	if off and gas_id >= 0 and mine:
		slow_t -= dt
		if slow_t <= 0.0:
			slow_t = 5.0
			toast("المحرك مطفي. شغّله من المفتاح بدائرة النقاط")
	var pull: bool = side_id >= 0 and mine and not hung
	var jx: float = joy.x if mine else 0.0
	if buddy.held() or jobs.busy() or deal.held() or life.out > 0.0:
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
	if (dead or off) and brake:
		v = maxf(0.0, v)
	if pull:
		# الهندبريك يقفل التايرات الورانية: تبطي وتفلت بالدورة
		v = move_toward(v, 0.0, 7.5 * grip * dt)
	brake_k = 1.0 if (brake and v > -0.2) or pull else 0.0
	# الطلعة تسحب والنزلة تدفع
	if absf(car_rx) > 0.02 and (absf(v) > 0.4 or gas):
		v += sin(car_rx) * 6.0 * dt
	v = clampf(v, -7.0, maxf(mx * 1.08, v - 6.0 * dt))
	# زاوية التايرات تقل بالسرعة، والاستدارة محدودة بتماسك الشارع
	var two: bool = Cars.TWO.has(c["k"])
	var base: float = float(d["l"]) * (1.28 if not two else 1.35)
	# أقصى استدارة بهذي السرعة: من زاوية التاير بالبطيء، ومن تماسك الشارع بالسريع.
	# الستيرن يقسمها بالتساوي، فكل درجة لفة تفرق وما يصير فجأة
	var lim: float = 11.5 * lerpf(0.65, 1.0, grip) / maxf(absf(v), 3.0)
	if pull and absf(v) > 4.0:
		lim *= 1.45
	var top: float = minf(absf(v) * tan(0.62) / base, lim)
	yaw_r += (steer * top * signf(v) - yaw_r) * minf(1.0, dt * 9.0)
	var yr: float = yaw_r
	var dh: float = -yr * dt
	car_h += dh
	# السرعة تبقى باتجاهها القديم، والتايرات ترجعها: هذا هو الانزلاق
	var nv: float = v * cos(dh) - slip * sin(dh)
	slip = slip * cos(dh) - v * sin(dh)
	v = nv
	var hold: float = (1.7 if pull else 8.5 if not brake else 5.0) * grip * grip / (1.0 + absf(v) * 0.028)
	slip *= exp(-hold * dt)
	if absf(slip) < 0.02:
		slip = 0.0
	var fx: float = sin(car_h)
	var fz: float = cos(car_h)
	km += absf(v) * dt / 1000.0
	if km >= 1.0:
		km -= 1.0
		add_xp(10.0)
	tasks.did("km", absf(v) * dt / 1000.0)
	# يمين السيارة هو (cos, -sin) والانزلاق عليه
	car_x += (fx * v + fz * slip) * dt
	car_z += (fz * v - fx * slip) * dt
	Cars.sway(car_node, (v - last_v) / maxf(dt, 0.001), v * yr, dt)
	last_v = v
	# صرير التاير: هندبريك أو دورة حادة أو بريك قوي
	skid_cd -= dt
	if skid_cd <= 0.0 and in_car and not two and absf(v) > 7.0:
		if pull or absf(slip) > 3.2:
			sounds.hit("skid1", randf_range(0.92, 1.06))
			skid_cd = 0.85
		elif brake and v > 13.0:
			sounds.hit("skid2", randf_range(0.92, 1.06))
			skid_cd = 1.6
	var hl: float = d["l"]
	var hw: float = d["w"]
	var co: float = d.get("off", 0.0)
	var spots: Array = [hl - hw + co, -hl + hw + co]
	if hl > 3.0:
		spots.append(0.0)
	for o in spots:
		var q: Vector3 = _hit(car_x + fx * o, car_z + fz * o, hw + 0.05, 2)
		if q.z > 0.0:
			var way := Vector2(fx, fz) * signf(v)
			if absf(v) > 1.5 and posts.strike(car_x + fx * o + way.x * hw, car_z + fz * o + way.y * hw, way, absf(v)):
				# العمود وگع: السيارة تكمل وتخسر من سرعتها
				c["b"] = maxf(0.05, c["b"] - absf(v) * 0.0018)
				jobs.bump(absf(v) * 0.5)
				v *= 0.72
				hit_cd = 0.6
				continue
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
				life.hurt(im)
				sounds.hit("hit", clampf(1.4 - im / 30.0, 0.7, 1.3))
			v *= 0.25 if im > 3.0 else 0.97
			slip *= 0.5
	for t in traffic:
		if t["id"] < 0:
			continue
		var td: Dictionary = Cars.DATA[t["k"]]
		if _car_touch(hl, hw, co, t["x"], t["z"], t["h"], td["l"], td["w"]):
			if absf(v) > 4.0 and hit_cd < 0.0:
				hit_cd = 0.6
				c["b"] = maxf(0.05, c["b"] - absf(v) * 0.0025)
				jobs.bump(absf(v))
				life.hurt(absf(v))
				sounds.hit("hit", 1.1)
			v *= 0.45
			crowd.car_hit(t["id"])
	for b in net.car_boxes() + park.boxes():
		if _car_touch(hl, hw, co, b[0], b[1], b[2], b[3], b[4]):
			if absf(v) > 4.0 and hit_cd < 0.0:
				hit_cd = 0.6
				c["b"] = maxf(0.05, c["b"] - absf(v) * 0.0025)
				jobs.bump(absf(v))
				life.hurt(absf(v))
				sounds.hit("hit", 1.0)
			v *= 0.5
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
			eng_off = false
			eng_t = 9.0
			light_on = 0
			if radio_auto and not music.on and my_car()["k"] != "bike":
				radio_on = true
		if ent.has("shut"):
			ent["shut"] = float(ent["shut"]) - dt
			seat_k = 0.0
			if ent["shut"] <= 0.0:
				if not two:
					_shut_sound()
				ent = {}
				eng_t = 0.0
				if my_car()["f"] > 0.0:
					engine(true)
				_save()
		return true
	var o0: float = 0.1 if two else 0.45
	var o1: float = o0 + float(Cars.times(car_node.get_meta("driver"))["d"])
	if in_car:
		door_k = 0.0 if two else 1.0
		if t > o0:
			in_car = false
			if engine_on():
				sounds.hit("stop")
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
				_shut_sound()
				ent.erase("snd")
	if t > (o1 + 0.05 if two else o1 + 0.75):
		ent = {}
		seat_k = 0.0
		door_k = 0.0
		me_node.off_board()
		_save()
	return true


func _shut_sound() -> void:
	sounds.hit("door_truck" if float(Cars.DATA[my_car()["k"]]["l"]) > 3.0 else "door")


func _walk(dt: float) -> void:
	var l: float = joy.length()
	if hotel.sleeping or hotel.busy or life.busy():
		l = 0.0
	var hungry: bool = life.blood < 12.0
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
	if me_node.hop_t >= 0.0:
		# بالهوا: القفزة لگدام تحافظ على سرعتها، والقفزة بالمكان ما تمشي
		want = maxf(me_v, 5.2) if me_node.hop_run and me_node.hop_t > 0.05 else (me_v if me_node.hop_run else (2.4 if l > 0.3 else 0.0))
		still = 0.0
	# بالقفزة: إذا وصل لحافة يمسكها
	if (me_node.hop_t > 0.08 or me_y > 0.3 and not vault) and l > 0.3 and _grab_edge():
		return
	# فوگ السيارة يمشي على كيفه حتى ما يطفر من الجهة الثانية
	if vault:
		want = maxf(me_v, 2.8)
		if me_y <= 0.02:
			vault = false
	elif me_y > 0.3:
		want = me_v if me_vy < -0.05 else minf(want, 2.4)
	elif me_v > 0.5 and absf(me_x) < City.WX:
		# الطلعة تبطئ والنزلة تسرّع شوي
		var ah: float = city.floor_y(me_x + sin(me_h) * 0.7, me_z + cos(me_h) * 0.7, me_abs()) - me_g
		if ah > 0.1:
			want *= clampf(1.15 - ah * 0.9, 0.35, 1.0)
	if perch > 0.0:
		perch -= dt
		want = 0.0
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
	elif me_pose == "" and (still > 4.0 or idle_show > 0.0) and not hotel.sleeping:
		# واگف من 4 ثواني: حركته الي اختارها
		me_node.dance_on(6 + idle_i)
	else:
		Cars.pose(me_node, me_pose if me_pose != "" else "idle", tm)
	still = still + dt if l <= 0.15 and me_v < 0.08 and me_act_t <= 0.0 and me_pose == "" else 0.0
	if l > 0.15:
		idle_show = 0.0
	var p: Vector3 = _hit(me_x, me_z, 0.4, 1)
	me_x += p.x
	me_z += p.y
	for q in _cars_near():
		if _on_top(q):
			continue
		if _push_out(q[0], q[1], q[2], q[3], q[4]) and q[5] != 0.0:
			life.hurt(absf(q[5]), true, Vector2(sin(q[2]), cos(q[2])) * signf(q[5]))


# كل سيارة يمي: مكانها، دورانها، نص طولها وعرضها، سرعتها، ونوعها
func _cars_near() -> Array:
	var out: Array = []
	if not in_car:
		var cd: Dictionary = Cars.DATA[my_car()["k"]]
		out.append([car_x, car_z, car_h, cd["l"], cd["w"], 0.0, my_car()["k"]])
	if ships != null and not ships.crew.is_empty():
		out += ships.block()
	for t in traffic:
		if t["id"] >= 0 and absf(t["x"] - me_x) < 6.0 and absf(t["z"] - me_z) < 6.0:
			var td: Dictionary = Cars.DATA[t["k"]]
			out.append([t["x"], t["z"], t["h"], td["l"], td["w"], float(t["s"]), t["k"]])
	for b in net.car_boxes() + park.boxes():
		if absf(b[0] - me_x) < 6.0 and absf(b[1] - me_z) < 6.0:
			out.append([b[0], b[1], b[2], b[3], b[4], float(b[5]) if b.size() > 5 else 0.0, str(b[6]) if b.size() > 6 else ""])
	return out


# ارتفاع سطح السيارة تحت رجلي: البنيد، السقف، والصندوق. صفر إذا مو فوگها أو عالية هواي
func _roof(q: Array) -> float:
	var d: Dictionary = Cars.DATA.get(q[6], {})
	var top: float = float(d.get("top", 0.0))
	if top <= 0.0 or top > 1.95:
		return 0.0
	var dx: float = me_x - float(q[0])
	var dz: float = me_z - float(q[1])
	var a: float = dx * cos(q[2]) - dz * sin(q[2])
	var b: float = dx * sin(q[2]) + dz * cos(q[2])
	if absf(a) > float(q[4]) + 0.05 or absf(b) > float(q[3]) + 0.05:
		return 0.0
	if top < 1.0:
		return top * 0.86
	if b > float(q[3]) * 0.38:
		return top * 0.66
	if b < -float(q[3]) * 0.60:
		return float(d["deck"][0]) if d.has("deck") else top * 0.7
	return top


# بالقفزة يوصل لفوگها، والي فوگ يبقى يمشي عليها وما تدفعه
func _on_top(q: Array) -> bool:
	var top: float = float(Cars.DATA.get(q[6], {}).get("top", 0.0))
	if top <= 0.0 or top > 1.95:
		return false
	if me_y > 0.35:
		return true
	return me_node.hop_t > me_node.DIP * 0.6 and absf(float(q[5])) < 3.0


# الارتفاع والنزول: يصعد على السيارة، وينزل بالجاذبية لما يطلع من حافتها
func _height(dt: float) -> void:
	if in_car or not ent.is_empty() and ent["st"] != "go" or buddy.st != "" or rides.on_boat() or scene.on:
		me_y = 0.0
		me_vy = 0.0
		hopping = false
		me_g = rides.SIT if rides.on_boat() and rides.bst != "in" else foot_y(Vector2(me_x, me_z), me_pose, me_g + 0.4)
		me_top = me_g
		return
	if not climb.is_empty():
		return
	# الگاع تحتي: درج، رصيف، سطح، أو حافة أوگع منها
	var ab: float = me_abs()
	var ng: float = foot_y(Vector2(me_x, me_z), me_pose, ab)
	var df: float = ng - me_g
	if me_y <= 0.02:
		if df < -0.55:
			me_y = -df
			me_g = ng
			me_vy = 0.0
			me_top = ab
		else:
			me_g = move_toward(me_g, ng, dt * maxf(3.2, absf(df) * 15.0))
	else:
		me_y = maxf(0.0, me_y - df)
		me_g = ng
	var base: float = 0.0
	var on: Array = []
	if (me_y > 0.0 or me_node.hop_t >= 0.0) and not life.busy():
		for q in _cars_near():
			var r: float = _roof(q)
			if r > base and _on_top(q) and (me_node.hop_t >= 0.0 or r < me_y + 0.7):
				base = r
				on = q
	if me_y < base:
		me_y = move_toward(me_y, base, dt * 4.6)
		me_vy = 0.0
		me_top = me_abs()
	elif me_y > base:
		me_vy -= 9.8 * dt
		me_y += me_vy * dt
		if me_y <= base:
			me_y = base
			_land(me_top - me_abs())
			me_vy = 0.0
			me_top = me_abs()
	else:
		me_top = me_abs()
		if not on.is_empty() and absf(float(on[5])) > 0.1:
			# السيارة تحركت وهو فوگها: تاخذه وياها، وإذا أسرعت يفقد توازنه ويوگع
			me_x += sin(on[2]) * float(on[5]) * dt
			me_z += cos(on[2]) * float(on[5]) * dt
			if absf(float(on[5])) > 4.5:
				life.fall(Vector3(-sin(on[2]), 0, -cos(on[2])) * 3.0 * signf(float(on[5])))
	me_node.air = clampf((me_top - me_abs() - 0.5) * 1.2, 0.0, 1.0) if me_y > base + 0.6 else 0.0
	# النزلة من القفزة نفسها
	if hopping and (me_node.hop_t < 0.0 or me_node.hop_t >= me_node.DIP + me_node.air_t()):
		hopping = false
		if me_vy == 0.0:
			sounds.hit("land")


# نزل من ارتفاع h: الواطي عادي، الطابق يتشقلب، والأعلى يتأذى، والعالي هواي للعيادة
func _land(h: float) -> void:
	if h < 0.25:
		return
	sounds.hit("land")
	if h < 3.35 or life.busy():
		if h > 0.7 and not life.busy():
			# نزلة من جدار: يمتصها بركبه ويكمل
			hopping = false
			me_node.hop_run = false
			me_node.hop_t = me_node.DIP + me_node.air_t()
		return
	var d := Vector3(sin(me_h), 0, cos(me_h)) * clampf(me_v * 0.8, 1.2, 4.0)
	sounds.hit("hit", 1.35)
	if h > 10.5:
		life.blow(100.0)
	elif h > 4.4:
		life.blow(12.0 + (h - 4.4) * 8.0)
	life.fall(d)


# ============ التسلق ============

# سيارة واگفة لازگ بيها: يصعد على بنيدها أو سطحها
func _car_edge() -> Dictionary:
	var x: float = me_x
	var z: float = me_z
	var f := Vector2(sin(me_h), cos(me_h))
	var out: Dictionary = {}
	for q in _cars_near():
		if absf(float(q[5])) > 0.3 or Cars.TWO.has(q[6]) or not Cars.DATA.has(q[6]):
			continue
		me_x = x + f.x * 0.7
		me_z = z + f.y * 0.7
		var r: float = _roof(q)
		me_x = x + f.x * 1.1
		me_z = z + f.y * 1.1
		var r2: float = _roof(q)
		me_x = x
		me_z = z
		if r > 0.56 and _roof(q) <= 0.0:
			var k: float = 1.1 if absf(r2 - r) < 0.1 else 0.8
			out = {"car": r, "y": me_abs() + r, "h": me_h, "ex": x, "ez": z, "tx": x + f.x * k, "tz": z + f.y * k}
			break
	return out


# حافة گدامي أگدر أمسكها؟
func _grab_edge() -> bool:
	if in_car or life.busy() or not climb.is_empty() or me_pose != "" or rides.on_boat() or hotel.in_room() or shops.inside or me_x > City.WX:
		return false
	var e: Dictionary = city.ledge(me_x, me_z, me_h, me_abs())
	if e.is_empty() and me_y < 0.3:
		e = _car_edge()
	if e.is_empty():
		return false
	var h: float = float(e["y"]) - me_abs()
	climb = {"t": 0.0, "x0": me_x, "z0": me_z, "y0": me_abs(), "x1": e["ex"], "z1": e["ez"], "x2": e["tx"], "z2": e["tz"], "top": e["y"], "h": e["h"], "up": clampf(h * 0.13, 0.12, 0.62), "pull": clampf(0.45 + h * 0.08, 0.55, 0.85)}
	if e.has("car"):
		climb["car"] = e["car"]
	me_node.hop_t = -1.0
	hopping = false
	me_v = 0.0
	return true


# يمسك، يتعلگ لحظة، يسحب نفسه، ويوگف فوگ
func _climb_step(dt: float) -> bool:
	if climb.is_empty():
		return false
	if life.busy() or in_car:
		climb = {}
		me_node.hang = 0.0
		return false
	var c: Dictionary = climb
	c["t"] += dt
	var t: float = c["t"]
	var up: float = c["up"]
	var hold: float = up + 0.12
	var end: float = hold + float(c["pull"])
	var top: float = c["top"]
	var low: float = minf(float(c["y0"]), top - 2.02) if top - float(c["y0"]) < 2.02 else top - 2.02
	me_h = lerp_angle(me_h, c["h"], minf(1.0, dt * 14.0))
	var y: float
	if t < hold:
		var k: float = clampf(t / up, 0.0, 1.0)
		k = 1.0 - (1.0 - k) * (1.0 - k)
		y = lerpf(c["y0"], maxf(low, c["y0"]), k)
		me_x = lerpf(c["x0"], c["x1"], k)
		me_z = lerpf(c["z0"], c["z1"], k)
		me_node.hang = smoothstep(0.35, 1.0, k)
		me_node.pull = 0.0
	else:
		var k: float = clampf((t - hold) / float(c["pull"]), 0.0, 1.0)
		var a: float = smoothstep(0.0, 0.72, k)
		var b: float = smoothstep(0.55, 1.0, k)
		y = lerpf(maxf(low, c["y0"]), top, a)
		me_x = lerpf(c["x1"], c["x2"], b)
		me_z = lerpf(c["z1"], c["z2"], b)
		me_node.hang = 1.0 - smoothstep(0.62, 0.95, k)
		me_node.pull = k
	me_node.edge = Vector3(float(c["x1"]) + sin(c["h"]) * 0.42, top + 0.02, float(c["z1"]) + cos(c["h"]) * 0.42)
	if not c.has("snd") and t >= up:
		c["snd"] = true
		sounds.hit("land", 1.5)
	me_g = y
	me_y = 0.0
	me_vy = 0.0
	me_top = y
	Cars.pose(me_node, "idle", tm)
	if t >= end:
		climb = {}
		me_node.hang = 0.0
		me_node.pull = 0.0
		me_v = 0.0
		perch = 0.32
		if c.has("car"):
			# فوگ السيارة: الگاع تحته والسيارة شايلته
			me_g = c["y0"]
			me_y = c["car"]
			me_top = me_abs()
	return true


# ============ البحر ============

func _sea_check() -> void:
	if me_x > City.WX + 200.0 or mode != "play" or scene.on or rides.on_boat():
		return
	if sea_t > 0.0:
		return
	if city.in_sea(car_x, car_z, car_gy) and car_gy < City.SEA:
		sea_t = 2.2
		v = 0.0
		if in_car:
			gas_id = -1
			brake_id = -1
			toast("السيارة طبت بالماي!")
	if not in_car and buddy.st == "" and climb.is_empty() and life.out <= 0.0 and me_abs() < City.SEA - 0.35 and city.in_sea(me_x, me_z, me_abs()):
		life.drown()


# الشاشة تسود شوي وتطلع السيارة بأقرب شارع
func _sea_step(dt: float) -> void:
	if sea_t <= 0.0:
		return
	var was: float = sea_t
	sea_t = maxf(0.0, sea_t - dt)
	var c: ColorRect = life.cover
	if in_car and life.out <= 0.0:
		c.visible = sea_t > 0.0
		c.move_to_front()
		c.color.a = smoothstep(2.2, 1.5, sea_t) * smoothstep(0.0, 0.8, sea_t)
	if was > 1.2 and sea_t <= 1.2:
		var q: Dictionary = city.near_edge(Vector2(car_x, car_z), true, 900.0)
		if not q.is_empty():
			var o: Array = city.on_edge(q["e"], clampf(q["s"], 8.0, maxf(8.0, float(city.edges[q["e"]]["l"]) - 8.0)))
			var f: Vector2 = o[1]
			var w: Vector2 = o[0] + Vector2(-f.y, f.x) * city.lane(q["e"])
			car_x = w.x
			car_z = w.y
			car_h = atan2(f.x, f.y)
			car_gy = o[2]
			v = 0.0
			slip = 0.0
			var cc: Dictionary = my_car()
			cc["b"] = maxf(0.05, float(cc["b"]) - 0.06)
			_save()


# كل شخص واگف يمي: مكانه وشكد ينزاح عنه بالمرة. اللاعبين الاثنين ينزاحون سوا
func _people_near() -> Array:
	var out: Array = []
	for id in net.players:
		var q: Dictionary = net.players[id]
		if q["s"].size() >= 20 and q["me"].visible and int(q["s"][19]) == 0 and q["s"][13] <= 0.0:
			out.append([q["me"].position.x, q["me"].position.z, 0.6, id])
	for q in peds:
		if q["id"] >= 0:
			out.append([q["x"], q["z"], 1.0, 0])
	var l: Array = shops.cur.get("npcs", []) + jobs.people()
	for id in crowd.guests:
		l += crowd.guests[id]["l"].values()
	for n in l:
		if is_instance_valid(n["g"]) and n["g"].visible:
			out.append([n["x"], n["z"], 1.0, 0])
	if feast != null:
		for f in feast.walkers():
			out.append([f["x"], f["z"], 1.0, 0])
	return out


const BODY := 0.64


# الناس القريبين من جسم طايح، بدون صاحب الجسم نفسه
func _folk(at: Vector3) -> Array:
	var out: Array = []
	var l: Array = _people_near()
	if not in_car and not life.busy():
		l.append([me_x, me_z])
	for q in l:
		var n: float = Vector2(float(q[0]) - at.x, float(q[1]) - at.z).length()
		if n > 0.3 and n < 3.0:
			out.append([q[0], q[1]])
	return out


func _push_people() -> void:
	if in_car or buddy.st != "" or rides.on_boat() or not ent.is_empty() or not me_path.is_empty() or hotel.busy or hotel.sleeping or me_pose == "sit" or me_pose == "eat":
		return
	var x0: float = me_x
	var z0: float = me_z
	for q in _people_near():
		var d := Vector2(me_x - float(q[0]), me_z - float(q[1]))
		var l: float = d.length()
		if l >= BODY:
			continue
		if l < 0.02:
			# نفس النقطة بالضبط: كل واحد يروح لجهة حسب رقمه
			var a: float = 0.0
			if int(q[3]) != 0:
				a = 0.0 if multiplayer.get_unique_id() < int(q[3]) else PI
			d = Vector2(cos(a), sin(a) + 0.01)
			l = d.length()
		me_x += d.x / l * (BODY - minf(l, BODY)) * float(q[2]) if l < BODY else d.x * BODY * 0.5 * float(q[2])
		me_z += d.y / l * (BODY - minf(l, BODY)) * float(q[2]) if l < BODY else d.y * BODY * 0.5 * float(q[2])
	if me_x != x0 or me_z != z0:
		var p: Vector3 = _hit(me_x, me_z, 0.4, 1)
		me_x += p.x
		me_z += p.y


# سيارتين واگفات بنفس المكان، مثلاً اثنين دخلوا العالم من كراج واحد: الي رقمه أكبر يحوّل سيارته
func _unstack_car() -> void:
	if in_car or absf(v) > 0.2 or not ent.is_empty() or buddy.towed() or rides.shown():
		return
	var hit: bool = false
	for id in net.players:
		var q: Dictionary = net.players[id]
		if q["s"].size() >= 20 and q["car"].visible and int(q["s"][19]) < 10 and multiplayer.get_unique_id() > id and absf(q["s"][4]) < 0.2:
			hit = hit or Vector2(q["s"][6] - car_x, q["s"][7] - car_z).length() < 2.4
	if not hit:
		return
	var w: float = Cars.DATA[my_car()["k"]]["w"]
	for k in [1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0]:
		var x: float = car_x + cos(car_h) * 3.4 * k
		var z: float = car_z - sin(car_h) * 3.4 * k
		var free: bool = _hit(x, z, w + 0.3, 2).z == 0.0
		for b in net.car_boxes():
			free = free and Vector2(b[0] - x, b[1] - z).length() > 2.9
		if free:
			car_x = x
			car_z = z
			return


# مستطيل السيارة يدفع اللاعب برّه
func _push_out(x: float, z: float, h: float, l: float, w: float) -> bool:
	var dx: float = me_x - x
	var dz: float = me_z - z
	var a: float = dx * cos(h) - dz * sin(h)
	var b: float = dx * sin(h) + dz * cos(h)
	var pa: float = w + 0.32 - absf(a)
	var pb: float = l + 0.32 - absf(b)
	if pa <= 0.0 or pb <= 0.0:
		return false
	if pa < pb:
		a += pa * (1.0 if a >= 0.0 else -1.0)
	else:
		b += pb * (1.0 if b >= 0.0 else -1.0)
	me_x = x + a * cos(h) + b * sin(h)
	me_z = z - a * sin(h) + b * cos(h)
	return true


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
		f = {"t": "me", "d": 3.9, "h": 1.4, "yaw": 0.04, "look": 0.6, "mid": true}
	# النافذة على اليمين تزيح الصورة لليسار، والشاشة الرئيسية بالنص
	var push: float = 0.0 if f.get("mid", false) else 0.42
	var at: Vector3 = Vector3.ZERO
	var h: float = 0.0
	if f["t"] is Vector3:
		at = f["t"]
	elif str(f["t"]) == "car":
		at = Vector3(car_x, 0.0, car_z)
		h = car_h
	elif mode == "menu":
		at = Vector3(stage_p.x, 0.12, stage_p.y)
		h = stage_h
	else:
		at = me_node.position
		h = me_h
	if mode == "menu":
		me_node.visible = true
		me_node.position = Vector3(stage_p.x, 0.12, stage_p.y)
		me_node.rotation.y = stage_h
		car_node.visible = stage_p == SHOW
		car_node.position = Vector3(SHOW.x + 0.2, 0.12, SHOW.y + 4.8)
		car_node.rotation = Vector3(0, PI - 0.95, 0)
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
		cam.set_perspective(60.0, 0.3, 4200.0)
		cam.h_offset = half / 0.3 * ui.size.x / maxf(ui.size.y, 1.0) * push * float(f["d"]) * smoothstep(0.0, 1.0, fc_k)
		return
	cam.set_frustum(half * 2.0, Vector2(half * ui.size.x / maxf(ui.size.y, 1.0) * push * smoothstep(0.0, 1.0, fc_k), 0.0), 0.3, 4200.0)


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
	var cg: float = ground_y(Vector2(car_x, car_z), car_gy + 0.6) if absf(car_gy) > 0.4 or absf(v) > 0.1 else ground_y(Vector2(car_x, car_z))
	car_gy = lerpf(car_gy, cg, minf(1.0, dt * 14.0)) if absf(cg - car_gy) < 30.0 else cg
	var cl0: Vector3 = lean(car_x, car_z, car_gy, car_h, Cars.DATA[my_car()["k"]]["l"])
	car_rx = lerpf(car_rx, cl0.x, minf(1.0, dt * 9.0))
	car_rz = lerpf(car_rz, cl0.z, minf(1.0, dt * 9.0))
	car_node.position = Vector3(car_x, car_gy, car_z)
	car_node.rotation = Vector3(car_rx, car_h, car_rz + Cars.roll(car_node, spin, steer, v, in_car or buddy.towed()))
	var dn: String = Cars.door_name(car_node, true)
	var my_door: float = 0.0 if buddy.on() else door_k
	for q0 in car_node.get_meta("doors", {}):
		Cars.door(car_node, q0, 0.0)
	if dn != "":
		Cars.door(car_node, dn, maxf(my_door, pas_door if dn == Cars.door_name(car_node, false) else 0.0))
		var pd: String = Cars.door_name(car_node, false)
		if pd != "" and pd != dn:
			Cars.door(car_node, pd, pas_door)
	Cars.lights(car_node, lamp() if in_car else 0.0, brake_k if in_car else 0.0)
	if (not in_car or dialog != null) and not buddy.towed():
		Cars.sway(car_node, 0.0, 0.0, dt)
	me_node.visible = not in_car
	car_node.get_meta("driver").visible = in_car
	var rider: bool = buddy.on()
	if not rider or seat_k <= 0.0:
		me_node.position = Vector3(me_x, me_abs(), me_z)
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
	me_lbl.position = Vector3(me_x, 2.05 + me_abs(), me_z) if not in_car else Vector3(car_x, 3.0 + car_gy, car_z)
	if rider:
		me_lbl.position = me_node.position + Vector3(0, 1.9, 0)
	pas_lbl.position = Vector3(car_x, 2.9 + car_gy, car_z)
	me_lbl.visible = focus.is_empty() or str(focus.get("t")) == "me"
	menu_light.visible = mode == "menu" and gfx_safe < 1
	menu_light.position = Vector3(stage_p.x + 2.5, 3.4, stage_p.y - 4.5) if stage_p == SHOW else Vector3(stage_p.x + 1.5, 3.2, stage_p.y + 4.0)
	sky.position = cam.position * Vector3(1, 0, 1)
	if mode == "menu" or not focus.is_empty():
		_focus_view(dt)
		return
	if fc_k > 0.0:
		fc_k = 0.0
		cam.h_offset = 0.0
		cam.set_perspective(60.0, 0.3, 4200.0)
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
	var room: bool = shops.inside or hotel.in_room()
	# ماشي: قريبة ومن ورا الكتف، والشخص على يسار النص. بالسيارة: بالنص
	var want: float = 6.8 if bt else 3.3 + cl * 1.12 + absf(rv) * 0.04 if ride else 2.45 + clampf(me_v - 2.0, 0.0, 4.0) * 0.12
	if by != null:
		want = 6.4 if cl > 3.0 else 4.2
	# طايح عالگاع: الكاميرا تبعد وتنزل حتى يبين كامل
	low_k = lerpf(low_k, 1.0 if life.busy() and not ride else 0.0, minf(1.0, dt * 4.0))
	want += low_k * 1.5
	var h: float = 3.1 if bt else 1.15 + float(Cars.DATA[rk].get("top", 1.45)) * 0.72 if ride else 1.72
	want *= [1.0, 1.5, 0.72 if ride else 0.85, 1.0][cam_kind]
	if ride:
		tilt = lerpf(tilt, 0.0, minf(1.0, dt * 1.2)) if yaw_hold < 0.0 else tilt
	h += maxf(tilt, -h + 0.7) * (1.4 if tilt < 0.0 else 2.2) if tilt != 0.0 else 0.0
	h = maxf(h, 0.45)
	var side: float = 0.0 if ride or bt or by != null else 0.19 * want
	cam_side = lerpf(cam_side, side, minf(1.0, dt * 6.0))
	var a: float = cam_h + yaw
	var dir := Vector2(sin(a), cos(a))
	var rt := Vector2(-dir.y, dir.x) * cam_side
	var gy: float = car_gy if ride and not rider else me_abs()
	if rider and ride and is_instance_valid(buddy.car_node()):
		gy = buddy.car_node().position.y
	if bt:
		gy = City.SEA
	cam_y = lerpf(cam_y, gy, minf(1.0, dt * (14.0 if ride else 9.0))) if absf(cam_y - gy) < 12.0 else gy
	var q: Vector2 = p + rt - dir * want
	for i in 8:
		if bt or _hit(q.x, q.y, 0.28, 0, cam_y + h).z == 0.0 and (ride or not _cam_in_car(q, h, rider)):
			break
		q = q.lerp(p, 0.18)
	cam_d += (q.distance_to(p + rt) - cam_d) * minf(1.0, dt * (9.0 if q.distance_to(p + rt) > cam_d else 22.0))
	if not is_finite(cam_d + cam_y + cam_side + car_gy + car_rx + car_rz):
		# رقم خربان بلحظة وحدة ما يخرب الشاشة على طول
		cam_d = want
		cam_y = 0.0
		cam_side = side
		car_gy = 0.0
		car_rx = 0.0
		car_rz = 0.0
		return
	q = p + rt - dir * cam_d
	var ey: float = h + cam_y + (want - cam_d) * 0.30
	if not bt and p.x < City.WX:
		ey = maxf(ey, city.floor_y(q.x, q.y, cam_y + h) + 0.55)
	cam.position = Vector3(q.x, ey, q.y)
	cam.look_at(Vector3(p.x + rt.x + dir.x * 3.0, (1.15 if ride else 0.98 - 0.62 * low_k) + cam_y - tilt * 0.35, p.y + rt.y + dir.y * 3.0), Vector3.UP)
	# إحساس السرعة
	cam.fov = lerpf(cam.fov, 60.0 + (clampf(absf(rv) / 60.0, 0.0, 1.0) * 14.0 if ride else 0.0), minf(1.0, dt * 3.0))
	rain.position = Vector3(p.x + dir.x * 8.0, 13.0 + cam_y, p.y + dir.y * 8.0)
	beam.position = Vector3(car_x + sin(car_h) * 2.2, 0.9 + car_gy, car_z + cos(car_h) * 2.2)
	beam.rotation = Vector3(-0.1, car_h + PI, 0)
	var n: int = 0
	for i in 16 if arrows_on else 0:
		var s: Array = nav.along(7.0 + i * 8.0 + fmod(tm * 7.0, 8.0))
		if s.is_empty():
			break
		arrows.set_instance_transform(n, Transform3D(Basis(Vector3.UP, s[1]), Vector3(s[0].x, float(s[2]) + 0.32, s[0].y)))
		n += 1
	arrows.visible_instance_count = n
	dial.kmh = roundi(absf(rv) * 3.6)
	b_side.set_down(side_id >= 0)
	b_gas.set_down(gas_id >= 0)
	b_brake.set_down(brake_id >= 0)
	b_spray.set_down(wash.spraying)


# ============ السماء والطقس ============

func _sky_update(dt: float) -> void:
	var w: Dictionary = WEATHER[weather]
	var k: float = 1.0 if dt >= 1.0 else minf(1.0, dt * 0.11)
	cur_far += (gfx_far() * w["far"] - cur_far) * k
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
	var hor: Color = Color("1a2748").lerp(Color("cfe0e8"), day)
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
	city.close_step(Vector2(cam.global_position.x, cam.global_position.z))
	city.light(clampf(night * 1.1 + cur_dark * 0.4, 0.0, 1.0), hor, 1.0 if rain_a > 0.3 else 0.0)
	env.fog_light_color = hor
	env.fog_depth_end = cur_far * 7.0
	env.fog_depth_begin = cur_far * 0.06
	env.ambient_light_color = Color("7f95d8").lerp(Color("eef4ff"), day)
	env.ambient_light_energy = lerpf(0.40, 0.5, day)
	var ld: Vector3 = sd if up > 0.0 else -sd
	ld.y = maxf(ld.y, 0.25)
	sun.look_at_from_position(ld * 10.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("9fb4ff").lerp(Color("ffe6b8"), day).lerp(Color("ffb070"), dusk * day)
	sun.light_energy = lerpf(0.08, 0.62, day) * (1.0 - cur_dark)
	mat.set_shader_parameter("night", clampf(night * 1.1 + cur_dark * 0.4, 0.0, 1.0))
	beam.visible = in_car and (light_on == 1 or (light_on == 0 and (night > 0.4 or cur_far < gfx_far() * 0.5)))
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
	var wk: float = 0.0
	for i in 8:
		for r in [12.0, 32.0]:
			if p.x < City.WX and city.land_y(p.x + sin(i * PI / 4.0) * r, p.y + cos(i * PI / 4.0) * r) < City.SEA:
				wk = maxf(wk, 1.0 if r < 20.0 else 0.55)
	sea_k = lerpf(sea_k, wk, 0.25)
	_sea_check()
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
	elif not hotel.near.is_empty():
		near_act = hotel.near
	elif not me_path.is_empty() or me_pose == "sit":
		near_act = {}
	elif not shops.near.is_empty():
		near_act = shops.near
	elif not wash.near.is_empty():
		near_act = wash.near
	elif not spots.near().is_empty():
		near_act = spots.near()
	elif not deal.near().is_empty():
		near_act = deal.near()
	elif feast != null and not feast.near().is_empty():
		near_act = feast.near()
	elif not near_place.is_empty() and (in_car or Vector2(car_x - near_place["x"], car_z - near_place["z"]).length() < 12.0):
		near_act = {"act": "fuel", "t": "عبّي بانزين"}
	elif not buddy.rescue().is_empty():
		near_act = {"act": "tow_call", "t": "اطلب سطحة، %s" % money(int(buddy.rescue()["cost"]))}
	_auto_quality()
	var show: bool = mode == "play" and dialog == null and not scene.on and not front.busy() and cam_kind != 3 and life.out <= 0.0
	if not show:
		return
	b_place.visible = not near_act.is_empty() and absf(v) < 4.0
	if not near_act.is_empty():
		_cap(b_place, near_act["t"])
		b_place.set_kind(ACT_ICON.get(near_act["act"], "tag"))
	task_lbl.text = deal.text() if deal.text() != "" else wash.text() if wash.active() else (rides.text() if rides.text() != "" else jobs.text())
	b_list.set_badge(tasks.ready())
	b_bell.set_badge(panels.fresh_n)
	b_bag.set_badge(0)
	cash_lbl.text = money(cash)
	task_lbl.visible = task_lbl.text != ""
	b_spray.visible = wash.hold != ""
	b_hand.visible = not in_car and (me_pose == "" or me_pose.begins_with("d")) and wash.hold == "" and (not buddy.on() or buddy.st == "sit")
	b_dots.lit = me_pose.begins_with("d")
	b_dots.queue_redraw()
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
	if not b_enter.visible and buddy.st == "" and not in_car and park.near() >= 0 and me_path.is_empty() and me_pose == "" and not rides.on_boat():
		# سيارة ثانية إلي واگفة بالشارع
		b_enter.visible = true
		et = "اصعد"
	b_enter.set_kind("cross" if et == "الغي" else ("ride" if et == "اركب" else "door"))
	b_gas.visible = in_car
	b_brake.visible = in_car
	b_horn.visible = in_car
	b_side.visible = in_car and not Cars.TWO.has(my_car()["k"])
	b_jump.visible = not in_car and buddy.st == "" and not rides.on_boat() and wash.hold == "" and not hotel.sleeping
	var mc: Dictionary = my_car()
	dial.own = in_car
	dial.fuel = 1.0 if mc["k"] == "bike" else float(mc["f"])
	dial.hp = clampf((float(mc["b"]) - 0.05) / 0.95, 0.0, 1.0)
	dial.top = float(Cars.DATA[mc["k"]]["mx"])
	dial.gear = "R" if v < -0.3 else ("N" if absf(v) < 0.3 else "D")
	profile.queue_redraw()
	dial.visible = in_car or buddy.st == "sit"
	clock.text = clock_text()
	info.text = "FPS %d" % Engine.get_frames_per_second()
	_nav_text()
	if front.busy():
		_hud()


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
			panels.menu()
		elif not _native("تطلع من اللعبة؟", "كل شي محفوظ.\n\n" + _info(), ["اي، اطلع", "لا"], func(i: int) -> void:
			if i == 0:
				_save_settings()
				get_tree().quit()):
			_ask_exit(close_now)
	elif what == NOTIFICATION_APPLICATION_PAUSED and ready_ok:
		_save()
		if account.on() and mode == "play":
			account.push()


func _dist_text(d: float) -> String:
	# الرقم المعروض أكبر من الحقيقي: من وسط المدينة لبداية التلال 300 كم
	if d < 22.0:
		return "وصلت"
	return "%d كم" % (roundi(d * KM / 10.0) * 10)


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
	return {"cars": garage, "cur": cur, "cx": car_x, "cz": car_z, "ch": car_h, "x": _safe().x, "z": _safe().y, "h": me_h, "in": in_car, "hour": hour, "w": weather, "bag": bag, "seen": visited, "cash": cash, "lvl": level, "xp": xp, "blood": life.blood, "kit": kit.save(), "tasks": tasks.save(), "deal": deal.save(), "radio": radio_on, "lot": trade.lot_seed, "sold": trade.lot_sold, "jobs": jobs.stat, "days": days, "hotel": hotel.rooms, "map": City.MAP}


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
	Store.write(Store.SET, {"pid": pid, "made": made, "last": last_slot, "q": quality, "aq": auto_q, "gfx2": gfx_safe if (gfx_ok and gfx_seen == 3) else 0, "pads": pad_cfg, "pall": pad_all, "jf2": joy_float, "js": joy_size, "fps": show_fps, "vol": sounds.vol, "opt": {"gfx": gfx, "names": names_on, "red": red_on, "arr": arrows_on, "vib": vibrate, "steer": steer_kind, "sx": sens.x, "sy": sens.y, "ra": radio_auto, "rs": radio_st, "mute": chat_off}, "who": {"name": pname, "g": gender, "skin": skin, "wear": wear, "face": face, "owned": owned, "age": age, "idle": idle_i}, "fresh": fresh})


# حالة آخر لعب، حتى تظهر آخر سيارة بالقائمة
func _last_state() -> Dictionary:
	if last_slot != "solo":
		var w: Dictionary = Store.world(last_slot)
		if not w.is_empty():
			return w.get("state", {})
	return Store.read(Store.SOLO)


# النهر صار أعرض: الي چان بالجهة الثانية ينتقل وياها، وكل واحد ينحط على أقرب شارع
func _safe() -> Vector2:
	return ships.safe() if ships.on >= 0 else rides.safe()


func _old_map() -> void:
	# المدينة كلها جديدة: الكل يبدي من كراجه، وسيارته يمه
	var home: Dictionary = city.places[0]
	car_x = float(home["x"]) + 3.0
	car_z = float(home["z"]) + 12.0
	car_h = 0.0
	me_x = float(home["x"]) - 1.0
	me_z = float(home["z"]) + 12.0
	me_h = 0.0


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
	in_car = bool(d.get("in", false)) and int(d.get("map", 1)) >= City.MAP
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
	life.blood = clampf(float(d.get("blood", 100.0)), 1.0, 100.0)
	kit.load_from(d.get("kit", {}))
	tasks.load_from(d.get("tasks", {}))
	deal.load_from(d.get("deal", {}))
	park.reset()
	radio_on = bool(d.get("radio", false))
	var jd: Dictionary = d.get("jobs", {})
	for k in jobs.stat:
		jobs.stat[k] = int(jd.get(k, 0))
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
	fresh = bool(d.get("fresh", false))
	var o: Dictionary = d.get("opt", {})
	gfx = o.get("gfx", {}) if o.get("gfx") is Dictionary else {}
	names_on = bool(o.get("names", true))
	red_on = bool(o.get("red", true))
	arrows_on = bool(o.get("arr", true))
	vibrate = bool(o.get("vib", true))
	steer_kind = clampi(int(o.get("steer", 1)), 0, 2)
	sens = Vector2(clampf(float(o.get("sx", 1.0)), 0.3, 2.0), clampf(float(o.get("sy", 1.0)), 0.0, 2.0))
	radio_auto = bool(o.get("ra", false))
	radio_st = clampi(int(o.get("rs", 0)), 0, sounds.FM.size() - 1)
	sounds.tune(radio_st)
	chat_off = bool(o.get("mute", false))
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
	joy_float = bool(d.get("jf2", true))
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
	age = clampi(int(w.get("age", 22)), 18, 80)
	idle_i = clampi(int(w.get("idle", 0)), 0, People.MOVES.size() - 1)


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
