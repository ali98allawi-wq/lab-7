extends Control
# شاشتين: لوگو الشركة على أسود لما تفتح اللعبة، وشاشة التحميل بالصورة والنصايح لما تدخل المدينة.
# مهم: boot.gd يقرا هذا الملف كنص بعد ما يركّب التحديث، فلا تضيف هنا preload لأي ملف ثاني

const GOLD := Color("ffc93c")
const TIPS := [
	"اسحب العصا لفوگ هواي وشيل إيدك، يركض وحده. المسها حتى يوگف",
	"دفعة خفيفة على العصا مشي، وللآخر ركض",
	"أيقونة الحركات بيها هوسة وچوبي وحركات حزينة. وإذا صاحبك يركص، اركص مثله",
	"بالماطور: السهم الي فوگ يرفع التاير الأمامي، والي جوّه يوگفك على الدواسات",
	"لف الستيرن شوية شوية، وعوفه يرجع وحده",
	"علّي مسجل السيارة وأصحابك يسمعونه لحد 20 متر",
	"سيارتك بعيدة؟ اطلب تكسي من الشغل أو الخريطة، ويوصلك لأي مكان",
	"انزل لشريعة الكرخ واعبر دجلة بالبلم",
	"تريد تعبر النهر ويه أصحابك؟ البلم ينتظرهم 12 ثانية",
	"قرّب من سيارة صاحبك وهو بيها، واضغط اركب وياه",
	"خلص بانزينك؟ وگّف واطلب سطحة توصلك للمحطة",
	"تسحب سيارة صاحبك؟ وگّف گدامه وارجع ليورا، واضغط اربط الحبل",
	"راس التريلة يسحب سيارة وماطور، بس محد يسحب الشاحنة",
	"الدائرة الصفرة تستلم منها، والخضرة توصل لها",
	"كل ما يطول المشوار تزيد الأجرة والخبرة",
	"سوق بهدوء ويه الراكب، الضربة تنزّل تقييمك وإكراميتك",
	"وصّل الطلب قبل ما يخلص الوقت حتى تاخذ إكرامية",
	"بالمعرض تگدر تتفاوض على سيارات الكراج برّه",
	"افحص المحرك والبدي قبل ما تشتري، السعر مو كلشي",
	"غسل السيارة وتصليحها قبل البيع يرفع سعرها",
	"الفيتر حمودي للتصليح، والحجي المحترف للتعديل",
	"الموسيقى تبقى بالسيارة وتخفت كل ما تبعد عنها",
	"تگدر تشغّل أغاني من جهازك وصاحبك يسمعها",
	"تعبت؟ احجز غرفة بفندق باب الشرجي ونام للصبح",
	"الدم يقل ويه الوقت والضربات، والأكل والشرب يرجّعه",
	"طاح دمك؟ عيادة طالب الممرض تعالجك",
	"الجنطة من محل الملابس تشيل 20 غرض، وبدونها ماي وغرض واحد بس",
	"خلي دبة بانزين وياك، تنفعك إذا خلص الخزان بالطريق",
	"كل يوم ثلاث مهمات، ولكل مهمة هدية تستلمها من أيقونة المهمات",
	"تگدر تبيع سيارتك لصاحبك أو تهديها، بس الاثنين لازم توقعون",
	"تحدى صاحبك بسباق وحطوا رهان من فلوس اللعبة",
	"اللعب سوا لحد 6 لاعبين على نفس الواي فاي أو الهوتسبوت",
	"اضغط الخريطة واختار مكان، والأسهم الصفرة توديك",
	"الناس ما يحچون وياك إلا إذا سلّمت عليهم أو كتبتلهم",
	"اللعبة ثگيلة؟ من الإعدادات خلي الرسم خفيف",
	"تگدر تغيّر حجم الأزرار ومكانها من إعدادات التحكم",
	"إذا بقيت واگف 4 ثواني، شخصيتك تسوي حركتها الي اخترتها",
]

