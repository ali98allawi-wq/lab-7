extends Control
# شاشة اللعب: العصا والأزرار والخريطة الصغيرة والعداد

signal tap(k: String)
var game: Node = null
var font: Font
var icons: Texture2D
var ic: Dictionary = {}
var icn: int = 10
var icz: float = 112.0
var driving: bool = false:
	set(v):
		driving = v
		queue_redraw()
var stick := Vector2.ZERO
var look := Vector2.ZERO
var held: Dictionary = {}
var fingers: Dictionary = {}
var can_ride: bool = false:
	set(v):
		if v != can_ride:
			can_ride = v
			queue_redraw()
var can_boat: bool = false:
	set(v):
		if v != can_boat:
			can_boat = v
			queue_redraw()
var can_climb: bool = false:
	set(v):
		if v != can_climb:
			can_climb = v
			queue_redraw()
var speed: int = 0
var info: String = ""
var run_lock: bool = false
var near_wall: bool = false
var room: bool = false:
	set(v):
		room = v
		queue_redraw()
var flash: float = 0.0
var big: float = 1.0
var mini: ColorRect
# دبوس الهدف: يطفي فوگ المكان، وإذا طلع من الشاشة يبقى على الحافة
var pin: Control
var pin_i: TextureRect
var pin_t: Label
var pin_a: Polygon2D
var pin_n: String = ""
var hot: Dictionary = {}
const SR := 92.0
const MR := 73.0
const MW := 1.59
const MO := 6.0
# الخريطة الصغيرة كلها بشيدر واحد: الأرض والخط والرموز والسهم والإطار.
# جانت الرموز رسم منفصل فوگها، وببعض الأجهزة ما يطلع أبد
const MINI := "
shader_type canvas_item;
uniform sampler2D map : filter_linear_mipmap, repeat_disable;
uniform sampler2D ico : filter_linear, repeat_disable;
uniform vec2 cells = vec2(10.0, 4.0);
uniform vec2 pos;
uniform vec2 f = vec2(0.0, 1.0);
uniform float zoom = 0.06;
uniform float rim = 0.08;
uniform float turn = 0.0;
uniform vec2 nn = vec2(0.0, -1.0);
uniform int sn = 0;
uniform vec4 seg[40];
uniform int mn = 0;
uniform vec4 mk[24];
uniform vec4 mc[24];
float ln(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.00001), 0.0, 1.0)); }
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.59 + rim, 1.0 + rim);
	// صندوق بزوايا مدورة: l = 1 على الحافة
	vec2 bq = abs(p) - vec2(1.59, 1.0) + 0.10;
	float l = 1.0 + length(max(bq, vec2(0.0))) + min(max(bq.x, bq.y), 0.0) - 0.10;
	float e = 0.012;
	vec2 o = vec2(-f.y * p.x - f.x * p.y, f.x * p.x - f.y * p.y);
	vec3 c = textureLod(map, pos + o * zoom, 0.0).rgb * 0.96;
	float al = 0.95 * smoothstep(1.0 + e, 1.0 - e, l);
	float r = 9.0;
	for (int i = 0; i < sn; i++) { r = min(r, ln(p, seg[i].xy, seg[i].zw)); }
	c = mix(c, vec3(0.32, 0.20, 0.02), smoothstep(0.052 + e, 0.052 - e, r) * 0.7);
	c = mix(c, vec3(1.0, 0.69, 0.125), smoothstep(0.036 + e, 0.036 - e, r));
	for (int i = 0; i < mn; i++) {
		vec2 q = p - mk[i].xy;
		float z = mk[i].z;
		float d = length(q);
		if (d < z + 0.03) {
			c = mix(c, vec3(1.0), smoothstep(z + 0.018 + e, z + 0.018 - e, d));
			c = mix(c, mc[i].rgb, smoothstep(z + e, z - e, d));
			vec2 u = q / (z * 0.68);
			if (max(abs(u.x), abs(u.y)) < 1.0) {
				vec2 g = vec2(mod(mk[i].w, cells.x), floor(mk[i].w / cells.x));
				float a = textureLod(ico, (g + u * 0.49 + 0.5) / cells, 0.0).a;
				c = mix(c, mix(vec3(1.0), vec3(0.10, 0.11, 0.13), mc[i].a), a);
			}
		}
	}
	vec2 s = vec2(cos(turn) * p.x - sin(turn) * p.y, sin(turn) * p.x + cos(turn) * p.y);
	float w1 = max(abs(s.x) - (s.y + 0.15) * 0.40, s.y - 0.105 + (0.10 - abs(s.x)) * 0.55);
	c = mix(c, vec3(0.08, 0.09, 0.11), smoothstep(0.022 + e, 0.022 - e, w1));
	c = mix(c, vec3(1.0), smoothstep(e, -e, w1));
	float b = abs(l - 1.0);
	float k = smoothstep(0.030 + e, 0.030 - e, b);
	c = mix(c, vec3(0.05, 0.06, 0.08), k);
	al = max(al, k * 0.9);
	k = smoothstep(0.010 + e, 0.010 - e, abs(l - 0.99));
	c = mix(c, vec3(0.80), k);
	vec2 n = normalize(nn);
	// سهم الشمال على حافة الخريطة من جوّه
	vec2 q = p - n * min(1.45 / max(abs(n.x), 0.001), 0.86 / max(abs(n.y), 0.001));
	k = smoothstep(0.105 + e, 0.105 - e, length(q));
	c = mix(c, vec3(0.08, 0.09, 0.11), k);
	vec2 v = vec2(dot(q, vec2(-n.y, n.x)), dot(q, n));
	c = mix(c, vec3(1.0, 0.33, 0.30), smoothstep(e, -e, max(abs(v.x) - (0.07 - v.y) * 0.45, -v.y - 0.055)));
	COLOR = vec4(c, al);
}
"
const GOLD := Color("ffc233")
var clock_t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://font.ttf")
	icons = load("res://data/icons.png")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	icn = int(j["n"])
	icz = float(j["z"])
	for i in j["k"].size():
		ic[j["k"][i]] = i
	mini = ColorRect.new()
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = MINI
	m.shader = s
	m.set_shader_parameter("map", game.ui_map())
	mini.material = m
	m.set_shader_parameter("ico", icons)
	m.set_shader_parameter("cells", icons.get_size() / icz)
	m.set_shader_parameter("rim", MO / MR)
	mini.size = Vector2(MR * MW + MO, MR + MO) * 2.0
	add_child(mini)
	_pin_up()
	_fit()
	get_viewport().size_changed.connect(_fit)


