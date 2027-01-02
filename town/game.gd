extends Node3D
# اللعبة: اللاعب والسيارة والكاميرا والوقت والفلوس والحفظ. الواجهة بـ ui.gd والزحمة بـ life.gd

const World = preload("res://town.gd")
const Car = preload("res://car.gd")
const Man = preload("res://man.gd")
const Pad = preload("res://hud.gd")
const Cars = preload("res://cars.gd")
const Sounds = preload("res://sounds.gd")
const Ui = preload("res://ui.gd")
const Life = preload("res://life.gd")
const Nav = preload("res://route.gd")
const Jobs = preload("res://work.gd")
const Data = preload("res://goods.gd")
const Account = preload("res://login.gd")
const Room = preload("res://room.gd")
const Studio = preload("res://studio.gd")
const Online = preload("res://online.gd")
const SAVE := "user://city.json"

var world: World
var cars: Cars
var me: Man
var fleet: Array = []
var car: Car = null
var pad: Pad
var ui: Ui
var life: Life
var nav: Nav
var jobs: Jobs
var acc: Account
var room: Room
var studio: Studio
var net: Online
var flock: Node
var stones: Node3D
var tale: Node = null
var st_yaw: float = 0.0
var st_zoom: float = 1.0
var st_focus: String = ""
var st_x: float = -0.5
var st_auto: bool = true
var _sc := Vector4.ZERO
var cam: Camera3D
var snd: Sounds
var marks_mm: MultiMesh
var mode: String = "menu"
# الكاميرا
var cy: float = 0.0
var cp: float = -0.13
var piv := Vector3.ZERO
var piv_v := Vector3.ZERO
var dist: float = 3.1
var fov: float = 52.0
var shake: float = 0.0
var idle_look: float = 9.0
var side: float = 0.45
var roll: float = 0.0
var lift: float = 0.0
var t: float = 0.0
var step_n: int = 0
var bot: Dictionary = {}
var fps_t: float = 0.0
var low_n: int = 0
var gpu_ms: float = 0.0
var slow_t: float = 0.0
var far_side: bool = false
var shift_t: float = -1.0
const KNOCK := 5.5
# تقدم اللاعب
var S: Dictionary = {}
var ready_ok: bool = false
var save_t: float = 30.0
var spot_in: int = -1
var spot_skip: int = -1
var swim_on: bool = false
var wet_t: float = 0.0
var fuel_warn: float = 0.0
var weather: String = "clear"
var rain: GPUParticles3D
var boat: Node3D = null
var boats: Array = []
var ride: Node = null
var tunes: Node = null
const Lic = preload("res://lic.gd")
var lic: Node3D = null
var parks: Node3D = null
const Gun = preload("res://gun.gd")
var guns: Node3D = null
var quest: Node = null
var saga: Node3D = null
var zoo: Node3D = null
var voice: Node = null
var boat_v: float = 0.0
var boat_h: float = 0.0
var stage: Node3D = null
var stage_a: float = 0.0
var stage_k: String = ""
var fm: int = -1
var lamp_on: bool = true
var cam_far: int = 0
var ghost_t: float = 0.0
# للفحص: بدون حفظ
var dry: bool = false
var live: Node = null
var rec: Node = null


static func fresh() -> Dictionary:
	return {"v": 5, "name": "", "av": "m", "own": [], "money": 10, "gem": 5, "wear": {}, "have": [], "lvl": 1, "xp": 0, "hp": 100.0, "cars": [], "cur": 0, "bag": {"water": 1, "can": 1, "tools": 1}, "kit": 1, "sl": ["stone", "", "", "", ""], "rooms": [], "day": 1, "hour": 8.0, "jobs": 0, "km": 0.0, "at": [], "made": false, "tasks": {}, "pid": "", "friends": [], "mutes": [], "blocks": [], "tale": 0, "free": true, "play": 0, "cent": 0, "lic": {}, "lic_try": "", "tier": {}, "guns": {}, "akg": 0, "ammo": {}, "q": {}, "saga": {}, "title": "", "gift": 0, "team": {}, "skip": [], "gw": [], "set": {"q": 1, "fps": 60, "shadow": true, "sens": 1.0, "size": 1.0, "vol": {}, "wheel": false, "info": false}}


func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if ready_ok and mode != "menu":
			save_now()


# فلوس رجعت لأن الملابس القديمة انشالت
var back_k: int = 0
var play_t: float = 0.0


func load_state() -> void:
	S = fresh()
	for p in [SAVE, SAVE + ".bak"]:
		if not dry and FileAccess.file_exists(p):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if d is Dictionary and d.has("cars"):
				if not take_state(d):
					drop_save()
				return


func drop_save() -> void:
	for x in ["", ".bak"]:
		if not dry and FileAccess.file_exists(SAVE + x):
			DirAccess.remove_absolute(SAVE + x)


# فتح اللعبة قبل القصة وما سوى بيها شي: سيارة البداية القديمة، بدون شغل ولا مستوى
static func untouched(d: Dictionary) -> bool:
	var c: Array = d.get("cars", [])
	return int(d.get("tale", -1)) == -1 and int(d.get("jobs", 0)) == 0 and int(d.get("lvl", 1)) <= 2 and int(d.get("money", 0)) <= 6000 and c.size() == 1 and str(c[0].get("k", "")) == "sedan" and str(c[0].get("c", "")) == "c9ced2" and not c[0].get("lent", false)


# يرجع false إذا الحفظ ما بيه تقدم: يبدي من الشكل والمشهد مثل أي لاعب جديد
func take_state(d: Dictionary) -> bool:
	S = fresh()
	if untouched(d):
		if d.get("set") is Dictionary:
			S["set"].merge(d["set"], true)
		return false
	for k in d:
		if k == "set" and d[k] is Dictionary:
			for q in d[k]:
				S["set"][q] = d[k][q]
		elif S.has(k):
			S[k] = d[k]
	for k in ["money", "lvl", "xp", "cur", "day", "jobs"]:
		S[k] = int(S[k])
	# عدة البداية: مرة وحدة لكل لاعب، حتى القديم
	if not d.has("kit"):
		S["kit"] = 1
		for k in ["can", "tools"]:
			S["bag"][k] = int(S["bag"].get(k, 0)) + 1
	if not (S["team"] is Dictionary):
		S["team"] = {}
	for k in ["skip", "gw"]:
		if not (S[k] is Array):
			S[k] = []
	if not (S["sl"] is Array) or S["sl"].size() != 5:
		S["sl"] = ["stone", "", "", "", ""]
	S["title"] = str(S["title"]).substr(0, 14)
	S["cars"] = S["cars"].filter(func(z: Variant) -> bool: return z is Dictionary and not z.get("quest", false))
	for z in S["guns"].keys() if S["guns"] is Dictionary else []:
		if S["guns"][z] is Dictionary and S["guns"][z].get("loan", false):
			S["guns"].erase(z)
	if not (S["q"] is Dictionary):
		S["q"] = {}
	for k in ["guns", "ammo"]:
		if not (S[k] is Dictionary):
			S[k] = {}
		for z in S[k].keys():
			if not Gun.G.has(z):
				S[k].erase(z)
	S["cur"] = clampi(int(S["cur"]), 0, maxi(0, S["cars"].size() - 1))
	S["gem"] = int(S["gem"])
	S["cent"] = clampi(int(S["cent"]), 0, 999)
	# لاعب قديم: ياخذ إجازات المركبات الي عنده من قبل، حتى ما ينحرم منها
	if not d.has("lic"):
		if int(S["lvl"]) >= 3:
			S["lic"]["car"] = int(Time.get_unix_time_from_system())
		for q in S["cars"]:
			var lk: String = Lic.kind_of(str(q["k"]))
			if lk != "" and not q.get("lent", false):
				S["lic"][lk] = int(Time.get_unix_time_from_system())
	# الي يلعب من قبل: القصة ما تنعاد عليه
	S["tale"] = int(S["tale"]) if d.has("tale") else -1
	S["free"] = bool(d.get("free", false))
	for k in ["friends", "mutes", "blocks"]:
		S[k] = S[k].filter(func(q: Variant) -> bool: return q is Array and q.size() == 2 and str(q[0]).length() == 12) if S[k] is Array else []
	# الحفظ القديم: الأجسام تبدلت، فأسعار الأطقم القديمة ترجع لصاحبها
	var gone: Array = S["have"].filter(func(i: Variant) -> bool: return Data.OLD.has(str(i)))
	if not S["wear"].has("g"):
		for i in S["own"]:
			if Data.OLD.has(str(i)) and not i in gone:
				gone.append(i)
	for i in gone:
		S["money"] += int(Data.OLD[str(i)][0])
		S["gem"] += int(Data.OLD[str(i)][1])
		back_k += int(Data.OLD[str(i)][0])
	S["have"] = S["have"].filter(func(i: Variant) -> bool: return not Data.piece(str(i)).is_empty())
	S["own"] = []
	S["wear"] = Data.fix(S["wear"] if not S["wear"].is_empty() else {"hd": S["av"]})
	for q in S["rooms"]:
		if q["how"] == "rent" and not q.has("end"):
			q["end"] = Time.get_unix_time_from_system() + 604800.0
	# فلوس التجربة رجعت: كل اللاعبين مثل بعض
	S["gift"] = int(S["gift"])
	if int(S["gift"]) == 1:
		S["gift"] = 2
		S["money"] = maxi(0, int(S["money"]) - 5000)
	return true


func save() -> void:
	if dry or not S.get("made", false):
		return
	if mode in ["walk", "drive"] and not swim_on:
		var p: Vector3 = car.global_position if mode == "drive" else me.global_position
		if p.y > -1.5:
			S["at"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1), snappedf(me.yaw, 0.01)]
	S["hour"] = snappedf(world.hour, 0.01)
	S["play"] = int(S["play"]) + int((t - play_t))
	play_t = t
	_keep_cars()
	# الكتابة على ذاكرة الجهاز ممكن تاخذ ثواني، فتصير بالخلف وما توگف اللعبة
	var s: String = JSON.stringify(S)
	if save_job >= 0:
		if not WorkerThreadPool.is_task_completed(save_job):
			save_next = s
			return
		WorkerThreadPool.wait_for_task_completion(save_job)
	save_next = ""
	save_job = WorkerThreadPool.add_task(func() -> void: _write(s))


var save_job: int = -1
var save_next: String = ""


static func _write(s: String) -> void:
	var f := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(s)
	f.close()
	if FileAccess.file_exists(SAVE):
		DirAccess.rename_absolute(SAVE, SAVE + ".bak")
	DirAccess.rename_absolute(SAVE + ".tmp", SAVE)


# اللعبة راح تنسد أو تنزل للخلف: ننتظر الكتابة تخلص
func save_now() -> void:
	save()
	if save_job >= 0:
		WorkerThreadPool.wait_for_task_completion(save_job)
		save_job = -1
	if save_next != "":
		_write(save_next)
		save_next = ""


# مكان السيارة وحالتها تنكتب ببطاقتها
func _keep_cars() -> void:
	for c in fleet:
		if c.has_meta("card"):
			var q: Dictionary = c.get_meta("card")
			var p: Vector3 = c.global_position
			var f: Vector3 = c.global_transform.basis.z
			if p.y > -1.0:
				q["at"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.01), snappedf(p.z, 0.1), snappedf(atan2(f.x, f.z), 0.01)]


signal intro_done()
var intro_n: CanvasLayer = null


# شعار اللعبة أول ما تفتح: فيديو خمس ثواني بصوته. لمسة تتخطاه
func _intro() -> Signal:
	var f: String = "res://data/intro.ogv"
	if DisplayServer.get_name() == "headless" or not FileAccess.file_exists(f):
		return intro_done
	intro_n = CanvasLayer.new()
	intro_n.layer = 20
	intro_n.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(intro_n)
	var bg := ColorRect.new()
	bg.color = Color(0, 0.004, 0.012)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_n.add_child(bg)
	var ar := AspectRatioContainer.new()
	ar.ratio = 16.0 / 9.0
	ar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(ar)
	var st := VideoStreamTheora.new()
	st.file = f
	var v := VideoStreamPlayer.new()
	v.stream = st
	v.expand = true
	v.bus = "fx"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# حواف الفيديو تذوب بالخلفية بالشاشات الطويلة
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR.a *= smoothstep(0.0, 0.14, min(UV.x, 1.0 - UV.x)) * smoothstep(0.0, 0.05, min(UV.y, 1.0 - UV.y)); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	v.material = m
	ar.add_child(v)
	var end := func() -> void:
		if intro_n == null or intro_n.has_meta("end"):
			return
		intro_n.set_meta("end", true)
		var tw: Tween = intro_n.create_tween()
		tw.tween_property(bg, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void:
			intro_n.queue_free()
			intro_n = null
			intro_done.emit())
	v.finished.connect(end)
	bg.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
			end.call())
	# احتياط: جهاز ما يگدر يشغل الفيديو ما يعلگ
	get_tree().create_timer(7.0, true, false, true).timeout.connect(end)
	v.play()
	return intro_done


func _ready() -> void:
	randomize()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
	load_state()
	live = load("res://live.gd").new()
	live.game = self
	add_child(live)
	rec = load("res://rec.gd").new()
	rec.game = self
	add_child(rec)
	Engine.max_fps = int(S["set"]["fps"])
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	snd = Sounds.new()
	add_child(snd)
	snd.setup()
	var cl := CanvasLayer.new()
	cl.layer = 2
	add_child(cl)
	pad = Pad.new()
	pad.game = self
	pad.visible = false
	cl.add_child(pad)
	pad.tap.connect(_tap)
	ui = Ui.new()
	ui.game = self
	cl.add_child(ui)
	acc = Account.new()
	acc.game = self
	add_child(acc)
	acc.setup()
	# الشعار يمشي، وبنفس الوقت نسأل عن التحديث
	var film: Signal = _intro()
	ui.loading(0.02)
	await _tick()
	live.bell()
	var old: bool = await live.first()
	if intro_n != null:
		await film
	if old:
		return
	ui.loading(0.05)
	await _tick()
	world = World.new()
	add_child(world)
	world.hour = float(S["hour"])
	var t0: int = Time.get_ticks_msec()
	world.build()
	print("INFO world ms ", Time.get_ticks_msec() - t0)
	ui.loading(0.55)
	await _tick()
	_marks_up()
	_smoke_up()
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	vm.vertex_color_is_srgb = true
	vm.roughness = 0.8
	cars = Cars.new(vm)
	cars.sky(Color("2f66a8"), Color("b9c9d6"))
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.08
	cam.far = 1500.0
	add_child(cam)
	cam.make_current()
	nav = Nav.new()
	nav.game = self
	add_child(nav)
	nav.setup(world.J["nav"])
	flock = preload("res://flock.gd").new()
	flock.game = self
	add_child(flock)
	life = Life.new()
	life.game = self
	add_child(life)
	jobs = Jobs.new()
	jobs.game = self
	add_child(jobs)
	jobs.setup()
	room = Room.new()
	room.game = self
	add_child(room)
	stones = load("res://toss.gd").new()
	stones.game = self
	add_child(stones)
	parks = load("res://parks.gd").new()
	parks.game = self
	add_child(parks)
	parks.setup()
	guns = Gun.new()
	guns.game = self
	add_child(guns)
	guns.setup()
	quest = load("res://quest.gd").new()
	quest.game = self
	add_child(quest)
	saga = load("res://saga.gd").new()
	saga.game = self
	add_child(saga)
	zoo = load("res://zoo.gd").new()
	zoo.game = self
	add_child(zoo)
	zoo.setup()
	lic = Lic.new()
	lic.game = self
	add_child(lic)
	tale = load("res://tale.gd").new()
	tale.game = self
	add_child(tale)
	net = Online.new()
	net.game = self
	# كل نسخة إلها غرفتها: القديمة ما تختلط ويه الجديدة
	if live.n > 0:
		net.room_n = "city1-%d" % live.n
	add_child(net)
	ride = load("res://ride.gd").new()
	ride.game = self
	add_child(ride)
	tunes = load("res://tunes.gd").new()
	tunes.game = self
	add_child(tunes)
	tunes.setup()
	voice = load("res://voice.gd").new()
	voice.game = self
	add_child(voice)
	_rain_up()
	ui.loading(0.75)
	await _tick()
	_make_me()
	ui.loading(0.9)
	await _tick()
	life.setup()
	_boats_up()
	apply_settings()
	ui.loading(0.94)
	# الستوديو ينبني ويترسم مرة ورا شاشة التحميل، حتى أول فتحة للملابس ما تقطع
	studio = Studio.new()
	studio.game = self
	add_child(studio)
	Ui.Pages.warm()
	for k in ["garage", "ward"]:
		studio.show_kind(k)
		me.visible = k == "ward"
		me.global_position = Studio.DEEP + Vector3(0, 0.1, 0)
		cam.look_at_from_position(Studio.DEEP + Vector3(0, 1.35, 3.5), Studio.DEEP + Vector3(0, 0.95, 0))
		await _tick()
	studio.hide_all()
	await _warm_city()
	me.global_position = home()
	me.visible = false
	ui.loading(1.0)
	await _tick()
	await _lic_board()
	ready_ok = true
	print("INFO ready ms ", Time.get_ticks_msec())
	ui.title()
	live.good()
	if acc.st == "wait":
		acc.show()