var font: Font
var pic: TextureRect
var low: VBoxContainer
var line: Label
var bar: ProgressBar
var pct: Label
var tip_box: VBoxContainer
var tip: Label
var tip_t: float = 0.0
var order: Array = []
var panel: PanelContainer
var goal: float = 0.0
# load = شاشة التحميل بالصورة، وغيرها لوگو
var kind: String = "logo"
var mark: Mark
var ring: Ring
const INK := Color("0b0c10")


# اللوگو: الطابوق يطلع، الزقورة تصعد من وراه، وبعدها الأزرار تضوي وحدة وحدة
class Mark extends Control:
	var tex: Texture2D
	var t: float = 0.0
	const Z := Vector2(896, 632)
	const WALL := 382.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		t = float(Engine.get_meta("logo_t", 0.0))
		var im := Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://logo.img")) == OK:
			tex = ImageTexture.create_from_image(im)

	func _process(dt: float) -> void:
		t += minf(dt, 0.05)
		Engine.set_meta("logo_t", t)
		queue_redraw()

	func _out(a: float, b: float) -> float:
		var k: float = clampf((t - a) / (b - a), 0.0, 1.0)
		return 1.0 - pow(1.0 - k, 3.0)

	func _draw() -> void:
		if tex == null:
			return
		var s: float = minf(size.x * 0.52, size.y * 0.62 * Z.x / Z.y) / Z.x
		var o: Vector2 = (size - Z * s) / 2.0 - Vector2(0, size.y * 0.03)
		draw_set_transform(o, 0.0, Vector2(s, s))
		var w: float = _out(0.05, 0.6)
		var h: float = _out(0.45, 1.15)
		# الزقورة: نرسم الي طلع منها بس، فوگ خط الطابوق
		if h > 0.0:
			var up: float = WALL * h
			draw_texture_rect_region(tex, Rect2(0, WALL - up, Z.x, up), Rect2(0, 0, Z.x, up))
		if w > 0.0:
			var low: float = (1.0 - w) * 90.0
			draw_texture_rect_region(tex, Rect2(0, WALL + low, Z.x, Z.y - WALL), Rect2(0, WALL, Z.x, Z.y - WALL), Color(1, 1, 1, w))
		var c := Vector2(310, 500)
		for i in 8:
			var k: float = _out(1.1 + i * 0.09, 1.32 + i * 0.09)
			if k <= 0.0:
				continue
			# ومضة خفيفة لما يضوي الزر
			var fl: float = maxf(0.0, 1.0 - absf(t - 1.25 - i * 0.09) * 5.0)
			var col: Color = Color("12939c").lerp(Color("8ff4ff"), fl)
			col.a = k
			var dk := Color(Color("0b0c10"), k)
			if i < 4:
				var a: float = [0.0, PI / 2.0, PI, -PI / 2.0][i]
				var p := PackedVector2Array()
				var e := PackedVector2Array()
				for v in [Vector2(0, -84), Vector2(29, -42), Vector2(-29, -42)]:
					p.append(c + v.rotated(a))
				for v in [Vector2(0, -92), Vector2(37, -37), Vector2(-37, -37)]:
					e.append(c + v.rotated(a))
				draw_colored_polygon(e, dk)
				draw_colored_polygon(p, col)
			else:
				var q: Vector2 = [Vector2(584, 448), Vector2(638, 500), Vector2(584, 550), Vector2(532, 500)][i - 4]
				draw_circle(q, 28.0, dk)
				draw_circle(q, 21.0, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# دائرة تلف فوگ اليمين بشاشة التحميل
class Ring extends Control:
	var a: float = 0.0

	func _process(dt: float) -> void:
		a += dt * 4.2
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		draw_arc(c, 22.0, 0, TAU, 32, Color(1, 1, 1, 0.18), 6.0, true)
		draw_arc(c, 22.0, a, a + 1.7, 16, Color("ffc93c"), 6.0, true)


func setup(f: Font, k: String = "logo") -> void:
	font = f
	kind = k
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color("0a1a20") if kind == "load" else INK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	pic = TextureRect.new()
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pic)
	var b: PackedByteArray = FileAccess.get_file_as_bytes("res://boot.img") if kind == "load" else PackedByteArray()
	if b.size() > 100:
		var im := Image.new()
		if im.load_webp_from_buffer(b) == OK:
			pic.texture = ImageTexture.create_from_image(im)
	# تعتيم فوگ وجوّه حتى الكتابة تنقري
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.52, 0.8, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.07, 0.09, 0.72), Color(0.02, 0.07, 0.09, 0.0), Color(0.02, 0.07, 0.09, 0.0), Color(0.02, 0.07, 0.09, 0.86), Color(0.02, 0.07, 0.09, 0.97)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var sh := TextureRect.new()
	sh.texture = gt
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	sh.visible = kind == "load"
	if kind != "load":
		mark = Mark.new()
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(mark)
	var name_l: Label = _text(self, "مزاد السيارات", 58, GOLD)
	name_l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	name_l.offset_top = 14.0
	name_l.offset_bottom = 96.0
	name_l.visible = kind == "load"
	if kind == "load":
		ring = Ring.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		ring.offset_left = -90.0
		ring.offset_right = -26.0
		ring.offset_top = 22.0
		ring.offset_bottom = 86.0
		add_child(ring)
	low = VBoxContainer.new()
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.offset_left = 60.0
	low.offset_right = -60.0
	low.offset_top = -196.0
	low.offset_bottom = -22.0
	low.alignment = BoxContainer.ALIGNMENT_END
	low.add_theme_constant_override("separation", 8)
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(low)
	line = _text(low, "", 27 if kind == "load" else 20, Color.WHITE if kind == "load" else Color("8d959a"))
	var hold := CenterContainer.new()
	low.add_child(hold)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(860, 26) if kind == "load" else Vector2(420, 6)
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.step = 0.0
	for q in [["background", Color(1, 1, 1, 0.16)], ["fill", GOLD]]:
		var s := StyleBoxFlat.new()
		s.bg_color = q[1]
		s.set_corner_radius_all(13)
		bar.add_theme_stylebox_override(q[0], s)
	hold.add_child(bar)
	pct = _text(bar, "", 19, Color("0a1a20"))
	pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct.position = Vector2.ZERO
	pct.size = bar.custom_minimum_size
	tip_box = VBoxContainer.new()
	tip_box.add_theme_constant_override("separation", 0)
	low.add_child(tip_box)
	_text(tip_box, "هل تعرف؟", 20, GOLD)
	tip = _text(tip_box, "", 25, Color("e6f1f1"))
	pct.visible = kind == "load"
	tip_box.visible = kind == "load"
	bar.visible = false
	_tip()