func _pin_up() -> void:
	pin = Control.new()
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.visible = false
	add_child(pin)
	pin_a = Polygon2D.new()
	pin_a.polygon = PackedVector2Array([Vector2(46, 0), Vector2(30, -11), Vector2(30, 11)])
	pin_a.color = GOLD
	pin.add_child(pin_a)
	var b := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.06, 0.08, 0.72)
	s.border_color = GOLD
	s.set_border_width_all(3)
	s.set_corner_radius_all(28)
	b.add_theme_stylebox_override("panel", s)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(b)
	_at(b, Rect2(-28, -28, 56, 56))
	pin_i = TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = icons
	pin_i.texture = a
	pin_i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pin_i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pin.layout_direction = Control.LAYOUT_DIRECTION_LTR
	pin_i.modulate = GOLD
	pin_i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(pin_i)
	_at(pin_i, Rect2(-18, -18, 36, 36))
	pin_t = Label.new()
	pin_t.add_theme_font_override("font", font)
	pin_t.add_theme_font_size_override("font_size", 19)
	pin_t.add_theme_constant_override("outline_size", 7)
	pin_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	pin_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(pin_t)
	_at(pin_t, Rect2(-70, 28, 140, 28))


func _pin_step() -> void:
	var g: Dictionary = game.nav.goal
	if g.is_empty() or room or game.ui.busy():
		pin.visible = false
		return
	var cam: Camera3D = game.cam
	var at: Vector3 = g["p"] + Vector3(0, 3.0, 0)
	var l: Vector3 = cam.global_transform.affine_inverse() * at
	var c: Vector2 = size / 2.0
	var p: Vector2
	var lo := Vector2(86, 120)
	var hi: Vector2 = size - Vector2(86, 96)
	if l.z < -0.5:
		p = cam.unproject_position(at) * (size.x / maxf(get_viewport().get_visible_rect().size.x, 1.0))
	else:
		# وراك: الاتجاه يمين أو يسار ويبقى جوّه
		p = c + Vector2(l.x, absf(l.z) * 0.6 + absf(l.y)).normalized() * 4000.0
	var inn: bool = Rect2(lo, hi - lo).has_point(p)
	if not inn:
		var d: Vector2 = p - c
		var k: float = 1.0
		for i in 2:
			var h: float = (hi[i] if d[i] > 0.0 else lo[i]) - c[i]
			if absf(d[i]) > 0.01:
				k = minf(k, h / d[i])
		p = c + d * k
		pin_a.rotation = d.angle()
	# هدف گدامك: عموده الملون يكفي، والدبوس بس للجهات
	if inn:
		pin.visible = false
		return
	pin_a.visible = true
	pin.position = p.round()
	pin_t.position.y = 28.0 if p.y < hi.y - 4.0 else -58.0
	pin.visible = true
	if pin_n != str(g["i"]):
		pin_n = str(g["i"])
		var q: int = ic.get(pin_n, 0)
		(pin_i.texture as AtlasTexture).region = Rect2(Vector2(q % icn, q / icn) * icz, Vector2(icz, icz))
	var t: String = game.nav.far_text(game.nav.total)
	if pin_t.text != t:
		pin_t.text = t


func _fit() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	mini.position = Vector2(26 - MO, 14 - MO)
	queue_redraw()


func icon(on: CanvasItem, k: String, c: Vector2, z: float, col: Color = Color.WHITE) -> void:
	if not ic.has(k):
		var x: Texture2D = game.ui.Pages.tex("ic_" + k)
		if x != null:
			on.draw_texture_rect(x, Rect2(c - Vector2(z, z) / 2.0, Vector2(z, z)), false, col)
		return
	var i: int = ic.get(k, 0)
	on.draw_texture_rect_region(icons, Rect2(c - Vector2(z, z) / 2.0, Vector2(z, z)), Rect2(Vector2(i % icn, i / icn) * icz, Vector2(icz, icz)), col)


# الدرس: بس هالأزرار تبين، وسهم على الزر المطلوب
var only: Array = []
var point: String = ""


func spots() -> Dictionary:
	var d: Dictionary = _spots()
	if only.is_empty():
		return d
	for k in d.keys():
		if not k in only:
			d.erase(k)
	return d


# الأزرار المربعة الصغيرة
const SQ := ["menu", "map", "bag", "task", "update", "bug", "chat", "slots", "lamp", "radio", "view"]


# مكان من يمين جوّه، ومن يسار جوّه (قياس شاشة 1280×720)، ويكبر ويه حجم الأزرار
func _r(x: float, y: float) -> Vector2:
	return Vector2(size.x - (1280.0 - x) * big, size.y - (720.0 - y) * big)


func _l(x: float, y: float) -> Vector2:
	return Vector2(x * big, size.y - (720.0 - y) * big)