# صورة الخريطة: الجديدة من ملف الصور، وإذا ماكو فالقديمة
func _lic_board() -> void:
	guns.signs()
	var s: Dictionary = world.J["spot"][World.LIC]
	var p := Vector3(s["p"][0], 1.2, s["p"][1])
	world.stream(p, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var f := Vector3(sin(float(s["yaw"])), 0, cos(float(s["yaw"])))
	var h: Dictionary = me._ray(p, p - f * 14.0, 1)
	world.lic_sign((p.distance_to(h["position"]) if not h.is_empty() else 4.5) - 1.35)


func ui_map() -> Texture2D:
	var t: Texture2D = Ui.Pages.tex("map")
	return t if t != null else load("res://data/map.jpg")


# أول ما ينرسم شي جديد (باص، ناس بالليل، ضوا السيارة، دخان) كرت الشاشة يجهزه وتوگف اللعبة.
# فندور بالمدينة كلها مرة بالنهار ومرة بالليل ورا شاشة التحميل، ويه كل أنواع السيارات والدخان والأضوية
func _warm_city() -> void:
	var t0: int = Time.get_ticks_msec()
	var was_h: float = world.hour
	var show := Node3D.new()
	add_child(show)
	var x: float = -10.0
	var seen: Dictionary = {}
	for k in Life.KINDS:
		if not seen.has(k[0]):
			seen[k[0]] = true
			var n: Node3D = cars.make(k[0], k[1])
			n.position = Vector3(x, 0, 6.0)
			show.add_child(n)
			x += 3.2
	x = -11.0
	for b in Life.BIG:
		var mi := MeshInstance3D.new()
		mi.mesh = world.mesh(b[0])
		mi.position = Vector3(x, 0, 16.0)
		show.add_child(mi)
		x += 4.4
	for i in 4:
		var h: Node3D = life.person(i * 7, show)
		h.position = Vector3(-4.5 + i * 3.0, 0, 3.0)
	var c: Dictionary = card()
	if not c.is_empty():
		for lv in 2:
			var own: Node3D = cars.make_player({"k": c["k"], "c": c["c"], "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": c["m"]}, look(), lv)
			own.position = Vector3(-2.0 + lv * 4.0, 0, 0)
			show.add_child(own)
	# نقاط متباعدة: كل مرة أبعد مكان عن اللي شفناه
	var all: Array = []
	for e in nav.edges:
		all.append([e["p"][0], e["p"][e["p"].size() - 1]])
	var spots: Array = [all[0]]
	while spots.size() < 12:
		var far: Array = all[0]
		var fd: float = -1.0
		for a in all:
			var d: float = INF
			for s in spots:
				d = minf(d, Vector3(a[0]).distance_squared_to(s[0]))
			if d > fd:
				fd = d
				far = a
		spots.append(far)
	me.visible = true
	cam.fov = 62.0
	var i: int = 0
	for h in [12.5, 22.0]:
		world.set_hour(h)
		for s in spots:
			var dir: Vector3 = (Vector3(s[1]) - Vector3(s[0])) * Vector3(1, 0, 1)
			dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
			var at: Vector3 = s[0]
			show.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), at + dir * 9.0)
			me.global_position = at + dir * 5.0 + dir.cross(Vector3.UP) * 1.6
			cam.look_at_from_position(at + Vector3(0, 2.2, 0), at + dir * 10.0 + Vector3(0, 1.0, 0))
			world.bulb_t = 0.0
			world.step(0.0, at)
			_beams(false)
			for l in beams:
				l.visible = h > 20.0 and i % 2 == 0
				l.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at + Vector3(0, 0.7, 0))
			for z in 3:
				_puff(at + dir * 7.0, Vector3.ZERO, 9.0)
				_smoke(0.016)
				await get_tree().process_frame
			i += 1
			ui.loading(0.94 + 0.04 * i / 24.0)
	await _warm_lights(show, spots)
	for l in beams:
		l.visible = false
	_clear_smoke()
	show.queue_free()
	world.set_hour(was_h)
	print("INFO warm ms ", Time.get_ticks_msec() - t0)


func _specs() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


# كل عدد أضوية (أعمدة الشارع وضوا السيارة) يوصل لنفس الشي يحتاج تجهيز وحده.
# الوگفة بالليل من هنا: تطلع من تقاطع مظلم لشارع بيه أعمدة. فنجرب كل الأعداد گبل لا يلعب
func _warm_lights(show: Node3D, spots: Array) -> void:
	var keep: Array = []
	for o in world.bulbs:
		keep.append([o.omni_range, o.light_energy])
	for l in beams:
		l.spot_range = 500.0
		l.spot_angle = 80.0
	# صفر، واحد، أكثر من واحد: هذولة بس يفرقون عند كرت الشاشة
	for m in 3:
		var a0: int = _specs()
		for n in 3:
			for i in spots.size():
				var at: Vector3 = spots[i][0]
				var dir: Vector3 = (Vector3(spots[i][1]) - at) * Vector3(1, 0, 1)
				dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
				show.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), at + dir * 9.0)
				me.global_position = at + dir * 5.0 + dir.cross(Vector3.UP) * 1.6
				cam.look_at_from_position(at + Vector3(0, 2.2, 0), at + dir * 10.0 + Vector3(0, 1.0, 0))
				for k in world.bulbs.size():
					var o: OmniLight3D = world.bulbs[k]
					o.visible = k < m
					o.omni_range = 500.0
					o.light_energy = 0.4
					o.position = at + dir * 12.0 + Vector3(0, 5.0, 0)
				for k in 2:
					beams[k].visible = k < n
					beams[k].global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), at - dir * 30.0 + Vector3(0, 6.0, 0))
				_puff(at + dir * 7.0, Vector3.ZERO, 9.0)
				_smoke(0.016)
				await get_tree().process_frame
				ui.loading(0.98 + 0.02 * (m * 3 + n) / 9.0)
		var got: int = _specs() - a0
		print("INFO lights ", m, " new ", got)
	for k in world.bulbs.size():
		world.bulbs[k].omni_range = keep[k][0]
		world.bulbs[k].light_energy = keep[k][1]
		world.bulbs[k].visible = false
	for l in beams:
		l.spot_range = 42.0
		l.spot_angle = 30.0
	world.bulb_t = 0.0
	# التجهيز يكمل بالخلف، فننتظره يهدأ
	var calm: int = 0
	var last: int = _specs()
	var t0: int = Time.get_ticks_msec()
	while calm < 8 and Time.get_ticks_msec() - t0 < 12000:
		await get_tree().process_frame
		calm = calm + 1 if _specs() == last else 0
		last = _specs()


func _tick() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func look() -> Dictionary:
	S["wear"] = Data.fix(S["wear"])
	var l: Dictionary = look_of(S["wear"])
	l["mh"]["me"] = true
	return l


# الشكل من الملابس: كل قطعة لحالها على جسم اللاعب
func look_of(w: Dictionary) -> Dictionary:
	return {"mh": Data.dress(w), "g": w["g"], "av": "", "skin": "cf9a72", "shirt": "1f7fd1", "pants": "2c3a42", "cover": "none", "hair": "fade", "hairc": "231815", "beard": "none", "beardc": "231815", "mus": "none", "musc": "231815", "glass": "none", "coverc": ""}


func look_key() -> String:
	return str(S["wear"])


func _make_me() -> void:
	var at: Vector3 = me.global_position if me != null else home()
	var yw: float = me.yaw if me != null else 0.0
	if me != null:
		me.queue_free()
	S["av"] = str(look()["g"])
	me = Man.new()
	me.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(me)
	me.setup(look(), 0)
	me.ready_up()
	me.foot_sh.scale = Vector3.ONE * 0.6
	me.global_position = at
	me.yaw = yw
	me.rotation.y = yw
	for q in _ships():
		me.treads.append([(q as Transform3D).affine_inverse(), 1.0, 2.15, -14.73, 0.213, 3.96, 0.2125, 14.0])
	me.punched.connect(_punch_land)
	me.tossed.connect(func() -> void: stones.launch())
	if held_k != "" and stones != null:
		if Gun.G.has(held_k):
			guns.take(held_k)
		else:
			stones.hold(held_k)
	me.leap.connect(func() -> void: snd.hit("jump", 1.0))
	me.landing.connect(func(v: float) -> void:
		shake = maxf(shake, clampf(v * 0.03, 0.0, 0.35))
		if v > 9.5:
			hurt((v - 9.0) * 6.0)
		snd.hit("land", 1.0))
	_fresh_cars()


# السيارة بيها نسخة من السايق: إذا اللاعب بدّل شكله تنبني من جديد بنفس مكانها
func _fresh_cars() -> void:
	for c in fleet.duplicate():
		if not c.has_meta("card") or str(c.get_meta("look_av", "")) == look_key():
			continue
		var at: Transform3D = c.global_transform
		var q: Dictionary = c.get_meta("card")
		if car == c:
			car = null
		fleet.erase(c)
		remove_child(c)
		var d: Car = spawn_car(q, at.origin, 0.0)
		d.global_transform = at
		d.reset_physics_interpolation()
		for i in d.wh.size():
			for k in ["x", "x0", "y", "spin"]:
				d.wh[i][k] = c.wh[i][k]
			if not d.two:
				d.wh[i]["node"].position.y = c.wh[i]["y"]
		# بعيدة وگاعها ما محمل: تبقى ثابتة لحد ما نوصلها
		d.freeze = true
		c.queue_free()


func home() -> Vector3:
	var n: Array = world.J["nav"]["n"][24]
	return Vector3(float(n[0]) + 13.0, 0.2, float(n[2]) + 13.0)


# نبدي اللعب: اللاعب بمكانه الأخير وسيارته قريبة
func begin() -> void:
	var at: Vector3 = home()
	var yw: float = 0.0
	if S["at"] is Array and S["at"].size() == 4:
		at = Vector3(S["at"][0], float(S["at"][1]) + 0.1, S["at"][2])
		yw = float(S["at"][3])
	sky_now()
	world.stream(at, true)
	me.reset()
	me.visible = true
	me.global_position = at
	me.yaw = yw
	cy = yw
	piv = at + Vector3(0, 1.5, 0)
	mode = "walk"
	pad.visible = true
	pad.driving = false
	if ui.cbox == null:
		ui.chat_box()
	play_t = t
	call_deferred("_first_car")
	snd.level("menu", 0.0, 1.0)
	if int(S["tale"]) >= 0:
		S["made"] = true
		save()
		tale.begin()
	elif back_k > 0:
		ui.toast("الأجسام والملابس صارت جديدة. رجعنالك %s سعر ملابسك القديمة" % Data.cash(back_k))
		back_k = 0
		save()


func _first_car() -> void:
	if fleet.is_empty() and not S["cars"].is_empty():
		var q: Dictionary = S["cars"][S["cur"]]
		if q.has("at") and Vector2(float(q["at"][0]) - me.global_position.x, float(q["at"][2]) - me.global_position.z).length() < 170.0:
			spawn_car(q, Vector3(q["at"][0], float(q["at"][1]) + 0.12, q["at"][2]), float(q["at"][3]))
		else:
			call_car(S["cur"], true)


func spawn_car(q: Dictionary, at: Vector3, yw: float) -> Car:
	for c in fleet.duplicate():
		if c.has_meta("card") and c != car:
			_keep_cars()
			fleet.erase(c)
			c.queue_free()
	var c: Car = Car.new()
	add_child(c)
	c.spec = {"p": q["p"], "d": q["d"], "e": q["e"], "b": q["b"], "f": q["f"], "m": q["m"]}
	c.setup(cars, q["k"], q["c"], look(), marks_mm)
	c.set_meta("look_av", look_key())
	_tuned(c, q)
	c.puffs = _puff
	c.set_meta("card", q)
	q.erase("dn")
	c.global_transform = Transform3D(Basis(Vector3.UP, yw), at)
	c.reset_physics_interpolation()
	fleet.append(c)
	return c


# يستدعي سيارته لأقرب موقف أو لأقرب شارع
# مكان فارغ يم الرصيف: ما بيه سيارة ولا عمود
func free_curb(p: Vector3, skip: Node3D = null) -> Array:
	world.stream(p, true)
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.0, 1.0, 5.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	var ex: Array[RID] = []
	if skip is CollisionObject3D:
		ex.append(skip.get_rid())
	q.exclude = ex
	var first: Array = nav.curb(p)
	var f := Vector3(sin(first[1]), 0, cos(first[1]))
	for k in [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -18.0, 25.0, -25.0]:
		var r: Array = nav.curb(p + f * k)
		q.transform = Transform3D(Basis(Vector3.UP, r[1]), r[0] + Vector3(0, 0.95, 0))
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return r
	return first


func call_car(i: int, free: bool = false) -> bool:
	var q: Dictionary = S["cars"][i]
	if not free and not q.get("lent", false) and not pay(5, "استدعاء سيارة"):
		return false
	S["cur"] = i
	var r: Array = free_curb(me.global_position)
	spawn_car(q, r[0] + Vector3(0, 0.15, 0), r[1])
	return true


func card() -> Dictionary:
	return car.get_meta("card") if car != null and car.has_meta("card") else {}


func pay(k: int, _why: String = "") -> bool:
	if int(S["money"]) < k:
		ui.toast("فلوسك ما تكفي. تحتاج %s" % Data.cash(k), true)
		return false
	S["money"] = int(S["money"]) - k
	snd.hit("cash", 1.0)
	pad.queue_redraw()
	return true


func earn(k: int, xp: int, why: String) -> void:
	S["money"] = int(S["money"]) + k
	snd.hit("cash", 1.0)
	ui.toast("%s   \u200e+%s" % [why, Data.cash(k)])
	add_xp(xp)
	pad.queue_redraw()


# مبلغ بالدينار: الكسور تنجمع لحد ما تصير ألف
func earn_d(d: int, xp: int, why: String) -> void:
	var a: int = int(S["cent"]) + d
	S["money"] = int(S["money"]) + int(floor(a / 1000.0))
	S["cent"] = posmod(a, 1000)
	snd.hit("cash", 1.0)
	ui.toast("%s   \u200e+%s" % [why, Data.din(d)])
	add_xp(xp)
	pad.queue_redraw()


func need_xp() -> int:
	return 80 + int(S["lvl"]) * 45


# العملة النادرة: من المستويات والمهمات الصعبة بس، وما تنباع بفلوس حقيقية
func gems(k: int, why: String) -> void:
	S["gem"] = int(S["gem"]) + k
	ui.toast("%s   \u200e+%d نادرة" % [why, k])


# وقت الدروس هذي المحلات مجانية. السيارات والفندق والسلاح والإجازات والتعديل بفلوس دايماً
const FREE := ["clothes", "food", "market", "pharm", "clinic", "gas", "wash", "fix"]


func free_at(k: String) -> bool:
	return int(S["tale"]) >= 2 and k in FREE and not k in S["skip"]


func free_here() -> bool:
	return free_at(str(ui.spot.get("k", "")))


func due(p: int) -> int:
	return 0 if free_here() else p


func tag(p: int) -> String:
	return "مجاني" if free_here() else Data.cash(p)


func pay_all(k: int, g: int) -> bool:
	if int(S["gem"]) < g:
		ui.toast("تحتاج %d من العملة النادرة. تجيك من المستويات والمهمات" % g, true)
		return false
	if k > 0 and not pay(k):
		return false
	S["gem"] = int(S["gem"]) - g
	return true


