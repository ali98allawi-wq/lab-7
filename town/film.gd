extends Node3D
# مشهد بين ناس: كل جملة بصوتها، الكاميرا على الي يحچي، الحلگ والراس والإيدين تتحرك وقت الكلام بس،
# وبعد الجملة زر «متابعة» أو تتحول الكاميرا للثاني إذا هو يرد

const Man = preload("res://man.gd")
const FILE := "res://data/voice.bin"
const GOLD := Color("ffc233")
const TXT := Color("f3f5f7")
const NAMES := {"shadow": "رجل الظل", "nour": "نور", "sinan": "سنان", "abu_raad": "أبو رعد", "examiner": "الفاحص", "dealer": "صاحب المعرض", "kid_s": "سرمد الصغير", "kid_p": "اللاعب الصغير"}
static var H: Dictionary = {}
static var o0: int = 0
var game: Node = null
var on: bool = false
# الممثلين: المفتاح اسم الصوت، و me هو اللاعب
var cast: Dictionary = {}
var names: Dictionary = {}
var steps: Array = []
var i: int = -1
var u: float = 0.0
var wait_go: bool = false
var said: bool = false
var over: float = 0.0
var fin: Callable
var ply: AudioStreamPlayer = null
var env: String = ""
var len_s: float = 0.0
var talker: String = ""
var who: Label = null
var sub: Label = null
var go: Button = null
var shots_n: int = 0
# مكان الكاميرا هسه، حتى ما تعيد نفس الزاوية
var side: float = 1.0


