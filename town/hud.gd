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
const MR := 86.0
const MO := 12.0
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
uniform float rim = 1.14;
uniform float turn = 0.0;
uniform vec2 nn = vec2(0.0, -1.0);
uniform int sn = 0;
uniform vec4 seg[40];
uniform int mn = 0;
uniform vec4 mk[24];
uniform vec4 mc[24];
float ln(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.00001), 0.0, 1.0)); }
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * rim;
	float l = length(p);
	float e = 0.010;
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
	vec2 n = nn;
	vec2 q = p - n * 1.0;
	k = smoothstep(0.115 + e, 0.115 - e, length(q));
	c = mix(c, vec3(0.08, 0.09, 0.11), k);
	al = max(al, k);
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
	m.set_shader_parameter("rim", (MR + MO) / MR)
	mini.size = Vector2(MR + MO, MR + MO) * 2.0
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
	b.position = Vector2(-28, -28)
	b.size = Vector2(56, 56)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(b)
	pin_i = TextureRect.new()
	var a := AtlasTexture.new()
	a.atlas = icons
	pin_i.texture = a
	pin_i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pin_i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pin.layout_direction = Control.LAYOUT_DIRECTION_LTR
	pin_i.position = Vector2(-18, -18)
	pin_i.size = Vector2(36, 36)
	pin_i.modulate = GOLD
	pin_i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(pin_i)
	pin_t = Label.new()
	pin_t.add_theme_font_override("font", font)
	pin_t.add_theme_font_size_override("font_size", 19)
	pin_t.add_theme_constant_override("outline_size", 7)
	pin_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	pin_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pin_t.position = Vector2(-70, 28)
	pin_t.size = Vector2(140, 28)
	pin_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.add_child(pin_t)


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
	mini.position = Vector2(26 - MO, 22 - MO)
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


func _spots() -> Dictionary:
	var w: float = size.x
	var h: float = size.y
	var b: float = big
	var d: Dictionary = {}
	if not room:
		d = {"menu": [Vector2(w - 54, 50), 31.0], "map": [Vector2(w - 130, 50), 31.0], "bag": [Vector2(w - 206, 50), 31.0], "task": [Vector2(w - 282, 50), 31.0], "bug": [Vector2(w - 358, 50), 31.0], "update": [Vector2(w - 434, 50), 31.0], "chat": [Vector2(w - 510, 50), 31.0]}
	else:
		d = {"menu": [Vector2(w - 54, 50), 31.0], "bag": [Vector2(w - 130, 50), 31.0], "bug": [Vector2(w - 206, 50), 31.0], "update": [Vector2(w - 282, 50), 31.0], "chat": [Vector2(w - 358, 50), 31.0]}
	if driving:
		if steer_k == "btn":
			d["left"] = [Vector2(64 + 58 * b, h - 60 - 62 * b), 60.0 * b]
			d["right"] = [Vector2(64 + 206 * b, h - 60 - 62 * b), 60.0 * b]
		d["gas"] = [Vector2(w - 44 - 58 * b, h - 44 - 92 * b), 74.0 * b]
		d["brake"] = [Vector2(w - 44 - 212 * b, h - 44 - 62 * b), 68.0 * b]
		d["exit"] = [Vector2(w - 44 - 44 * b, h - 60 - 264 * b), 38.0 * b]
		d["view"] = [Vector2(w - 44 - 146 * b, h - 60 - 264 * b), 34.0 * b]
		if game.mode != "boat":
			d["hand"] = [Vector2(w - 44 - 244 * b, h - 60 - 206 * b), 40.0 * b]
			d["horn"] = [Vector2(64 + 30 * b, h - 60 - 206 * b), 36.0 * b]
			d["lamp"] = [Vector2(64 + 120 * b, h - 60 - 206 * b), 36.0 * b]
			d["radio"] = [Vector2(64 + 210 * b, h - 60 - 206 * b), 36.0 * b]
			if game.car != null and absf(game.car.v) < 1.0 and game.car.global_transform.basis.y.y < 0.6:
				d["flip"] = [Vector2(w / 2.0, h * 0.42), 44.0]
		return d
	if room:
		d["door"] = [Vector2(w - 44 - 58 * b, h - 60 - 62 * b), 56.0 * b]
		d["act"] = [Vector2(w - 44 - 190 * b, h - 60 - 38 * b), 42.0 * b]
		d["bed"] = [Vector2(w - 44 - 60 * b, h - 60 - 190 * b), 42.0 * b]
		return d
	d["jump"] = [Vector2(w - 44 - 62 * b, h - 60 - 62 * b), 60.0 * b]
	d["hit"] = [Vector2(w - 44 - 198 * b, h - 60 - 38 * b), 46.0 * b]
	d["pick"] = [Vector2(w - 44 - 290 * b, h - 60 - 98 * b), 30.0 * b]
	if pick_on:
		d["h_"] = [Vector2(w - 44 - 306 * b, h - 60 - 206 * b), 42.0 * b]
		d["h_stone"] = [Vector2(w - 44 - 408 * b, h - 60 - 206 * b), 42.0 * b]
		d["jump"] = [Vector2(w - 44 - 62 * b, h - 60 - 62 * b), 60.0 * b]
		return d
	d["act"] = [Vector2(w - 44 - 212 * b, h - 60 - 148 * b), 40.0 * b]
	d["view"] = [Vector2(w - 44 - 122 * b, h - 60 - 196 * b), 34.0 * b]
	if can_ride or can_boat or can_climb:
		d["ride"] = [Vector2(w - 44 - 40 * b, h - 60 - 232 * b), 48.0 * b]
	# أزرار تطلع بس من تكون يم الشي: گعدة، شرب ماي، سلام
	for i in near.size():
		d["n_" + str(near[i][0])] = [Vector2(w - 44 - (366 + 108 * (i / 2)) * b, h - 60 - (44 + 106 * (i % 2)) * b), 42.0 * b]
	return d