# التعديل الداخلي: يغير السياقة فعلاً
func _tuned(c: Car, q: Dictionary) -> void:
	var m: Dictionary = q["m"]
	var en: float = float(m.get("en", 0))
	var tu: float = float(m.get("tu", 0))
	c.vmax = float(Cars.DATA[q["k"]]["mx"]) / 3.6 * (1.0 + 0.04 * en + 0.02 * tu)
	c.power = {"sport": 345000.0, "royal": 205000.0, "classic": 178000.0, "roadster": 138000.0, "suv": 158000.0, "sedan": 116000.0, "taxi": 104000.0, "scooter": 11000.0, "chopper": 42000.0, "tour": 52000.0, "race": 98000.0, "bike": 2600.0, "tipper": 190000.0, "semi": 230000.0}.get(q["k"], 165000.0) * (1.0 + 0.08 * en + 0.10 * tu)
	# كل نوع وانطلاقته: السبورت يطير، والتكسي على مهله
	c.push = ({"sport": 12800.0, "royal": 8600.0, "classic": 8000.0, "pickup": 8500.0, "roadster": 7300.0, "suv": 7500.0, "sedan": 6900.0, "taxi": 6200.0, "scooter": 1000.0, "chopper": 2300.0, "tour": 2500.0, "race": 3300.0, "bike": 420.0, "tipper": 9500.0, "semi": 11000.0}.get(q["k"], 8200.0)) * (1.0 + 0.05 * en + 0.05 * tu)
	c.stop_k = 1.0 + 0.10 * float(m.get("br", 0))
	c.mu = 1.12 + 0.05 * float(m.get("ti", 0))
	c.stiff = (0.22 if not c.two else 0.6) + 0.07 * float(m.get("su", 0))


func add_xp(x: int) -> void:
	S["xp"] = int(S["xp"]) + x
	while int(S["xp"]) >= need_xp():
		S["xp"] = int(S["xp"]) - need_xp()
		S["lvl"] = int(S["lvl"]) + 1
		var lg: int = mini(4 + int(S["lvl"]), 30)
		S["money"] = int(S["money"]) + lg
		var gm: int = 6 if int(S["lvl"]) % 5 == 0 else 1
		S["gem"] = int(S["gem"]) + gm
		snd.hit("level", 1.0)
		ui.big("مستوى %d" % int(S["lvl"]), "هدية: %s و %d نادرة" % [Data.cash(lg), gm])


func hurt(h: float) -> void:
	S["hp"] = clampf(float(S["hp"]) - h, 0.0, 100.0)
	pad.flash = 1.0
	if float(S["hp"]) <= 0.0:
		_faint()


func heal(h: float) -> void:
	S["hp"] = clampf(float(S["hp"]) + h, 0.0, 100.0)


# دمه خلص: يغمى عليه ويصحى يم أقرب عيادة
func _faint() -> void:
	if mode == "faint":
		return
	if mode == "drive":
		car.on = false
		pad.driving = false
	mode = "faint"
	jobs.cancel("")
	ui.dark("أغمي عليك", func() -> void:
		var b: Dictionary = nearest_spot("clinic", me.global_position)
		var fee: int = mini(int(S["money"]), 60)
		S["money"] = int(S["money"]) - fee
		S["hp"] = 70.0
		put_me(Vector3(b["p"][0], 0.2, b["p"][1]), float(b["yaw"]))
		mode = "walk"
		car = null
		spot_skip = world.J["spot"].find(b)
		ui.toast("صحيت بالعيادة. دفعت %s علاج" % Data.cash(fee)))


func put_me(p: Vector3, yw: float) -> void:
	if rec != null:
		rec.skip_t = maxf(rec.skip_t, 0.5)
	world.stream(p, true)
	if me.act_on != "":
		me.act_stop()
	me.reset()
	me.visible = true
	me.global_position = p
	me.yaw = yw
	me.rotation.y = yw
	cy = yw
	swim_on = false
	piv = p + Vector3(0, 1.5, 0)
	piv_v = Vector3.ZERO


func nearest_spot(k: String, at: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = INF
	for s in world.J["spot"]:
		if s["k"] == k:
			var d: float = Vector2(float(s["p"][0]) - at.x, float(s["p"][1]) - at.z).length()
			if d < bd:
				bd = d
				best = s
	return best


func here() -> Vector3:
	if mode == "boat" and boat != null:
		return boat.global_position
	return car.global_position if car != null and mode in ["drive", "leave"] else me.global_position


func facing() -> float:
	if mode == "boat":
		return boat_h
	if car != null and mode == "drive":
		var f: Vector3 = car.global_transform.basis.z
		return atan2(f.x, f.z)
	return me.yaw


# معالجات هواوي (Maleoon) تطلع مربعات مظلمة ويه تنعيم MSAA. تنعيم FXAA يبقى شغال
static func tiles_bad() -> bool:
	return RenderingServer.get_video_adapter_name().containsn("maleoon")


func apply_settings() -> void:
	var s: Dictionary = S["set"]
	Engine.max_fps = int(s["fps"])
	world.far_k = clampf(float(s.get("far", 1.0)), 0.5, 1.5)
	world.set_quality(int(s["q"]))
	var shq: int = int(s.get("sh", 1 if bool(s["shadow"]) else 0))
	world.sun.shadow_enabled = shq > 0
	if shq == 2:
		world.sun.directional_shadow_max_distance *= 1.3
	world.env.glow_enabled = bool(s.get("glow", false))
	world.env.glow_intensity = 0.5
	world.env.glow_bloom = 0.04
	world.env.fog_enabled = bool(s.get("fog", true))
	var hpx: float = float(DisplayServer.window_get_size().y)
	var goal: float = [640.0, 800.0, 1000.0][clampi(int(s.get("res", s["q"])), 0, 2)]
	get_viewport().scaling_3d_scale = clampf(goal / maxf(hpx, 1.0), 0.45, 1.0 if dry else 0.97)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if tiles_bad() or not bool(s.get("aa", int(s["q"]) > 0)) else Viewport.MSAA_2X
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	low_n = 0
	for k in s["vol"]:
		snd.vol[k] = float(s["vol"][k])
	snd.apply()
	pad.big = float(s["size"])
	pad.steer_k = str(s.get("steer", "btn"))
	pad.queue_redraw()


func _marks_up() -> void:
	marks_mm = MultiMesh.new()
	marks_mm.transform_format = MultiMesh.TRANSFORM_3D
	marks_mm.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://tex/skid.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.roughness = 0.9
	sm.uv1_scale = Vector3(1, 0.5, 1)
	pm.material = sm
	marks_mm.mesh = pm
	marks_mm.instance_count = Car.MARKS
	for i in Car.MARKS:
		marks_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
	marks_mm.custom_aabb = AABB(Vector3(-1000, -10, -1100), Vector3(2000, 160, 2000))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = marks_mm
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mm)


func _rain_up() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 0.7
	rain.emitting = false
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13, 0.5, 13)
	pm.direction = Vector3(0.06, -1, 0)
	pm.spread = 1.0
	pm.initial_velocity_min = 17.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3.ZERO
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.82, 0.92, 0.30)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = m
	rain.draw_pass_1 = q
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)


func set_weather(w: String) -> void:
	weather = w


# ============ الوقت والطقس واحد للكل ============
# ينحسبون من ساعة السيرفر، فكل اللاعبين عندهم نفس الساعة ونفس المطر بنفس اللحظة
const DAY_S := 8640.0
# فرق ساعة الجهاز عن السيرفر، وهل أخذناه من السيرفر نفسه
var off_s: float = 0.0
var synced: bool = false
# للفحص بس: الساعة والطقس يثبتون على الي ينحط
var hold: bool = false
var roof_t: float = 0.0
var roofed: bool = false


func now_s() -> float:
	return Time.get_unix_time_from_system() + off_s


# ساعة جديدة من السيرفر أو لاعب: قبل اللعب تنحط مباشرة، ووقت اللعب نقرب منها شوية شوية حتى الوقت ما يرجع لورا
var off_to: float = 0.0


func set_clock(o: float) -> void:
	off_to = o
	if not ready_ok or mode == "menu":
		off_s = o



# السطر Date من جواب السيرفر: Tue, 29 Dec 2026 08:50:00 GMT
func server_time(hd: PackedStringArray) -> void:
	for h in hd:
		if h.to_lower().begins_with("date:"):
			var p: PackedStringArray = h.substr(5).strip_edges().split(" ", false)
			var m: int = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(p[2]) + 1 if p.size() >= 5 else 0
			if m > 0:
				set_clock(float(Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [p[3], m, int(p[1]), p[4]])) - Time.get_unix_time_from_system())
				synced = true
			return


# الليل (من 6 ونص العصر لحد 6 الفجر) 25 دقيقة حقيقية، والنهار ساعتين تقريباً. اليوم كله بنفس الطول
const NIGHT_S := 1500.0
const DAWN := 6.0
const DUSK := 18.4


static func hour_at(t: float) -> float:
	var u: float = fposmod(t, DAY_S)
	var nh: float = NIGHT_S / (24.0 - DUSK + DAWN)
	var a: float = DAWN * nh
	var b: float = DAY_S - (24.0 - DUSK) * nh
	if u < a:
		return u / nh
	if u > b:
		return DUSK + (u - b) / nh
	return DAWN + (u - a) / (b - a) * (DUSK - DAWN)


# السما صافية دايماً: الي يتغير هو الوقت بس، من النهار لليل وبالعكس
static func weather_at(_t: float) -> String:
	return "clear"


# تحت سگف أو جوّه مبنى أو بالستوديو: ماكو مطر
func _inside(dt: float) -> bool:
	if mode in ["room", "menu"] or stage != null:
		return true
	roof_t -= dt
	if roof_t <= 0.0:
		roof_t = 0.25
		var a: Vector3 = here() + Vector3(0, 2.2, 0)
		var q := PhysicsRayQueryParameters3D.create(a, a + Vector3(0, 16, 0), 1)
		roofed = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return roofed


# أول ما يدخل: السما تصير بحالتها مباشرة، مو تتغير شوية شوية
func sky_now() -> void:
	if hold:
		return
	world.hour = hour_at(now_s())
	weather = weather_at(now_s())
	world.cloud = {"clear": 0.32, "cloud": 0.66, "rain": 0.96}[weather]
	wet_t = 1.0 if weather == "rain" else 0.0
	_sky_t = 0.0


func _sky(dt: float) -> void:
	if absf(off_to - off_s) > 1.5:
		off_s = move_toward(off_s, off_to, dt * 0.5)
	var h: float = world.hour
	# مشهد البداية له وقته الخاص، وبعده يرجع لوقت المدينة
	if not hold and mode != "menu" and tale.on != "cut":
		h = hour_at(now_s())
		weather = weather_at(now_s())
		var gd: int = int(floor(now_s() / DAY_S))
		if int(S.get("gd", 0)) != gd:
			if S.has("gd"):
				S["day"] = int(S["day"]) + 1
				_new_day()
			S["gd"] = gd
	var goal: float = {"clear": 0.32, "cloud": 0.66, "rain": 0.96}[weather]
	world.cloud = move_toward(world.cloud, goal, dt * 0.02)
	var wet: bool = weather == "rain" and world.cloud > 0.85
	var dry_in: bool = _inside(dt)
	rain.emitting = wet and not dry_in
	# المطر الي بالهوا يختفي فوراً من يدخل
	rain.visible = not dry_in
	wet_t = move_toward(wet_t, 1.0 if wet else 0.0, dt * (0.08 if wet else 0.02))
	world.wet = wet_t
	snd.level("rain", 0.5 if rain.emitting else (0.12 if wet and mode == "walk" and roofed else 0.0), 1.0)
	rain.global_position = cam.global_position + Vector3(0, 7, 0)
	_sky_t -= dt
	world.hour = h
	if _sky_t <= 0.0:
		_sky_t = 0.5
		world.set_hour(h, false)
		cars.sky(Color("2f66a8").lerp(Color("060a16"), world.night), Color("b9c9d6").lerp(Color("141d30"), world.night))


var _sky_t: float = 0.0


# يوم جديد: إيجار الغرف يخلص بوقته
func _new_day() -> void:
	for r in S["rooms"].duplicate():
		if r["how"] == "rent" and float(r.get("end", 0.0)) < Time.get_unix_time_from_system():
			S["rooms"].erase(r)
			ui.toast("خلصت مدة إيجار غرفة %d" % int(r["n"]))


func _tap(k: String) -> void:
	idle_look = 9.0 if k in ["gas"] else idle_look
	match k:
		"bug":
			rec.send()
		"update":
			live.press()
		"jump":
			if lad_on:
				pass
			elif swim_on:
				_swim_out()
			elif mode == "walk" and me.mode == "walk" and not me.fly:
				if me.act_on != "":
					me.act_stop()
				if not me.try_climb():
					me.jump()
		"hit":
			_hit()
		"aim":
			guns.aim_on = not guns.aim_on
		"load":
			guns.load_gun()
		"n_sit":
			_sit()
		"n_drink":
			_drink()
		"n_shake":
			net.greet(near_i)
		"n_party":
			net.join_dance(near_i)
		"n_yes":
			net.yes()
		"slots":
			pad.slots_on = not pad.slots_on
		"dots":
			pad.wheel = "" if pad.wheel != "" else "main"
		"w_close":
			pad.wheel = ""
		"w_move":
			pad.wheel = ""
			ui.acts()
		"w_friend":
			pad.wheel = ""
			ui.pals.around()
		"w_car":
			pad.wheel = "car"
		"w_back":
			pad.wheel = "main"
		"w_lock":
			ride.lock()
			if mode != "drive":
				pad.wheel = ""
		"w_radio":
			pad.wheel = ""
			ui.radio()
		"w_haz":
			ride.hazards()
		"w_eng":
			ride.engine(car != null and car.dead)
		"w_lamp":
			lamp_on = not lamp_on
			snd.hit("switch", 1.0)
		"w_left":
			ride.signal_to(-1)
		"w_right":
			ride.signal_to(1)
		"w_seat":
			pad.wheel = ""
			ui.seats()
		"w_tow":
			pad.wheel = ""
			_confirm("تطلب السطحة؟", "تاخذ سيارتك لأقرب فيتر. " + ("مجاناً لأنك جديد" if ride.tow_price() == 0 else "السعر %s" % Data.cash(ride.tow_price())), "اي، اطلبها", ride.tow)
		"ride":
			if lad_on:
				# يترك السلم: يوگع بالماي
				if lad_k < 0.0:
					_ladder_off()
			elif pad.can_climb:
				var l: Array = near_ladder()
				if not l.is_empty():
					_ladder_on(l)
			elif pad.can_ride:
				enter()
			elif pad.can_boat:
				_board()
		"exit":
			if mode == "boat":
				_unboard()
			elif mode == "pass":
				ride.hop_out()
			else:
				leave()
		"horn":
			snd.hit("horn", 1.0)
			life.honk()
			tale.honk()
		"lamp":
			lamp_on = not lamp_on
			snd.hit("switch", 1.0)
		"radio":
			ui.radio()
		"flip":
			if mode == "drive":
				car.flip()
		"view":
			cam_far = (cam_far + 1) % 3
		"act":
			if not lad_on:
				ui.acts()
		"menu":
			ui.menu()
		"map":
			ui.map()
		"bag":
			ui.bag()
		"task":
			ui.tasks()
		"chat":
			ui.chat()
		"spot":
			open_spot()
		"door":
			room.leave()
		"bed":
			room.sleep()


# مربع من الاختصارات انضغط. long: يبدل الي بي
func slot(i: int, long: bool = false) -> void:
	var k: String = str(S["sl"][i])
	if k == "" or long:
		ui.slot_pick(i)
	elif k == "stone":
		if mode == "walk":
			guns.take("")
			stones.hold("stone" if stones.hand == null else "")
	elif Gun.G.has(k):
		if mode == "walk" and not tale.film_on():
			guns.take("" if held_k == k else k)
	elif int(S["bag"].get(k, 0)) <= 0:
		ui.toast("خلص %s. اشتري من المحل" % Data.ITEMS[k][0], true)
	else:
		ui.use(k, false)
	pad.queue_redraw()


func set_fm(i: int) -> void:
	fm = i
	if i >= 0:
		quest.count("radio")
		tunes.stop()
		tunes.from()
	pad.queue_redraw()
	var p: AudioStreamPlayer = snd.loops["radio"]
	if fm < 0:
		# صفر مباشرة: التخفيت التدريجي كان يرجع يشغلها وتبقى تشتغل وحدها
		p.stop()
		snd.now["radio"] = 0.0
		return
	var s: AudioStream = snd.song(Sounds.FM[fm][0])
	p.stream = s
	p.play(snd.fm_at(s))
	snd.level("radio", 0.6, 1.0)
	ui.toast("%s   %s FM" % [Sounds.FM[fm][3], Sounds.FM[fm][1]])


# ============ دوائر المحلات ============