func _spots() -> Dictionary:
	var w: float = size.x
	var b: float = big
	var d: Dictionary = {}
	var x: float = w - 48.0
	for k in (["menu", "map", "bag", "task", "update", "bug"] if not room else ["menu", "bag", "update", "bug"]):
		d[k] = [Vector2(x, 36), 23.0]
		x -= 54.0
	d["chat"] = [Vector2(300, 36), 23.0]
	if room:
		d["door"] = [_r(1178, 598), 56.0 * b]
		d["act"] = [_r(1046, 622), 42.0 * b]
		d["bed"] = [_r(1176, 470), 42.0 * b]
		return d
	d["slots"] = [Vector2(w - 48.0, 92), 23.0]
	if slots_on:
		var y: float = size.y - (52.0 if not driving else 108.0)
		for i in 5:
			d["s%d" % i] = [Vector2(w / 2.0 + (i - 2) * 72.0, y), 31.0]
	if game.mode != "boat":
		d["dots"] = [_r(1110, 392), 33.0 * b]
	d["view"] = [_l(44, 684), 23.0]
	# التحدث دايماً، واللاسلكي فوگه للي بفصيل أو عصابة
	if game.voice != null:
		d["talk"] = [_r(1212, 432), 32.0 * b]
		if game.voice.team():
			d["walkie"] = [_r(1212, 352), 32.0 * b]
	if driving and game.car != null and game.mode == "drive" and game.car.at_seat >= 0:
		# گاعد بمقعد راكب: ماكو سياقة، بس ينزل أو يبدل مقعده من دائرة النقاط
		d["exit"] = [_r(1214, 536), 38.0 * b]
		return d
	if driving:
		if steer_k == "btn":
			d["left"] = [_l(205, 552), 56.0 * b]
			d["right"] = [_l(392, 552), 56.0 * b]
		d["gas"] = [_r(1062, 520), 66.0 * b]
		d["brake"] = [_r(948, 626), 54.0 * b]
		d["exit"] = [_r(1214, 536), 35.0 * b]
		d["view"] = [_l(50, 610), 23.0]
		if game.mode != "boat":
			d["hand"] = [_r(900, 508), 35.0 * b]
			d["horn"] = [_l(392, 655) if steer_k == "btn" else _l(330, 640), 30.0 * b]
			d["lamp"] = [_l(50, 552), 23.0]
			if game.car != null and absf(game.car.v) < 1.0 and game.car.global_transform.basis.y.y < 0.6:
				d["flip"] = [Vector2(w / 2.0, size.y * 0.42), 44.0]
		return d
	if riding:
		d["exit"] = [_r(1214, 536), 38.0 * b]
		return d
	# البوكس كبير بالنص، وعلى يمينه من فوگ لجوّه: المايك، باب السيارة، القفز. وفوگه اللاسلكي والنقاط
	d["hit"] = [_r(1082, 574), 68.0 * b]
	d["jump"] = [_r(1226, 664), 34.0 * b]
	if game.Gun.G.has(game.held_k) and game.mode == "walk":
		d["aim"] = [_r(960, 604), 38.0 * b]
		d["load"] = [_r(984, 684), 32.0 * b]
	d["dots"] = [_r(1130, 440), 33.0 * b]
	if d.has("talk"):
		d["talk"] = [_r(1226, 480), 35.0 * b]
	if d.has("walkie"):
		d["walkie"] = [_r(1034, 440), 33.0 * b]
	if can_ride or can_boat or can_climb:
		d["ride"] = [_r(1226, 574), 34.0 * b]
	return d