# السياقة بالشريط أو بالعصا: قيمة ناعمة من -1 لحد 1
var steer: float = 0.0
var steer_k: String = "btn":
	set(v):
		steer_k = v
		steer = 0.0
		queue_redraw()


func steer_at() -> Vector2:
	return Vector2(64 + 140 * big, size.y - 60 - 70 * big)


# الأشياء القريبة: [المفتاح، الأيقونة، الاسم]
var near: Array = []
# قائمة الرمي مفتوحة
var pick_on: bool = false:
	set(v):
		pick_on = v
		queue_redraw()
# سحب العصا لفوگ لحد القفل: يركض وحده
var lock_hot: bool = false


func lock_at() -> Vector2:
	return base() - Vector2(0, SR * 1.75)


func base() -> Vector2:
	return Vector2(76 + SR, size.y - 76 - SR)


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
			var s: Dictionary = spots()
			for k in s:
				if p.distance_to(s[k][0]) < s[k][1] * 1.18:
					fingers[e.index] = [k, p]
					held[k] = true
					hot[k] = 1.0
					get_viewport().set_input_as_handled()
					tap.emit(k)
					queue_redraw()
					return
			if p.distance_to(mini.position + Vector2(MR + MO, MR + MO)) < MR and not room:
				get_viewport().set_input_as_handled()
				tap.emit("map")
				return
			if driving and steer_k != "btn" and (only.is_empty() or "right" in only) and p.distance_to(steer_at()) < 190.0 * big:
				fingers[e.index] = ["steer", p]
				steer = clampf((p.x - steer_at().x) / (100.0 * big), -1.0, 1.0)
			elif not driving and p.x < size.x * 0.42 and p.y > size.y * 0.35:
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
	if live or clock_t <= 0.0 or point != "":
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
	draw_circle(c, r, Color(0.04, 0.05, 0.07, 0.38))
	if lit:
		draw_circle(c, r, Color(GOLD, 0.24))
	if on > 0.0:
		draw_circle(c, r, Color(GOLD, 0.42 * on))
	draw_arc(c, r, 0, TAU, 56, Color(1, 1, 1, 0.34).lerp(GOLD, maxf(on, 0.8 if lit else 0.0)), 2.0, true)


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
	var s: Dictionary = spots()
	for k in s:
		var c: Vector2 = s[k][0]
		var r: float = s[k][1]
		if k == "gas" or k == "brake":
			_pedal(c, r, k)
			continue
		_ring(c, r, k, (k == "lamp" and game.lamp_on) or (k == "radio" and game.fm >= 0) or (k == "hand" and held.has(k)))
		var nm: String = {"act": "dance", "task": "task", "view": "cam", "ride": "climb" if can_climb else ("boat" if can_boat else "car")}.get(k, k)
		if k == "hit":
			nm = "stone" if game.held_k == "stone" else "fist"
		elif k == "pick":
			nm = "swap"
			word(self, c + Vector2(0, r + 13), "الرمي", 15)
		elif k == "h_" or k == "h_stone":
			nm = "fist" if k == "h_" else "stone"
			word(self, c + Vector2(0, r + 15), "إيد فارغة" if k == "h_" else "حجارة", 17)
			if (k == "h_") == (game.held_k == ""):
				draw_arc(c, r + 4, 0, TAU, 48, GOLD, 3.0, true)
		elif k.begins_with("n_"):
			for q in near:
				if "n_" + str(q[0]) == k:
					nm = q[1]
					word(self, c + Vector2(0, r + 15), q[2], 17)
		icon(self, nm, c, r * 1.22)
		if k == "update" and game.live.has():
			draw_circle(c + Vector2(20, -20), 9, Color("2fbf71"))
		if k == "chat" and game.net != null:
			var u: int = game.net.fresh_n
			var l: int = game.net.others.size()
			if u > 0:
				draw_circle(c + Vector2(20, -20), 11, Color("e5484d"))
				word(self, c + Vector2(20, -20), str(u), 15)
			elif l > 0:
				draw_circle(c + Vector2(20, -20), 11, Color("2fbf71"))
				word(self, c + Vector2(20, -20), str(l + 1), 15)
		if k == "task":
			var n: int = game.ui.gifts()
			if n > 0:
				draw_circle(c + Vector2(20, -20), 11, Color("2fbf71"))
				word(self, c + Vector2(20, -20), str(n), 15)
	if pick_on and s.has("h_"):
		word(self, (s["h_"][0] + s["h_stone"][0]) / 2.0 - Vector2(0, 66 * big), "الرمي", 21, GOLD)
	_card()
	# نقطة التأشير: بس من تكون الحجارة بإيده
	if not driving and not room and game.held_k != "" and game.mode == "walk":
		var o: Vector2 = size / 2.0
		draw_arc(o, 11, 0, TAU, 28, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(o, 11, 0, TAU, 28, Color(1, 1, 1, 0.85), 2.0, true)
		draw_circle(o, 3.0, GOLD)
	if not driving:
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


# بطاقة اللاعب يم الخريطة: المستوى والدم والفلوس والساعة
func _card() -> void:
	var x: float = 26 + MR * 2.0 + 18.0
	if room:
		x = 30.0
	var S: Dictionary = game.S
	var c := Vector2(x + 24, 50)
	draw_circle(c, 23, Color(0.04, 0.05, 0.07, 0.55))
	draw_arc(c, 23, 0, TAU, 40, Color(1, 1, 1, 0.2), 4.0, true)
	draw_arc(c, 23, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(S["xp"]) / float(game.need_xp()), 0.0, 1.0), 40, GOLD, 4.0, true)
	word(self, c, str(int(S["lvl"])), 21)
	icon(self, "heart", Vector2(x + 66, 38), 20, Color("ff5a5a"))
	var hp: float = float(S["hp"]) / 100.0
	draw_rect(Rect2(x + 82, 33, 132, 10), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(x + 82, 33, 132 * hp, 10), Color("ff5a5a") if hp > 0.3 else Color("ffb020"))
	icon(self, "cash", Vector2(x + 66, 64), 21, Color("7ee2a0"))
	word(self, Vector2(x + 82, 64), game.Data.full(int(S["money"])), 19, Color.WHITE, -1)
	var h: float = game.world.hour
	icon(self, "moon" if game.world.night > 0.5 else ("rain" if game.weather == "rain" else ("cloud" if game.weather == "cloud" else "sun")), Vector2(x + 14, 98), 20, Color(1, 1, 1, 0.9))
	word(self, Vector2(x + 30, 98), "%02d:%02d" % [int(h), int(fposmod(h, 1.0) * 60.0)], 17, Color(1, 1, 1, 0.9), -1)
	var gt: Texture2D = game.ui.Pages.tex("gem")
	if gt != null:
		draw_texture_rect(gt, Rect2(x + 94, 85, 26, 26), false)
		word(self, Vector2(x + 124, 98), str(int(S["gem"])), 17, Color("ffd45e"), -1)
	# الهدف
	var g: Dictionary = game.nav.goal
	if not g.is_empty() and not room:
		var t: String = "%s  %s" % [g["n"], game.nav.far_text(game.nav.total)]
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 54.0
		# بين بطاقة اللاعب وأزرار فوگ
		var r := Rect2((x + 216.0 + size.x - 544.0) / 2.0 - w / 2.0, 28, w, 38)
		_pill(r, Color(0.04, 0.05, 0.07, 0.6))
		icon(self, str(g["i"]), Vector2(r.end.x - 21, 47), 22, GOLD)
		word(self, Vector2(r.position.x + (w - 30) / 2.0, 47), t, 17)