func _spots(dt: float) -> void:
	if not mode in ["walk", "drive"] or ui.busy() or tale.busy() or saga.live:
		return
	var p: Vector3 = here()
	var now: int = -1
	var l: Array = world.J["spot"]
	for i in l.size():
		var s: Dictionary = l[i]
		var dx: float = float(s["p"][0]) - p.x
		var dz: float = float(s["p"][1]) - p.z
		if dx * dx + dz * dz < float(s["r"]) * float(s["r"]) * 1.1 and p.y < 2.5:
			now = i
			break
	if now < 0:
		spot_skip = -1
		spot_in = -1
	elif now != spot_skip and now != spot_in:
		var k: String = l[now]["k"]
		var needs_car: bool = k in ["fix", "tune", "wash", "gas"]
		if needs_car and mode != "drive":
			spot_in = now
			ui.toast("ادخل الدائرة بسيارتك")
		elif not needs_car and mode == "drive":
			spot_in = now
			ui.toast("انزل من السيارة وادخل الدائرة")
		elif mode == "drive" and absf(car.v) > 2.2:
			pass
		elif mode == "walk" and (me.mode != "walk" or me.fly):
			pass
		else:
			spot_in = now
			open_spot()


func open_spot() -> void:
	if spot_in < 0:
		return
	var s: Dictionary = world.J["spot"][spot_in]
	spot_skip = spot_in
	pad.clear()
	me.vel = 0.0
	if mode == "drive":
		car.gas = 0.0
		car.brake = 1.0
	snd.hit("click", 1.0)
	ui.shop(s, spot_in)


# ============ منصة العرض: سيارة أو شخص گدام المحل ============

func stage_show(kind: String, what: Dictionary, _s: Dictionary = {}) -> void:
	var fresh_in: bool = stage == null
	var pos: float = 0.0
	if stage != null:
		if kind == "man" and stage_k == "man" and stage.get_child_count() > 0 and stage.get_child(0) is Man:
			pos = stage.get_child(0).ap.current_animation_position
		stage.queue_free()
		stage = null
	if studio == null:
		studio = Studio.new()
		studio.game = self
		add_child(studio)
	stage_k = kind
	stage = Node3D.new()
	add_child(stage)
	studio.show_kind("garage" if kind == "car" else "ward")
	if kind == "gun":
		var m: Node3D = Gun.build(what["k"], what["q"])
		m.scale = Vector3.ONE * (5.2 if what["k"] == "g17" else 2.35)
		m.position = Vector3(0, 0.95, -0.05 if what["k"] == "g17" else -0.42)
		var pv := Node3D.new()
		pv.add_child(m)
		stage.add_child(pv)
	elif kind == "car":
		var m: Node3D = cars.make_player({"k": what["k"], "c": what["c"], "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": what.get("m", {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0})}, look(), 1)
		m.get_meta("driver").visible = false
		stage.add_child(m)
	else:
		var m := Man.new()
		m.lite = true
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		stage.add_child(m)
		m.setup(what["look"], 0)
		m.ready_up()
		m.state("stop")
		# واگف وباوع عليك: بدون التفات، والحركة تكمل من مكانها من يتغير الشكل
		m.idle_t = 1e9
		m.ap.seek(pos, true)
	stage.global_position = Studio.DEEP + Vector3(0, 0.06 if kind == "car" else 0.10, 0)
	if fresh_in:
		st_yaw = 0.75 if kind == "car" else 0.25
		st_zoom = 1.0
		st_auto = kind != "man"
		if kind == "gun":
			st_yaw = PI / 2.0
		_sc = Vector4.ZERO
	stage.rotation.y = st_yaw
	me.visible = false


func stage_clear() -> void:
	if stage != null:
		stage.queue_free()
		stage = null
	if studio != null:
		studio.hide_all()
	stage_k = ""
	if mode in ["walk", "room"]:
		me.visible = true


# ============ السباحة ============

var swim_said: float = -99.0


func _swim(dt: float) -> bool:
	var p: Vector3 = me.global_position
	var g: float = world.ground_y(p.x, p.z)
	if not swim_on:
		if p.y < World.SEA - 0.75 and g < World.SEA - 1.18 and me.mode != "climb":
			swim_on = true
			me.reset()
			me.global_position = Vector3(p.x, World.SEA - 1.0, p.z)
			me.lock = "tread_m"
			me.clip = ""
			me._play("tread_m", 0.25)
			snd.hit("land", 0.8)
			if t - swim_said > 40.0:
				ui.toast("اسبح للساحل، أو اقفز يم الحايط حتى تصعد")
			swim_said = t
		return swim_on
	var s: Vector2 = bot.get("stick", pad.stick)
	var d: Vector3 = Vector3(-s.x, 0, -s.y).rotated(Vector3.UP, cy)
	var k: String = "swim_m" if d.length() > 0.15 else "tread_m"
	if me.lock != k:
		me.lock = k
		me.clip = ""
		me._play(k, 0.35)
	if d.length() > 0.15:
		me.yaw = lerp_angle(me.yaw, atan2(d.x, d.z), minf(1.0, dt * 4.0))
		me.rotation.y = me.yaw
		me.vel = lerpf(me.vel, 3.4 if pad.run_lock else lerpf(1.2, 3.4, clampf(d.length(), 0.0, 1.0)), minf(1.0, dt * 2.4))
	else:
		me.vel = lerpf(me.vel, 0.0, minf(1.0, dt * 2.0))
	var to: Vector3 = p + me.fwd() * me.vel * dt
	if me._ray(Vector3(p.x, World.SEA - 0.3, p.z), Vector3(to.x, World.SEA - 0.3, to.z) + me.fwd() * 0.45, 1).is_empty():
		p = to
	var deep: float = -0.84 if k == "swim_m" else -1.36
	p.y = lerpf(p.y, world.sea_y(p.x, p.z) + deep + sin(t * 1.7) * 0.03, minf(1.0, dt * 4.0))
	me.global_position = p
	me.state("walk")
	var gs: float = world.ground_y(p.x, p.z)
	if gs > World.SEA - 0.92:
		swim_on = false
		me.lock = ""
		me.clip = ""
		me.fly = false
		me.vy = 0.0
		me.global_position.y = maxf(p.y, gs)
		me.clip = ""
		me.global_position.y = world.ground_y(p.x, p.z) + 0.05
		me._play("idle_" + me.g, 0.3)
	return swim_on


func _swim_out() -> void:
	# حايط النهر أو الرصيف الخشب: يطلع فوگه
	var p: Vector3 = me.global_position
	for a in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, me.yaw + PI + a * PI / 4.0)
		var h: Dictionary = me._ray(p + d * 1.3 + Vector3(0, 5.0, 0), p + d * 1.3 + Vector3(0, 0.4, 0), 1)
		if not h.is_empty() and h["normal"].y > 0.7 and h["position"].y > World.SEA + 0.2 and by_ship(h["position"]) < 0:
			swim_on = false
			me.lock = ""
			me.reset()
			me.global_position = h["position"] + Vector3(0, 0.05, 0)
			me.yaw = atan2(d.x, d.z)
			me.act("up_f")
			return
	ui.toast("السفينة تصعد لها من سلم الحبل على جانبها" if by_ship(p) >= 0 else "قرّب من الحايط أكثر")


# ============ البلم ============

const BOAT_Y := -0.15
# گعدته بالمصطبة الورا ومسكة الماطور، بإحداثيات البلم
const SEAT := Vector3(0.40, 0.10, -0.97)
const TILLER := Vector3(0.18, 1.03 + BOAT_Y, -1.74)


func _boats_up() -> void:
	for q in world.J["boats"]:
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = world.mesh("boat")
		n.add_child(m)
		m.position.y = BOAT_Y
		add_child(n)
		n.global_position = Vector3(q[0], World.SEA, q[1])
		n.rotation.y = float(q[2])
		boats.append(n)
	_hulls()


# الماي ينقص من جوه البلام
func _hulls() -> void:
	var h := PackedVector4Array()
	for i in 4:
		if i < boats.size():
			var b: Node3D = boats[i]
			var f: Vector3 = b.global_basis.z
			var n: float = maxf(0.001, Vector2(f.x, f.z).length())
			h.append(Vector4(b.global_position.x, b.global_position.z, f.x / n, f.z / n))
		else:
			h.append(Vector4(99999, 99999, 0, 1))
	world.waterm.set_shader_parameter("hull", h)
	var v := PackedFloat32Array([0, 0, 0, 0])
	for i in mini(4, boats.size()):
		if boats[i] == boat:
			v[i] = maxf(0.0, boat_v)
		else:
			for o in net.others.values() if net != null else []:
				if o["boat"] == boats[i] and o["bo"].size() == 3:
					v[i] = maxf(0.0, float(o["bo"][2]))
	world.waterm.set_shader_parameter("hv", v)


# كل بلم يطفو على الموج: ارتفاعه وميلانه من الماي الي جواه
func _afloat(b: Node3D, yw: float, pitch: float, lean: float) -> void:
	var p: Vector3 = b.global_position
	var f := Vector3(sin(yw), 0, cos(yw))
	var r := Vector3(f.z, 0, -f.x)
	var y0: float = world.sea_y(p.x + f.x * 1.7, p.z + f.z * 1.7)
	var y1: float = world.sea_y(p.x - f.x * 1.7, p.z - f.z * 1.7)
	var y2: float = world.sea_y(p.x + r.x * 0.8, p.z + r.z * 0.8)
	var y3: float = world.sea_y(p.x - r.x * 0.8, p.z - r.z * 0.8)
	b.global_position.y = (y0 + y1 + y2 + y3) * 0.25 + 0.03
	b.basis = Basis(Vector3.UP, yw) * Basis(Vector3.RIGHT, pitch - atan2(y0 - y1, 3.4) * 0.8) * Basis(Vector3.BACK, lean + atan2(y2 - y3, 1.6) * 0.6)


func _sea(dt: float) -> void:
	world.sea_step(now_s(), wet_t, cam.global_position, dt)
	for b in boats:
		if b != boat and not net.sails(b) and b.global_position.distance_to(cam.global_position) < 160.0:
			_afloat(b, b.rotation.y, 0.0, 0.0)


func near_boat() -> Node3D:
	for b in boats:
		var d: Vector3 = b.global_position - me.global_position
		if Vector2(d.x, d.z).length() < 4.2 and absf(d.y) < 3.2 and not net.sails(b):
			return b
	return null


func _board() -> void:
	var b: Node3D = near_boat()
	if b == null:
		return
	boat = b
	boat_h = b.rotation.y
	boat_v = 0.0
	swim_on = false
	me.reset()
	mode = "boat"
	pad.driving = true
	pad.clear()
	me.lock = ""
	me.clip = ""
	me.act("sit_m")


# النزول: إذا يمه ساحل أو رصيف يوگف عليه، وإلا ينزل بالماي يم البلم. السفينة إلها سلم
func _unboard() -> void:
	var p: Vector3 = boat.global_position
	for r in [2.2, 3.2]:
		for a in 16:
			var q: Vector3 = p + Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0)) * r
			var h: Dictionary = me._ray(q + Vector3(0, 3.0, 0), q - Vector3(0, 1.5, 0), 1)
			if not h.is_empty() and h["position"].y > World.SEA - 0.4 and h["normal"].y > 0.7 and by_ship(h["position"]) < 0:
				_off_boat(h["position"] + Vector3(0, 0.05, 0), false)
				return
	# الجهة الفارغة: يمين البلم، يساره، أو وراه
	var b: Basis = boat.global_basis
	for d in [b.x, -b.x, -b.z]:
		var q: Vector3 = p + (d as Vector3).normalized() * (2.0 if d != -b.z else 3.4)
		if me._ray(p + Vector3(0, 0.3, 0), q + Vector3(0, 0.3, 0) + (q - p).normalized() * 0.4, 1).is_empty():
			_off_boat(Vector3(q.x, World.SEA - 0.95, q.z), world.ground_y(q.x, q.z) < World.SEA - 0.95)
			return
	ui.toast("المكان ضيق. ابعد البلم شوية")


func _off_boat(at: Vector3, wet: bool) -> void:
	me.reset()
	me.act_stop()
	if not wet:
		at.y = maxf(at.y, world.ground_y(at.x, at.z) + 0.05)
	me.global_position = at
	me.yaw = boat_h
	me.rotation.y = boat_h
	mode = "walk"
	pad.driving = false
	pad.clear()
	boat = null
	if wet:
		swim_on = true
		me.lock = "tread_m"
		me.clip = ""
		me._play("tread_m", 0.25)
		snd.hit("land", 0.7)
		if by_ship(at) >= 0:
			ui.toast("اسبح لسلم الحبل على جانب السفينة")


# ============ السفن وسلم الحبل ============
# مكان السلم بإحداثيات السفينة، على الجانبين
const LAD_X := 3.93
const LAD_Z := -13.45
const LAD_LO := 0.72
const LAD_HI := 3.45
const DECK := 3.70
var ships: Array = []
var lad: Transform3D = Transform3D()
var lad_on: bool = false
var lad_s: float = 1.0
var lad_h: float = 0.0
# الصعود للسطح أو النزول منه: 0 لحد 1، وصفر يعني هو على السلم نفسه
var lad_k: float = -1.0
var lad_in: bool = true


func _ships() -> Array:
	if ships.is_empty():
		for q in world.J["ins"]:
			if q[0] == "yacht":
				ships.append(Transform3D(Basis(Vector3.UP, float(q[4])), Vector3(q[1], q[2], q[3])))
	return ships


# رقم السفينة الي يمها هالمكان، أو -1
func by_ship(p: Vector3) -> int:
	var l: Array = _ships()
	for i in l.size():
		var v: Vector3 = (l[i] as Transform3D).affine_inverse() * p
		if absf(v.x) < 10.0 and absf(v.z) < 23.0:
			return i
	return -1


# السلم القريب: [السفينة، الجهة، من فوگ لو من جوه]
func near_ladder() -> Array:
	var i: int = by_ship(me.global_position)
	if i < 0 or lad_on or mode != "walk" or me.mode != "walk":
		return []
	var v: Vector3 = (ships[i] as Transform3D).affine_inverse() * me.global_position
	var sd: float = signf(v.x) if v.x != 0.0 else 1.0
	if swim_on and Vector2(absf(v.x) - LAD_X, v.z - LAD_Z).length() < 2.6 and absf(v.x) > 3.0:
		return [i, sd, false]
	if not swim_on and absf(v.y - DECK) < 0.7 and Vector2(absf(v.x) - 3.0, v.z - LAD_Z).length() < 1.25:
		return [i, sd, true]
	return []


func _ladder_on(l: Array) -> void:
	lad = ships[l[0]]
	lad_s = l[1]
	lad_on = true
	lad_in = not l[2]
	lad_h = LAD_LO if not l[2] else LAD_HI
	lad_k = -1.0 if not l[2] else 1.0
	swim_on = false
	me.reset()
	me.act_stop()
	pad.run_lock = false
	snd.hit("land", 0.35)


func _ladder_off() -> void:
	lad_on = false
	me.rung = []
	me.rung_w = 0.0