# المستطيلات يم دائرة النقاط: قبول صداقة، سلّم على، رقص مع، اگعد
func pills() -> Array:
	var o: Array = []
	if driving or room or riding or not only.is_empty() or wheel != "":
		return o
	var e: Vector2 = _r(988 if game.voice.team() else 1084, 440)
	for i in mini(near.size(), 3):
		var w: float = font.get_string_size(str(near[i][2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 72.0
		o.append([near[i], Rect2(e.x - w, e.y - 24.0 - 56.0 * i, w, 48.0)])
	return o


# شنو بالدائرة: [المفتاح، الأيقونة، الاسم، مضوّي]
func wheel_items() -> Array:
	var c: Node3D = game.ride.own()
	var shut: bool = game.ride.shut(c)
	if wheel == "car":
		var k: Node3D = game.car
		if k == null or game.mode != "drive":
			return []
		var l: Array = [["w_haz", "haz", "رباعي", k.haz], ["w_right", "right", "إشارة يمين", k.sig > 0], ["w_lamp", "lamp", "المصابيح", game.lamp_on], ["w_eng", "eng", "إيقاف المحرك" if not k.dead else "تشغيل المحرك", k.dead], ["w_lock", "unlock" if shut else "lock", "فتح" if shut else "قفل", shut], ["w_left", "left", "إشارة يسار", k.sig < 0]]
		if not k.model.get_meta("seats", []).is_empty():
			l.insert(3, ["w_seat", "seat", "المقاعد", false])
		var q: Dictionary = game.card()
		if float(q.get("e", 1.0)) < 0.12 or float(q.get("f", 1.0)) <= 0.0:
			l.insert(4, ["w_tow", "tow", "السطحة", false])
		return l
	var o: Array = [["w_friend", "user", "إضافة صديق", false]]
	if game.mode == "walk":
		o.append(["w_move", "smile", "الحركات", false])
	var song: bool = game.fm >= 0 or game.tunes.on
	if game.mode in ["drive", "pass"] or song and game.tunes.reach > 0.02:
		o.append(["w_radio", "radio", "الراديو", song])
	if game.mode == "drive":
		o.append(["w_car", "car", "السيارة", false])
	elif game.mode == "pass":
		o.append(["w_seat", "seat", "المقاعد", false])
	elif c != null and game.ride.reach():
		o.append(["w_lock", "unlock" if shut else "lock", "فتح السيارة" if shut else "قفل السيارة", shut])
		var q: Dictionary = c.get_meta("card")
		if float(q.get("e", 1.0)) < 0.12 or float(q.get("f", 1.0)) <= 0.0:
			o.append(["w_tow", "tow", "السطحة", false])
	return o


const WR := 172.0
const WI := 58.0


func wheel_at() -> Vector2:
	return Vector2(size.x * 0.60, size.y * 0.50)


# أي قطعة انضغطت
func _wheel_hit(p: Vector2) -> String:
	var d: Vector2 = p - wheel_at()
	if d.length() < WI:
		return "w_back" if wheel == "car" else "w_close"
	if d.length() > WR * 1.06:
		return "w_close"
	var l: Array = wheel_items()
	if l.is_empty():
		return "w_close"
	var a: float = fposmod(d.angle() + PI / 2.0, TAU)
	return l[int(a / (TAU / l.size())) % l.size()][0]


# السياقة بالشريط أو بالعصا: قيمة ناعمة من -1 لحد 1
var steer: float = 0.0
var steer_k: String = "btn":
	set(v):
		steer_k = v
		steer = 0.0
		queue_redraw()


func steer_at() -> Vector2:
	return _l(298, 552)


# الأشياء القريبة: [المفتاح، الأيقونة، الاسم]
var near: Array = []
var slots_on: bool = false:
	set(v):
		slots_on = v
		queue_redraw()
# دائرة النقاط: "" مسدودة، main الرئيسية، car السيارة
var wheel: String = "":
	set(v):
		wheel = v
		queue_redraw()
# راكب بسيارة غيري
var riding: bool = false:
	set(v):
		riding = v
		queue_redraw()
# شگد مضغوط على المربع: ضغطة طويلة تبدل الي بي
var slot_k: int = -1
var slot_t: float = 0.0
# سحب العصا لفوگ لحد القفل: يركض وحده
var lock_hot: bool = false


func lock_at() -> Vector2:
	return base() - Vector2(0, SR * 1.75)


func base() -> Vector2:
	return Vector2(175, size.y - 185)


func _input(e: InputEvent) -> void:
	if not visible or game == null or game.ui.busy():
		return
	var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
	if e is InputEventScreenTouch:
		var p: Vector2 = inv * e.position
		if e.pressed:
			var nt: Control = game.tale.note
			if nt != null and is_instance_valid(nt) and nt.is_visible_in_tree() and Rect2(nt.position, nt.size).has_point(p):
				return
			# الدردشة: اللمسة إلها، وإذا لمس برّه يسد الكيبورد
			var cb: Control = game.ui.cbox
			if cb != null and Rect2(cb.position, cb.size).has_point(p):
				return
			if cb != null and game.ui.cline.has_focus():
				game.ui.cline.release_focus()
			if wheel != "":
				var wk: String = _wheel_hit(p)
				var wd: Dictionary = spots()
				if wk != "w_close" or not ["gas", "brake", "left", "right", "hand"].any(func(z: String) -> bool: return wd.has(z) and p.distance_to(wd[z][0]) < wd[z][1] * 1.18):
					fingers[e.index] = [wk, p]
					hot[wk] = 1.0
					get_viewport().set_input_as_handled()
					game.snd.hit("click", 1.0)
					tap.emit(wk)
					queue_redraw()
					return
			for z in pills():
				if (z[1] as Rect2).grow(6.0).has_point(p):
					fingers[e.index] = ["n_" + str(z[0][0]), p]
					hot["n_" + str(z[0][0])] = 1.0
					get_viewport().set_input_as_handled()
					tap.emit("n_" + str(z[0][0]))
					queue_redraw()
					return
			var s: Dictionary = spots()
			for k in s:
				var sr: float = s[k][1]
				if p.distance_to(s[k][0]) < sr * 1.18 if not (k in SQ or k.length() == 2) else Rect2(s[k][0] - Vector2(sr, sr) * 1.12, Vector2(sr, sr) * 2.24).has_point(p):
					fingers[e.index] = [k, p]
					held[k] = true
					hot[k] = 1.0
					get_viewport().set_input_as_handled()
					if k.length() == 2:
						slot_k = int(k.right(1))
						slot_t = 0.0
					elif k in ["talk", "walkie"]:
						game.voice.press(k)
					else:
						tap.emit(k)
					queue_redraw()
					return
			if Rect2(mini.position, mini.size).has_point(p) and not room:
				get_viewport().set_input_as_handled()
				tap.emit("map")
				return
			if driving and (game.car == null or game.car.at_seat < 0) and steer_k != "btn" and (only.is_empty() or "right" in only) and p.distance_to(steer_at()) < 190.0 * big:
				fingers[e.index] = ["steer", p]
				steer = clampf((p.x - steer_at().x) / (100.0 * big), -1.0, 1.0)
			elif not driving and not riding and p.x < size.x * 0.42 and p.y > size.y * 0.35:
				run_lock = false
				fingers[e.index] = ["stick", base() if p.distance_to(base()) < 150.0 or int(game.S["set"].get("free", 1)) == 0 else p]
				_stick(p, fingers[e.index][1])
			else:
				fingers[e.index] = ["look", p]
		elif fingers.has(e.index):
			var k: String = fingers[e.index][0]
			fingers.erase(e.index)
			held.erase(k)
			if k == "steer":
				steer = 0.0
			if k in ["talk", "walkie"]:
				game.voice.release()
			if k.length() == 2 and slot_k >= 0:
				var sk: int = slot_k
				slot_k = -1
				game.slot(sk)
			if k == "stick":
				run_lock = lock_hot and not room
				lock_hot = false
				stick = Vector2(0, -1) if run_lock else Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var p: Vector2 = inv * e.position
		var f: Array = fingers[e.index]
		if f[0] == "stick":
			_stick(p, f[1])
		elif f[0] == "steer":
			steer = clampf((p.x - steer_at().x) / (100.0 * big), -1.0, 1.0)
		elif f[0] == "look":
			look += p - Vector2(f[1])
			f[1] = p
		elif f[0] == "hit" and game.me.gun_aim:
			# يرمي ويحرك التصويب بنفس الإصبع
			look += p - Vector2(f[1])
			f[1] = p
		elif driving and (f[0] == "left" or f[0] == "right"):
			var s: Dictionary = spots()
			var k2: String = "left" if p.x < (s["left"][0].x + s["right"][0].x) / 2.0 else "right"
			if k2 != f[0]:
				held.erase(f[0])
				held[k2] = true
				f[0] = k2
		queue_redraw()


func _stick(p: Vector2, b: Vector2) -> void:
	stick = ((p - b) / SR).limit_length(1.0)
	lock_hot = not room and p.y < b.y - SR * 1.38 and absf(p.x - b.x) < SR * 0.62


func clear() -> void:
	fingers = {}
	wheel = ""
	slot_k = -1
	if game != null and game.voice != null:
		game.voice.release()
	held = {}
	lock_hot = false
	run_lock = false
	stick = Vector2.ZERO
	steer = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if not visible:
		return
	var live: bool = false
	if slot_k >= 0:
		slot_t += dt
		if slot_t > 0.55:
			var sk: int = slot_k
			slot_k = -1
			game.slot(sk, true)
	for k in hot.keys():
		if not held.has(k):
			hot[k] = float(hot[k]) - dt * 3.5
			live = true
			if hot[k] <= 0.0:
				hot.erase(k)
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 1.5)
		live = true
	clock_t -= dt
	if live or clock_t <= 0.0 or point != "" or driving and game.car != null and (game.car.sig != 0 or game.car.haz):
		clock_t = 0.5
		queue_redraw()
	mini.visible = not room
	if game.ready_ok and game.mode != "menu":
		var p: Vector3 = game.here()
		var f := Vector2(sin(game.cy), cos(game.cy))
		var m: Array = game.world.J["map"]
		mini.material.set_shader_parameter("pos", Vector2((p.x - float(m[0])) / float(m[2]), (p.z - float(m[1])) / float(m[2])))
		mini.material.set_shader_parameter("f", f)
		mini.material.set_shader_parameter("zoom", _zoom() / float(m[2]))
		_marks(p, f)
		_pin_step()
	else:
		pin.visible = false


func _zoom() -> float:
	return 135.0 if driving else 85.0


func _ring(c: Vector2, r: float, k: String, lit: bool = false) -> void:
	var on: float = clampf(float(hot.get(k, 0.0)), 0.0, 1.0)
	draw_circle(c, r, Color(0.04, 0.05, 0.07, 0.30))
	if lit:
		draw_circle(c, r, Color(GOLD, 0.24))
	if on > 0.0:
		draw_circle(c, r, Color(GOLD, 0.42 * on))
	# إطار رفيع، ألمع من فوگ
	var rim: Color = Color(1, 1, 1, 0.26).lerp(GOLD, maxf(on, 0.8 if lit else 0.0))
	draw_arc(c, r, 0, TAU, 56, rim, 2.0, true)
	draw_arc(c, r, -PI * 0.86, -PI * 0.14, 28, Color(rim, minf(1.0, rim.a + 0.22)), 2.0, true)


# زر مربع صغير
func _box(c: Vector2, r: float, k: String, lit: bool = false) -> void:
	var on: float = clampf(float(hot.get(k, 0.0)), 0.0, 1.0)
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(10)
	s.bg_color = Color(0.05, 0.065, 0.09, 0.50).lerp(Color(GOLD, 0.45), maxf(on, 0.45 if lit else 0.0))
	s.border_color = Color(1, 1, 1, 0.26).lerp(GOLD, maxf(on, 0.9 if lit else 0.0))
	s.set_border_width_all(2)
	s.anti_aliasing_size = 1.2
	draw_style_box(s, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0))


# دواسة مرسومة: معدن وبيها أضلاع، وتنزل من تندعس
func _pedal(c: Vector2, r: float, k: String) -> void:
	var on: float = clampf(float(hot.get(k, 0.0)), 0.0, 1.0)
	var z := Vector2(r * 1.06, r * 2.10) if k == "gas" else Vector2(r * 1.74, r * 1.42)
	z.y *= 1.0 - 0.07 * on
	var o := Rect2(c - z / 2.0 + Vector2(0, r * 0.07 * on), z)
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(int(r * 0.26))
	s.bg_color = Color(0.05, 0.06, 0.08, 0.46).lerp(Color(GOLD, 0.40), on)
	s.border_color = Color(1, 1, 1, 0.42).lerp(GOLD, on)
	s.set_border_width_all(3)
	s.anti_aliasing_size = 1.4
	draw_style_box(s, o)
	var n: int = 6 if k == "gas" else 3
	var g := StyleBoxFlat.new()
	g.set_corner_radius_all(int(r * 0.07))
	g.bg_color = Color(1, 1, 1, 0.36).lerp(Color(1, 1, 1, 0.75), on)
	var step: float = z.y / float(n + 1)
	for i in n:
		draw_style_box(g, Rect2(o.position + Vector2(z.x * 0.16, step * float(i + 1) - r * 0.055), Vector2(z.x * 0.68, r * 0.11)))


func word(on: CanvasItem, c: Vector2, t: String, s: int, col: Color = Color(1, 1, 1, 0.95), al: int = 0) -> void:
	var z: Vector2 = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s)
	var x: float = -z.x / 2.0 if al == 0 else (0.0 if al < 0 else -z.x)
	on.draw_string_outline(font, c + Vector2(x, s * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 5, Color(0, 0, 0, 0.45))
	on.draw_string(font, c + Vector2(x, s * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw() -> void:
	if game == null or not game.ready_ok:
		return
	if flash > 0.0:
		for i in 6:
			draw_rect(Rect2(Vector2(i, i) * 14.0, size - Vector2(i, i) * 28.0), Color(0.8, 0.05, 0.05, flash * 0.10), false, 28.0)
	if game.guns.sc:
		_lens()
	var s: Dictionary = spots()
	for k in s:
		var c: Vector2 = s[k][0]
		var r: float = s[k][1]
		if k == "gas" or k == "brake":
			_pedal(c, r, k)
			continue
		if k.length() == 2:
			_slot(c, r, int(k.right(1)))
			continue
		var lit: bool = (k == "lamp" and game.lamp_on) or (k == "radio" and (game.fm >= 0 or game.tunes.on)) or (k == "hand" and held.has(k)) or (k == "slots" and slots_on) or (k == "dots" and wheel != "") or (k in ["talk", "walkie"] and game.voice.on == k)
		if k in SQ:
			_box(c, r, k, lit)
		else:
			_ring(c, r, k, lit)
		var nm: String = {"act": "smile", "jump": "jump2", "view": "cam", "exit": "exit" if game.mode == "boat" else "door2", "ride": "climb" if can_climb else ("boat" if can_boat else "door2"), "dots": "close" if wheel != "" else "dots2"}.get(k, k)
		if k == "hit":
			nm = "stone" if game.held_k == "stone" else ("bullet" if game.Gun.G.has(game.held_k) else "hit2")
		var me_on: bool = k in ["talk", "walkie"] and game.voice.on == k
		icon(self, nm, c, r * (1.34 if k in SQ else (1.0 if k == "hit" and nm == "hit2" else 1.22)), Color("ffe27a") if me_on else Color(1, 1, 1, 0.92))
		# أحچي هسه: سماعة صفرة فوگ الزر
		if me_on:
			icon(self, "spk", c - Vector2(0, r + 21.0 * big), 32.0 * big, Color("ffd400"))
		if k == "update" and game.live.has():
			draw_circle(c + Vector2(20, -19), 7, Color("2fbf71"))
		if k == "chat" and game.net != null:
			var u: int = game.net.fresh_n
			var l: int = game.net.others.size()
			if u > 0:
				draw_circle(c + Vector2(21, -19), 10, Color("e5484d"))
				word(self, c + Vector2(21, -19), str(u), 15)
			elif l > 0:
				draw_circle(c + Vector2(21, -19), 10, Color("2fbf71"))
				word(self, c + Vector2(21, -19), str(l + 1), 15)
		if k == "task":
			var n: int = game.ui.gifts()
			if n > 0:
				draw_circle(c + Vector2(21, -19), 10, Color("2fbf71"))
				word(self, c + Vector2(21, -19), str(n), 15)
	if timer != "":
		var tr := Rect2(size.x / 2.0 - 90, 84, 180, 44)
		_pill(tr, Color(0.05, 0.065, 0.09, 0.78))
		word(self, tr.get_center(), timer, 26, GOLD)
	for z in pills():
		_pill_btn(z[0], z[1])
	if game.voice != null and not game.voice.talk.is_empty():
		var vt: String = "يحچي: " + game.voice.names()
		var vw: float = font.get_string_size(vt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 56.0
		var vr := Rect2(size.x - 26.0 - vw, 136, vw, 38)
		_pill(vr, Color(0.05, 0.065, 0.09, 0.7))
		icon(self, "talk", Vector2(vr.end.x - 20, 155), 24, Color("4be08a"))
		word(self, Vector2(vr.position.x + (vw - 30) / 2.0, 155), vt, 18)
	_card()
	# نقطة التأشير: بس من تكون الحجارة بإيده
	if not driving and not room and game.Gun.G.has(game.held_k) and game.mode == "walk":
		_cross()
	elif not driving and not room and game.held_k != "" and game.mode == "walk":
		var o: Vector2 = size / 2.0
		draw_arc(o, 11, 0, TAU, 28, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(o, 11, 0, TAU, 28, Color(1, 1, 1, 0.85), 2.0, true)
		draw_circle(o, 3.0, GOLD)
	if riding:
		pass
	elif not driving:
		var b: Vector2 = base()
		for f in fingers.values():
			if f[0] == "stick":
				b = f[1]
		draw_circle(b, SR, Color(0.04, 0.05, 0.07, 0.26))
		draw_arc(b, SR, 0, TAU, 64, GOLD if stick.length() > 0.70 or run_lock else Color(1, 1, 1, 0.32), 2.5, true)
		draw_arc(b, SR * 0.54, 0, TAU, 40, Color(1, 1, 1, 0.14), 1.5, true)
		draw_circle(b + stick * SR, 36, Color(1, 1, 1, 0.42))
		icon(self, "run" if stick.length() > 0.70 or run_lock else "walk", b + stick * SR, 38, Color(0.05, 0.06, 0.08, 0.8))
		if not room and (stick.length() > 0.55 or run_lock):
			var la: Vector2 = b - Vector2(0, SR * 1.75)
			draw_line(b - Vector2(0, SR * 1.06), la + Vector2(0, 26), Color(1, 1, 1, 0.30), 2.0, true)
			draw_circle(la, 25, Color(GOLD, 0.85) if lock_hot or run_lock else Color(0.04, 0.05, 0.07, 0.42))
			draw_arc(la, 25, 0, TAU, 32, GOLD if lock_hot or run_lock else Color(1, 1, 1, 0.4), 2.0, true)
			icon(self, "lock", la, 28, Color(0.05, 0.06, 0.08) if lock_hot or run_lock else Color.WHITE)
	else:
		if steer_k != "btn" and (only.is_empty() or "right" in only):
			var o: Vector2 = steer_at()
			var x := Vector2(steer * 100.0 * big, 0)
			if steer_k == "bar":
				var s2 := StyleBoxFlat.new()
				s2.set_corner_radius_all(int(44 * big))
				s2.bg_color = Color(0.04, 0.05, 0.07, 0.40)
				s2.border_color = Color(1, 1, 1, 0.34)
				s2.set_border_width_all(2)
				draw_style_box(s2, Rect2(o - Vector2(144, 44) * big, Vector2(288, 88) * big))
				icon(self, "left", o - Vector2(112, 0) * big, 34, Color(1, 1, 1, 0.6))
				icon(self, "right", o + Vector2(112, 0) * big, 34, Color(1, 1, 1, 0.6))
			else:
				draw_circle(o, 100.0 * big, Color(0.04, 0.05, 0.07, 0.30))
				draw_arc(o, 100.0 * big, 0, TAU, 64, Color(1, 1, 1, 0.34), 2.5, true)
				x = Vector2(steer * 62.0 * big, 0)
			draw_circle(o + x, 36.0 * big, Color(1, 1, 1, 0.55) if absf(steer) < 0.02 else GOLD)
		_dash()
	if wheel != "":
		_draw_wheel()
	if point != "":
		var c: Vector2 = steer_at() if point in ["left", "right"] and steer_k != "btn" else (s[point][0] if s.has(point) else Vector2(-99, -99))
		var r: float = 110.0 * big if point in ["left", "right"] and steer_k != "btn" else (s[point][1] * (1.35 if point in ["gas", "brake"] else 1.1) if s.has(point) else 0.0)
		if r > 0.0:
			var q: float = fposmod(Time.get_ticks_msec() / 900.0, 1.0)
			draw_arc(c, r + 26.0 * q, 0, TAU, 56, Color(GOLD, 1.0 - q), 5.0, true)
			draw_arc(c, r + 4.0, 0, TAU, 56, GOLD, 3.0, true)
			icon(self, "arrow", c - Vector2(0, r + 46.0 + 12.0 * sin(q * TAU)), 58, GOLD)
	if info != "":
		draw_string(font, Vector2(24, size.y - 14), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.8))


# عدسة السكوب: سواد برّه الدائرة، وخطوط دقيقة ونقطة حمرا بالنص
func _lens() -> void:
	var o: Vector2 = size / 2.0
	var r: float = size.y * 0.46
	var w: float = size.length()
	draw_arc(o, r + w / 2.0, 0, TAU, 128, Color(0.008, 0.009, 0.011), w)
	for i in 7:
		draw_arc(o, r - 3.0 - i * 5.0, 0, TAU, 128, Color(0, 0, 0, 0.62 - i * 0.085), 5.5, true)
	draw_arc(o, r + 2.0, 0, TAU, 128, Color(0.16, 0.17, 0.19), 3.0, true)
	var k := Color(0.02, 0.02, 0.02, 0.9)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(o + d * 9.0, o + d * r * 0.52, k, 1.6, true)
		draw_line(o + d * r * 0.52, o + d * r, k, 5.0, true)
		for i in range(1, 5):
			var p: Vector2 = o + d * r * 0.104 * i
			var q: Vector2 = d.orthogonal() * (7.0 if i % 2 == 0 else 4.5)
			draw_line(p - q, p + q, k, 1.5, true)
	draw_circle(o, 3.2, Color("ff3b30"))


# إشارة التصويب: تتوسع ويه الرمي والحركة، والعتاد يم زر الرمي
func _cross() -> void:
	var o: Vector2 = size / 2.0
	var g: Node3D = game.guns
	var w: float = game.me.aim_w
	if g.sc:
		pass
	elif w > 0.05:
		var r: float = (7.0 if g.aim_on else 12.0) + g.bloom * 20.0 + 6.0 * smoothstep(0.5, 3.0, game.me.vel)
		var c := Color(1, 1, 1, 0.92 * w)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(o + d * r, o + d * (r + 9.0), Color(0, 0, 0, 0.45 * w), 4.5, true)
			draw_line(o + d * r, o + d * (r + 9.0), c, 2.2, true)
		draw_circle(o, 2.0, c)
	else:
		draw_circle(o, 2.4, Color(1, 1, 1, 0.55))
	if g.mark_t > 0.0:
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(o + d * 7.0, o + d * 15.0, Color(1.0, 0.35, 0.30, g.mark_t / 0.18), 3.0, true)
	var q: Dictionary = g.mine(game.held_k)
	var p: Vector2 = _r(996, 542)
	word(self, p, "%d / %d" % [int(q.get("n", 0)), int(game.S["ammo"].get(game.held_k, 0))], 24, Color("ff7b6b") if int(q.get("n", 0)) <= 5 else Color.WHITE, 3)


# عداد المهمة فوگ نص الشاشة
var timer: String = ""


# مربع اختصار: الغرض وعدده
func _slot(c: Vector2, r: float, i: int) -> void:
	var k: String = str(game.S["sl"][i])
	var on: bool = k != "" and k == game.held_k
	_box(c, r, "s%d" % i, on)
	if k == "":
		draw_line(c - Vector2(9, 0), c + Vector2(9, 0), Color(1, 1, 1, 0.65), 2.5, true)
		draw_line(c - Vector2(0, 9), c + Vector2(0, 9), Color(1, 1, 1, 0.65), 2.5, true)
		return
	if k == "stone":
		icon(self, "stone", c, r * 1.15)
		return
	if game.Gun.G.has(k):
		icon(self, k, c, r * 1.55)
		return
	var n: int = int(game.S["bag"].get(k, 0))
	icon(self, game.Data.ITEMS[k][1], c - Vector2(0, 3), r * 1.15, {"can": Color("ff7b6b"), "tools": Color("ffc93c"), "band": Color("6fe0a0"), "pill": Color("6fe0a0"), "water": Color("7cc8f5")}.get(k, Color.WHITE) * Color(1, 1, 1, 1.0 if n > 0 else 0.35))
	word(self, c + Vector2(r - 6, r - 11), str(n), 15, Color.WHITE, 1)


func _pill_btn(q: Array, r: Rect2) -> void:
	var on: float = clampf(float(hot.get("n_" + str(q[0]), 0.0)), 0.0, 1.0)
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(13)
	s.bg_color = Color(0.05, 0.065, 0.09, 0.66).lerp(Color(GOLD, 0.5), on)
	s.border_color = Color(1, 1, 1, 0.36).lerp(GOLD, on)
	s.set_border_width_all(2)
	s.anti_aliasing_size = 1.2
	draw_style_box(s, r)
	var y: float = r.get_center().y
	icon(self, str(q[1]), Vector2(r.position.x + 28, y), 31)
	word(self, Vector2(r.end.x - 16, y), str(q[2]), 20, Color.WHITE, 1)


func _draw_wheel() -> void:
	var c: Vector2 = wheel_at()
	var l: Array = wheel_items()
	draw_circle(c, WR, Color(0.05, 0.065, 0.09, 0.74))
	draw_arc(c, WR, 0, TAU, 72, Color(1, 1, 1, 0.35), 2.0, true)
	var n: int = l.size()
	for i in n:
		var a0: float = -PI / 2.0 + TAU * i / n
		var a: float = a0 + PI / n
		var on: float = maxf(clampf(float(hot.get(l[i][0], 0.0)), 0.0, 1.0) * 0.5, 0.26 if l[i][3] else 0.0)
		if on > 0.0:
			var p := PackedVector2Array()
			for k in 17:
				p.append(c + Vector2.from_angle(a0 + TAU / n * k / 16.0) * (WR - 2.0))
			for k in 17:
				p.append(c + Vector2.from_angle(a0 + TAU / n * (16 - k) / 16.0) * WI)
			draw_colored_polygon(p, Color(GOLD, on))
		if n > 1:
			draw_line(c + Vector2.from_angle(a0) * WI, c + Vector2.from_angle(a0) * WR, Color(1, 1, 1, 0.24), 2.0, true)
		var o: Vector2 = c + Vector2.from_angle(a) * (WI + WR) * 0.53
		icon(self, l[i][1], o - Vector2(0, 10), 42 if n < 6 else 36, GOLD if l[i][3] else Color.WHITE)
		word(self, o + Vector2(0, 21), l[i][2], 16 if n < 6 else 14)
	draw_circle(c, WI, Color("3a4450"))
	draw_arc(c, WI, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
	icon(self, "back" if wheel == "car" else "close", c - Vector2(0, 9), 30)
	word(self, c + Vector2(0, 19), "رجوع" if wheel == "car" else "إغلاق", 15)


# بطاقة اللاعب جوّه الخريطة: المستوى والدم. والفلوس والساعة فوگ على اليمين
func _card() -> void:
	var S: Dictionary = game.S
	var y: float = 171.0 if not room else 36.0
	var c := Vector2(32, y)
	icon(self, "heart", Vector2(66, y), 19, Color("ff5a5a"))
	var hp: float = float(S["hp"]) / 100.0
	draw_rect(Rect2(80, y - 5, 134, 10), Color(0, 0, 0, 0.50))
	draw_rect(Rect2(80, y - 5, 134 * hp, 10), Color("ff5a5a") if hp > 0.3 else Color("ffb020"))
	word(self, Vector2(220, y), "%d%%" % int(S["hp"]), 15, Color.WHITE, -1)
	draw_circle(c, 20, Color(0.05, 0.065, 0.09, 0.88))
	draw_arc(c, 20, 0, TAU, 40, Color(1, 1, 1, 0.22), 3.5, true)
	draw_arc(c, 20, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(S["xp"]) / float(game.need_xp()), 0.0, 1.0), 40, GOLD, 3.5, true)
	word(self, c, str(int(S["lvl"])), 18)
	var x: float = size.x - 80.0 if not room else size.x - 26.0
	icon(self, "cash", Vector2(x - 12, 84), 23, Color("7ee2a0"))
	word(self, Vector2(x - 30, 84), game.Data.full(int(S["money"]), int(S.get("cent", 0))), 21, Color.WHITE, 1)
	var gt: Texture2D = game.ui.Pages.tex("gem")
	if gt != null:
		draw_texture_rect(gt, Rect2(x - 25, 98, 26, 26), false)
		word(self, Vector2(x - 30, 111), str(int(S["gem"])), 17, Color("ffd45e"), 1)
	var h: float = game.world.hour
	word(self, Vector2(x - 84, 111), "%02d:%02d" % [int(h), int(fposmod(h, 1.0) * 60.0)], 16, Color(1, 1, 1, 0.92), 1)
	icon(self, "moon" if game.world.night > 0.5 else ("rain" if game.weather == "rain" else ("cloud" if game.weather == "cloud" else "sun")), Vector2(x - 142, 111), 19, Color(1, 1, 1, 0.92))
	# الهدف جوّه الخريطة
	var g: Dictionary = game.nav.goal
	if not g.is_empty() and not room:
		var t: String = "%s  %s" % [g["n"], game.nav.far_text(game.nav.total)]
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 54.0
		var r := Rect2(26, 204, w, 38)
		_pill(r, Color(0.05, 0.065, 0.09, 0.6))
		icon(self, str(g["i"]), Vector2(r.end.x - 21, 223), 22, GOLD)
		word(self, Vector2(r.position.x + (w - 30) / 2.0, 223), t, 17)


func _pill(r: Rect2, c: Color) -> void:
	var h: float = r.size.y / 2.0
	draw_circle(r.position + Vector2(h, h), h, c)
	draw_circle(r.end - Vector2(h, h), h, c)
	draw_rect(Rect2(r.position + Vector2(h, 0), r.size - Vector2(h * 2.0, 0)), c)


# العداد: سطر واحد صغير. السرعة بالنص، والبانزين والتصليح على جوانبها، والإشارات
func _dash() -> void:
	var boat: bool = game.mode == "boat"
	var c := Vector2(size.x / 2.0, size.y - 36)
	var top: float = 60.0 if boat else 260.0
	var ml: bool = int(game.S["set"].get("mph", 0)) == 1
	var t: String = str(int(speed * 0.621)) if ml else str(speed)
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	word(self, c + Vector2(-8, 0), t, 38)
	word(self, c + Vector2(w / 2.0 - 2, 7), "ميل/س" if ml else "كم/س", 14, Color(1, 1, 1, 0.8), -1)
	var k: float = clampf(speed / top, 0.0, 1.0)
	for i in 20:
		var on: bool = float(i) / 20.0 < k
		draw_rect(Rect2(c + Vector2(-60 + i * 6, 22), Vector2(4, 7)), (Color("7ee2a0").lerp(Color("ff4d3d"), smoothstep(0.55, 1.0, i / 19.0))) if on else Color(1, 1, 1, 0.30))
	var q: Dictionary = game.card()
	if q.is_empty() or boat:
		return
	for i in 2:
		var v: float = clampf(float(q["f"] if i == 0 else q["e"]), 0.0, 1.0)
		var o: Vector2 = c + Vector2(-102.0 if i == 0 else 102.0, 4)
		var col: Color = Color("7ee2a0") if v > 0.35 else (GOLD if v > 0.14 else Color("ff5a5a"))
		draw_circle(o, 21, Color(0.05, 0.065, 0.09, 0.62))
		draw_arc(o, 18, 0, TAU, 40, Color(1, 1, 1, 0.18), 3.5, true)
		if v > 0.01:
			draw_arc(o, 18, -PI / 2.0, -PI / 2.0 + TAU * v, 40, col, 3.5, true)
		icon(self, "fuel" if i == 0 else "fix", o, 20, Color.WHITE if v > 0.14 else col)
	var z: Node3D = game.car
	if z != null and (z.sig != 0 or z.haz):
		for d in [-1, 1]:
			if z.haz or z.sig == d:
				icon(self, "left" if d < 0 else "right", c + Vector2(66.0 * d, 2), 26, Color("4be08a") if z.blink else Color(1, 1, 1, 0.25))


# رموز الخريطة الصغيرة: مواقعها تنرسل للشيدر. الوحدة نص قطر الخريطة
var mkn: int = 0
var sgn: int = 0


# الرمز البعيد يبقى على حافة الخريطة
func _in(v: Vector2) -> Vector2:
	var k: float = maxf(absf(v.x) / (MW - 0.12), absf(v.y) / 0.88)
	return v / k if k > 1.0 else v


func _marks(p: Vector3, f: Vector2) -> void:
	if room:
		return
	var r := Vector2(-f.y, f.x)
	var k: float = 1.0 / _zoom()
	var at := func(x: float, z: float) -> Vector2:
		var d := Vector2(x - p.x, z - p.z)
		return Vector2(d.dot(r), -d.dot(f)) * k
	var sg := PackedVector4Array()
	var pa: PackedVector3Array = game.nav.path
	if pa.size() > 1:
		var a: Vector2 = at.call(pa[0].x, pa[0].z)
		for i in range(1, pa.size()):
			var b: Vector2 = at.call(pa[i].x, pa[i].z)
			if a.distance_to(b) < 0.05 and i < pa.size() - 1:
				continue
			if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() < 1.9 and sg.size() < 40:
				sg.append(Vector4(a.x, a.y, b.x, b.y))
			a = b
	var mk := PackedVector4Array()
	var mc := PackedVector4Array()
	var put := func(v: Vector2, z: float, i: String, c: Color, dark: float) -> void:
		if mk.size() < 24:
			mk.append(Vector4(v.x, v.y, z, float(ic.get(i, 0))))
			mc.append(Vector4(c.r, c.g, c.b, dark))
	for s in game.world.J["spot"]:
		var v: Vector2 = at.call(float(s["p"][0]), float(s["p"][1]))
		if absf(v.x) < MW - 0.12 and absf(v.y) < 0.88 and mk.size() < 18:
			var d: Array = game.Data.SHOPS[s["k"]]
			put.call(v, 0.115, str(d[1]), Color(str(d[2])), 0.0)
	for c in game.fleet:
		if c != game.car or game.mode == "walk":
			put.call(_in(at.call(c.global_position.x, c.global_position.z)), 0.10, "car", Color("2fbf71"), 0.0)
	for w in game.net.spots() if game.net != null else []:
		put.call(_in(at.call(w.x, w.z)), 0.085, "user", Color("e056fd"), 0.0)
	if not game.nav.goal.is_empty():
		var g: Vector3 = game.nav.goal["p"]
		put.call(_in(at.call(g.x, g.z)), 0.115, "flag", GOLD, 1.0)
	mkn = mk.size()
	sgn = sg.size()
	mk.resize(24)
	mc.resize(24)
	sg.resize(40)
	var m: ShaderMaterial = mini.material
	m.set_shader_parameter("mn", mkn)
	m.set_shader_parameter("mk", mk)
	m.set_shader_parameter("mc", mc)
	m.set_shader_parameter("sn", sgn)
	m.set_shader_parameter("seg", sg)
	m.set_shader_parameter("turn", angle_difference(game.cy, game.facing()))
	m.set_shader_parameter("nn", (at.call(p.x, p.z - 100.0) as Vector2).normalized())


# مكان ثابت من اليسار حتى لو لغة الجهاز عربية
static func _at(c: Control, r: Rect2) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y