func _pill(r: Rect2, c: Color) -> void:
	var h: float = r.size.y / 2.0
	draw_circle(r.position + Vector2(h, h), h, c)
	draw_circle(r.end - Vector2(h, h), h, c)
	draw_rect(Rect2(r.position + Vector2(h, 0), r.size - Vector2(h * 2.0, 0)), c)


func _dash() -> void:
	var boat: bool = game.mode == "boat"
	var c := Vector2(size.x / 2.0, size.y - 78)
	var top: float = 60.0 if boat else 260.0
	var a0: float = PI * 0.80
	var a1: float = PI * 2.20
	draw_circle(c, 68, Color(0.04, 0.05, 0.07, 0.42))
	draw_arc(c, 62, a0, a1, 60, Color(1, 1, 1, 0.14), 9.0, true)
	var k: float = clampf(speed / top, 0.0, 1.0)
	if k > 0.004:
		draw_arc(c, 62, a0, lerpf(a0, a1, k), 60, GOLD.lerp(Color("ff4d3d"), smoothstep(0.65, 1.0, k)), 9.0, true)
	for i in 14:
		var d := Vector2.from_angle(lerpf(a0, a1, float(i) / 13.0))
		draw_line(c + d * 50.0, c + d * (55.0 if i % 2 == 1 else 53.0), Color(1, 1, 1, 0.5), 2.0, true)
	var ml: bool = int(game.S["set"].get("mph", 0)) == 1
	word(self, c + Vector2(0, -6), str(int(speed * 0.621)) if ml else str(speed), 42)
	word(self, c + Vector2(0, 26), "ميل/س" if ml else "كم/س", 15, Color(1, 1, 1, 0.7))
	var q: Dictionary = game.card()
	if q.is_empty() or boat:
		return
	# التانكي على اليسار والحالة على اليمين: قوس يمتلي
	for i in 2:
		var v: float = clampf(float(q["f"] if i == 0 else q["e"]), 0.0, 1.0)
		var o: Vector2 = c + Vector2(-122.0 if i == 0 else 122.0, 16)
		var col: Color = Color("7ee2a0") if v > 0.35 else (GOLD if v > 0.14 else Color("ff5a5a"))
		draw_circle(o, 36, Color(0.04, 0.05, 0.07, 0.42))
		draw_arc(o, 32, a0, a1, 36, Color(1, 1, 1, 0.14), 6.0, true)
		if v > 0.01:
			draw_arc(o, 32, a0, lerpf(a0, a1, v), 36, col, 6.0, true)
		icon(self, "fuel" if i == 0 else "fix", o + Vector2(0, -4), 26, Color.WHITE if v > 0.14 else col)
		word(self, o + Vector2(0, 24), "%d%%" % int(v * 100.0), 14, Color(1, 1, 1, 0.85))


# رموز الخريطة الصغيرة: مواقعها تنرسل للشيدر. الوحدة نص قطر الخريطة
var mkn: int = 0
var sgn: int = 0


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
			if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, a, b).length() < 1.0 and sg.size() < 40:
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
		if v.length() < 0.88 and mk.size() < 18:
			var d: Array = game.Data.SHOPS[s["k"]]
			put.call(v, 0.115, str(d[1]), Color(str(d[2])), 0.0)
	for c in game.fleet:
		if c != game.car or game.mode == "walk":
			put.call((at.call(c.global_position.x, c.global_position.z) as Vector2).limit_length(0.88), 0.10, "car", Color("2fbf71"), 0.0)
	for w in game.net.spots() if game.net != null else []:
		put.call((at.call(w.x, w.z) as Vector2).limit_length(0.88), 0.085, "user", Color("e056fd"), 0.0)
	if not game.nav.goal.is_empty():
		var g: Vector3 = game.nav.goal["p"]
		put.call((at.call(g.x, g.z) as Vector2).limit_length(0.88), 0.115, "flag", GOLD, 1.0)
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