func _ladder(dt: float) -> void:
	var st: float = -float(bot.get("stick", pad.stick).y)
	if absf(st) < 0.15:
		st = 0.0
	var out := Vector3(LAD_X * lad_s + 0.40 * lad_s, 0, LAD_Z)
	var deck := Vector3(3.0 * lad_s, DECK, LAD_Z)
	var p: Vector3
	var w: float = 1.0
	if lad_k >= 0.0:
		# فوگ الحافة: يصعد رجله ويعبر للسطح، وبالعكس من ينزل
		lad_k = clampf(lad_k + dt / 0.95 * (1.0 if lad_in else -1.0), 0.0, 1.0)
		var k: float = smoothstep(0.0, 1.0, lad_k)
		p = Vector3(lerpf(out.x, deck.x, smoothstep(0.25, 1.0, lad_k)), lerpf(LAD_HI, DECK, k) + sin(lad_k * PI) * 0.42, LAD_Z)
		w = 1.0 - smoothstep(0.35, 0.8, lad_k)
		if lad_in and lad_k >= 1.0:
			_ladder_off()
			me.global_position = lad * (deck + Vector3(0, 0.04, 0))
			me.vel = 0.0
			snd.hit("walk1", 1.0)
			return
		if not lad_in and lad_k <= 0.0:
			lad_k = -1.0
	else:
		lad_h += st * dt * 0.95
		if lad_h > LAD_HI:
			lad_h = LAD_HI
			lad_k = 0.0
			lad_in = true
		elif lad_h < LAD_LO - 0.02:
			_ladder_off()
			var q: Vector3 = lad * Vector3(out.x + 0.7 * lad_s, 0, LAD_Z)
			me.global_position = Vector3(q.x, World.SEA - 0.95, q.z)
			swim_on = true
			me.lock = "tread_m"
			me.clip = ""
			me._play("tread_m", 0.25)
			return
		p = Vector3(out.x, lad_h, LAD_Z)
	var to: Vector3 = lad * p
	me.global_position = me.global_position.lerp(to, 1.0 - exp(-dt * 11.0)) if lad_k < 0.0 else to
	me.vel = 0.0
	var f: Vector3 = lad.basis * Vector3(-lad_s, 0, 0)
	me.yaw = lerp_angle(me.yaw, atan2(f.x, f.z), 1.0 - exp(-dt * 10.0))
	me.rotation.y = me.yaw
	me.state("stop")
	# كل إيد ورجل تمسك درجة وتبقى عليها لحد ما الجسم يعبرها، وبعدها تنتقل للي فوگها
	var h: float = lerpf(LAD_HI, p.y, 1.0) if lad_k < 0.0 else LAD_HI
	var g: Array = []
	for i in 4:
		var off: float = 0.0 if i == 0 or i == 3 else 0.5
		var u: float = h / 0.6 + off
		var fr: float = u - floorf(u)
		var mv: float = smoothstep(0.62, 1.0, fr)
		var y: float = (floorf(u) - off + mv) * 0.6 + (1.80 if i < 2 else 0.60)
		var side: float = (0.17 if i < 2 else 0.11) * (-1.0 if i % 2 == 0 else 1.0)
		if i < 2:
			y = minf(y, 4.80)
		else:
			y = clampf(y, 0.3, 3.9) + 0.07
		var x: float = LAD_X * lad_s + sin(mv * PI) * 0.10 * lad_s + (0.0 if i < 2 else 0.07 * lad_s)
		if i < 2 and y > 4.25:
			x = lerpf(x, 3.64 * lad_s, clampf((y - 4.25) / 0.35, 0.0, 1.0))
			side *= 1.0 + 1.6 * clampf((y - 4.25) / 0.35, 0.0, 1.0)
		g.append(lad * Vector3(x, y, LAD_Z) + f.cross(Vector3.UP) * -side)
	me.rung = g
	me.rung_w = move_toward(me.rung_w, w, dt * 5.0) if lad_k < 0.0 else w


func _sail(dt: float) -> void:
	var h: Dictionary = pad.held
	var g: float = bot.get("gas", 1.0 if h.has("gas") else 0.0) - 0.6 * float(bot.get("brake", 1.0 if h.has("brake") else 0.0))
	boat_v += (g * 5.2 - boat_v * 0.42) * dt
	var st: float = bot.get("steer", (1.0 if h.has("right") else 0.0) - (1.0 if h.has("left") else 0.0))
	boat_h -= st * dt * 0.75 * clampf(boat_v / 4.0, -1.0, 1.0)
	var f := Vector3(sin(boat_h), 0, cos(boat_h))
	var p: Vector3 = boat.global_position
	var q: Vector3 = p + f * boat_v * dt
	var nose: Vector3 = q + f * 2.6 * signf(boat_v)
	if world.ground_y(nose.x, nose.z) > World.SEA - 0.55 or not me._ray(p + Vector3(0, 0.4, 0), nose + Vector3(0, 0.4, 0), 1).is_empty():
		if absf(boat_v) > 2.0:
			snd.hit("bump", 1.0)
			shake = maxf(shake, 0.4)
		boat_v *= -0.25
	else:
		p = q
	boat.global_position = p
	_afloat(boat, boat_h, -clampf(boat_v * 0.016, -0.05, 0.13), -st * clampf(boat_v * 0.02, -0.1, 0.16))
	me.global_transform = boat.global_transform * Transform3D(Basis(), SEAT)
	_hulls()
	me.reach_at = boat.global_transform * TILLER
	me.reach_w = move_toward(me.reach_w, 1.0, dt * 2.0)
	me.yaw = boat_h
	pad.speed = int(absf(boat_v) * 3.6)
	pad.queue_redraw()
	if absf(boat_v) > 1.0 and Engine.get_process_frames() % 3 == 0:
		_puff(p - f * 2.2 + Vector3(0, 0.05, 0), -f * 3.0, 6.0)

const PUFFS := 240
var sm_mm: MultiMesh
var sm_p: Array = []
var sm_i: int = 0
var sm_t: float = 0.0
var sk_off: float = 9.0
var sk_v: float = 0.0
var _hs: float = -9.0
var cam_low: float = 0.0
var cam_k: float = 1.0
var _pc: bool = false


func _smoke_up() -> void:
	sm_mm = MultiMesh.new()
	sm_mm.transform_format = MultiMesh.TRANSFORM_3D
	sm_mm.use_colors = true
	var qm := QuadMesh.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;\nuniform sampler2D tex : filter_linear_mipmap;\nvoid vertex() { float s = length(MODEL_MATRIX[0].xyz); float a = COLOR.r * 6.28; vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), MODEL_MATRIX[3]); VERTEX.xy = p; }\nvoid fragment() { ALBEDO = vec3(COLOR.g); ALPHA = texture(tex, UV).a * COLOR.a * smoothstep(0.5, 0.10, length(UV - 0.5)); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://tex/puff.png"))
	qm.material = m
	sm_mm.mesh = qm
	sm_mm.instance_count = PUFFS
	sm_mm.custom_aabb = AABB(Vector3(-1000, -10, -1100), Vector3(2000, 160, 2000))
	for i in PUFFS:
		sm_p.append([Vector3(0, -9, 0), Vector3.ZERO, 9.0, 1.0, randf(), 0.62, 1.5, 0.5, 1.9])
		sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
		sm_mm.set_instance_color(i, Color(0, 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = sm_mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)


func _puff(at: Vector3, v: Vector3, slip: float) -> void:
	if not bool(S["set"].get("fx", true)):
		return
	if t - sm_t < 0.022:
		return
	sm_t = t
	sm_p[sm_i] = [at + Vector3(randf_range(-0.1, 0.1), 0.10, randf_range(-0.1, 0.1)), v * 0.10 + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.8), randf_range(-0.4, 0.4)), 0.0, clampf(slip / 14.0, 0.3, 1.0), randf(), 0.62, 1.5, 0.5, 1.9]
	sm_i = (sm_i + 1) % PUFFS


# أثر تاير على الأسفلت بين نقطتين
func lay_mark(a: Vector3, b: Vector3, k: float) -> void:
	var l: Vector3 = b - a
	if l.length() < 0.01:
		return
	marks_mm.set_instance_transform(Car.mark_i, Transform3D(Basis(Vector3.UP.cross(l).normalized() * 0.23, Vector3.UP, l * 1.02), (a + b) * 0.5))
	marks_mm.set_instance_color(Car.mark_i, Color(0.02, 0.02, 0.022, k))
	Car.mark_i = (Car.mark_i + 1) % Car.MARKS


# دخان البنيد: أبيض من تنزل حالة السيارة عن النص ويكثر شوية شوية، وأسود كثيف من توصل صفر
var hood_t: float = 0.0
# الي نرسله للاعبين الباقين حتى يشوفون دخان سيارتي
var hood_e: float = 1.0


func _hood_smoke(dt: float, en: float) -> void:
	hood_e = clampf(en, 0.0, 1.0) if car.on else 1.0
	if hood_e >= 0.5:
		return
	hood_t = hood_puff(hood_t - dt, hood_e, car.kind, car.get_global_transform_interpolated(), car.linear_velocity, car.hull_y, 1.0, car)


# نفس الدخان لسيارتي ولسيارات اللاعبين. ترجع الوقت لحد النفخة الجاية
func hood_puff(wait: float, en: float, kind: String, ct: Transform3D, vel: Vector3, hy: float, thin: float, src: Node3D) -> float:
	if wait > 0.0 or not bool(S["set"].get("fx", true)):
		return wait
	var dead: bool = en <= 0.004
	var bad: float = 1.0 if dead else 1.0 - en * 2.0
	var h: Array = Cars.HOOD.get(kind, [0.62, 0.15])
	var p: Vector3 = ct * Vector3(randf_range(-0.35, 0.35) if not Cars.TWO.has(kind) else 0.0, float(h[0]) + hy * 0.5, float(h[1]) + randf_range(-0.15, 0.20))
	# يطلع من البنيد لفوگ ويبقى فوگه. ما يرجع على الجام ولا على الشاشة، ومن تسرع يقصر
	var fast: float = clampf(vel.length() / 22.0, 0.0, 1.0)
	var v := Vector3(randf_range(-0.18, 0.18), randf_range(2.3, 3.0), randf_range(-0.18, 0.18))
	sm_p[sm_i] = [p, v, 0.0, (2.0 if dead else lerpf(1.2, 1.8, bad)), randf(), 0.03 if dead else lerpf(0.26, 0.09, bad), lerpf(2.0, 1.0, fast), 0.30, (1.7 if dead else lerpf(1.1, 1.5, bad)) * lerpf(1.0, 0.7, fast), src, ct.origin]
	sm_i = (sm_i + 1) % PUFFS
	return (0.055 if dead else lerpf(0.20, 0.075, bad)) * thin


func _clear_smoke() -> void:
	for i in PUFFS:
		sm_p[i][2] = 99.0
		sm_mm.set_instance_color(i, Color(0, 0, 0, 0))
		sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))


func _smoke(dt: float) -> void:
	for i in PUFFS:
		var q: Array = sm_p[i]
		if q[2] > float(q[6]):
			continue
		q[2] += dt
		q[0] += q[1] * dt
		if q.size() > 9 and is_instance_valid(q[9]):
			# مربوط بالبنيد: السيارة تمشي وهو وياها، وما يبقى وراها يغطي الشاشة
			var np: Vector3 = (q[9] as Node3D).get_global_transform_interpolated().origin
			if np.distance_to(q[10]) < 3.0:
				q[0] += np - (q[10] as Vector3)
			q[10] = np
		q[1] *= 1.0 - dt * 1.4
		var k: float = q[2] / float(q[6])
		if k >= 1.0:
			sm_mm.set_instance_color(i, Color(0, 0, 0, 0))
			sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
			continue
		sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (float(q[7]) + float(q[8]) * sqrt(k))), q[0]))
		sm_mm.set_instance_color(i, Color(q[4], q[5], 0, 0.42 * q[3] * smoothstep(0.0, 0.10, k) * pow(1.0 - k, 1.4)))


# بعد النقطة عن جسم السيارة نفسه مو عن وسطها (القلاب طويل)
static func gap_to(t: Transform3D, k: String, p: Vector3) -> float:
	var l: Vector3 = t.affine_inverse() * p
	var d: Dictionary = Cars.DATA[k]
	return Vector3(maxf(0.0, absf(l.x) - float(d["w"])), maxf(0.0, absf(l.y) - 2.0), maxf(0.0, absf(l.z - float(d.get("off", 0.0))) - float(d["l"]))).length()


func near_car() -> Car:
	var best: Car = null
	var bd: float = 2.4
	for c in fleet:
		var d: float = gap_to(c.global_transform, c.kind, me.global_position)
		if d < bd and c.linear_velocity.length() < 1.0:
			bd = d
			best = c
	return best


func enter() -> void:
	var c: Car = near_car()
	if mode != "walk" or me.mode != "walk" or me.fly or me.jp >= 0.0:
		return
	if c == null or ride.near_o != "" and gap_to(c.global_transform, c.kind, me.global_position) > 1.2:
		if ride.near_o != "":
			ride.hop_in(ride.near_o)
		return
	if ride.shut(c):
		ui.toast("السيارة مقفولة. افتحها من دائرة النقاط", true)
		return
	if not lic.may(c):
		return
	car = c
	mode = "enter"
	# من جهة الراكب: يصعد من بابه وبعدها يتحول لمكان السايق
	var lp: Vector3 = c.global_transform.affine_inverse() * me.global_position
	far_side = not c.two and lp.x < 0.0 and _door_n(true) != ""
	bike_k = 0.0
	shift_t = -1.0
	me.stop_t = -1.0
	me.land_t = -1.0
	me.lock = ""
	c.wake()
	pad.clear()


var want_out: float = 0.0


func leave() -> void:
	if mode != "drive" or tale.busy():
		return
	# بعدها تمشي: يدوس بريك أول وينزل من توگف
	if absf(car.v) > 2.5:
		want_out = 4.0
		return
	want_out = 0.0
	if car.at_seat >= 0:
		ride.seat_out()
		return
	mode = "leave"
	far_side = false
	car.on = false
	car.sig = 0
	if car.dead:
		car.remove_meta("warm")
	else:
		car.set_meta("warm", true)
	car.dead = false
	# الأضوية چانت تبقى شاعلة بمكانها بعد النزول
	car.lamp = 0.0
	_beams(false)
	pad.clear()
	me.visible = true
	if car.two:
		bike_k = 1.0
		var ct: Transform3D = car.global_transform
		bike_at = ct * Vector3(0.75, 0, float(Cars.DATA[car.kind]["seat"][2]) + 0.2)
		bike_at.y = _gy(bike_at)
		bike_y = atan2(ct.basis.z.x, ct.basis.z.z)
		_seat(0.0)
		return
	me.ride_start("exit_m")
	_seat(0.0)


func _gy(p: Vector3) -> float:
	var h: Dictionary = me._ray(p + Vector3(0, 1.0, 0), p - Vector3(0, 3, 0), 1)
	return h["position"].y if not h.is_empty() else 0.0


func _door_n(right: bool) -> String:
	var ds: Dictionary = car.model.get_meta("doors", {})
	for k in (["Door_FR", "Door_R"] if right else ["Door_FL", "Door_L"]):
		if ds.has(k):
			return k
	return ""


# مكان حوض السايق وهو كاعد
func _hip(right: bool = false) -> Vector3:
	var drv: Node3D = car.model.get_meta("driver")
	var at: Vector3 = drv.get_parent().global_transform * (drv.position - me.Human_seat() * drv.scale.x)
	if right:
		at = car.global_transform * ((car.global_transform.affine_inverse() * at) * Vector3(-1, 1, 1))
	return at


func _door(k: float) -> void:
	var n: String = _door_n(far_side)
	var ds: Dictionary = car.model.get_meta("doors")
	if not ds.has(n):
		return
	var d: Array = ds[n]
	if k > 0.02 and d[2] <= 0.02:
		snd.hit("door_open")
	elif k <= 0.02 and d[2] > 0.02:
		snd.hit("door_close")
	d[2] = k
	d[3] = k
	d[0].quaternion = Quaternion(d[4], d[1] * k) * d[5]


# يمشي لحد الباب، ويلف حوالين السيارة إذا جاي من الجهة الثانية
func _approach(dt: float) -> bool:
	var d: Dictionary = Cars.DATA[car.kind]
	var iv: Transform3D = car.global_transform.affine_inverse()
	var p: Vector3 = iv * me.global_position
	var seat: Vector3 = iv * _hip()
	var w: float = float(d["w"]) + 0.45
	var l: float = float(d["l"]) + 0.65
	if far_side:
		# نفس الحساب بس معكوس
		p.x = -p.x
	var go := Vector3(seat.x + 1.70, 0, seat.z + 0.12)
	var last: bool = true
	if p.x < w - 0.05:
		last = false
		var sz: float = 1.0 if p.z > float(d.get("off", 0.0)) else -1.0
		if absf(p.z) < l - 0.1:
			go = Vector3(minf(p.x, -w) if p.x < 0.0 else w + 0.2, 0, sz * l)
			if p.x > 0.0:
				go.z = p.z
		else:
			go = Vector3(w + 0.5, 0, sz * l)
	if far_side:
		go.x = -go.x
	var to: Vector3 = (car.global_transform * go - me.global_position) * Vector3(1, 0, 1)
	if last and to.length() < 0.75:
		return true
	me.vel = lerpf(me.vel, 2.9, minf(1.0, dt * 6.0))
	me.yaw = lerp_angle(me.yaw, atan2(to.x, to.z), minf(1.0, dt * 11.0))
	me.rotation.y = me.yaw
	me.global_position += to.normalized() * minf(to.length(), me.vel * dt)
	me.global_position.y = lerpf(me.global_position.y, _gy(me.global_position), minf(1.0, dt * 14.0))
	me.state("walk")
	return false


# الماطور: يلزم الستيرن، يعبر رجله فوگ المقعد، ويگعد. والنزول بالعكس
var bike_k: float = 0.0
var bike_at := Vector3.ZERO
var bike_y: float = 0.0