static func ok() -> bool:
	if not H.is_empty():
		return true
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null:
		return false
	var a: int = f.get_32()
	var b: int = f.get_32()
	H = JSON.parse_string(f.get_buffer(a).decompress(b, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
	o0 = 8 + a
	return true


static func line(id: String) -> Dictionary:
	ok()
	return H.get(id, {})


static func snd(id: String) -> AudioStream:
	var q: Dictionary = line(id)
	if not q.has("o"):
		return null
	var f := FileAccess.open(FILE, FileAccess.READ)
	f.seek(o0 + int(q["o"]))
	return AudioStreamOggVorbis.load_from_buffer(f.get_buffer(int(q["l"])))


# ============ صوت لوحده (بدون مشهد): الدرس والتلفون ============

func speak(id: String, by: Node3D = null) -> void:
	hush()
	var q: Dictionary = line(id)
	if q.is_empty():
		return
	env = str(q.get("e", ""))
	len_s = float(q.get("s", 0.0))
	if len_s <= 0.0:
		len_s = 1.0 + str(q["t"]).length() * 0.065
	u = 0.0
	said = false
	solo = by
	if ply == null:
		ply = AudioStreamPlayer.new()
		ply.bus = "people"
		ply.volume_db = 3.0
		add_child(ply)
	var s: AudioStream = snd(id)
	if s != null:
		ply.stream = s
		ply.play()


var solo: Node3D = null


func hush() -> void:
	if ply != null:
		ply.stop()
	env = ""
	for n in [solo, cast.get(talker)]:
		if n != null and is_instance_valid(n):
			n.say_a = 0.0
	solo = null


# شگد الحلگ مفتوح بهاللحظة
func _amp() -> float:
	if u >= len_s:
		return 0.0
	if env == "":
		return 0.35 + 0.35 * sin(u * 17.0) * sin(u * 5.3)
	return clampf((env.unicode_at(clampi(int(u * 25.0), 0, env.length() - 1)) - 48) / 42.0, 0.0, 1.0)


func _process(dt: float) -> void:
	if on or solo == null and (ply == null or not ply.playing):
		return
	u += dt
	if solo != null and is_instance_valid(solo):
		solo.say_a = _amp() if env != "" else 0.0
	if u > len_s + 0.2:
		if solo != null and is_instance_valid(solo):
			solo.say_a = 0.0
		solo = null


# ============ المشهد ============

func play(c: Dictionary, s: Array, end: Callable, nm: Dictionary = {}) -> void:
	ok()
	hush()
	cast = c
	names = nm
	steps = s
	# العنوان الكبير ما يجي فوگ وجه الممثل
	if game.ui.bigl != null and is_instance_valid(game.ui.bigl):
		game.ui.bigl.queue_free()
	fin = end
	on = true
	i = -1
	shots_n = 0
	_screen()
	_next()


func _screen() -> void:
	var ui: Control = game.ui
	var w: Control = ui.gate._win("cut")
	for z in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if z == 0 else 1.0
		b.anchor_bottom = b.anchor_top
		b.offset_top = 0.0 if z == 0 else -118.0
		b.offset_bottom = 72.0 if z == 0 else 0.0
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.add_child(b)
	var t := Button.new()
	t.name = "tap"
	t.flat = true
	t.focus_mode = Control.FOCUS_NONE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for z in ["normal", "hover", "pressed"]:
		t.add_theme_stylebox_override(z, StyleBoxEmpty.new())
	t.pressed.connect(tap)
	w.add_child(t)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(ui.gate._at(v, 0.5, 1, Rect2(-470, -114, 940, 110)))
	who = ui.lab(v, "", 21, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	sub = ui.lab(v, "", 26, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = 900
	var s: Button = ui.gate._at(ui.gate._glass(w, skip), 0, 0, Rect2(34, 9, 150, 54))
	s.name = "skip"
	ui.lab(ui.gate._row(s), "تخطي", 22)
	go = ui.btn(w, "متابعة", tap, GOLD, Color("0e1217"), "", 56.0, 22)
	go.name = "next"
	ui.gate._at(go, 1, 1, Rect2(-196, -88, 162, 56))
	go.visible = false


# لمسة: وهو يحچي تخلص الجملة، وبعدها تكمل
func tap() -> void:
	if not on or i < 0 or i >= steps.size() or u < 0.35:
		return
	var s: Dictionary = steps[i]
	if s.has("say") and not said:
		u = maxf(u, len_s)
		if ply != null:
			ply.stop()
	elif s.has("say"):
		_next()


func skip() -> void:
	if not on:
		return
	_end()


# الذكريات: لون دافي خفيف فوگ الصورة
var sepia: ColorRect = null


func warm(k: bool) -> void:
	if sepia != null and is_instance_valid(sepia):
		sepia.queue_free()
	sepia = null
	if k and go != null and is_instance_valid(go):
		sepia = ColorRect.new()
		sepia.color = Color(0.95, 0.70, 0.35, 0.20)
		sepia.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sepia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		go.get_parent().add_child(sepia)
		go.get_parent().move_child(sepia, 0)


func _end() -> void:
	if not on:
		return
	on = false
	warm(false)
	if lamp != null:
		lamp.visible = false
	hush()
	go = null
	var f: Callable = fin
	game.ui.dark("", func() -> void: f.call())


func _next() -> void:
	_quiet()
	i += 1
	u = 0.0
	over = 0.0
	said = false
	if i >= steps.size():
		_end()
		return
	var s: Dictionary = steps[i]
	go.visible = false
	if s.has("do"):
		(s["do"] as Callable).call()
	if s.has("say"):
		var q: Dictionary = line(s["say"])
		var w: String = str(q["w"])
		talker = "me" if w in ["player", "girl"] else w
		if s.has("by"):
			talker = s["by"]
		who.text = str(game.S["name"]) if talker == "me" else str(names.get(w, NAMES.get(w, "")))
		sub.text = q["t"]
		env = str(q.get("e", ""))
		len_s = float(q.get("s", 0.0))
		if len_s <= 0.0:
			len_s = 1.0 + str(q["t"]).length() * 0.065
		if ply == null:
			ply = AudioStreamPlayer.new()
			ply.bus = "people"
			ply.volume_db = 3.0
			add_child(ply)
		var a: AudioStream = snd(s["say"])
		if a != null:
			ply.stream = a
			ply.play()
		var m: Node3D = cast.get(talker)
		if m != null:
			# المقنّع راسه وإيديه تبين أكثر لأن حلگه مغطى
			m.say_big = 1.7 if s.get("mask", w == "shadow" and not names.has("shadow")) else 1.0
			var k: String = str(s.get("act", "say%d" % (1 + absi(str(s["say"]).hash()) % 4)))
			if k != "" and m.has_method("act") and m.moves.has(k):
				m.act(k)
		side = -side if s.get("cam", "") is String and str(s.get("cam", "")) == "" else side
	else:
		who.text = ""
		sub.text = str(s.get("text", ""))
		len_s = float(s.get("len", 0.1))
	shots_n += 1


# سكت: يرجع لوگفته
func _quiet() -> void:
	var m: Node3D = cast.get(talker)
	if m != null and is_instance_valid(m):
		m.say_a = 0.0
		if m.has_method("act_stop") and str(m.act_on).begins_with("say"):
			m.act_stop()
	talker = ""


func step(dt: float) -> void:
	if not on or i < 0 or i >= steps.size():
		return
	u += dt
	var s: Dictionary = steps[i]
	if s.has("tick"):
		(s["tick"] as Callable).call(u, dt)
		if not on or i >= steps.size() or steps[i] != s:
			return
	if s.has("say"):
		var m: Node3D = cast.get(talker)
		if u < len_s:
			if m != null:
				m.say_a = _amp()
		elif not said and u >= float(s.get("min", 0.0)):
			said = true
			over = 0.0
			var t: String = talker
			_quiet()
			talker = t
			# الثاني يرد: الكاميرا تتحول وحدها. نفس الشخص يكمل: ينتظر زر متابعة
			var n: Dictionary = steps[i + 1] if i + 1 < steps.size() else {}
			var nw: String = ""
			if n.has("say"):
				nw = str(line(n["say"])["w"])
				nw = "me" if nw in ["player", "girl"] else nw
			wait_go = n.has("say") and nw == t or n.is_empty()
			go.visible = wait_go
		if said:
			over += dt
			if not wait_go and over > 0.45:
				_next()
				return
	elif u >= len_s:
		_next()
		return
	_cam(s, dt)
	_lamp()


# ============ الكاميرا ============

func _head(m: Node3D) -> Vector3:
	if m.get("sk") != null and m.sk != null:
		return m.sk.global_transform * (m.sk.get_bone_global_pose(Man.HEAD).origin + Vector3(0, 0.045, 0))
	return m.global_position + Vector3(0, 1.6, 0)


# الي ديحچي وياه
func _other(k: String) -> Node3D:
	for z in cast:
		if z != k and cast[z] != null and is_instance_valid(cast[z]) and cast[z].visible:
			return cast[z]
	return null


var ch := Vector3.ZERO


# ضوة خفيفة على الوجوه بالليل، تجي من يم الكاميرا
var lamp: OmniLight3D = null


func _lamp() -> void:
	# بالليل، وبعد من الشمس واطية والوجه بالظل
	var n: float = maxf(clampf(float(game.world.night), 0.0, 1.0), 0.75 * smoothstep(7.6, 6.2, absf(game.world.hour)) if game.world.hour < 12.0 else 0.75 * smoothstep(16.8, 18.2, game.world.hour))
	if lamp == null:
		lamp = OmniLight3D.new()
		lamp.light_color = Color("ffe6c8")
		lamp.omni_range = 7.0
		lamp.omni_attenuation = 1.2
		lamp.shadow_enabled = false
		add_child(lamp)
	lamp.visible = on and n > 0.15
	lamp.light_energy = 1.5 * n
	var c: Camera3D = game.cam
	lamp.global_position = c.global_position + c.global_basis.x * 0.7 + Vector3(0, 0.75, 0)


func _cam(s: Dictionary, dt: float) -> void:
	var cam: Camera3D = game.cam
	var c: Variant = s.get("cam", "")
	# الخطوة تحرك الكاميرا بنفسها
	if s.has("tick") and not s.has("cam") and not s.has("say"):
		return
	if c is Callable:
		c.call(u, dt)
		return
	var k: String = talker if talker != "" else "me"
	var m: Node3D = cast.get(k)
	if m == null:
		return
	var o: Node3D = _other(k)
	var h: Vector3 = _head(m)
	# الراس يتحرك وقت الكلام، والكاميرا ما تهتز وياه
	ch = h if u < 0.05 or ch.distance_to(h) > 0.6 else ch.lerp(h, 1.0 - exp(-dt * 2.5))
	var d: Vector3 = ((_head(o) - ch) if o != null else m.global_basis.z) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.05 else m.global_basis.z
	var r: Vector3 = d.cross(Vector3.UP)
	var e: float = smoothstep(0.0, 1.0, clampf(u / maxf(len_s, 1.0), 0.0, 1.0))
	if str(c) == "two" and o != null:
		var mid: Vector3 = (ch + _head(o)) * 0.5
		var w: float = ch.distance_to(_head(o))
		cam.fov = 38.0
		cam.look_at_from_position(mid + r * side * (2.2 + w * 0.8 - 0.25 * e) + Vector3(0, 0.05, 0), mid - Vector3(0, 0.32, 0))
	elif str(c) == "low":
		cam.fov = 40.0
		cam.look_at_from_position(ch + d * (1.0 - 0.08 * e) + r * side * 1.15 - Vector3(0, 0.62, 0), ch - Vector3(0, 0.10, 0))
	else:
		# من ورا چتف الثاني: الوجه مبين والإيدين هم
		var far: float = [1.45, 1.75, 1.25][shots_n % 3]
		cam.fov = 33.0
		cam.look_at_from_position(ch + d * (far - 0.14 * e) + r * side * 0.55 + Vector3(0, 0.02, 0), ch + r * side * 0.10 - Vector3(0, 0.10, 0))
