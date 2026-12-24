extends Control
# أزرار مرسومة: دواسات، ترس، راديو، هورن، باب

const BIG := ["gas", "brake", "side", "horn", "left", "right", "door", "jump", "radio", "louder", "quieter", "hand", "chat", "cam3", "smile", "park", "car_seat", "lift", "run", "getin", "getout", "ride", "cross", "tie", "untie", "bed", "phone", "up", "down", "bag", "wrench", "cut", "food", "shirt", "gavel", "pump", "hose", "truck", "skip", "stand", "car", "tag", "paint", "tune", "boat", "taxi", "hosa", "shake", "bow", "chobi", "cig", "sad", "copy", "burger", "pack", "bell", "list", "book", "dots", "cam", "can", "face", "deal", "flag", "map", "dice", "water", "cola", "snack", "band", "wheelic", "arrows", "stickic", "mv_phone", "mv_watch", "mv_hip", "mv_arms", "mv_stretch", "mv_fix", "mv_call", "mv_look", "key", "lamp", "heart", "mosque", "bed", "home", "fm_oud", "fm_drum", "fm_car", "fm_moon", "fm_drop", "fm_arch", "fm_palm", "eye", "eyeoff", "pin", "bin", "letter_p", "runner", "dj", "fish", "axe", "pick", "bills", "plug", "plus", "teach", "ship", "swap"]

var kind: String = "gas"
var down: bool = false
var lit: bool = false
var value: float = 1.0
# زاوية الستيرن
var ang: float = 0.0
# لون الفراغات جوّه الأيقونة، وبدون خلفية داخل القوائم
const GLASS := Color("262b30")
var tone := GLASS
# زر دائري شفاف، أو مربع بأعلى الشاشة
var round: bool = false
# لمعة صفرة حول الزر لما ينضغط
var hot: float = 0.0
var bare: bool = false
# تصغر الأيقونة وتكبر على كد مكانها. col لون ثابت، ink حافة غامقة حواليها (للخريطة)
var fit: bool = false
var col := Color.TRANSPARENT
var ink := Color.TRANSPARENT
# قرص ملون بإطار أبيض ورا الأيقونة (رموز الخريطة)
var disc := Color.TRANSPARENT
var _off := Vector2.ZERO
var _over := Color.TRANSPARENT
# رقم أخضر بالزاوية
var badge: int = 0


func set_badge(n: int) -> void:
	if n != badge:
		badge = n
		queue_redraw()


func set_down(d: bool) -> void:
	if d != down:
		down = d
		if d:
			hot = 1.0
		queue_redraw()


func press() -> void:
	hot = 1.0
	queue_redraw()


func _process(dt: float) -> void:
	if hot > 0.0:
		# الي ينمسك يبقى مضوي لحد ما ينفك
		hot = 1.0 if down else maxf(0.0, hot - dt * 3.2)
		queue_redraw()


func _ring(c: Color, th: float) -> void:
	if round:
		draw_arc(size / 2.0, minf(size.x, size.y) / 2.0 - 1.0, 0, TAU, 64, c, th, true)
	else:
		_box(Rect2(Vector2.ZERO, size), Color.TRANSPARENT, 10, c, int(th))


# زجاج غامق شفاف وحافة بيضة خفيفة
func _glass() -> void:
	if round:
		draw_circle(size / 2.0, minf(size.x, size.y) / 2.0, Color(0.05, 0.06, 0.07, 0.42 if down else 0.30))
		_ring(Color(1, 1, 1, 0.42), 2.0)
	else:
		_box(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.07, 0.55), 10, Color(1, 1, 1, 0.30), 2)


func set_kind(k: String) -> void:
	if k != kind:
		kind = k
		queue_redraw()


# شخص مرسوم بخطوط: الراس، الجسم، والإيدين والرجلين نقاط
func _man(c: Vector2, w: Color, head: Vector2, body: Array, limbs: Array) -> void:
	draw_circle(c + head, 6.5, w)
	draw_line(c + body[0], c + body[1], w, 6.0, true)
	for l in limbs:
		var p := PackedVector2Array()
		for v in l:
			p.append(c + v)
		draw_polyline(p, w, 4.5, true)


# سيارة صغيرة من الجنب
func _car(c: Vector2, w: Color, hole: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-24, 8), c + Vector2(-23, -2), c + Vector2(-13, -4), c + Vector2(-7, -14), c + Vector2(9, -14), c + Vector2(16, -4), c + Vector2(24, -1), c + Vector2(24, 8)]), w)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -4), c + Vector2(-4, -11), c + Vector2(7, -11), c + Vector2(11, -4)]), hole)
	for x in [-13.0, 14.0]:
		draw_circle(c + Vector2(x, 9), 6.5, hole)
		draw_circle(c + Vector2(x, 9), 4.5, w)