func _bike_seat(dt: float) -> void:
	var drv: Node3D = car.model.get_meta("driver")
	if mode == "enter":
		if bike_k <= 0.0:
			var side: float = 1.0 if (car.global_transform.affine_inverse() * me.global_position).x > 0.0 else -1.0
			var go: Vector3 = car.global_transform * Vector3(0.62 * side, 0, float(Cars.DATA[car.kind]["seat"][2]) + 0.25)
			var to: Vector3 = (go - me.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.35:
				me.vel = lerpf(me.vel, 2.6, minf(1.0, dt * 6.0))
				me.yaw = lerp_angle(me.yaw, atan2(to.x, to.z), minf(1.0, dt * 11.0))
				me.rotation.y = me.yaw
				me.global_position += to.normalized() * minf(to.length(), me.vel * dt)
				me.global_position.y = lerpf(me.global_position.y, _gy(me.global_position), minf(1.0, dt * 14.0))
				me.state("walk")
				return
			bike_at = me.global_position
			bike_y = me.yaw
		bike_k = minf(1.0, bike_k + dt / 1.2)
	else:
		bike_k = maxf(0.0, bike_k - dt / 1.0)
	me.board(drv, bike_k, bike_at, bike_y)
	if mode == "enter" and bike_k >= 1.0:
		_bike_off()
		_drive_on()
		pad.queue_redraw()
	elif mode == "leave" and bike_k <= 0.0:
		_bike_off()
		me.global_position = Vector3(bike_at.x, _gy(bike_at), bike_at.z)
		me.yaw = bike_y
		me.rotation = Vector3(0, bike_y, 0)
		mode = "walk"
		pad.driving = false
		car = null
		pad.queue_redraw()


func _bike_off() -> void:
	me.grips = []
	me.pegs = []
	me.lean = 0.0
	me.feet_w = [0.0, 0.0]
	me.rail = []
	me.scale = Vector3.ONE
	me.state("walk")
	me.clip = ""
	me.vel = 0.0


# وگعة من الماطور بعد دعمة قوية: السايق يطير وماطوره يزحف
func _throw_off(v: Vector3) -> void:
	var c: Car = car
	c.on = false
	me.visible = true
	me.global_position = c.global_position + Vector3(0, 0.55, 0)
	me.yaw = atan2(v.x, v.z)
	me.rotation = Vector3(0, me.yaw, 0)
	me.scale = Vector3.ONE
	mode = "walk"
	car = null
	pad.driving = false
	pad.clear()
	me.state("walk")
	me.knock(v * 0.8 + Vector3(0, 1.0, 0))
	hurt(clampf(v.length() * 1.1, 4.0, 28.0))
	c.apply_torque_impulse(c.global_basis.z * c.mass * randf_range(0.5, 0.9) * (1.0 if randf() < 0.5 else -1.0))
	pad.queue_redraw()


func _seat(dt: float) -> void:
	if car.two:
		_bike_seat(dt)
		return
	if mode == "enter" and me.ride_on == "":
		if not _approach(dt):
			return
		me.ride_start("enterr_m" if far_side else "enter_m")
	var drv: Node3D = car.model.get_meta("driver")
	var f: Vector3 = car.global_transform.basis.z
	if shift_t >= 0.0:
		_shift(dt, drv, atan2(f.x, f.z))
		return
	var hp: Vector3 = _hip(far_side)
	var gy: float = _gy(car.global_transform * Vector3((float(Cars.DATA[car.kind]["side"]) + 0.2) * (-1.0 if far_side else 1.0), 0.3, float(Cars.DATA[car.kind]["seat"][2])))
	var k: float = me.ride_step(dt, hp, atan2(f.x, f.z), drv.scale.x, gy)
	_door(me.ride_door())
	var dn: String = _door_n(far_side)
	var ds: Dictionary = car.model.get_meta("doors")
	if ds.has(dn):
		me.hand_at = ds[dn][0].global_transform * Vector3(ds[dn][6])
		me.hand_w = me.ride_hand()
		var pw: float = me.ride_pull()
		if pw > me.hand_w:
			me.hand_w = pw
			me.hand_at = ds[dn][0].global_transform * (Vector3(ds[dn][6]) + Vector3(0.30 if far_side else -0.30, -0.08, -0.05))
		me.walls = [_wall(far_side, me.ride_in())]
	if k < 1.0:
		return
	var into: bool = mode == "enter"
	if into and far_side:
		_door(0.0)
		shift_t = 0.0
		me.hand_w = 0.0
		me.lock = ""
		_shift(0.0, drv, atan2(f.x, f.z))
		return
	var soft: bool = me.ride_low
	me.ride_end()
	_door(0.0)
	if into:
		_drive_on()
	else:
		if soft:
			me.dip_v = -2.4
		me.rotation = Vector3(0, me.yaw, 0)
		me.global_position.y = _gy(me.global_position)
		mode = "walk"
		pad.driving = false
		car = null
	pad.queue_redraw()


# من كرسي الراكب لكرسي السايق: يرفع نفسه، يعبر فوگ الكونسول، ويگعد
func _wall(right: bool, w: float) -> Array:
	var d: Array = car.model.get_meta("doors")[_door_n(right)]
	return [d[0].global_transform, Vector3(d[6]).x + (0.13 if right else -0.13), 1.0 if right else -1.0, w]


func _shift(dt: float, drv: Node3D, h: float) -> void:
	shift_t = minf(1.0, shift_t + dt / 1.05)
	var k: float = smoothstep(0.08, 0.92, shift_t)
	var up: float = sin(PI * k)
	var hp: Vector3 = _hip(true).lerp(_hip(), k) + Vector3(0, 0.07 * up, 0)
	var b := Basis(Vector3.UP, h - 0.30 * up) * Basis(Vector3.BACK, -0.24 * up) * Basis(Vector3.RIGHT, 0.16 * up)
	me.scale = Vector3.ONE
	me.global_transform = Transform3D(b.scaled(Vector3.ONE * drv.scale.x), hp + b * me.Human_seat() * drv.scale.x)
	me.state("ride")
	me.hold_at = hp
	me.hold_w = 1.0 - smoothstep(0.75, 1.0, shift_t)
	me.bow = 0.34 * up
	me.walls = [_wall(true, 1.0)]
	if _door_n(false) != "":
		me.walls.append(_wall(false, 1.0))
	if shift_t >= 1.0:
		shift_t = -1.0
		far_side = false
		me.ride_end()
		_drive_on()
		pad.queue_redraw()


func _drive_on() -> void:
	me.visible = false
	mode = "drive"
	car.on = float(card().get("f", 1.0)) > 0.0
	S["cur"] = maxi(0, S["cars"].find(card()))
	car.wake()
	pad.driving = true
	snd.hit("start1")


func _physics_process(dt: float) -> void:
	if not ready_ok:
		return
	life.physics(dt)
	net.physics(dt)
	if car == null or not car.on:
		return
	# عمود أو حنفية بطريق السيارة: ينكسر قبل ما يوگفها
	for c in fleet:
		if c != car and c.freeze and c.global_position.distance_to(car.global_position) < 6.5 + car.linear_velocity.length() * 0.12:
			c.wake()
	var v: Vector3 = car.linear_velocity
	if v.length() < 6.5:
		return
	var iv: Transform3D = car.global_transform.affine_inverse()
	var d: Dictionary = Cars.DATA[car.kind]
	for p in world.near_poles(car.global_position):
		if p["free"] > 0.0:
			continue
		var l: Vector3 = iv * Vector3(p["at"].origin)
		var lv: Vector3 = iv.basis * v
		var reach: float = 0.12 + absf(lv.z) / 60.0
		if absf(l.x) < float(d["w"]) + p["r"] + 0.05 + absf(lv.x) / 60.0 and absf(l.z - float(d.get("off", 0.0))) < float(d["l"]) + p["r"] + reach and Vector2(l.x, l.z).dot(Vector2(lv.x, lv.z)) > 0.0:
			world.strike(p, v, car.global_transform * Vector3(clampf(l.x, -0.8, 0.8), 0.75, l.z))
			var k: float = clampf(float(p["kg"]) / car.mass * 1.0, 0.02, 0.14)
			car.apply_central_impulse(-v * car.mass * k)
			car.apply_torque_impulse(Vector3(0, -l.x * signf(lv.z) * car.mass * v.length() * 0.02, 0))
			car.hit = maxf(car.hit, 1.0 + v.length() * k * 1.6)


func _keys_pc() -> void:
	if OS.has_feature("mobile") or not bot.is_empty():
		return
	var s := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if s != Vector2.ZERO or _pc:
		_pc = s != Vector2.ZERO
		pad.stick = s.limit_length(1.0)
		for q in [["gas", s.y < 0.0], ["brake", s.y > 0.0], ["left", s.x < 0.0], ["right", s.x > 0.0]]:
			if q[1]:
				pad.held[q[0]] = true
			else:
				pad.held.erase(q[0])


# أصوات الأماكن: البحر والنافورة وماطور البلم، وماي النافورة
var fount: Node3D = null


func _places() -> void:
	if fount == null:
		for k in ["sea", "fount", "motor"]:
			var o: AudioStreamOggVorbis = load("res://snd5/%s.ogg" % k)
			o.loop = true
			var p := AudioStreamPlayer.new()
			p.stream = o
			p.bus = "eng" if k == "motor" else "people"
			p.volume_db = -60.0
			add_child(p)
			snd.loops[k] = p
		fount = Node3D.new()
		add_child(fount)
		for q in world.J["ins"]:
			if q[0] == "fount":
				fount.position = Vector3(q[1], q[2], q[3])
		for r in [[7.2, 1.5, 3.2, 70], [3.4, 2.6, 1.6, 60]]:
			var c := CPUParticles3D.new()
			c.amount = r[3]
			c.lifetime = 1.15
			c.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			c.emission_ring_axis = Vector3.UP
			c.emission_ring_radius = 0.25 if r[0] > 5.0 else 1.5
			c.emission_ring_inner_radius = 0.0 if r[0] > 5.0 else 1.3
			c.emission_ring_height = 0.05
			c.direction = Vector3.UP
			c.spread = 24.0
			c.initial_velocity_min = r[2] * 0.8
			c.initial_velocity_max = r[2] * 1.2
			c.gravity = Vector3(0, -9.0, 0)
			c.scale_amount_min = 0.5
			c.scale_amount_max = 1.1
			var qm := QuadMesh.new()
			qm.size = Vector2(0.16, 0.42)
			var m := ShaderMaterial.new()
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;\nglobal uniform float night;\nvoid vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0,1.0,0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0,1.0,0.0,0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }\nvoid fragment() { float d = length((UV - 0.5) * 2.0); ALBEDO = vec3(0.86, 0.94, 1.0) * mix(1.0, 0.3, night); ALPHA = (1.0 - smoothstep(0.2, 1.0, d)) * 0.42; }"
			m.shader = sh
			qm.material = m
			c.mesh = qm
			c.position.y = r[0]
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.visibility_range_end = 110.0
			fount.add_child(c)
	var h: Vector3 = here()
	var on: bool = mode != "room"
	snd.level("sea", smoothstep(300.0, 440.0, h.z) * 0.6 if on else 0.0)
	var fd: float = h.distance_to(fount.position)
	snd.level("fount", pow(clampf(1.0 - (fd - 4.0) / 42.0, 0.0, 1.0), 2.0) * 0.6 if on else 0.0)
	for c in fount.get_children():
		c.emitting = fd < 130.0
	snd.level("motor", 0.22 + 0.4 * minf(1.0, absf(boat_v) / 9.0) if mode == "boat" else 0.0, 0.75 + 0.5 * minf(1.0, absf(boat_v) / 9.0))


var open_k: float = 1.0


func _audio() -> void:
	var run: bool = mode == "drive" and not car.dead
	var rpm: float = 0.0
	if run:
		# گيرات: الصوت يصعد وينزل ويه كل غيار
		var sp: float = absf(car.v)
		var gear: float = 7.5
		while sp > gear and gear < 60.0:
			gear *= 1.55
		var lo: float = gear / 1.55 if gear > 7.6 else 0.0
		rpm = lerpf(0.45, 1.0, (sp - lo) / (gear - lo))
		if car.wheelspin > 1.0:
			rpm = 1.05
	_places()
	if fm >= 0:
		snd.level("radio", 0.6 * tunes.reach, 1.0)
	# نزل والسيارة شغالة: صوتها يبقى مكتوم مثل العزل، ويخف كل ما يبعد. القفل يطفيها
	var c: Node3D = ride.own()
	var near: float = 0.0
	if not run and mode in ["walk", "enter", "leave"] and c != null and c.has_meta("warm") and not tale.film_on():
		if ride.shut(c):
			c.remove_meta("warm")
		else:
			near = pow(clampf(1.0 - (c.global_position.distance_to(me.global_position) - 1.5) / 20.0, 0.0, 1.0), 1.8)
	# 1 جوّه، ونص والباب مفتوح، و0 برّه والأبواب مسدودة. الماطور ما بيه عزل
	var open: float = 1.0
	if not mode in ["drive", "pass"] and c != null and not c.two:
		open = 0.0
		for z in c.model.get_meta("doors", {}).values():
			open = maxf(open, clampf(float(z[2]) * 0.6, 0.0, 0.5))
	open_k = move_toward(open_k, open, get_process_delta_time() * 2.5)
	snd.muffle(open_k)
	snd.level("engine", (0.24 + 0.34 * car.gas) if run else 0.0, 0.62 + rpm * 0.95)
	snd.level("idle", 0.35 * (1.0 - minf(1.0, absf(car.v) / 4.0)) if run else 0.30 * near, 1.0)
	# صوت التايرات: مرة وحدة لكل زحفة، يعلى ويخفت وياها وما ينعاد
	var sl: float = clampf((car.skid - 3.6) / 9.0, 0.0, 1.0) * smoothstep(6.0, 13.0, absf(car.v)) if run else 0.0
	var sq: AudioStreamPlayer = snd.shots["skid1"]
	if sl > 0.04:
		if sk_off > 0.5:
			sq.pitch_scale = randf_range(0.86, 0.95)
			sq.volume_db = -60.0
			sq.play()
		sk_off = 0.0
	else:
		sk_off += get_process_delta_time()
	sk_v = lerpf(sk_v, sl * 0.30, 0.16)
	sq.volume_db = linear_to_db(maxf(sk_v, 0.0005))
	if sk_v < 0.004 and sk_off > 0.3 and sq.playing:
		sq.stop()
	if car != null and car.hit > 0.0:
		var h: float = car.hit
		car.hit = 0.0
		if car.two and mode == "drive" and h > 5.0:
			_throw_off(car.pre_v)
			snd.hit("crash", 1.0)
			return
		if h > 0.7:
			shake = maxf(shake, clampf(h * 0.16, 0.12, 1.0))
			if t - _hs > 0.18:
				_hs = t
				# الصوت على گد الضربة: خفيفة دگة، وقوية حديد وزجاج
				if h > 3.2:
					snd.hit("crash", randf_range(0.97, 1.06) - clampf(h * 0.012, 0.0, 0.2), clampf(0.45 + h * 0.075, 0.5, 1.5))
					if h > 7.0:
						snd.hit("bump", 0.72, 1.4)
				else:
					snd.hit("bump", randf_range(0.92, 1.08), clampf(0.25 + h * 0.25, 0.3, 1.0))