# كم ثانية بقى للوگو حتى يكمل حركته
func left() -> float:
	return maxf(0.0, 2.1 - mark.t) if mark != null else 0.0


# صورة ثانية بدل الأصلية (لقطة من اللعبة)
func tag(t: String) -> void:
	var l: Label = _text(self, t, 18, Color("9fc3c7"))
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	l.position = Vector2(24, size.y - 40.0)


func _text(to: Node, t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if col != Color("0a1a20"):
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
	to.add_child(l)
	return l


# كل الكتابات تطلع مرة وحدة بترتيب عشوائي، وبعدها تنخلط من جديد
func _tip() -> void:
	if order.is_empty():
		for i in TIPS.size():
			order.append(i)
		order.shuffle()
	tip.text = TIPS[order.pop_back()]
	tip_t = 4.2


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	bar.value = lerpf(bar.value, goal, minf(1.0, dt * 10.0))
	tip_t -= dt
	if tip_t <= 0.0:
		_tip()
	tip.modulate.a = clampf(minf(tip_t, 4.2 - tip_t) * 4.0, 0.0, 1.0)


func say(t: String) -> void:
	line.text = t


# من 0 إلى 1. أقل من صفر يخفي الشريط
func progress(k: float) -> void:
	bar.visible = k >= 0.0
	goal = clampf(k, 0.0, 1.0) * 100.0
	if goal < bar.value:
		bar.value = goal
	pct.text = "%d%%" % roundi(goal)
	pct.add_theme_color_override("font_color", Color("0a1a20") if goal > 52.0 else Color.WHITE)


func _close_panel() -> void:
	if panel != null:
		panel.queue_free()
		panel = null


func _card(title: String, col: Color) -> VBoxContainer:
	_close_panel()
	panel = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.12, 0.15, 0.93)
	s.border_color = Color(1.0, 0.79, 0.24, 0.55)
	s.set_border_width_all(2)
	s.set_corner_radius_all(22)
	s.content_margin_left = 30
	s.content_margin_right = 30
	s.content_margin_top = 12
	s.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", s)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -20.0
	panel.offset_top = -20.0
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_text(box, title, 36, col)
	return box