func _arrow(a: Vector2, b: Vector2, w: Color, th: float) -> void:
	var d: Vector2 = (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_line(a, b - d * th, w, th, true)
	draw_colored_polygon(PackedVector2Array([b + d * th, b - d * th * 1.2 + n * th * 1.7, b - d * th * 1.2 - n * th * 1.7]), w)


func _box(r: Rect2, c: Color, rad: int, border: Color = Color.TRANSPARENT, bw: int = 0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	s.border_color = border
	s.set_border_width_all(bw)
	draw_style_box(s, r)


func _draw() -> void:
	if disc.a > 0.0:
		var dr: float = minf(size.x, size.y) / 2.0
		draw_circle(size / 2.0, dr, Color("0c0f12"))
		draw_circle(size / 2.0, dr * 0.94, Color.WHITE)
		draw_circle(size / 2.0, dr * 0.82, disc)
	if ink.a > 0.0:
		_over = ink
		var th: float = maxf(1.6, size.x * 0.055)
		for i in 8:
			_off = Vector2.from_angle(TAU * i / 8.0) * th
			_shape()
		_over = Color.TRANSPARENT
		_off = Vector2.ZERO
	_shape()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hot > 0.0 and not bare:
		_ring(Color(1.0, 0.82, 0.2, minf(1.0, hot)), 4.0)
		_ring(Color(1.0, 0.82, 0.2, minf(1.0, hot) * 0.35), 11.0)
	if badge > 0:
		var b := Vector2(size.x - 7.0, 7.0)
		draw_circle(b, 15.0, Color("08281c"))
		draw_circle(b, 13.0, Color("5fe3a1"))
		draw_string(ThemeDB.fallback_font, b + Vector2(-13, 6), str(mini(badge, 9)), HORIZONTAL_ALIGNMENT_CENTER, 26, 17, Color("08281c"))


func _line(c: Vector2, w: Color, th: float, l: Array) -> void:
	var p := PackedVector2Array()
	for v in l:
		p.append(c + v)
	draw_polyline(p, w, th, true)


func _poly(c: Vector2, w: Color, l: Array) -> void:
	var p := PackedVector2Array()
	for v in l:
		p.append(c + v)
	draw_colored_polygon(p, w)


func _shape() -> void:
	if kind == "wheel":
		_wheel()
		return
	var c: Vector2 = size / 2.0
	if not bare:
		_glass()
	# الأيقونات الكبيرة ترسم بنفس الشكل بس أكبر
	var big: float = maxf(1.0, minf(size.x, size.y) / 68.0) if BIG.has(kind) else 1.0
	if fit:
		big = minf(size.x, size.y) / (62.0 if disc.a <= 0.0 else 96.0)
	if big != 1.0 or _off != Vector2.ZERO:
		draw_set_transform(c + _off, 0.0, Vector2(big, big))
		c = Vector2.ZERO
	var w := Color("ffd23c") if lit or (down and round) else Color(0.95, 0.96, 0.96)
	if col.a > 0.0:
		w = col
	var tone0: Color = tone
	if _over.a > 0.0:
		w = _over
		tone = _over
	_kind(c, w)
	tone = tone0


func _kind(c: Vector2, w: Color) -> void:
	match kind:
		"gear":
			for i in 8:
				var d := Vector2.from_angle(i * PI / 4.0)
				draw_line(c + d * 10.0, c + d * 20.0, w, 7.0)
			draw_circle(c, 14.0, w)
			draw_circle(c, 6.0, tone)
		"radio":
			_box(Rect2(c.x - 20, c.y - 8, 40, 26), w, 5)
			draw_line(Vector2(c.x - 12, c.y - 8), Vector2(c.x + 12, c.y - 20), w, 3.0)
			draw_circle(Vector2(c.x - 9, c.y + 5), 7.0, tone)
			for i in 3:
				draw_line(Vector2(c.x + 3, c.y - 1 + i * 6), Vector2(c.x + 15, c.y - 1 + i * 6), tone, 2.5)
		"louder", "quieter":
			# سماعة وعلامة زايد أو ناقص
			draw_colored_polygon(PackedVector2Array([c + Vector2(-23, -6), c + Vector2(-15, -6), c + Vector2(-4, -16), c + Vector2(-4, 16), c + Vector2(-15, 6), c + Vector2(-23, 6)]), w)
			draw_line(c + Vector2(4, 0), c + Vector2(23, 0), w, 6.0)
			if kind == "louder":
				draw_line(c + Vector2(13.5, -9.5), c + Vector2(13.5, 9.5), w, 6.0)
		"horn":
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 18, c.y - 7), Vector2(c.x - 6, c.y - 7), Vector2(c.x + 8, c.y - 17), Vector2(c.x + 8, c.y + 17), Vector2(c.x - 6, c.y + 7), Vector2(c.x - 18, c.y + 7)]), w)
			draw_arc(Vector2(c.x + 8, c.y), 10.0, -0.9, 0.9, 10, w, 3.0)
			draw_arc(Vector2(c.x + 8, c.y), 17.0, -0.8, 0.8, 12, w, 3.0)
		"left", "right":
			var s: float = -1.0 if kind == "left" else 1.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(13.0 * s, 0), c + Vector2(-2.0 * s, -19), c + Vector2(-12.0 * s, -19), c + Vector2(2.0 * s, 0), c + Vector2(-12.0 * s, 19), c + Vector2(-2.0 * s, 19)]), w)
		"lift":
			# دراجة رافعة تايرها الأمامي
			draw_arc(c + Vector2(-15, 12), 9.0, 0, TAU, 20, w, 4.0, true)
			draw_arc(c + Vector2(13, -9), 9.0, 0, TAU, 20, w, 4.0, true)
			draw_line(c + Vector2(-15, 12), c + Vector2(13, -9), w, 4.0, true)
			draw_line(c + Vector2(13, -9), c + Vector2(4, -21), w, 4.0, true)
			draw_line(c + Vector2(-26, 24), c + Vector2(26, 24), Color(w, 0.5), 3.0)
		"stand":
			# واحد واگف فوگ الدواسات
			draw_circle(c + Vector2(0, -19), 6.5, w)
			draw_line(c + Vector2(0, -12), c + Vector2(-3, 5), w, 6.0, true)
			draw_line(c + Vector2(-1, -8), c + Vector2(14, -2), w, 4.5, true)
			draw_line(c + Vector2(-3, 5), c + Vector2(-8, 20), w, 4.5, true)
			draw_line(c + Vector2(-3, 5), c + Vector2(6, 20), w, 4.5, true)
			draw_line(c + Vector2(-20, 23), c + Vector2(20, 23), Color(w, 0.5), 3.0)
		"dance":
			draw_circle(c + Vector2(0, -17), 6.5, w)
			draw_line(c + Vector2(0, -10), c + Vector2(2, 6), w, 6.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(0, -8), c + Vector2(13, -10), c + Vector2(17, -22)]), w, 4.5, true)
			draw_polyline(PackedVector2Array([c + Vector2(0, -8), c + Vector2(-13, -2), c + Vector2(-18, -13)]), w, 4.5, true)
			draw_polyline(PackedVector2Array([c + Vector2(2, 6), c + Vector2(12, 11), c + Vector2(7, 22)]), w, 4.5, true)
			draw_polyline(PackedVector2Array([c + Vector2(2, 6), c + Vector2(-7, 13), c + Vector2(-9, 23)]), w, 4.5, true)
		"run":
			# سهمين لفوگ: يركض وحده
			for k in 3:
				var y: float = c.y + 18.0 - k * 13.0
				draw_polyline(PackedVector2Array([Vector2(c.x - 15, y), Vector2(c.x, y - 13), Vector2(c.x + 15, y)]), Color(w, 0.45 + 0.27 * k), 6.0, true)
		"getin", "getout":
			# باب وسهم داخل أو طالع
			draw_polyline(PackedVector2Array([c + Vector2(2, -22), c + Vector2(20, -22), c + Vector2(20, 22), c + Vector2(2, 22)]), w, 5.0, true)
			if kind == "getin":
				_arrow(c + Vector2(-22, 0), c + Vector2(6, 0), w, 7.0)
			else:
				_arrow(c + Vector2(10, 0), c + Vector2(-17, 0), w, 7.0)
		"ride":
			for x in [-16.0, 16.0]:
				draw_arc(c + Vector2(x, 10), 9.0, 0, TAU, 20, w, 4.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(-16, 10), c + Vector2(-4, -4), c + Vector2(9, -4), c + Vector2(16, 10)]), w, 5.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(9, -4), c + Vector2(6, -16), c + Vector2(14, -18)]), w, 4.0, true)
			draw_line(c + Vector2(-14, -8), c + Vector2(-2, -7), w, 6.0, true)
		"cross":
			draw_line(c + Vector2(-15, -15), c + Vector2(15, 15), w, 8.0, true)
			draw_line(c + Vector2(15, -15), c + Vector2(-15, 15), w, 8.0, true)
		"tie", "untie":
			# خطافين وحبل: مربوط أو مقطوع
			var o: float = 0.0 if kind == "tie" else 5.0
			for m in [-1.0, 1.0]:
				draw_arc(c + Vector2((13.0 + o) * m, 0), 9.0, 0, TAU, 20, w, 5.0, true)
			if kind == "tie":
				draw_line(c + Vector2(-9, 0), c + Vector2(9, 0), w, 6.0, true)
			else:
				for k in 3:
					draw_line(c + Vector2(-6 + k * 6, -12), c + Vector2(-9 + k * 9, -21), Color("ffc93c"), 3.0, true)
		"bed":
			draw_line(c + Vector2(-23, -14), c + Vector2(-23, 17), w, 5.0)
			draw_line(c + Vector2(23, 4), c + Vector2(23, 17), w, 5.0)
			_box(Rect2(c + Vector2(-22, 2), Vector2(45, 10)), w, 3)
			draw_circle(c + Vector2(-13, -5), 6.0, w)
			_box(Rect2(c + Vector2(-5, -7), Vector2(27, 9)), w, 4)
		"phone":
			_box(Rect2(c + Vector2(-13, -22), Vector2(26, 44)), w, 5)
			_box(Rect2(c + Vector2(-9, -17), Vector2(18, 28)), tone, 2)
			draw_circle(c + Vector2(0, 16), 2.8, tone)
		"up":
			_arrow(c + Vector2(0, 20), c + Vector2(0, -14), w, 8.0)
		"down":
			_arrow(c + Vector2(0, -20), c + Vector2(0, 14), w, 8.0)
		"bag":
			draw_arc(c + Vector2(0, -8), 9.0, PI, TAU, 14, w, 4.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-18, -8), c + Vector2(18, -8), c + Vector2(21, 21), c + Vector2(-21, 21)]), w)
		"wrench":
			draw_line(c + Vector2(-15, 16), c + Vector2(9, -8), w, 9.0, true)
			draw_arc(c + Vector2(13, -13), 9.0, -0.3, 4.9, 18, w, 6.0, true)
		"cut":
			for m in [-1.0, 1.0]:
				draw_arc(c + Vector2(10.0 * m, 14), 6.5, 0, TAU, 18, w, 4.0, true)
				draw_line(c + Vector2(7.0 * m, 9), c + Vector2(-9.0 * m, -21), w, 5.0, true)
		"food":
			for k in 3:
				draw_line(c + Vector2(-17 + k * 5, -21), c + Vector2(-17 + k * 5, -8), w, 3.0)
			draw_line(c + Vector2(-17, -8), c + Vector2(-7, -8), w, 4.0)
			draw_line(c + Vector2(-12, -8), c + Vector2(-12, 21), w, 5.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(8, -21), c + Vector2(17, -10), c + Vector2(16, 4), c + Vector2(8, 4)]), w)
			draw_line(c + Vector2(10, 2), c + Vector2(10, 21), w, 5.0, true)
		"shirt":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -19), c + Vector2(0, -13), c + Vector2(9, -19), c + Vector2(24, -9), c + Vector2(18, 1), c + Vector2(12, -2), c + Vector2(12, 20), c + Vector2(-12, 20), c + Vector2(-12, -2), c + Vector2(-18, 1), c + Vector2(-24, -9)]), w)
		"gavel":
			draw_line(c + Vector2(-4, 0), c + Vector2(17, 18), w, 6.0, true)
			draw_line(c + Vector2(-16, 2), c + Vector2(2, -16), w, 13.0, true)
			draw_line(c + Vector2(-22, 20), c + Vector2(0, 20), w, 6.0, true)
		"pump":
			_box(Rect2(c + Vector2(-18, -20), Vector2(23, 40)), w, 4)
			_box(Rect2(c + Vector2(-13, -15), Vector2(13, 11)), tone, 2)
			draw_polyline(PackedVector2Array([c + Vector2(5, 2), c + Vector2(12, 4), c + Vector2(13, 16), c + Vector2(20, 14), c + Vector2(19, -8), c + Vector2(11, -17)]), w, 4.0, true)
		"hose":
			draw_line(c + Vector2(-20, 14), c + Vector2(0, -4), w, 8.0, true)
			draw_line(c + Vector2(-9, 6), c + Vector2(-2, 17), w, 5.0, true)
			for k in 3:
				draw_circle(c + Vector2(9 + k * 6, -11 + k * 6), 3.2, w)
				draw_circle(c + Vector2(13 + k * 4, -19 + k * 9), 2.4, w)
		"truck":
			_car(c + Vector2(4, 2), w, tone)
			draw_line(c + Vector2(-22, 8), c + Vector2(-10, -20), w, 5.0, true)
			draw_line(c + Vector2(-10, -20), c + Vector2(-2, -20), w, 4.0, true)
		"skip":
			for x in [-16.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(x, -15), c + Vector2(x + 16, 0), c + Vector2(x, 15)]), w)
			draw_line(c + Vector2(20, -15), c + Vector2(20, 15), w, 5.0)
		"car":
			_car(c, w, tone)
		"tag":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -3), c + Vector2(-3, -20), c + Vector2(20, -20), c + Vector2(20, 3), c + Vector2(3, 20)]), w)
			draw_circle(c + Vector2(12, -12), 4.0, tone)
		"paint":
			_box(Rect2(c + Vector2(-20, -20), Vector2(34, 14)), w, 3)
			draw_polyline(PackedVector2Array([c + Vector2(14, -13), c + Vector2(20, -13), c + Vector2(20, -1), c + Vector2(-3, -1), c + Vector2(-3, 7)]), w, 4.0, true)
			_box(Rect2(c + Vector2(-7, 6), Vector2(8, 16)), w, 2)
		"tune":
			for k in 3:
				var y0: float = -14.0 + k * 14.0
				draw_line(c + Vector2(-20, y0), c + Vector2(20, y0), w, 3.5)
				draw_circle(c + Vector2([8.0, -9.0, 3.0][k], y0), 6.0, w)
		"boat":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-24, -2), c + Vector2(-14, 5), c + Vector2(14, 5), c + Vector2(24, -4), c + Vector2(15, 15), c + Vector2(-14, 15)]), w)
			draw_circle(c + Vector2(-1, -14), 5.5, w)
			draw_line(c + Vector2(-1, -9), c + Vector2(-1, 5), w, 7.0)
			draw_line(c + Vector2(10, -16), c + Vector2(20, 19), w, 3.5, true)
			draw_line(c + Vector2(-24, 21), c + Vector2(24, 21), Color(w, 0.55), 3.0)
		"taxi":
			_car(c + Vector2(0, 5), w, tone)
			_box(Rect2(c + Vector2(-7, -19), Vector2(16, 8)), Color("ffc93c"), 2)
		"hosa":
			_man(c, w, Vector2(0, -12), [Vector2(0, -5), Vector2(0, 8)], [[Vector2(0, -4), Vector2(10, -10), Vector2(9, -24)], [Vector2(0, -4), Vector2(-10, -10), Vector2(-9, -24)], [Vector2(0, 8), Vector2(9, 9), Vector2(7, 18)], [Vector2(0, 8), Vector2(-4, 23)]])
		"shake":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(-20, -5), Vector2(0, -7), Vector2(20, -5)], [Vector2(0, 7), Vector2(7, 23)], [Vector2(0, 7), Vector2(-7, 23)]])
			for m in [-1.0, 1.0]:
				draw_arc(c + Vector2(12.0 * m, -14), 6.0, -PI * 0.85, -PI * 0.15, 8, w, 2.5, true)
		"bow":
			_man(c, w, Vector2(17, -5), [Vector2(10, -4), Vector2(-8, 0)], [[Vector2(8, -3), Vector2(13, 8), Vector2(21, 13)], [Vector2(-8, 0), Vector2(1, 11), Vector2(-5, 23)], [Vector2(-8, 0), Vector2(-12, 12), Vector2(-15, 23)]])
		"chobi":
			for x in [-13.0, 13.0]:
				_man(c + Vector2(x, 0), w, Vector2(0, -15), [Vector2(0, -7), Vector2(0, 7)], [[Vector2(0, 7), Vector2(-3, 22)], [Vector2(0, 7), Vector2(8, 13), Vector2(6, 20)]])
			draw_line(c + Vector2(-22, -1), c + Vector2(22, -1), w, 4.0, true)
		"cig":
			draw_line(c + Vector2(-20, 14), c + Vector2(6, 14), w, 8.0)
			draw_line(c + Vector2(8, 14), c + Vector2(15, 14), Color("ff7a3c"), 8.0)
			draw_polyline(PackedVector2Array([c + Vector2(14, 6), c + Vector2(10, 0), c + Vector2(17, -7), c + Vector2(11, -14), c + Vector2(15, -21)]), Color(w, 0.75), 3.5, true)
		"sad":
			_man(c, w, Vector2(5, -10), [Vector2(-3, -5), Vector2(-9, 11)], [[Vector2(-2, -3), Vector2(4, 7), Vector2(12, 3)], [Vector2(-9, 11), Vector2(8, 3), Vector2(13, 19)]])
			draw_line(c + Vector2(-22, 21), c + Vector2(22, 21), Color(w, 0.55), 4.0)
		"copy":
			for x in [-12.0, 13.0]:
				_man(c + Vector2(x, 0), w if x < 0.0 else Color("ffc93c"), Vector2(0, -16), [Vector2(0, -8), Vector2(0, 6)], [[Vector2(0, -7), Vector2(9, -10), Vector2(10, -20)], [Vector2(0, -7), Vector2(-8, 0)], [Vector2(0, 6), Vector2(5, 22)], [Vector2(0, 6), Vector2(-6, 21)]])
		"hand":
			_box(Rect2(c.x - 13, c.y - 2, 24, 22), w, 8)
			for k in 4:
				draw_line(Vector2(c.x - 10 + k * 6, c.y + 2), Vector2(c.x - 12 + k * 7, c.y - 17 + absf(k - 1.5) * 2.5), w, 5.0)
			draw_line(Vector2(c.x + 8, c.y + 12), Vector2(c.x + 19, c.y + 1), w, 5.5)
		"home":
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 21, c.y - 1), Vector2(c.x, c.y - 20), Vector2(c.x + 21, c.y - 1)]), w)
			_box(Rect2(c.x - 14, c.y - 2, 28, 20), w, 2)
			_box(Rect2(c.x - 5, c.y + 5, 10, 13), tone, 1)
		"spray":
			_box(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color("0f8fb8") if down else Color("1391b8"), 40, Color.WHITE, 4)
			var u: float = size.x / 112.0
			draw_circle(c + Vector2(0, 12) * u, 20.0 * u, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-18, 5) * u, c + Vector2(0, -30) * u, c + Vector2(18, 5) * u]), w)
		"chat":
			_box(Rect2(c.x - 21, c.y - 12, 42, 27), w, 5)
			for q in 3:
				for e in 6:
					if q == 2 and e > 0 and e < 5:
						continue
					draw_rect(Rect2(c.x - 17 + e * 6, c.y - 8 + q * 7, 4, 4), tone)
			draw_rect(Rect2(c.x - 11, c.y + 6, 22, 4), tone)
		"gas":
			# دواسة طويلة بكعب وشقوق
			_poly(c, w, [Vector2(-6, -24), Vector2(12, -24), Vector2(13, 23), Vector2(-13, 23), Vector2(-13, 9), Vector2(-7, 2)])
			for q in 4:
				draw_line(c + Vector2(-1, -17 + q * 7), c + Vector2(7, -17 + q * 7), tone, 3.0)
			draw_line(c + Vector2(-7, 11), c + Vector2(7, 11), tone, 3.0)
			draw_line(c + Vector2(-7, 17), c + Vector2(7, 17), tone, 3.0)
		"brake":
			_poly(c, w, [Vector2(-14, -16), Vector2(14, -16), Vector2(21, -7), Vector2(21, 17), Vector2(-21, 17), Vector2(-21, -7)])
			for q in 3:
				draw_line(c + Vector2(-12, -6 + q * 8), c + Vector2(12, -6 + q * 8), tone, 3.4)
		"side":
			# هندبريك: مقبض مرفوع وقاعدة
			_line(c, w, 9.0, [Vector2(-19, -13), Vector2(-4, -4)])
			_line(c, w, 5.0, [Vector2(-4, -4), Vector2(12, 8)])
			_poly(c, w, [Vector2(-3, 17), Vector2(3, 9), Vector2(19, 9), Vector2(22, 17)])
			draw_circle(c + Vector2(-22, -15), 3.0, w)
		"door":
			# باب سيارة بشباك ومقبض
			_poly(c, w, [Vector2(-20, 2), Vector2(-6, -17), Vector2(18, -17), Vector2(18, 17), Vector2(-15, 17), Vector2(-20, 11)])
			_poly(c, tone, [Vector2(-12, 0), Vector2(-3, -12), Vector2(13, -12), Vector2(13, 0)])
			draw_line(c + Vector2(5, 6), c + Vector2(13, 6), tone, 3.2)
		"jump":
			_man(c, w, Vector2(5, -18), [Vector2(3, -10), Vector2(-2, 2)], [[Vector2(3, -9), Vector2(13, -13), Vector2(19, -20)], [Vector2(3, -9), Vector2(-8, -8), Vector2(-14, -15)], [Vector2(-2, 2), Vector2(8, 5), Vector2(6, 15)], [Vector2(-2, 2), Vector2(-9, 9), Vector2(-18, 7)]])
			draw_line(c + Vector2(-12, 22), c + Vector2(12, 22), Color(w, 0.5), 3.5)
		"smile":
			draw_circle(c, 20.0, w)
			for q in [-1.0, 1.0]:
				draw_arc(c + Vector2(7.5 * q, -3), 4.0, PI * 1.1, PI * 1.9, 8, tone, 3.0, true)
			_poly(c, tone, [Vector2(-10, 5), Vector2(10, 5), Vector2(6, 13), Vector2(0, 15), Vector2(-6, 13)])
		"park":
			_box(Rect2(c + Vector2(-19, -21), Vector2(38, 42)), w, 8)
			_line(c, tone, 6.5, [Vector2(-6, 15), Vector2(-6, -12)])
			draw_arc(c + Vector2(-2, -5), 7.5, -PI / 2.0, PI / 2.0, 14, tone, 6.0, true)
			draw_line(c + Vector2(-6, -12.5), c + Vector2(-1, -12.5), tone, 6.0)
			draw_line(c + Vector2(-6, 2.5), c + Vector2(-1, 2.5), tone, 6.0)
		"burger":
			for q in 3:
				draw_line(c + Vector2(-17, -13 + q * 13), c + Vector2(17, -13 + q * 13), w, 6.0)
		"pack":
			draw_arc(c + Vector2(0, -15), 7.0, PI, TAU, 12, w, 4.0, true)
			_box(Rect2(c + Vector2(-16, -15), Vector2(32, 37)), w, 9)
			_box(Rect2(c + Vector2(-21, 1), Vector2(5, 17)), w, 2)
			_box(Rect2(c + Vector2(16, 1), Vector2(5, 17)), w, 2)
			_box(Rect2(c + Vector2(-10, 3), Vector2(20, 14)), tone, 4)
			draw_line(c + Vector2(-9, -6), c + Vector2(9, -6), tone, 3.0)
		"bell":
			_poly(c, w, [Vector2(-17, 12), Vector2(-12, 5), Vector2(-12, -4), Vector2(-8, -13), Vector2(0, -17), Vector2(8, -13), Vector2(12, -4), Vector2(12, 5), Vector2(17, 12)])
			draw_circle(c + Vector2(0, 17), 4.5, w)
			draw_circle(c + Vector2(0, -18), 3.0, w)
		"list":
			_box(Rect2(c + Vector2(-16, -19), Vector2(32, 40)), w, 5)
			_box(Rect2(c + Vector2(-7, -23), Vector2(14, 8)), w, 3)
			for q in 3:
				_line(c + Vector2(-9, -8 + q * 10), tone, 2.8, [Vector2(-3, 0), Vector2(0, 3), Vector2(4, -4)])
				draw_line(c + Vector2(-1, -8 + q * 10), c + Vector2(11, -8 + q * 10), tone, 3.0)
		"book":
			_poly(c, w, [Vector2(-2, -13), Vector2(-12, -17), Vector2(-22, -15), Vector2(-22, 14), Vector2(-12, 12), Vector2(-2, 17)])
			_poly(c, w, [Vector2(2, -13), Vector2(12, -17), Vector2(22, -15), Vector2(22, 14), Vector2(12, 12), Vector2(2, 17)])
			for q in 3:
				draw_line(c + Vector2(-17, -7 + q * 6), c + Vector2(-7, -5 + q * 6), tone, 2.4)
				draw_line(c + Vector2(17, -7 + q * 6), c + Vector2(7, -5 + q * 6), tone, 2.4)
		"dots":
			draw_arc(c, 19.0, -PI * 0.42, PI * 1.36, 40, w, 3.5, true)
			for q in 3:
				draw_circle(c + Vector2(-9 + q * 9, 0), 3.0, w)
		"cam":
			_box(Rect2(c + Vector2(-21, -10), Vector2(42, 28)), w, 6)
			_box(Rect2(c + Vector2(-9, -17), Vector2(18, 10)), w, 3)
			draw_circle(c + Vector2(0, 4), 10.0, tone)
			draw_circle(c + Vector2(0, 4), 6.0, w)
		"can":
			_poly(c, w, [Vector2(-17, 21), Vector2(-17, -12), Vector2(-9, -20), Vector2(17, -20), Vector2(17, 21)])
			_box(Rect2(c + Vector2(-5, -15), Vector2(16, 6)), tone, 2)
			_line(c, tone, 3.5, [Vector2(-9, -1), Vector2(10, 14)])
			_line(c, tone, 3.5, [Vector2(10, -1), Vector2(-9, 14)])
			_line(c, w, 6.0, [Vector2(-13, -16), Vector2(-22, -22)])
		"face":
			draw_circle(c + Vector2(0, -9), 11.0, w)
			_poly(c, w, [Vector2(-20, 21), Vector2(-17, 9), Vector2(-8, 4), Vector2(8, 4), Vector2(17, 9), Vector2(20, 21)])
		"deal":
			# إيدين يتصافحن
			_line(c, w, 9.0, [Vector2(-24, -6), Vector2(-10, -6), Vector2(3, 6)])
			_line(c, w, 9.0, [Vector2(24, -6), Vector2(10, -6), Vector2(-4, 6)])
			for q in 3:
				draw_circle(c + Vector2(-6 + q * 6, 9 + (1 - absi(q - 1)) * 3), 4.5, w)
			_box(Rect2(c + Vector2(-27, -14), Vector2(8, 17)), Color("ffc93c"), 2)
			_box(Rect2(c + Vector2(19, -14), Vector2(8, 17)), Color("ffc93c"), 2)
		"flag":
			draw_line(c + Vector2(-17, -21), c + Vector2(-17, 23), w, 4.5)
			_box(Rect2(c + Vector2(-15, -20), Vector2(36, 27)), w, 1)
			for q in 4:
				for e in 3:
					if (q + e) % 2 == 0:
						draw_rect(Rect2(c + Vector2(-15 + q * 9, -20 + e * 9), Vector2(9, 9)), tone)
		"map":
			_poly(c, w, [Vector2(-22, -13), Vector2(-8, -18), Vector2(-8, 14), Vector2(-22, 19)])
			_poly(c, Color(w, 0.72), [Vector2(-7, -18), Vector2(7, -13), Vector2(7, 19), Vector2(-7, 14)])
			_poly(c, w, [Vector2(8, -13), Vector2(22, -18), Vector2(22, 14), Vector2(8, 19)])
			draw_circle(c + Vector2(2, -3), 6.0, Color("e8432e"))
			_poly(c, Color("e8432e"), [Vector2(-3, 0), Vector2(7, 0), Vector2(2, 10)])
		"dice":
			_box(Rect2(c + Vector2(-17, -17), Vector2(34, 34)), w, 7)
			for v in [Vector2(-9, -9), Vector2(9, -9), Vector2(0, 0), Vector2(-9, 9), Vector2(9, 9)]:
				draw_circle(c + v, 3.4, tone)
		"water":
			_box(Rect2(c + Vector2(-5, -23), Vector2(10, 7)), Color("1f7fd1"), 2)
			_box(Rect2(c + Vector2(-9, -15), Vector2(18, 37)), Color("bfe8ff"), 6)
			_box(Rect2(c + Vector2(-9, -3), Vector2(18, 12)), Color("1f7fd1"), 0)
		"cola":
			_box(Rect2(c + Vector2(-11, -20), Vector2(22, 41)), Color("dfe7ea"), 5)
			_box(Rect2(c + Vector2(-11, -13), Vector2(22, 27)), Color("e8432e"), 0)
			draw_circle(c, 6.0, w)
		"snack":
			_poly(c, Color("ffb11f"), [Vector2(-14, -20), Vector2(14, -20), Vector2(17, -14), Vector2(15, 0), Vector2(17, 20), Vector2(-17, 20), Vector2(-15, 0), Vector2(-17, -14)])
			draw_circle(c + Vector2(0, 2), 9.0, Color("e8432e"))
			draw_circle(c + Vector2(0, 2), 5.0, Color("ffe49a"))
		"band":
			# لفافة بيضة وطرفها نازل
			draw_circle(c + Vector2(-4, -3), 18.0, w)
			draw_circle(c + Vector2(-4, -3), 11.0, Color("c9d6d8"))
			draw_circle(c + Vector2(-4, -3), 5.5, tone)
			_poly(c, w, [Vector2(-4, 9), Vector2(22, 9), Vector2(22, 18), Vector2(-4, 18)])
		"wheelic":
			draw_arc(c, 17.0, 0, TAU, 40, w, 6.0, true)
			draw_circle(c, 5.5, w)
			for q in [0.1, PI - 0.1, PI / 2.0]:
				draw_line(c, c + Vector2.from_angle(q) * 16.0, w, 5.0, true)
		"arrows":
			_poly(c, w, [Vector2(-23, 0), Vector2(-6, -14), Vector2(-6, 14)])
			_poly(c, w, [Vector2(23, 0), Vector2(6, -14), Vector2(6, 14)])
		"stickic":
			draw_arc(c, 20.0, 0, TAU, 40, Color(w, 0.6), 4.0, true)
			draw_circle(c, 9.0, w)
		"mv_phone":
			_man(c, w, Vector2(2, -15), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(8, 2), Vector2(13, -4)], [Vector2(0, -6), Vector2(-7, 4), Vector2(-6, 10)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
			_box(Rect2(c + Vector2(11, -13), Vector2(6, 11)), Color("ffc93c"), 1)
		"mv_watch":
			_man(c, w, Vector2(2, -15), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(10, 2), Vector2(1, 5)], [Vector2(0, -6), Vector2(-7, 4), Vector2(-6, 11)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
			draw_circle(c + Vector2(6, 3), 4.0, Color("ffc93c"))
		"mv_hip":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(12, 0), Vector2(3, 7)], [Vector2(0, -6), Vector2(-12, 0), Vector2(-3, 7)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
		"mv_arms":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -7), Vector2(-9, -2), Vector2(8, 2)], [Vector2(0, -7), Vector2(9, -2), Vector2(-8, 2)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
		"mv_stretch":
			_man(c, w, Vector2(0, -13), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(9, -14), Vector2(4, -26)], [Vector2(0, -6), Vector2(-9, -14), Vector2(-4, -26)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
		"mv_fix":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(10, 0), Vector2(3, -4)], [Vector2(0, -6), Vector2(-10, 0), Vector2(-3, -4)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
		"mv_call":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(12, -4), Vector2(8, -14)], [Vector2(0, -6), Vector2(-7, 4), Vector2(-6, 10)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
			_box(Rect2(c + Vector2(6, -21), Vector2(5, 11)), Color("ffc93c"), 1)
		"mv_look":
			_man(c, w, Vector2(0, -16), [Vector2(0, -8), Vector2(0, 7)], [[Vector2(0, -6), Vector2(7, 4), Vector2(6, 10)], [Vector2(0, -6), Vector2(-7, 4), Vector2(-6, 10)], [Vector2(0, 7), Vector2(-6, 23)], [Vector2(0, 7), Vector2(6, 23)]])
			for q in [-1.0, 1.0]:
				_line(c, Color("ffc93c"), 3.5, [Vector2(11 * q, -21), Vector2(18 * q, -16), Vector2(11 * q, -11)])
		"key":
			draw_arc(c + Vector2(-10, 0), 9.0, 0, TAU, 26, w, 6.0, true)
			draw_line(c + Vector2(-2, 0), c + Vector2(22, 0), w, 6.0)
			draw_line(c + Vector2(12, 0), c + Vector2(12, 10), w, 5.0)
			draw_line(c + Vector2(20, 0), c + Vector2(20, 12), w, 5.0)
		"lamp":
			# ضوا السيارة وأشعته
			_poly(c, w, [Vector2(0, -17), Vector2(8, -16), Vector2(16, -11), Vector2(21, 0), Vector2(16, 11), Vector2(8, 16), Vector2(0, 17)])
			for q in 4:
				draw_line(c + Vector2(-6, -13 + q * 8.6), c + Vector2(-23, -9 + q * 8.6), w, 4.0, true)
		"heart":
			draw_circle(c + Vector2(-9, -7), 11.0, w)
			draw_circle(c + Vector2(9, -7), 11.0, w)
			_poly(c, w, [Vector2(-19, -2), Vector2(19, -2), Vector2(0, 21)])
		"mosque":
			_poly(c, w, [Vector2(0, -20), Vector2(9, -13), Vector2(14, -5), Vector2(14, 3), Vector2(-14, 3), Vector2(-14, -5), Vector2(-9, -13)])
			_box(Rect2(c + Vector2(-16, 2), Vector2(32, 20)), w, 1)
			for q in [-1.0, 1.0]:
				draw_line(c + Vector2(23 * q, -14), c + Vector2(23 * q, 22), w, 6.0)
				_poly(c, w, [Vector2(23 * q - 4, -13), Vector2(23 * q + 4, -13), Vector2(23 * q, -24)])
			_poly(c, tone, [Vector2(-5, 22), Vector2(-5, 13), Vector2(0, 8), Vector2(5, 13), Vector2(5, 22)])
		"fm_oud":
			# عود: بطن مدور ورقبة
			draw_circle(c + Vector2(-6, 7), 14.0, w)
			draw_line(c + Vector2(2, -2), c + Vector2(16, -18), w, 6.0, true)
			draw_line(c + Vector2(15, -17), c + Vector2(23, -17), w, 5.0, true)
			draw_circle(c + Vector2(-6, 7), 4.5, tone)
		"fm_drum":
			_poly(c, w, [Vector2(-17, -18), Vector2(17, -18), Vector2(8, 1), Vector2(13, 21), Vector2(-13, 21), Vector2(-8, 1)])
			draw_line(c + Vector2(-14, -11), c + Vector2(14, -11), tone, 3.0)
		"fm_car":
			_car(c + Vector2(0, 2), w, tone)
		"fm_moon":
			var mp := PackedVector2Array()
			for q in 17:
				mp.append(c + Vector2(-2, 0) + Vector2.from_angle(PI * 0.32 + PI * 1.36 * q / 16.0) * 20.0)
			for q in 17:
				mp.append(c + Vector2(6, 0) + Vector2.from_angle(PI * 1.62 - PI * 1.24 * q / 16.0) * 15.5)
			draw_colored_polygon(mp, w)
		"fm_drop":
			draw_circle(c + Vector2(0, 7), 14.0, w)
			_poly(c, w, [Vector2(-12.6, 1), Vector2(0, -22), Vector2(12.6, 1)])
		"fm_arch":
			_line(c, w, 5.0, [Vector2(-18, 21), Vector2(-18, -2), Vector2(-11, -13), Vector2(0, -21), Vector2(11, -13), Vector2(18, -2), Vector2(18, 21)])
			_line(c, w, 4.0, [Vector2(-7, 21), Vector2(-7, 7), Vector2(0, -1), Vector2(7, 7), Vector2(7, 21)])
		"fm_palm":
			_line(c, w, 5.0, [Vector2(-3, 22), Vector2(0, 4), Vector2(1, -8)])
			for q in [Vector2(-20, -5), Vector2(-14, -18), Vector2(14, -19), Vector2(21, -5)]:
				_line(c, w, 4.6, [Vector2(1, -8), Vector2(q.x * 0.55, minf(q.y, -12.0) - 3.0), q])
		"eye", "eyeoff":
			_poly(c, w, [Vector2(-23, 0), Vector2(-12, -10), Vector2(0, -13), Vector2(12, -10), Vector2(23, 0), Vector2(12, 10), Vector2(0, 13), Vector2(-12, 10)])
			draw_circle(c, 8.0, tone)
			draw_circle(c, 3.6, w)
			if kind == "eyeoff":
				draw_line(c + Vector2(-18, 17), c + Vector2(18, -17), tone, 8.0)
				draw_line(c + Vector2(-18, 17), c + Vector2(18, -17), w, 4.0)
		"pin":
			draw_circle(c + Vector2(0, -7), 13.0, w)
			_poly(c, w, [Vector2(-11.5, -1), Vector2(11.5, -1), Vector2(0, 22)])
			draw_circle(c + Vector2(0, -7), 5.0, tone)
		"bin":
			_poly(c, w, [Vector2(-14, -9), Vector2(14, -9), Vector2(11, 21), Vector2(-11, 21)])
			draw_line(c + Vector2(-18, -14), c + Vector2(18, -14), w, 5.0)
			draw_line(c + Vector2(-6, -19), c + Vector2(6, -19), w, 4.0)
			for q in 3:
				draw_line(c + Vector2(-6 + q * 6, -4), c + Vector2(-5 + q * 5, 16), tone, 2.6)
		"letter_p":
			_line(c, w, 11.0, [Vector2(-9, 22), Vector2(-9, -19)])
			draw_arc(c + Vector2(-1, -9), 10.5, -PI / 2.0, PI / 2.0, 16, w, 11.0, true)
			draw_line(c + Vector2(-9, -19.5), c + Vector2(0, -19.5), w, 11.0)
			draw_line(c + Vector2(-9, 1.5), c + Vector2(0, 1.5), w, 11.0)
		"fish":
			_poly(c, w, [Vector2(-20, 0), Vector2(-8, -11), Vector2(6, -9), Vector2(14, 0), Vector2(6, 9), Vector2(-8, 11)])
			_poly(c, w, [Vector2(10, 0), Vector2(23, -12), Vector2(19, 0), Vector2(23, 12)])
			draw_circle(c + Vector2(-10, -2), 2.6, tone)
		"axe":
			draw_line(c + Vector2(-14, 20), c + Vector2(8, -16), w, 5.5, true)
			_poly(c, w, [Vector2(2, -20), Vector2(14, -23), Vector2(23, -8), Vector2(10, -3), Vector2(6, -9)])
		"pick":
			draw_line(c + Vector2(-13, 20), c + Vector2(6, -11), w, 5.5, true)
			draw_arc(c + Vector2(-4, 8), 25.0, -1.95, -0.25, 18, w, 6.5, true)
		"bills":
			_box(Rect2(c + Vector2(-23, -14), Vector2(46, 28)), w, 4)
			draw_circle(c, 8.0, tone)
			for q in [-1.0, 1.0]:
				draw_circle(c + Vector2(16 * q, 0), 2.6, tone)
		"plug":
			_poly(c, w, [Vector2(5, -23), Vector2(-14, 4), Vector2(-2, 4), Vector2(-6, 23), Vector2(14, -5), Vector2(2, -5)])
		"plus":
			_box(Rect2(c + Vector2(-7, -21), Vector2(14, 42)), w, 3)
			_box(Rect2(c + Vector2(-21, -7), Vector2(42, 14)), w, 3)
		"teach":
			draw_arc(c, 19.0, 0, TAU, 32, w, 5.5, true)
			draw_circle(c, 5.5, w)
			for q in [0.0, PI, PI / 2.0]:
				draw_line(c, c + Vector2.from_angle(q) * 18.0, w, 5.0, true)
		"ship":
			_poly(c, w, [Vector2(-23, 5), Vector2(23, 5), Vector2(16, 19), Vector2(-15, 19)])
			_box(Rect2(c + Vector2(-13, -7), Vector2(26, 11)), w, 2)
			_box(Rect2(c + Vector2(-5, -20), Vector2(9, 13)), w, 2)
		"swap":
			_arrow(c + Vector2(-20, -8), c + Vector2(17, -8), w, 5.0)
			_arrow(c + Vector2(20, 9), c + Vector2(-17, 9), w, 5.0)
		"runner":
			_man(c, w, Vector2(9, -18), [Vector2(5, -10), Vector2(-2, 3)], [[Vector2(5, -9), Vector2(-7, -9), Vector2(-12, 0)], [Vector2(5, -8), Vector2(10, 0), Vector2(19, -2)], [Vector2(-2, 3), Vector2(8, 9), Vector2(6, 21)], [Vector2(-2, 3), Vector2(-6, 13), Vector2(-19, 13)]])
		"dj":
			draw_circle(c + Vector2(-2, 3), 18.0, w)
			draw_circle(c + Vector2(-2, 3), 6.0, tone)
			draw_circle(c + Vector2(-2, 3), 2.0, w)
			_line(c, w, 4.5, [Vector2(20, -21), Vector2(20, -4), Vector2(9, 6)])
		"job":
			_box(Rect2(c.x - 20, c.y - 9, 40, 27), w, 5)
			_box(Rect2(c.x - 9, c.y - 18, 18, 12), Color.TRANSPARENT, 4, w, 4)
			draw_rect(Rect2(c.x - 20, c.y + 2, 40, 3), tone)
			_box(Rect2(c.x - 4, c.y - 1, 8, 9), Color("ffc93c"), 2)


# ستيرن السيارة: طوق جلد، ثلاث أذرع، وعلامة صفرة فوگ حتى تعرف وين العدل
func _wheel() -> void:
	var c: Vector2 = size / 2.0
	var r: float = size.x / 2.0 - 14.0
	draw_circle(c, r + 13.0, Color(0, 0, 0, 0.22))
	draw_set_transform(c, ang, Vector2.ONE)
	draw_arc(Vector2.ZERO, r, 0, TAU, 72, Color("11181b"), 27.0, true)
	draw_arc(Vector2.ZERO, r + 5.0, 0, TAU, 72, Color("3a464b"), 4.0, true)
	draw_arc(Vector2.ZERO, r, -PI / 2.0 - 0.13, -PI / 2.0 + 0.13, 8, Color("ffc93c"), 25.0, true)
	for a in [0.12, PI - 0.12, PI / 2.0]:
		var d := Vector2.from_angle(a)
		draw_line(d * 22.0, d * (r - 10.0), Color("222c30"), 24.0, true)
		draw_line(d * 26.0, d * (r - 14.0), Color("56656b"), 5.0, true)
	draw_circle(Vector2.ZERO, 34.0, Color("1a2327"))
	draw_circle(Vector2.ZERO, 27.0, Color("2b383d"))
	draw_circle(Vector2.ZERO, 9.0, Color("ffc93c") if down else Color("9fb0b5"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