func _camera(dt: float) -> void:
	var at: Vector3
	var want_d: float
	var want_f: float
	var want_side: float = 0.0
	var h: float
	var tilt: float = 0.0
	if mode in ["walk", "room", "faint"] or mode == "enter" and me.ride_on == "":
		# من يوگع الكاميرا تنزل وياه
		var dn: float = 0.0
		if me.mode == "rag":
			dn = 0.75
		elif me.mode == "fall":
			dn = 0.75 * (1.0 - smoothstep(0.55, 0.95, me.fk))
		elif me.act_on.begins_with("die"):
			dn = 1.05
			cp = lerpf(cp, -0.42, dt * 1.5)
		cam_low = lerpf(cam_low, dn, 1.0 - exp(-dt * 3.0))
		h = 1.46 - cam_low
		at = me.global_position + Vector3(0, h, 0)
		var r: float = smoothstep(3.5, 6.0, me.vel)
		want_d = (3.0 + 0.45 * r) * [1.0, 1.35, 0.72][cam_far]
		if swim_on:
			h = 1.9
			at = Vector3(me.global_position.x, World.SEA + 0.7, me.global_position.z)
			want_d = 4.0
		want_f = 52.0 + 7.0 * r
		want_side = 0.42 if held_k == "" else 0.62
		if held_k != "":
			want_d *= 0.86
		if me.gun_aim:
			# يصوّب: الكاميرا ورا چتفه
			var zs: int = int(guns.mine(held_k).get("s", 0)) if guns.aim_on else 0
			want_d = 1.55 if guns.aim_on else 2.1
			want_f = (44.0 if zs < 2 else 27.0) if guns.aim_on else 52.0
			want_side = 0.56
			h = 1.52 - cam_low
			at = me.global_position + Vector3(0, h, 0)
		if mode == "room":
			want_d = 2.0
			want_f = 64.0
			want_side = 0.25
		# ورا الشخص شوية شوية وهو يمشي
		if idle_look > 1.0 and me.vel > 0.6 and me.mode == "walk" and not me.gun_aim:
			var da: float = angle_difference(cy, me.yaw)
			cy += clampf(da * 1.5, -1.6, 1.6) * dt * smoothstep(3.05, 2.2, absf(da)) * minf(1.0, me.vel / 3.0)
			cp = lerpf(cp, -0.13, dt * 0.8)
	elif mode == "pass" and ride.model_of(ride.pas_i) != null:
		var pm: Node3D = ride.model_of(ride.pas_i)
		var pd: Dictionary = Cars.DATA[pm.get_meta("kind", "sedan")]
		var pv: float = ride.pas_v.length()
		h = float(pd["top"]) * 0.74 + 0.10
		at = pm.global_position + Vector3(0, h, 0)
		want_d = (float(pd["l"]) + 4.0 + 0.8 * smoothstep(4.0, 34.0, pv)) * [1.0, 1.25, 0.82][cam_far]
		want_f = 56.0 + 14.0 * smoothstep(4.0, 34.0, pv)
		if idle_look > 1.2:
			cy += angle_difference(cy, me.yaw) * (1.0 - exp(-dt * lerpf(1.6, 3.6, smoothstep(1.0, 14.0, pv))))
			cp = lerpf(cp, -0.225, dt * 2.0)
	elif mode == "boat":
		h = 1.6
		at = boat.global_position + Vector3(0, h, 0)
		want_d = 6.6
		want_f = 60.0
		if idle_look > 1.2:
			cy += angle_difference(cy, boat_h) * (1.0 - exp(-dt * 1.6))
			cp = lerpf(cp, -0.21, dt * 1.5)
	else:
		var d: Dictionary = Cars.DATA[car.kind]
		var ct: Transform3D = car.get_global_transform_interpolated()
		var up_h: float = maxf(0.0, car.hull_y)
		h = float(d["top"]) * 0.74 + 0.10 + up_h * 1.15
		at = ct.origin + Vector3(0, h, 0)
		var k: float = smoothstep(4.0, 34.0, absf(car.v))
		want_d = (float(d["l"]) + 4.0 + 0.8 * k + up_h * 1.1) * [1.0, 1.25, 0.82][cam_far]
		want_f = 56.0 + 14.0 * k
		if mode != "drive":
			var fs: Vector3 = ct.basis.z
			cy = lerp_angle(cy, atan2(fs.x, fs.z) - 0.75, 1.0 - exp(-dt * 3.2))
			want_d -= 0.9
		elif idle_look > 1.2:
			# تتأخر ورا اللفة فتشوف جنب السيارة
			var vel: Vector3 = car.linear_velocity * Vector3(1, 0, 1)
			var f: Vector3 = ct.basis.z
			var goal: float = atan2(f.x, f.z)
			if car.v > 5.0:
				goal = lerp_angle(goal, atan2(vel.x, vel.z), 0.45)
			elif car.v < -2.5:
				goal = goal + PI if car.v < -5.0 else goal
			var da2: float = angle_difference(cy, goal)
			cy += da2 * (1.0 - exp(-dt * lerpf(1.6, 3.6, smoothstep(1.0, 14.0, absf(car.v)))))
			cp = lerpf(cp, -0.225 - 0.05 * minf(1.0, up_h), dt * 2.0)
		tilt = clampf(-car.steer * absf(car.v) * 0.006, -0.03, 0.03)
	# نابض يلحگ الهدف: يتأخر بالانطلاق ويسبق بالبريك
	var w: float = 13.0 if mode != "drive" else 15.0
	if piv.distance_to(at) > 12.0:
		piv = at
		piv_v = Vector3.ZERO
	var tv: Vector3 = Vector3(sin(boat_h), 0, cos(boat_h)) * boat_v if mode == "boat" else ride.pas_v if mode == "pass" else car.linear_velocity if mode == "drive" else ((me.go if me.strafe else me.fwd()) * me.vel if me.mode == "walk" else Vector3.ZERO)
	var acc: Vector3 = (at - piv) * w * w + (tv * 0.80 - piv_v) * 2.0 * w
	piv_v += acc * dt
	piv += piv_v * dt
	dist = lerpf(dist, want_d, 1.0 - exp(-dt * 3.5))
	fov = lerpf(fov, want_f, 1.0 - exp(-dt * 3.5))
	side = lerpf(side, want_side, 1.0 - exp(-dt * 4.0))
	roll = lerpf(roll, tilt, 1.0 - exp(-dt * 4.0))
	shake = maxf(0.0, shake - dt * (1.1 + shake * 1.8))
	var b := Basis(Vector3.UP, cy + PI) * Basis(Vector3.RIGHT, maxf(cp - lift, -1.25))
	var o: Vector3 = piv + b.x * side
	var e: Vector3 = o + b.z * dist
	# ما تدخل بالحايط
	var hit: Dictionary = me._ray(piv, e + b.z * 0.25, 1) if mode != "boat" else {}
	if not hit.is_empty() and mode != "room":
		# شي رفيع (عمود، شجرة، إشارة) ما يحرك الكاميرا: لازم الشعاعين الي على الجنبين يضربون هم
		var n_hit: int = 0
		for q in [-0.32, 0.32]:
			if not me._ray(piv + b.x * q * 0.4, e + b.z * 0.25 + b.x * q, 1).is_empty():
				n_hit += 1
		if n_hit == 0:
			hit = {}
	var near_k: float = 1.0
	var want_l: float = 0.0
	if not hit.is_empty() and not (hit["collider"] is RigidBody3D):
		var hd: float = piv.distance_to(hit["position"])
		# الحايط لازگ وراه: ندور أقرب زاوية من فوگ ما بيها شي يسد
		if hd < 2.2:
			want_l = 1.0
			for q in [0.3, 0.55, 0.8, 1.0]:
				var b2 := Basis(Vector3.UP, cy + PI) * Basis(Vector3.RIGHT, maxf(cp - q, -1.25))
				if me._ray(piv, piv + b2.x * side + b2.z * (dist + 0.25), 1).is_empty():
					want_l = q
					break
		near_k = clampf((hd - 0.22) / piv.distance_to(e), 0.10, 1.0)
	# تقرب بسرعة وتبعد على مهلها، وما تنط بفريم واحد
	cam_k = lerpf(cam_k, near_k, 1.0 - exp(-dt * (22.0 if near_k < cam_k else 4.0)))
	if near_k < cam_k and cam_k - near_k > 0.45:
		cam_k = near_k + 0.45
	e = piv.lerp(e, cam_k)
	lift = lerpf(lift, want_l if want_l > lift or hit.is_empty() else lift, 1.0 - exp(-dt * (7.0 if want_l > lift else 1.0)))
	if mode != "room":
		if guns.sc:
			# السكوب: من عينه، بدون نعومة الكاميرا البعيدة
			e = me.global_position + Vector3(0, 1.60, 0) - b.z * 0.12
			fov = 13.0
		e.y = maxf(e.y, World.SEA + 0.35 + (maxf(0.0, world.sea_y(e.x, e.z) - World.SEA) if e.z > 420.0 else 0.0))
	var s2: float = shake * shake
	var j := Vector3(sin(t * 47.0) + sin(t * 31.0 + 1.0), sin(t * 53.0 + 2.0) + sin(t * 37.0), 0) * 0.5 * s2
	if mode == "drive":
		# رجفة خفيفة جداً بالسرعة
		var r2: float = smoothstep(14.0, 45.0, absf(car.v)) * 0.010
		j += Vector3(sin(t * 23.0), sin(t * 29.0 + 1.0), 0) * r2
	cam.global_transform = Transform3D(b * Basis(Vector3.FORWARD, roll + j.x * 0.07) * Basis(Vector3.RIGHT, j.y * 0.035), e + b * (j * 0.16))
	cam.fov = fov


# سيارة تمشي وضربت الشخص. على كيفها تدفعه بس، والسريعة توگعه
func _struck(dt: float) -> void:
	if me.mode != "walk" or swim_on:
		return
	for c in fleet:
		var v: Vector3 = c.linear_velocity
		if c.freeze or v.length() < KNOCK:
			continue
		var iv: Transform3D = c.global_transform.affine_inverse()
		var l: Vector3 = iv * me.global_position
		var lv: Vector3 = iv.basis * v
		var d: Dictionary = Cars.DATA[c.kind]
		if absf(l.y) < 0.6 and absf(l.x) < float(d["w"]) + 0.30 and absf(l.z - float(d.get("off", 0.0))) < float(d["l"]) + 0.32 + absf(lv.z) * dt and Vector2(l.x, l.z).dot(Vector2(lv.x, lv.z)) > 0.0:
			me.knock(v * 0.85)
			hurt(v.length() * 1.6)
			snd.hit("bump", 0.9)
			return


# قياس وقت كل قسم (بالفحص بس)
var pf: Dictionary = {}
var pf_t: int = 0


func _pf(k: String) -> void:
	var n: int = Time.get_ticks_usec()
	pf[k] = int(pf.get(k, 0)) + n - pf_t
	pf_t = n


func _process(dt: float) -> void:
	_pf("out")
	dt = minf(dt, 0.05)
	t += dt
	if not ready_ok:
		return
	net.step(dt)
	if mode == "menu":
		if stage != null:
			_stage_cam(dt)
		else:
			ui.menu_cam(dt)
		_sky(dt * 0.2)
		life.step(dt)
		return
	world.step(dt, here())
	world.stream(here())
	_pf("world")
	_sky(dt)
	_pf("sky")
	idle_look = idle_look + dt if bool(S["set"].get("auto", true)) or mode in ["enter", "leave"] else 0.0
	if pad.look != Vector2.ZERO:
		var se: float = float(S["set"]["sens"]) * (0.28 if guns.sc else 1.0)
		cy -= pad.look.x * 0.0052 * se
		cp = clampf(cp - pad.look.y * 0.0040 * float(S["set"].get("sensy", se)), -1.0, 0.55)
		pad.look = Vector2.ZERO
		idle_look = 0.0
	_keys_pc()
	var ok: bool = not ui.busy()
	if mode == "walk" or mode == "room":
		var s: Vector2 = bot.get("stick", pad.stick) if ok else Vector2.ZERO
		var d: Vector3 = Vector3(-s.x, 0, -s.y).rotated(Vector3.UP, cy)
		var fast: bool = bot.get("fast", pad.run_lock)
		if mode == "walk" and not lad_on:
			_struck(dt)
		if lad_on:
			_ladder(dt)
		elif mode == "room" or not _swim(dt):
			me.act_step(s.length() > 0.15)
			if me.act_on == "":
				me.move(d if mode == "walk" else d * 0.5, fast and mode == "walk", dt)
				_mid_stairs(dt)
			else:
				me.state("walk")
			if mode == "walk" and me.global_position.y < -14.0:
				put_me(home(), 0.0)
		if s.length() < 0.1 or lad_on:
			pad.run_lock = false
		_near(dt)
		if me.fly or me.jp >= 0.0 or me.mode != "walk" or swim_on:
			step_n = me.steps
		elif me.steps != step_n:
			step_n = me.steps
			snd.hit("%s%d" % ["run" if me.vel > 4.5 else "walk", randi() % 6], randf_range(0.93, 1.07))
		var c: Car = near_car() if mode == "walk" else null
		pad.can_climb = lad_on or not near_ladder().is_empty()
		ride.near_o = ride.near_ride(me.global_position) if mode == "walk" and not swim_on else ""
		pad.can_ride = (c != null or ride.near_o != "") and not swim_on
		pad.can_boat = c == null and not pad.can_climb and mode == "walk" and near_boat() != null
	elif mode == "drive" and not is_instance_valid(car):
		# السيارة اختفت وهو بيها: يرجع يمشي
		car = null
		mode = "walk"
		put_me(me.global_position, me.yaw)
	elif mode == "drive":
		_drive(dt, ok)
	elif mode == "boat":
		_sail(dt)
	elif mode in ["enter", "leave"]:
		_seat(dt)
	ride.step(dt)
	_smoke(dt)
	_pf("move")
	_audio()
	_pf("audio")
	if tale.cam_on != marks_off:
		marks_off = tale.cam_on
		for n in life.circles:
			if is_instance_valid(n):
				n.visible = not marks_off
	if stage != null:
		_stage_cam(dt)
	elif tale.cam_on:
		tale.camera(dt)
	else:
		_camera(dt)
	_spots(dt)
	_pf("cam")
	life.step(dt)
	_pf("life")
	nav.step(dt)
	jobs.step(dt)
	tale.step(dt)
	lic.step(dt)
	parks.step(dt)
	guns.step(dt)
	quest.step(dt)
	saga.step(dt)
	_sea(dt)
	zoo.step(dt)
	room.step(dt)
	_pf("nav")
	# الدم يرجع شوية شوية إذا هو فوگ النص
	if float(S["hp"]) > 50.0 and float(S["hp"]) < 100.0:
		S["hp"] = minf(100.0, float(S["hp"]) + dt * 0.12)
	save_t -= dt
	if save_t <= 0.0:
		save_t = 30.0
		save()
	_watch_fps(dt)
	_pf("end")


# علامات المحلات تختفي بالمشاهد
var marks_off: bool = false
# آخر مرة گلناله المحرك مطفي
var cold_t: float = -9.0


func _drive(dt: float, ok: bool) -> void:
	var h: Dictionary = pad.held if ok else {}
	var q: Dictionary = card()
	car.gas = bot.get("gas", 1.0 if h.has("gas") else 0.0)
	car.brake = bot.get("brake", 1.0 if h.has("brake") else 0.0)
	# قائمة مفتوحة: توگف السيارة وتبقى واگفة. البريك والسيارة واگفة معناه رجوع، فبعدها هاند بريك بس
	if not ok:
		car.gas = 1.0 if car.v < -1.0 else 0.0
		car.brake = 1.0 if car.v > 1.0 else 0.0
		if car.linear_velocity.length() < 0.25:
			car.linear_velocity = Vector3(0, car.linear_velocity.y, 0)
	if car.dead:
		# المحرك مطفي: ما تمشي ولا ترجع. البريك يشتغل بس إذا هي بعدها تمشي
		if (h.has("gas") or h.has("brake") and absf(car.v) < 0.6) and car.at_seat < 0:
			if t - cold_t > 2.5:
				cold_t = t
				ui.toast("شغّل السيارة أولاً" if not car.two else "شغّل الماطور أولاً", true)
		car.gas = 0.0
		car.brake = car.brake if absf(car.v) > 0.6 else 0.0
	if tale.busy():
		want_out = 0.0
	if want_out > 0.0:
		want_out -= dt
		car.gas = 0.0
		car.brake = 1.0 if car.v > 0.0 else 0.0
		if h.has("gas"):
			want_out = 0.0
		elif absf(car.v) <= 2.4:
			leave()
			return
	car.hand = bot.get("hand", h.has("hand") or want_out > 0.0) or not ok and absf(car.v) <= 1.2
	car.steer_in = bot.get("steer", pad.steer if pad.steer_k != "btn" else (1.0 if h.has("right") else 0.0) - (1.0 if h.has("left") else 0.0))
	# گاعد بمقعد راكب: السيارة تبقى واگفة
	if car.dead and absf(car.v) < 0.6:
		car.hand = true
	if car.at_seat >= 0:
		car.gas = 0.0
		car.brake = 1.0 if car.v > 0.5 else 0.0
		car.steer_in = 0.0
		car.hand = true
	car.lamp = 2.2 if lamp_on and world.night > 0.25 else 0.0
	_beams(lamp_on and world.night > 0.25)
	if not q.is_empty():
		var km: float = absf(car.v) * dt / 1000.0
		S["km"] = float(S["km"]) + km
		# التانكي يكفي 300 كم بعداد اللعبة، والعداد أسرع من الحقيقي 5 مرات
		if car.on and not car.dead:
			q["f"] = maxf(0.0, float(q["f"]) - km * 5.0 / Data.TANK_KM - dt * 0.000005)
		q["d"] = maxf(0.0, float(q["d"]) - km * 0.03 * (3.0 if wet_t > 0.4 else 1.0))
		# فوگ النص سليمة، وتحته تضعف شوي، وبالصفر تزحف زحف لحد ما تتصلح
		var en: float = float(q["e"])
		car.tired = lerpf(0.72, 1.0, smoothstep(0.0, 0.5, en))
		if en <= 0.004 and not car.crawl:
			ui.toast("تعطلت السيارة. عدة التصليح بالجنطة، أو السطحة من دائرة النقاط", true)
		car.crawl = en <= 0.004
		_hood_smoke(dt, en)
		fuel_warn -= dt
		if float(q["f"]) <= 0.0 and car.on:
			car.on = false
			ui.toast("خلص البانزين. استعمل الدبة من الجنطة، أو السطحة من دائرة النقاط", true)
		elif float(q["f"]) > 0.0 and not car.on:
			car.on = true
		elif float(q["f"]) < 0.12 and fuel_warn <= 0.0:
			fuel_warn = 60.0
			ui.toast("البانزين قليل. أقرب محطة على الخريطة", true)
	if car.hit > 1.6 and not q.is_empty():
		# الحكة ما تنقص شي، والضربة القوية بحدود 4%
		q["e"] = maxf(0.0, float(q["e"]) - maxf(0.0, car.hit - 3.0) * 0.0055 * (1.0 - 0.2 * float(q["m"].get("ar", 0))))
		if car.hit > 3.0:
			quest.bang()
		if car.hit > 7.0:
			hurt((car.hit - 6.0) * 2.2)
	if car.global_position.y < World.SEA - 0.35:
		_sunk()
	if car.kmh() != pad.speed:
		pad.speed = car.kmh()
		pad.queue_redraw()