func _btn(to: Node, t: String, col: Color, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(300, 68)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 28)
	for n in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = col.darkened(0.18) if n == "pressed" else col
		s.set_corner_radius_all(16)
		b.add_theme_stylebox_override(n, s)
	b.pressed.connect(cb)
	to.add_child(b)


func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	return row


# بطاقة التحديث: عنوان، الجديد على عمودين، وزرين
func offer(nm: String, notes: Array, kb: int, need_apk: bool, yes: Callable, no: Callable) -> void:
	low.visible = false
	var box: VBoxContainer = _card("تحديث جديد %s" % nm, GOLD)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	box.add_child(cols)
	var half: int = ceili(notes.size() / 2.0) if notes.size() > 3 else notes.size()
	var parts: Array = [notes.slice(half), notes.slice(0, half)] if notes.size() > 3 else [notes]
	for p in parts:
		var c := VBoxContainer.new()
		c.custom_minimum_size = Vector2(530, 0)
		c.add_theme_constant_override("separation", 5)
		cols.add_child(c)
		for n in p:
			var l: Label = _text(c, "• " + str(n), 21, Color.WHITE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if parts.size() > 1 else HORIZONTAL_ALIGNMENT_CENTER
	if need_apk:
		_text(box, "هذا التحديث يحتاج تنصيب التطبيق الجديد", 25, Color("ff9a7a"))
		_btn(_row(box), "كمّل اللعب", Color("0c8f92"), no)
		return
	var row: HBoxContainer = _row(box)
	_btn(row, "بعدين", Color("0c6b70"), no)
	_btn(row, "حدّث الآن (%d KB)" % kb, Color("e8432e"), yes)


# رجوع لشاشة الانتظار
func waiting(t: String) -> void:
	_close_panel()
	low.visible = true
	say(t)


func trouble(t: String, again: Callable, play: Callable) -> void:
	low.visible = false
	var box: VBoxContainer = _card(t, Color("ff9a7a"))
	var row: HBoxContainer = _row(box)
	_btn(row, "كمّل اللعب", Color("0c6b70"), play)
	_btn(row, "جرّب مرة ثانية", Color("e8432e"), again)


# زر صغير بالزاوية: العب بدون ما تنتظر
func skip(cb: Callable) -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2(24, 22)
	add_child(c)
	_btn(c, "العب بدون تحديث", Color(0.05, 0.42, 0.44, 0.9), cb)
	c.get_child(0).custom_minimum_size = Vector2(230, 56)
	c.get_child(0).add_theme_font_size_override("font_size", 22)
	set_meta("skip", c)


func no_skip() -> void:
	if has_meta("skip"):
		get_meta("skip").queue_free()
		remove_meta("skip")