# السيارة بالمي: تطلع لأقرب شارع
func _sunk() -> void:
	if ghost_t > t:
		return
	ghost_t = t + 4.0
	ui.dark("السيارة وگعت بالمي", func() -> void:
		var r: Array = free_curb(car.global_position, car)
		world.stream(r[0], true)
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.global_transform = Transform3D(Basis(Vector3.UP, r[1]), r[0] + Vector3(0, 0.3, 0))
		car.reset_physics_interpolation()
		var q: Dictionary = card()
		if not q.is_empty():
			q["e"] = maxf(0.05, float(q["e"]) - 0.25)
		ui.toast("طلعنا سيارتك من المي"))


var beams: Array = []
func _beams(on: bool) -> void:
	if beams.is_empty():
		for i in 2:
			var l := SpotLight3D.new()
			l.light_color = Color("fff0d8")
			l.spot_range = 42.0
			l.spot_angle = 30.0
			l.spot_attenuation = 0.9
			l.light_energy = 9.0
			l.shadow_enabled = false
			l.visible = false
			add_child(l)
			beams.append(l)
	for i in 2:
		beams[i].visible = on and mode == "drive"
		if beams[i].visible:
			var d: Dictionary = Cars.DATA[car.kind]
			var ct: Transform3D = car.get_global_transform_interpolated()
			beams[i].global_transform = ct * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.10), Vector3((0.6 if i == 0 else -0.6), 0.68, float(d["l"]) - 0.1))


func _stage_cam(dt: float) -> void:
	if st_auto:
		st_yaw += dt * 0.22
	stage.rotation.y = lerp_angle(stage.rotation.y, st_yaw, 1.0 - exp(-dt * 14.0))
	var big: bool = stage_k == "car"
	# الهدف: ارتفاع النظر، البعد، وارتفاع العين
	var w := Vector4(0.95, 3.5, 1.35, 0.0)
	if big:
		w = Vector4(0.86, 8.6, 1.55, 0.0)
	elif st_focus == "head":
		w = Vector4(1.60, 1.25, 1.66, 0.0)
	elif st_focus == "back":
		w = Vector4(1.25, 2.0, 1.5, 0.0)
	w.y /= st_zoom
	_sc = w if _sc == Vector4.ZERO else _sc.lerp(w, 1.0 - exp(-dt * 7.0))
	cam.fov = 38.0
	var o: Vector3 = Studio.DEEP
	var e: Vector3 = o + Vector3(0, _sc.z, _sc.y)
	cam.look_at_from_position(e, o + Vector3(0, _sc.x, 0))
	# القائمة على اليمين، فنزيح المعروض لليسار
	var vs: Vector2 = get_viewport().get_visible_rect().size
	cam.global_position += cam.global_transform.basis.x * (-st_x * tan(deg_to_rad(19.0)) * vs.x / vs.y * _sc.y)


func _watch_fps(dt: float) -> void:
	fps_t += dt
	if fps_t > 0.5:
		fps_t = 0.0
		var vr: RID = get_viewport().get_viewport_rid()
		gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(vr)
		pad.info = "FPS %d  |  C %.0f  P %.0f  R %.0f  G %.0f  |  %d%%  |  D %d" % [int(Engine.get_frames_per_second()), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), gpu_ms, int(get_viewport().scaling_3d_scale * 100.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)] if bool(S["set"]["info"]) else ""
		pad.queue_redraw()
	if bot.is_empty() and t > 12.0:
		var goal: float = minf(46.0, float(S["set"]["fps"]) * 0.78)
		slow_t = slow_t + dt if Engine.get_frames_per_second() < goal and gpu_ms > 15.0 else maxf(0.0, slow_t - dt)
		if slow_t > 3.0 and low_n < 4:
			# القياس على التابلت: تنزيل الدقة يخرب الصورة وما يفيد. فأول شي نخفف البعيد والظل
			low_n += 1
			slow_t = 0.0
			if low_n < 4:
				world.set_quality(int(S["set"]["q"]), low_n)
			else:
				get_viewport().scaling_3d_scale = maxf(0.45, get_viewport().scaling_3d_scale * 0.90)
			rec.ev("lighter", "درجة %d" % low_n)


func _confirm(a: String, b: String, yes: String, cb: Callable, no: Callable = Callable()) -> void:
	ui.ask(a, b, yes, cb, no)


func toast(s: String) -> void:
	ui.toast(s)


# بنص الدرج: ما يلزگ بالدرابزين
func _mid_stairs(dt: float) -> void:
	for q in me.treads:
		var iv: Transform3D = q[0]
		var l: Vector3 = iv * me.global_position
		if l.x > q[1] and l.x < q[2] and l.z > q[3] - 0.1 and l.z < q[3] + q[4] * q[7] and l.y > q[5] - 0.6 and l.y < q[5] + q[6] * q[7] + 0.3:
			var x: float = clampf(l.x, 1.50, 1.67)
			if x != l.x:
				l.x = lerpf(l.x, x, minf(1.0, dt * 6.0))
				me.global_position = iv.affine_inverse() * l
			return


# ============ الأشياء القريبة: كراسي وبرادات وناس ============
# مكان الحوض على كل كرسي: [النوع، الأماكن: x, z, ارتفاع, اتجاه الوجه]
const SEATS := {
	"wbench": [[-0.65, -0.06, 0.57, 0.0], [0.65, -0.06, 0.57, 0.0]],
	"pbench": [[-0.75, 0.19, 0.56, 0.0], [0.75, 0.19, 0.56, 0.0], [-0.75, -0.19, 0.56, PI], [0.75, -0.19, 0.56, PI]],
	"busstop": [[-0.55, -1.60, 0.51, PI / 2.0], [-0.55, -0.85, 0.51, PI / 2.0], [-0.55, -0.10, 0.51, PI / 2.0]],
}
var seats_l: Array = []
var seat_n: Array = []
var cool_n: int = -1
var near_t: float = 0.0
var held_k: String = ""
var near_i: String = ""
var last_dance: String = "dn_hip"


func _near(dt: float) -> void:
	near_t -= dt
	if near_t > 0.0:
		return
	near_t = 0.15
	if seats_l.is_empty():
		for q in world.J["ins"]:
			if SEATS.has(q[0]):
				var b := Basis(Vector3.UP, float(q[4]))
				for z in SEATS[q[0]]:
					seats_l.append([Vector3(q[1], q[2], q[3]) + b * (Vector3(z[0], 0, z[1])), float(z[2]), float(q[4]) + float(z[3])])
		_coolers()
	var l: Array = []
	seat_n = []
	cool_n = -1
	near_i = ""
	if not net.inv.is_empty():
		if net.clock > float(net.inv["till"]) or not net.others.has(net.inv["i"]):
			net.inv = {}
		else:
			l.append(["yes", "friend", "قبول صداقة %s" % str(net.others[net.inv["i"]]["n"]).substr(0, 14)])
	if mode == "walk" and me.mode == "walk" and not swim_on and not lad_on and not me.fly and me.act_on == "":
		var p: Vector3 = me.global_position
		# الي يرقص أو ماد إيده يمي: مستطيل واحد باسمه
		near_i = net.near_act(p)
		if near_i != "":
			var nm: String = str(net.others[near_i]["n"]).substr(0, 14)
			if net.others[near_i]["man"].wait_hand:
				l.append(["shake", "shake", "سلم على " + nm])
			else:
				l.append(["party", "dance", "ارقص مع " + nm])
		var bd: float = 1.35
		for q in seats_l:
			var d: float = Vector2(q[0].x - p.x, q[0].z - p.z).length()
			if d < bd and absf(q[0].y - p.y) < 0.8 and not net.sits_at(q[0]):
				bd = d
				seat_n = q
		if not seat_n.is_empty():
			l.append(["sit", "sit", "اگعد"])
		for i in Data.COOLERS.size():
			var c: Array = Data.COOLERS[i]
			if Vector2(float(c[0]) - p.x, float(c[1]) - p.z).length() < 1.7:
				cool_n = i
				l.append(["drink", "water", "اشرب ماي"])
				break
	if str(l) != str(pad.near):
		pad.near = l
		pad.queue_redraw()


# يوگف گدام الكرسي وظهره عليه، وينزل عليه مضبوط
func _sit() -> void:
	if seat_n.is_empty() or mode != "walk" or me.mode != "walk":
		return
	var f := Vector3(sin(float(seat_n[2])), 0, cos(float(seat_n[2])))
	me.bench_to = Vector3(seat_n[0].x, seat_n[0].y, seat_n[0].z) + f * 0.46
	me.bench_y = float(seat_n[2])
	me.bench_h = float(seat_n[1])
	me.act("sit_m")
	me.bench_on = me.act_on == "sit_m"


func _drink() -> void:
	if cool_n < 0 or mode != "walk":
		return
	var c: Array = Data.COOLERS[cool_n]
	var at := Vector3(float(c[0]), float(c[2]), float(c[1]))
	var f := Vector3(sin(float(c[3])), 0, cos(float(c[3])))
	me.global_position = Vector3(at.x, me.global_position.y, at.z) + f * 0.62
	me.yaw = float(c[3]) + PI
	me.rotation.y = me.yaw
	me.vel = 0.0
	me.act("drink_m")
	snd.hit("take", 0.9)
	if t - drank > 20.0:
		drank = t
		heal(8.0)


var drank: float = -99.0


# برادات ماي بالشوارع
func _coolers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bx := func(c: Vector3, z: Vector3, k: Color) -> void:
		var m := BoxMesh.new()
		m.size = z
		var a: Array = m.get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_color(k)
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + c)
	var steel := Color("c4cbd1")
	bx.call(Vector3(0, 0.06, 0), Vector3(0.60, 0.12, 0.40), Color("3a4046"))
	bx.call(Vector3(0, 0.46, 0), Vector3(0.66, 0.70, 0.46), steel)
	bx.call(Vector3(0, 1.14, -0.05), Vector3(0.66, 0.62, 0.36), steel)
	bx.call(Vector3(0, 1.47, -0.05), Vector3(0.70, 0.05, 0.40), Color("8d979f"))
	bx.call(Vector3(0, 0.815, 0.09), Vector3(0.56, 0.012, 0.24), Color("59636b"))
	bx.call(Vector3(0, 1.32, 0.133), Vector3(0.54, 0.20, 0.008), Color("1f7fc4"))
	for x in [-0.15, 0.15]:
		bx.call(Vector3(x, 1.02, 0.16), Vector3(0.035, 0.035, 0.08), Color("e8edf0"))
		bx.call(Vector3(x, 0.99, 0.195), Vector3(0.028, 0.07, 0.028), Color("e8edf0"))
		bx.call(Vector3(x, 1.055, 0.165), Vector3(0.07, 0.014, 0.02), Color("d8434a") if x < 0 else Color("2f7fd0"))
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.metallic = 0.35
	mt.roughness = 0.42
	st.set_material(mt)
	var me2: ArrayMesh = st.commit()
	for c in Data.COOLERS:
		var n := StaticBody3D.new()
		n.collision_layer = 1
		var s := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.68, 1.5, 0.48)
		s.shape = b
		s.position.y = 0.75
		n.add_child(s)
		var m := MeshInstance3D.new()
		m.mesh = me2
		m.visibility_range_end = 90.0
		n.add_child(m)
		var l := Label3D.new()
		l.text = "ماي بارد"
		l.font = pad.font
		l.font_size = 40
		l.pixel_size = 0.0028
		l.position = Vector3(0, 1.32, 0.14)
		l.visibility_range_end = 25.0
		n.add_child(l)
		add_child(n)
		n.global_position = Vector3(float(c[0]), float(c[2]), float(c[1]))
		n.rotation.y = float(c[3])


# ============ الضرب ============
var hit_last: float = -9.0


func _hit() -> void:
	if mode != "walk" or swim_on or lad_on or spot_in >= 0 or tale.busy():
		return
	if Gun.G.has(held_k):
		return
	if held_k != "":
		if t - hit_last < 0.9:
			return
		if me.toss():
			hit_last = t + 0.1
			me.yaw = cy
			me.rotation.y = cy
			snd.hit("whoosh", 0.8)
		return
	if not me.box_free():
		return
	# يتوجه لأقرب واحد گدامه ويتقدم خطوة حتى إيده توصله
	var p: Vector3 = me.global_position
	var step: Vector3 = me.fwd() * 0.10
	var at: Vector3 = _foe(2.3, 0.35)
	if at.x < INF:
		var d: Vector3 = (at - p) * Vector3(1, 0, 1)
		me.yaw = atan2(d.x, d.z)
		me.rotation.y = me.yaw
		step = d.normalized() * clampf(d.length() - (1.08 if not me.act_on in me.COMBO or me.hit_n == 2 else 1.08), -0.55, 1.1)
	if me.punch(step):
		hit_last = t
		snd.hit("whoosh", randf_range(0.92, 1.12), 0.8)


# أقرب شخص أو لاعب گدامه
func _foe(r: float, wide: float) -> Vector3:
	var p: Vector3 = me.global_position
	var f: Vector3 = me.fwd()
	var b := Vector3.INF
	for q in stones._people():
		var d: Vector3 = (q[0] - p) * Vector3(1, 0, 1)
		if d.length() < r and d.length() > 0.05 and d.normalized().dot(f) > wide and absf(q[0].y - p.y) < 1.0:
			r = d.length()
			b = q[0]
	return b


func _punch_land() -> void:
	var p: Vector3 = me.global_position
	var f: Vector3 = me.fwd()
	var best: Dictionary = {}
	var bd: float = 1.45
	for q in life.folk:
		var d: Vector3 = (q["n"].global_position - p) * Vector3(1, 0, 1)
		if d.length() < bd and d.normalized().dot(f) > 0.45 and absf(q["n"].global_position.y - p.y) < 1.0:
			bd = d.length()
			best = q
	var o: String = net.near_front(p, f, bd)
	if o != "":
		net.strike(o, 3.0, f)
		snd.hit("punch", randf_range(0.92, 1.08))
		shake = maxf(shake, 0.18)
		return
	if not best.is_empty():
		life.struck(best, f, 1.0)
		snd.hit("punch", randf_range(0.92, 1.08))
		shake = maxf(shake, 0.18)


# واحد ضربني: ينقص شوية وما يخليه يموت
func got_hit(k: float, f: Vector3) -> void:
	if mode in ["enter", "leave", "faint"] or ui.busy() or spot_in >= 0 or tale.busy():
		return
	if mode == "walk" and me.mode == "walk":
		me.ouch(f, 1.0)
		me.global_position += f * 0.12
	shake = maxf(shake, 0.35)
	pad.flash = 1.0
	snd.hit("punch", 0.9)
	S["hp"] = maxf(5.0, float(S["hp"]) - k)


func start_over() -> void:
	mode = "menu"
	ready_ok = false
	acc.start_over()
