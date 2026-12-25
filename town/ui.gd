extends Control
# كل القوائم: نفس الشكل والألوان. لوحة على اليمين، والمعروض يبقى مبين على اليسار

const Cars = preload("res://cars.gd")
const Data = preload("res://goods.gd")
const INK := Color("0e1217")
const BOX := Color("1a2028")
const BOX2 := Color("242c36")
const LINE := Color("37424f")
const TXT := Color("f3f5f7")
const SUB := Color("9aa7b4")
const GOLD := Color("ffc233")
const GREEN := Color("2fbf71")
const RED := Color("e5484d")

var game: Node = null
var font: Font
var icons: Texture2D
var ic: Dictionary = {}
var icn: int = 10
var icz: float = 112.0
var win: Control = null
var kind: String = ""
var tips: VBoxContainer
var veil: ColorRect
var bigl: Control = null
var on_close: Callable = Callable()
var menu_a: float = 0.0
var bar: ProgressBar = null
var spot: Dictionary = {}
var spot_i: int = -1
var faces: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	font = load("res://font.ttf")
	icons = load("res://data/icons.png")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	icn = int(j["n"])
	icz = float(j["z"])
	for i in j["k"].size():
		ic[j["k"][i]] = i
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 22
	theme = th
	tips = VBoxContainer.new()
	tips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tips.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tips.anchor_left = 0.5
	tips.anchor_right = 0.5
	tips.offset_left = -330
	tips.offset_right = 330
	tips.offset_top = 82
	tips.alignment = BoxContainer.ALIGNMENT_BEGIN
	tips.add_theme_constant_override("separation", 8)
	tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tips.z_index = 5
	add_child(tips)
	veil = ColorRect.new()
	veil.color = Color(0.02, 0.025, 0.035, 0.0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.z_index = 6
	add_child(veil)


func busy_dark() -> bool:
	return veil.color.a > 0.3


func busy() -> bool:
	return win != null or veil.color.a > 0.3


# ============ قطع الواجهة ============

func sb(c: Color, r: int = 14, line: Color = Color.TRANSPARENT, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.2
	if line.a > 0.0:
		s.border_color = line
		s.set_border_width_all(2)
	return s


func pic(k: String, z: float, col: Color = Color.WHITE) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = icons
	var i: int = ic.get(k, 0)
	a.region = Rect2(Vector2(i % icn, i / icn) * icz, Vector2(icz, icz))
	var t := TextureRect.new()
	t.texture = a
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(z, z)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = col
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func lab(p: Node, t: String, z: int = 22, col: Color = TXT, al: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", z)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = al
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return l


func btn(p: Node, t: String, cb: Callable, col: Color = GOLD, ink: Color = INK, k: String = "", h: float = 58.0, z: int = 22) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	for q in [["normal", col], ["hover", col], ["pressed", col.lightened(0.22)], ["disabled", Color(col, 0.35)]]:
		b.add_theme_stylebox_override(q[0], sb(q[1], 14, Color.TRANSPARENT, 8))
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		cb.call())
	var r := HBoxContainer.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(r)
	if k != "":
		r.add_child(pic(k, h * 0.5, ink))
	if t != "":
		lab(r, t, z, ink, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(b)
	return b


func row(p: Node, gap: int = 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(r)
	return r


func col(p: Node, gap: int = 10) -> VBoxContainer:
	var r := VBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(r)
	return r


func grid(p: Node, n: int, gap: int = 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = n
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(g)
	return g


func close() -> void:
	if win != null:
		win.queue_free()
		win = null
	kind = ""
	_tips_at(true)
	game.stage_clear()
	if on_close.is_valid():
		var c: Callable = on_close
		on_close = Callable()
		c.call()
	if game.mode != "menu":
		game.pad.visible = true
		game.pad.clear()


# لوحة: w عرضها، وترجع العمود الي ينتحط بيه الشغل
func open(k: String, title_t: String, icon_k: String, w: float = 560.0, tint: Color = GOLD, back: Callable = Callable()) -> VBoxContainer:
	if win != null:
		win.queue_free()
	kind = k
	game.pad.visible = false
	game.pad.clear()
	win = Control.new()
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(win)
	move_child(win, 0)
	var full: bool = w <= 0.0
	var sh := ColorRect.new()
	sh.color = Color(0.02, 0.03, 0.04, 0.72 if full else 0.0)
	sh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(sh)
	var p := PanelContainer.new()
	p.layout_direction = Control.LAYOUT_DIRECTION_LTR
	p.add_theme_stylebox_override("panel", sb(Color(INK, 0.93), 22, Color(LINE, 0.8), 18))
	if full:
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.offset_left = 34
		p.offset_right = -34
	else:
		p.anchor_left = 1.0
		p.anchor_right = 1.0
		p.anchor_top = 0.0
		p.anchor_bottom = 1.0
		p.offset_left = -maxf(w, 660.0) - 20.0
		p.offset_right = -20.0
	p.offset_top = 18
	p.offset_bottom = -18
	win.add_child(p)
	var v := col(p, 12)
	v.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_tips_at(full)
	if not full:
		var mid: float = clampf((1.0 - (maxf(w, 660.0) + 20.0) / win.get_viewport_rect().size.x) * 0.5, 0.17, 0.3)
		tips.anchor_left = mid
		tips.anchor_right = mid
	if bigl != null and is_instance_valid(bigl):
		bigl.queue_free()
	var h := row(v, 9)
	h.custom_minimum_size.y = 52
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(tint, 14, Color.TRANSPARENT, 8))
	bx.custom_minimum_size = Vector2(50, 50)
	bx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bx.add_child(pic(icon_k, 32, INK))
	h.add_child(bx)
	lab(h, title_t, 28)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	if game.mode != "menu":
		var m := PanelContainer.new()
		m.add_theme_stylebox_override("panel", sb(BOX, 14, Color.TRANSPARENT, 10))
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mr := row(m, 6)
		mr.add_child(pic("cash", 24, Color("7ee2a0")))
		lab(mr, Data.full(int(game.S["money"])), 20)
		h.add_child(m)
	var bg := btn(h, "", func() -> void: game.rec.send(), BOX2, SUB, "bug", 50.0)
	bg.size_flags_horizontal = Control.SIZE_SHRINK_END
	bg.custom_minimum_size = Vector2(56, 50)
	bg.name = "bug"
	var x := btn(h, "", back if back.is_valid() else close, BOX2, TXT, "back" if back.is_valid() else "close", 50.0)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	x.custom_minimum_size = Vector2(56, 50)
	x.name = "close"
	return v


func scroll(p: Node, gap: int = 10) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.scroll_deadzone = 14
	p.add_child(s)
	var v := col(s, gap)
	return v


# سطر بضاعة: أيقونة، اسم ووصف، وزر السعر
func item(p: Node, k: String, nm: String, desc: String, price: String, cb: Callable, tint: Color = GOLD, on: bool = true, hue: Color = GREEN) -> Button:
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 12))
	bx.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(bx)
	var r := row(bx, 14)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	var i := PanelContainer.new()
	i.add_theme_stylebox_override("panel", sb(Color(tint, 0.18), 14, Color.TRANSPARENT, 8))
	i.add_child(pic(k, 40, tint))
	i.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_child(i)
	var v := col(r, 0)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	lab(v, nm, 23)
	if desc != "":
		var d := lab(v, desc, 17, SUB)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 120
	var b := btn(r, price, cb, hue, Color.WHITE if hue != GOLD else INK, "", 50.0, 19)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(134, 50)
	b.disabled = not on
	return b


# ============ إشعارات ============

# الإشعارات بالنص، ومن تنفتح لوحة تنزاح لليسار حتى ما تغطيها
func _tips_at(mid: bool) -> void:
	var a: float = 0.5 if mid else 0.26
	tips.anchor_left = a
	tips.anchor_right = a
	tips.offset_left = -330
	tips.offset_right = 330


func toast(t: String, bad: bool = false) -> void:
	if game.rec != null:
		game.rec.ev("toast", t)
	while tips.get_child_count() > 2:
		var o: Node = tips.get_child(0)
		tips.remove_child(o)
		o.queue_free()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(INK, 0.88), 16, RED if bad else Color(GOLD, 0.7), 12))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := row(p, 10)
	r.layout_direction = Control.LAYOUT_DIRECTION_RTL
	r.add_child(pic("info", 24, RED if bad else GOLD))
	var l := lab(r, t, 21)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	tips.add_child(p)
	var w: Tween = p.create_tween()
	p.modulate.a = 0.0
	w.tween_property(p, "modulate:a", 1.0, 0.18)
	w.tween_interval(3.4)
	w.tween_property(p, "modulate:a", 0.0, 0.4)
	w.tween_callback(p.queue_free)


func big(a: String, b: String) -> void:
	if bigl != null and is_instance_valid(bigl):
		bigl.queue_free()
	var v := VBoxContainer.new()
	bigl = v
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.anchor_top = 0.30
	v.anchor_bottom = 0.30
	v.anchor_left = 0.0
	v.anchor_right = 1.0
	v.offset_left = 0
	v.offset_right = 0
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	for q in [[a, 54, GOLD], [b, 26, TXT]]:
		var l := lab(v, q[0], q[1], q[2], HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	v.modulate.a = 0.0
	var w: Tween = v.create_tween()
	w.tween_property(v, "modulate:a", 1.0, 0.25)
	w.tween_interval(2.2)
	w.tween_property(v, "modulate:a", 0.0, 0.5)
	w.tween_callback(v.queue_free)


# تعتيم قصير، والشغل يصير والشاشة سودة
func dark(t: String, mid: Callable) -> void:
	game.pad.clear()
	var l := lab(veil, t, 40, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.modulate.a = 0.0
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var w: Tween = create_tween()
	w.tween_property(veil, "color:a", 1.0, 0.35)
	w.parallel().tween_property(l, "modulate:a", 1.0, 0.35)
	w.tween_interval(0.35)
	w.tween_callback(mid)
	w.tween_interval(0.35)
	w.tween_property(veil, "color:a", 0.0, 0.45)
	w.parallel().tween_property(l, "modulate:a", 0.0, 0.3)
	w.tween_callback(func() -> void:
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.queue_free())


func ask(a: String, b: String, yes: String, cb: Callable, no: Callable = Callable()) -> void:
	var was: Control = win
	win = null
	if was != null:
		was.queue_free()
	kind = "ask"
	game.pad.visible = false
	game.pad.clear()
	win = Control.new()
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(win)
	move_child(win, 0)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(INK, 0.95), 22, LINE, 24))
	p.custom_minimum_size.x = 520
	c.add_child(p)
	var v := col(p, 14)
	lab(v, a, 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	if b != "":
		var l := lab(v, b, 21, TXT, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var r := row(v, 12)
	btn(r, yes, func() -> void:
		close()
		cb.call(), GREEN, Color.WHITE).name = "yes"
	btn(r, "لا", func() -> void:
		close()
		if no.is_valid():
			no.call(), BOX2, TXT).name = "no"


# ============ البداية ============

func loading(k: float) -> void:
	if bar == null:
		win = Control.new()
		win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		win.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(win)
		var bg := ColorRect.new()
		bg.color = Color("0c1016")
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		win.add_child(bg)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		v.offset_left = -240
		v.offset_right = 240
		v.offset_top = -70
		v.offset_bottom = 70
		v.add_theme_constant_override("separation", 18)
		win.add_child(v)
		lab(v, "مزاد السيارات", 52, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		bar = ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size.y = 12
		bar.add_theme_stylebox_override("background", sb(BOX2, 6, Color.TRANSPARENT, 0))
		bar.add_theme_stylebox_override("fill", sb(GOLD, 6, Color.TRANSPARENT, 0))
		v.add_child(bar)
		lab(v, "نجهز المدينة", 21, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	bar.value = k


func title() -> void:
	if win != null:
		win.queue_free()
	bar = null
	kind = "title"
	game.pad.visible = false
	win = Control.new()
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(win)
	move_child(win, 0)
	var g := TextureRect.new()
	var gr := GradientTexture2D.new()
	gr.fill_from = Vector2(1, 0)
	gr.fill_to = Vector2(0.25, 0)
	var gd := Gradient.new()
	gd.colors = PackedColorArray([Color(0.02, 0.03, 0.05, 0.86), Color(0.02, 0.03, 0.05, 0.0)])
	gr.gradient = gd
	g.texture = gr
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(g)
	var v := VBoxContainer.new()
	var hold := PanelContainer.new()
	hold.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hold.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hold.anchor_left = 1.0
	hold.anchor_right = 1.0
	hold.anchor_bottom = 1.0
	hold.offset_left = -470
	hold.offset_right = -56
	hold.offset_top = 70
	hold.offset_bottom = -50
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.layout_direction = Control.LAYOUT_DIRECTION_RTL
	win.add_child(hold)
	hold.add_child(v)
	lab(v, "مزاد السيارات", 62, GOLD)
	lab(v, "المدينة الجديدة", 26, TXT)
	var sp := Control.new()
	sp.custom_minimum_size.y = 22
	v.add_child(sp)
	var b := btn(v, "ابدي اللعب" if not game.S["made"] else "كمّل اللعب", func() -> void:
		if not game.acc.asked and not game.acc.on():
			account("")
		else:
			play(), GOLD, INK, "car", 74.0, 30)
	b.name = "play"
	var a: String = game.acc.title()
	btn(v, a, func() -> void: account(""), Color(BOX2, 0.92), TXT, "user").name = "acc"
	btn(v, "الإعدادات", func() -> void: settings("screen"), Color(BOX2, 0.92), TXT, "gear").name = "set"
	var r := row(v, 12)
	btn(r, "تحديث", func() -> void: game.live.press(), GREEN if game.live.has() else Color(BOX2, 0.92), TXT, "update", 52.0, 19).name = "update"
	btn(r, "إرسال الأخطاء", func() -> void: game.rec.send(), Color(BOX2, 0.92), TXT, "bug", 52.0, 19).name = "bug"
	lab(v, "نسخة " + game.live.name_v(), 16, SUB)
	game.snd.level("menu", 0.5, 1.0)


func play() -> void:
	dark("", func() -> void:
		if win != null:
			win.queue_free()
			win = null
		kind = ""
		game.begin())


# كاميرا البداية: تلف على المدينة بهدوء
func menu_cam(dt: float) -> void:
	menu_a += dt * 0.022
	var c := Vector3(-20, 0, 60)
	var e: Vector3 = c + Vector3(cos(menu_a + 1.1) * 330.0, 92.0, sin(menu_a + 1.1) * 330.0)
	game.cam.fov = 48.0
	game.cam.look_at_from_position(e, c + Vector3(0, 16, 0))


func welcome() -> void:
	var v := open("welcome", "هلا بيك بالمدينة", "home", 600.0)
	var s := scroll(v)
	for q in [["pad", "الحركة", "حرّك العصا: شوية يمشي، أكثر يهرول، وللآخر يركض"], ["pin", "الدوائر الملونة", "كل محل گدامه دائرة بلونه. ادخلها وتطلعلك القائمة"], ["car", "سيارتك", "مركونة قريب منك. قرّب منها واضغط زر السيارة"], ["jobs", "الفلوس", "روح لمكتب التوصيل، أو من القائمة اختار شغل"], ["bed", "الفندق", "أجّر غرفة أو اشتريها، وبعدها اختار رقمها وتدخل"]]:
		item(s, q[0], q[1], q[2], "", func() -> void: pass, GOLD).get_parent().get_child(2).visible = false
	btn(v, "يلا نبدي", close, GREEN, Color.WHITE)


# ============ القائمة الرئيسية ============

func menu() -> void:
	var v := open("menu", "القائمة", "menu", 620.0)
	var s := scroll(v, 12)
	var g := grid(s, 3, 12)
	for q in [["map", "الخريطة", "map", map], ["bag", "الجنطة", "bag", bag], ["cars", "سياراتي", "car", garage], ["jobs", "الشغل", "jobs", work], ["task", "مهمات اليوم", "task", tasks], ["acts", "حركات", "dance", acts], ["guide", "شلون ألعب", "info", welcome], ["acc", "حسابي", "user", func() -> void: account("")], ["set", "الإعدادات", "gear", func() -> void: settings("screen")]]:
		_tile(g, q[1], q[2], q[3]).name = q[0]
	var r := row(v, 12)
	btn(r, "رجّعني للشارع", func() -> void:
		close()
		unstick(), BOX2, TXT, "flip", 54.0, 20)
	btn(r, "اطلع للبداية", func() -> void:
		game.save()
		close()
		game.jobs.cancel("")
		game.get_tree().reload_current_scene(), BOX2, TXT, "exit", 54.0, 20)


func _tile(p: Node, t: String, k: String, cb: Callable, col_: Color = GOLD, h: float = 124.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", sb(BOX, 18))
	b.add_theme_stylebox_override("hover", sb(BOX, 18))
	b.add_theme_stylebox_override("pressed", sb(BOX2, 18, GOLD))
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		cb.call())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var i := pic(k, h * 0.40, col_)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	lab(v, t, 20, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(b)
	return b


func unstick() -> void:
	if game.mode == "boat":
		game.mode = "walk"
		game.boat = null
		game.pad.driving = false
	var r: Array = game.free_curb(game.here(), game.car if game.mode == "drive" else null)
	if game.mode == "drive":
		game.car.linear_velocity = Vector3.ZERO
		game.car.global_transform = Transform3D(Basis(Vector3.UP, r[1]), r[0] + Vector3(0, 0.4, 0))
		game.car.reset_physics_interpolation()
	elif game.mode == "walk":
		game.put_me(r[0] + Vector3(0, 0.2, 0), r[1])


# ============ الجنطة ============

func bag() -> void:
	var v := open("bag", "الجنطة", "bag", 560.0)
	var s := scroll(v)
	var n: int = 0
	for k in Data.ITEMS:
		var c: int = int(game.S["bag"].get(k, 0))
		if c <= 0:
			continue
		n += 1
		var d: Array = Data.ITEMS[k]
		item(s, d[1], "%s  ×%d" % [d[0], c], d[4], "استعمل", func() -> void: use(k), GOLD).name = k
	if n == 0:
		lab(s, "الجنطة فارغة. اشتري من السوبرماركت أو الصيدلية", 21, SUB, HORIZONTAL_ALIGNMENT_CENTER)


func use(k: String) -> void:
	var d: Array = Data.ITEMS[k]
	if k in ["can", "tools"]:
		var c: Node = game.car if game.mode == "drive" else game.near_car()
		if c == null or not c.has_meta("card"):
			toast("قرّب من سيارتك أول", true)
			return
		var q: Dictionary = c.get_meta("card")
		if k == "can":
			q["f"] = minf(1.0, float(q["f"]) + 0.34)
			toast("عبيت ثلث التانكي")
		else:
			q["e"] = minf(1.0, float(q["e"]) + 0.30)
			toast("تصلحت السيارة شوية")
	else:
		if float(game.S["hp"]) >= 99.5:
			toast("دمك كامل")
			return
		game.heal(float(d[3]))
		game.snd.hit("eat", 1.0)
		if game.mode == "walk" and k in ["water", "cola", "tea"]:
			game.me.act("drink_m")
	count("use", 1)
	game.S["bag"][k] = int(game.S["bag"][k]) - 1
	if int(game.S["bag"][k]) <= 0:
		game.S["bag"].erase(k)
	bag()


# ============ سياراتي ============

func garage() -> void:
	var v := open("garage", "سياراتي", "car", 580.0, GOLD, menu)
	var s := scroll(v)
	for i in game.S["cars"].size():
		var q: Dictionary = game.S["cars"][i]
		var d: Dictionary = Cars.DATA[q["k"]]
		var here: bool = false
		for c in game.fleet:
			if c.has_meta("card") and c.get_meta("card") == q:
				here = true
		item(s, "car", d["n"], "بانزين %d%%   حالتها %d%%   نظافة %d%%" % [int(float(q["f"]) * 100.0), int(float(q["e"]) * 100.0), int(float(q["d"]) * 100.0)], "دليني عليها" if here else "استدعيها\n50 ألف", func() -> void:
			if here:
				for c in game.fleet:
					if c.has_meta("card") and c.get_meta("card") == q:
						game.nav.go(c.global_position, "سيارتك", "car")
				close()
			elif game.mode == "drive":
				toast("انزل من السيارة أول", true)
			elif game.call_car(i):
				close()
				toast("سيارتك وصلت يمك"), Color(str(q["c"])).lightened(0.25), true, GREEN if not here else Color("3b82f6"))
	lab(v, "تشتري سيارات جديدة من معارض الحبيبية", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ حركات ============

func acts() -> void:
	var v := open("acts", "حركات ورقصات", "dance", 600.0)
	var s := scroll(v, 12)
	var g := grid(s, 3, 12)
	for q in Data.ACTS:
		_tile(g, q[1], q[2], func() -> void:
			close()
			if q[0] == "shake1":
				if not game.life.shake():
					toast("قرّب من شخص حتى تسلم عليه")
			else:
				game.me.act(q[0])).name = q[0]


# ============ مهمات اليوم ============
const TASKS := [["job", 3, "خلّص 3 طلبات توصيل أو تكسي", "jobs", 150], ["buy", 2, "اشتري غرضين من المحلات", "market", 60], ["wash", 1, "اغسل سيارتك", "wash", 50]]


func count(k: String, n: int) -> void:
	var t: Dictionary = game.S["tasks"]
	t[k] = int(t.get(k, 0)) + n


func gifts() -> int:
	var n: int = 0
	for q in TASKS:
		if q[1] > 0 and int(game.S["tasks"].get(q[0], 0)) >= q[1] and not game.S["tasks"].has("got_" + q[0]):
			n += 1
	return n


func tasks() -> void:
	var v := open("tasks", "مهمات اليوم", "task", 580.0)
	var s := scroll(v)
	for q in TASKS:
		if q[1] <= 0:
			continue
		var c: int = mini(q[1], int(game.S["tasks"].get(q[0], 0)))
		var got: bool = game.S["tasks"].has("got_" + q[0])
		item(s, q[3], q[2], "%d من %d" % [c, q[1]], "خلصت" if got else ("خذ %s" % Data.cash(q[4])), func() -> void:
			game.S["tasks"]["got_" + q[0]] = 1
			game.earn(q[4], 25, "هدية المهمة")
			tasks(), GOLD, c >= q[1] and not got)
	lab(v, "المهمات تتجدد كل يوم باللعبة", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ الشغل ============

func work() -> void:
	var v := open("work", "مكتب الشغل", "jobs", 580.0, Color("ff9d2e"))
	var s := scroll(v)
	for k in game.jobs.KINDS:
		var d: Array = game.jobs.KINDS[k]
		var here: bool = game.jobs.busy() and game.jobs.now["k"] == k
		item(s, d[1], d[0], d[2], "إلغاء" if here else "ابدي", func() -> void:
			close()
			if here:
				game.jobs.cancel("انلغى الشغل")
			else:
				game.jobs.start(k), Color("ff9d2e"), true, RED if here else GREEN).name = k
	lab(v, "خلصت %d طلب لحد هسه" % int(game.S["jobs"]), 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ المحلات ============

func shop(s: Dictionary, i: int) -> void:
	spot = s
	spot_i = i
	match str(s["k"]):
		"hotel":
			hotel()
		"cars":
			dealer(0)
		"clothes":
			wear(maxi(0, _look_i(str(game.S["av"]))))
		"clinic":
			clinic()
		"fix":
			fix()
		"wash":
			wash()
		"gas":
			gas()
		"tune":
			tune()
		"jobs":
			work()
		_:
			goods()


func _head() -> Array:
	return Data.SHOPS[spot["k"]]


func goods() -> void:
	var h: Array = _head()
	var nm: String = {"s_cafe": "كوفي الضفة", "s_sweet": "حلويات العائلة", "s_food": "مطعم شط العرب"}.get(str(spot["b"]), h[0])
	var tint := Color(str(h[2]))
	var v := open("goods", nm, h[1], 580.0, tint)
	var s := scroll(v)
	var l: Array = h[3]
	if spot["b"] == "s_cafe":
		l = ["tea", "cake", "cola", "water"]
	elif spot["b"] == "s_sweet":
		l = ["cake", "tea", "fruit"]
	for k in l:
		var d: Array = Data.ITEMS[k]
		var c: int = int(game.S["bag"].get(k, 0))
		item(s, d[1], d[0] + ("   عندك %d" % c if c > 0 else ""), d[4], Data.cash(d[2]), func() -> void:
			if game.pay(d[2]):
				game.S["bag"][k] = int(game.S["bag"].get(k, 0)) + 1
				count("buy", 1)
				goods()
				toast("%s انحطت بالجنطة" % d[0]), tint).name = k
	lab(v, "الي تشتريه ينحط بالجنطة، وتستعمله منها", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


func clinic() -> void:
	var h: Array = _head()
	var v := open("clinic", h[0], h[1], 560.0, Color(str(h[2])))
	var s := scroll(v)
	var hp: float = game.S["hp"]
	lab(s, "دمك هسه %d من 100" % int(hp), 26, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	for q in [["band", "علاج سريع", "يرجع 40 من دمك", 15, 40.0], ["clinic", "علاج كامل", "يرجع دمك كله", 35, 100.0]]:
		item(s, q[0], q[1], q[2], Data.cash(q[3]), func() -> void:
			if game.pay(q[3]):
				game.heal(q[4])
				clinic()
				toast("سلامات"), Color(str(h[2])), hp < 99.5)


func fix() -> void:
	var q: Dictionary = game.card()
	var v := open("fix", _head()[0], "fix", 560.0, Color("ffb020"))
	var s := scroll(v)
	var need: float = 1.0 - float(q.get("e", 1.0))
	var p: int = maxi(5, int(need * float(Cars.DATA[game.car.kind]["v"]) * 9.0 + need * 120.0))
	lab(s, "حالة السيارة %d%%" % int(float(q.get("e", 1.0)) * 100.0), 26, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	item(s, "fix", "تصليح كامل", "الماكنة والبدي يرجعون جداد", Data.cash(p), func() -> void:
		if game.pay(p):
			q["e"] = 1.0
			q["b"] = 1.0
			game.snd.hit("weld", 1.0)
			fix()
			toast("سيارتك صارت مثل الجديدة"), Color("ffb020"), need > 0.01).name = "fix"


func wash() -> void:
	var q: Dictionary = game.card()
	var v := open("wash", _head()[0], "wash", 560.0, Color("39b6ff"))
	var s := scroll(v)
	lab(s, "نظافة السيارة %d%%" % int(float(q.get("d", 1.0)) * 100.0), 26, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	item(s, "wash", "غسل كامل", "رغوة وماي وتنشيف", Data.cash(12), func() -> void:
		if game.pay(12):
			q["d"] = 1.0
			count("wash", 1)
			_repaint(q)
			wash()
			toast("سيارتك تلمع"), Color("39b6ff"), float(q.get("d", 1.0)) < 0.97).name = "wash"


func _repaint(q: Dictionary) -> void:
	var m: ShaderMaterial = game.car.model.get_meta("mat")
	m.set_shader_parameter("dirt", clampf(1.0 - float(q["d"]) * 1.25, 0.0, 1.0) * 0.85)


func gas() -> void:
	var q: Dictionary = game.card()
	var v := open("gas", _head()[0], "fuel", 560.0, Color("ff4d3d"))
	var s := scroll(v)
	var f: float = float(q.get("f", 1.0))
	lab(s, "التانكي %d%%" % int(f * 100.0), 26, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	for z in [[1.0, "فل التانكي"], [0.5, "نص تانكي"], [0.25, "ربع تانكي"]]:
		var add: float = minf(z[0], 1.0 - f)
		var p: int = maxi(1, int(ceilf(add * 40.0)))
		item(s, "fuel", z[1], "يضيف %d%%" % int(add * 100.0), Data.cash(p), func() -> void:
			if game.pay(p):
				q["f"] = minf(1.0, float(q["f"]) + add)
				gas()
				toast("تعبّى البانزين"), Color("ff4d3d"), add > 0.01)
	item(s, "can", "دبة بانزين", "تنفعك إذا خلص بالطريق", Data.cash(18), func() -> void:
		if game.pay(18):
			game.S["bag"]["can"] = int(game.S["bag"].get("can", 0)) + 1
			toast("انحطت بالجنطة"), Color("ff4d3d"))


# ============ معرض السيارات ============
var pick_i: int = 0
var pick_c: int = 0


func dealer(i: int) -> void:
	pick_i = posmod(i, Data.CARS.size())
	var k: String = Data.CARS[pick_i]
	var d: Dictionary = Cars.DATA[k]
	var h: Array = _head()
	var hex: String = Data.COLORS[pick_c] if k != "taxi" else ""
	game.stage_show("car", {"k": k, "c": hex if hex != "" else "e0a010"}, spot)
	var v := open("cars", h[0], h[1], 600.0, Color(str(h[2])))
	var r := row(v)
	var a := btn(r, "", func() -> void: dealer(pick_i - 1), BOX2, TXT, "right", 56.0)
	a.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	a.custom_minimum_size.x = 64
	var c := col(r, 0)
	lab(c, d["n"], 32, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	lab(c, "%s   %d من %d" % [d["t"], pick_i + 1, Data.CARS.size()], 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var b := btn(r, "", func() -> void: dealer(pick_i + 1), BOX2, TXT, "left", 56.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 64
	b.name = "next"
	var s := scroll(v)
	for q in [["السرعة", float(d["mx"]) / 300.0, "%d كم/س" % int(d["mx"])], ["التسارع", float(d["acc"]) / 11.0, "%.1f" % float(d["acc"])], ["الحجم", float(d["l"]) / 2.9, "%.1f متر" % (float(d["l"]) * 2.0)]]:
		_stat(s, q[0], q[1], q[2])
	if k != "taxi":
		lab(s, "اللون", 20, SUB)
		_colors(s, pick_c, func(x: int) -> void:
			pick_c = x
			dealer(pick_i))
	var p: int = Data.car_price(k, Cars.DATA)
	btn(v, "اشتري   %s" % Data.cash(p), func() -> void:
		if game.pay(p):
			var q: Dictionary = {"k": k, "c": hex if hex != "" else "e0a010", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.6, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
			game.S["cars"].append(q)
			game.S["cur"] = game.S["cars"].size() - 1
			game.stage_clear()
			close()
			var f := Vector3(sin(float(spot["yaw"])), 0, cos(float(spot["yaw"])))
			game.spawn_car(q, Vector3(spot["p"][0], 0.3, spot["p"][1]) + f * 4.4, float(spot["yaw"]) + PI / 2.0)
			game.add_xp(60)
			big("مبروك السيارة", d["n"])
			game.save(), GREEN, Color.WHITE, "car", 62.0, 24).name = "buy"
	if game.S["cars"].size() > 1:
		btn(v, "بيع سيارة من عندك", sell, BOX2, TXT, "swap", 50.0, 19).name = "sell"


func sell() -> void:
	game.stage_clear()
	var v := open("sell", "بيع سيارة", "swap", 560.0, GOLD, func() -> void: dealer(pick_i))
	var s := scroll(v)
	for i in game.S["cars"].size():
		var q: Dictionary = game.S["cars"][i]
		var p: int = Data.sell_price(q, Cars.DATA)
		item(s, "car", Cars.DATA[q["k"]]["n"], "حالتها %d%%" % int(float(q["e"]) * 100.0), Data.cash(p), func() -> void:
			ask("تبيعها؟", "%s بـ %s" % [Cars.DATA[q["k"]]["n"], Data.cash(p)], "اي، بيعها", func() -> void:
				for c in game.fleet.duplicate():
					if c.has_meta("card") and c.get_meta("card") == q:
						game.fleet.erase(c)
						c.queue_free()
				game.S["cars"].erase(q)
				game.S["cur"] = 0
				game.earn(p, 10, "انباعت"), sell), Color(str(q["c"])).lightened(0.25), game.S["cars"].size() > 1)


func _stat(p: Node, t: String, k: float, val: String) -> void:
	var r := row(p, 12)
	var l := lab(r, t, 20, SUB)
	l.custom_minimum_size.x = 92
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.value = clampf(k, 0.03, 1.0)
	b.custom_minimum_size.y = 10
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", sb(BOX2, 5, Color.TRANSPARENT, 0))
	b.add_theme_stylebox_override("fill", sb(GOLD, 5, Color.TRANSPARENT, 0))
	r.add_child(b)
	var v := lab(r, val, 19, TXT, HORIZONTAL_ALIGNMENT_RIGHT)
	v.custom_minimum_size.x = 104


func _colors(p: Node, now: int, cb: Callable) -> void:
	var g := grid(p, 5, 10)
	for i in Data.COLORS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		for q in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(q, sb(Color(str(Data.COLORS[i])), 12, GOLD if i == now else LINE))
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			cb.call(i))
		g.add_child(b)


# ============ التعديل ============
var mod_c: Dictionary = {}
var mod_hex: String = ""


func tune() -> void:
	var q: Dictionary = game.card()
	mod_c = q["m"].duplicate()
	mod_hex = str(q["c"])
	_tune()


func _tune_sum(q: Dictionary) -> int:
	var p: int = 0
	for m in Data.MODS:
		if int(mod_c[m[0]]) != int(q["m"][m[0]]):
			p += int(m[3][int(mod_c[m[0]])][1])
	if mod_hex != str(q["c"]):
		p += 80
	return p


func _tune() -> void:
	var q: Dictionary = game.card()
	game.stage_show("car", {"k": q["k"], "c": mod_hex, "m": mod_c}, spot)
	game.car.visible = false
	var v := open("tune", _head()[0], "tune", 610.0, Color("b05cff"))
	on_close = func() -> void:
		if game.car != null:
			game.car.visible = true
	var s := scroll(v, 12)
	lab(s, "الصبغ", 20, SUB)
	_colors(s, Data.COLORS.find(mod_hex), func(i: int) -> void:
		mod_hex = Data.COLORS[i]
		_retune())
	for m in Data.MODS:
		var r := row(s, 8)
		r.add_child(pic(m[2], 26, Color("b05cff")))
		lab(r, m[1], 20, SUB)
		var g := grid(s, 3, 8)
		for i in m[3].size():
			var on: bool = int(mod_c[m[0]]) == i
			btn(g, m[3][i][0] + ("" if int(m[3][i][1]) == 0 else "  " + Data.cash(int(m[3][i][1]))), func() -> void:
				mod_c[m[0]] = i
				_retune(), GOLD if on else BOX2, INK if on else TXT, "", 46.0, 18)
	var p: int = _tune_sum(q)
	var b := btn(v, "نفّذ   %s" % Data.cash(p), func() -> void:
		if game.pay(p):
			q["m"] = mod_c.duplicate()
			q["c"] = mod_hex
			game.snd.hit("paint", 1.0)
			_rebuild(q)
			toast("خلص التعديل"), GREEN, Color.WHITE, "check", 62.0, 24)
	b.name = "do"
	b.disabled = q["m"] == mod_c and mod_hex == str(q["c"])


func _retune() -> void:
	on_close = Callable()
	_tune()


# نبني السيارة من جديد بنفس مكانها وهو جوّاها
func _rebuild(q: Dictionary) -> void:
	on_close = Callable()
	var old: Node3D = game.car
	var at: Transform3D = old.global_transform
	game.car = null
	game.mode = "walk"
	var c: Node3D = game.spawn_car(q, at.origin + Vector3(0, 0.25, 0), atan2(at.basis.z.x, at.basis.z.z))
	if is_instance_valid(old) and old in game.fleet:
		game.fleet.erase(old)
		old.queue_free()
	close()
	game.car = c
	c.wake()
	game._drive_on()


# ============ الملابس ============
var look_n: int = 0


func _look_i(av: String) -> int:
	for i in Data.LOOKS.size():
		if Data.LOOKS[i][0] == av:
			return i
	return 0


func face(i: int) -> AtlasTexture:
	if faces == null:
		faces = load("res://data/faces.jpg")
	var a := AtlasTexture.new()
	a.atlas = faces
	a.region = Rect2(Vector2(i % 4, i / 4) * Vector2(256, 384) + Vector2(28, 10), Vector2(200, 330))
	return a


func wear(i: int) -> void:
	look_n = i
	var d: Array = Data.LOOKS[i]
	game.stage_show("man", {"av": d[0]}, spot)
	var v := open("wear", _head()[0], "clothes", 560.0, Color("9a7bff"))
	var s := scroll(v)
	var g := grid(s, 4, 10)
	for j in Data.LOOKS.size():
		var q: Array = Data.LOOKS[j]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 176)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, sb(BOX, 14, GOLD if j == i else (GREEN if q[0] in game.S["own"] else LINE), 4))
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			wear(j))
		var t := TextureRect.new()
		t.texture = face(q[3])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		t.offset_left = 5
		t.offset_top = 5
		t.offset_right = -5
		t.offset_bottom = -5
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
		b.name = str(q[0])
		g.add_child(b)
	lab(v, d[1], 26, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var own: bool = d[0] in game.S["own"]
	var on: bool = d[0] == game.S["av"]
	var b2 := btn(v, "لابسه هسه" if on else ("البسه" if own else "اشتري   %s" % Data.cash(d[2])), func() -> void:
		if not own:
			if not game.pay(d[2]):
				return
			game.S["own"].append(d[0])
			count("buy", 1)
		game._make_me(d[0])
		game.me.visible = false
		game.save()
		wear(i)
		toast("تهنّى بيه"), GREEN, Color.WHITE, "clothes", 60.0, 24)
	b2.disabled = on
	b2.name = "buy"


# ============ الفندق ============

func _my_rooms() -> Array:
	var l: Array = []
	for r in game.S["rooms"]:
		if int(r["h"]) == spot_i:
			l.append(r)
	return l


var hot_tab: String = ""
var hot_n: int = 0


# رقم الغرفة: الطابق وبعده رقمها، 101 لحد 506
func _room_list() -> Array:
	var l: Array = []
	for f in Data.ROOM_F:
		for i in Data.ROOM_W:
			l.append((f + 1) * 100 + i + 1)
	return l


func _my_room(n: int) -> Dictionary:
	for r in _my_rooms():
		if int(r["n"]) == n:
			return r
	return {}


# قائمة جانبية: مبيوعة ومشغولة وللإيجار، ويمها مربعات الغرف
func hotel(tab: String = "", pick: int = 0) -> void:
	var tint := Color("e8b04a")
	var set_l: Dictionary = {"own": [], "rent": [], "free": []}
	for n in _room_list():
		var r: Dictionary = _my_room(n)
		set_l["free" if r.is_empty() else str(r["how"])].append(n)
	if tab == "":
		tab = "own" if not set_l["own"].is_empty() else ("rent" if not set_l["rent"].is_empty() else "free")
	hot_tab = tab
	hot_n = pick
	var v := open("hotel", _head()[0], "hotel", 860.0, tint)
	var r := row(v, 14)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side := col(r, 10)
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.custom_minimum_size.x = 210
	for q in [["own", "مبيوعة", "key"], ["rent", "مشغولة", "bed"], ["free", "للإيجار والبيع", "door"]]:
		var on: bool = q[0] == tab
		var b := btn(side, "%s  %d" % [q[1], set_l[q[0]].size()], func() -> void: hotel(q[0]), tint if on else BOX2, INK if on else TXT, q[2], 64.0, 19)
		b.name = "tab_" + q[0]
	var body := col(r, 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var s := scroll(body, 10)
	if set_l[tab].is_empty():
		var l := lab(s, "ماكو غرفة مبيوعة. اشتري من قسم للإيجار والبيع" if tab == "own" else "ماكو غرفة مشغولة. أجّر من قسم للإيجار والبيع", 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var g := grid(s, 6, 10)
	for n in set_l[tab]:
		var on: bool = n == pick
		var b := btn(g, str(n), func() -> void: hotel(tab, n), GOLD if on else ({"own": Color("2c5a43"), "rent": Color("2d4a73"), "free": BOX}[tab]), INK if on else TXT, "", 72.0, 23)
		b.name = "r%d" % n
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 12))
	body.add_child(bx)
	var c := col(bx, 10)
	if pick == 0:
		lab(c, "اختار رقم الغرفة", 21, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var mine: Dictionary = _my_room(pick)
	var p: Array = Data.room_price(pick)
	lab(c, "غرفة %d   الطابق %d%s" % [pick, pick / 100, "" if mine.is_empty() else ("   ملكك" if mine["how"] == "own" else "   إلك لحد يوم %d" % int(mine["till"]))], 22, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var k := row(c, 12)
	if not mine.is_empty():
		btn(k, "ادخل الغرفة", func() -> void:
			var at: Dictionary = spot
			close()
			game.room.enter(at, pick), GREEN, Color.WHITE, "door", 60.0, 23).name = "go"
		return
	for q in [["rent", "إيجار ليلة  %s" % Data.cash(p[0]), p[0], Color("3b82f6")], ["own", "شراء  %s" % Data.cash(p[1]), p[1], GREEN]]:
		btn(k, q[1], func() -> void:
			if game.pay(q[2]):
				game.S["rooms"].append({"h": spot_i, "n": pick, "how": q[0], "till": int(game.S["day"]) + 1})
				game.save()
				hotel(q[0], pick)
				toast("غرفة %d صارت إلك" % pick if q[0] == "own" else "غرفة %d محجوزة إلك لحد باچر" % pick), q[3], Color.WHITE, "", 60.0, 20).name = q[0]


# ============ الخريطة ============
var mv: Control = null
var mz: float = 0.5
var mo := Vector2.ZERO
var mfin: Dictionary = {}
var mdrag: float = 0.0
var mtex: Texture2D


func map() -> void:
	var v := open("map", "الخريطة", "map", 0.0)
	var r := row(v, 14)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 10))
	lp.custom_minimum_size.x = 250
	r.add_child(lp)
	var s := scroll(lp, 6)
	lab(s, "دليني على أقرب", 19, SUB)
	for k in Data.SHOPS:
		var d: Array = Data.SHOPS[k]
		var b := btn(s, d[0], func() -> void:
			var q: Dictionary = game.nearest_spot(k, game.here())
			if not q.is_empty():
				_aim(Vector3(q["p"][0], 0.0, q["p"][1]), d[0], d[1]), BOX2, TXT, "", 46.0, 17)
		var h: HBoxContainer = b.get_child(0)
		h.alignment = BoxContainer.ALIGNMENT_BEGIN
		h.offset_right = -10
		var dot := PanelContainer.new()
		dot.add_theme_stylebox_override("panel", sb(Color(str(d[2])), 15, Color.WHITE, 3))
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_child(pic(d[1], 22))
		h.add_child(dot)
		h.move_child(dot, 0)
		b.name = k
	mv = Control.new()
	mv.clip_contents = true
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.mouse_filter = Control.MOUSE_FILTER_STOP
	mv.draw.connect(_map_draw)
	mv.gui_input.connect(_map_in)
	r.add_child(mv)
	mtex = load("res://data/map.jpg")
	mfin = {}
	mz = 0.62
	(func() -> void:
		if mv != null and is_instance_valid(mv):
			var p: Vector3 = game.here()
			mo = mv.size / 2.0 - _uv(p.x, p.z) * mz
			_map_fix()).call_deferred()
	var f := row(v, 12)
	f.custom_minimum_size.y = 52
	btn(f, "أنا وين", func() -> void:
		var p: Vector3 = game.here()
		mo = mv.size / 2.0 - _uv(p.x, p.z) * mz
		_map_fix(), BOX2, TXT, "pin", 50.0, 19)
	btn(f, "+", func() -> void: _zoom_at(mv.size / 2.0, 1.4), BOX2, TXT, "", 50.0, 26)
	btn(f, "-", func() -> void: _zoom_at(mv.size / 2.0, 0.71), BOX2, TXT, "", 50.0, 26)
	btn(f, "سيارتي", func() -> void:
		for c in game.fleet:
			_aim(c.global_position, "سيارتك", "car"), BOX2, TXT, "car", 50.0, 19)
	btn(f, "إلغاء الهدف", func() -> void:
		if game.jobs.busy():
			toast("عندك شغل. ألغيه من قائمة الشغل")
		else:
			game.nav.stop()
		mv.queue_redraw(), BOX2, TXT, "close", 50.0, 19)


func _aim(p: Vector3, nm: String, k: String) -> void:
	if game.jobs.busy():
		game.jobs.cancel("انلغى الشغل")
	game.nav.go(p, nm, k)
	game.nav.step(0.0)
	if mv != null and is_instance_valid(mv):
		mo = mv.size / 2.0 - _uv(p.x, p.z) * mz
		_map_fix()
	toast("امشي ورا الأسهم: " + nm)


func _uv(x: float, z: float) -> Vector2:
	var m: Array = game.world.J["map"]
	return Vector2(x - float(m[0]), z - float(m[1])) / float(m[2]) * 2048.0


func _map_fix() -> void:
	var lo: float = maxf(mv.size.x, mv.size.y) / 2048.0
	mz = clampf(mz, lo, 2.6)
	mo.x = clampf(mo.x, mv.size.x - 2048.0 * mz, 0.0)
	mo.y = clampf(mo.y, mv.size.y - 2048.0 * mz, 0.0)
	mv.queue_redraw()


func _zoom_at(p: Vector2, k: float) -> void:
	var w: Vector2 = (p - mo) / mz
	mz *= k
	mz = clampf(mz, maxf(mv.size.x, mv.size.y) / 2048.0, 2.6)
	mo = p - w * mz
	_map_fix()


func _map_draw() -> void:
	mv.draw_texture_rect(mtex, Rect2(mo, Vector2(2048, 2048) * mz), false)
	var at := func(x: float, z: float) -> Vector2: return mo + _uv(x, z) * mz
	if game.nav.path.size() > 1:
		var l := PackedVector2Array()
		for q in game.nav.path:
			l.append(at.call(q.x, q.z))
		mv.draw_polyline(l, Color(0.2, 0.12, 0.0, 0.5), 11.0, true)
		mv.draw_polyline(l, Color("ffb020"), 7.0, true)
	var z: float = clampf(13.0 + mz * 4.0, 13.0, 20.0)
	for q in game.world.J["park"]:
		_pin(at.call(float(q["p"][0]), float(q["p"][1])), "park", Color("4a90ff"), z * 0.72)
	for s in game.world.J["spot"]:
		var d: Array = Data.SHOPS[s["k"]]
		_pin(at.call(float(s["p"][0]), float(s["p"][1])), d[1], Color(str(d[2])), z)
	for q in game.world.J["place"]:
		_pin(at.call(float(q[1]), float(q[2])), {"mosque": "mosque", "park": "tree", "pier": "boat"}[q[0]], Color("3f8f5f") if q[0] == "park" else (Color("2f7fae") if q[0] == "pier" else Color("8d6f45")), z * 1.15)
	var tp: Array = game.world.J["top"]
	_pin(at.call(float(tp[0]), float(tp[2])), "mount", Color("6b7f4f"), z * 1.1)
	for c in game.fleet:
		_pin(at.call(c.global_position.x, c.global_position.z), "car", Color("2fbf71"), z)
	if not game.nav.goal.is_empty():
		var g: Vector3 = game.nav.goal["p"]
		_pin(at.call(g.x, g.z), "flag", GOLD, z * 1.3)
	var p: Vector3 = game.here()
	var o: Vector2 = at.call(p.x, p.z)
	mv.draw_circle(o, 21, Color(1, 1, 1, 0.35))
	var a: float = game.facing()
	var pt := PackedVector2Array()
	for v in [Vector2(0, 17), Vector2(11, -12), Vector2(0, -6), Vector2(-11, -12)]:
		pt.append(o + v.rotated(-a))
	mv.draw_colored_polygon(pt, Color("e5484d"))
	pt.append(pt[0])
	mv.draw_polyline(pt, Color.WHITE, 2.5, true)


func _pin(o: Vector2, k: String, c: Color, r: float) -> void:
	if not Rect2(Vector2.ZERO, mv.size).grow(30).has_point(o):
		return
	mv.draw_circle(o + Vector2(0, 2), r + 2.0, Color(0, 0, 0, 0.28))
	mv.draw_circle(o, r + 1.5, Color.WHITE)
	mv.draw_circle(o, r, c)
	game.pad.icon(mv, k, o, r * 1.36)


func _map_in(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(e.position, 1.15)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(e.position, 0.87)
	if e is InputEventScreenTouch:
		if e.pressed:
			mfin[e.index] = e.position
			if mfin.size() == 1:
				mdrag = 0.0
		else:
			if mfin.size() == 1 and mdrag < 14.0:
				_map_tap(e.position)
			mfin.erase(e.index)
	elif e is InputEventScreenDrag and mfin.has(e.index):
		var was: Vector2 = mfin[e.index]
		if mfin.size() >= 2:
			var o: Vector2 = Vector2.ZERO
			for i in mfin:
				if i != e.index:
					o = mfin[i]
			var k: float = maxf(20.0, e.position.distance_to(o)) / maxf(20.0, was.distance_to(o))
			_zoom_at((e.position + o) / 2.0, k)
			mdrag += 30.0
		else:
			mdrag += e.position.distance_to(was)
			mo += e.position - was
			_map_fix()
		mfin[e.index] = e.position


func _map_tap(p: Vector2) -> void:
	var best: Dictionary = {}
	var bd: float = 26.0
	for s in game.world.J["spot"]:
		var d: float = (mo + _uv(float(s["p"][0]), float(s["p"][1])) * mz).distance_to(p)
		if d < bd:
			bd = d
			best = s
	if not best.is_empty():
		var h: Array = Data.SHOPS[best["k"]]
		_aim(Vector3(best["p"][0], 0.0, best["p"][1]), h[0], h[1])
		return
	var w: Vector2 = (p - mo) / mz / 2048.0 * float(game.world.J["map"][2])
	var at := Vector3(w.x + float(game.world.J["map"][0]), 0.0, w.y + float(game.world.J["map"][1]))
	var q: Array = game.nav.snap(at)
	if q[2] < 70.0:
		_aim(q[3], "المكان الي اخترته", "pin")


# ============ الإعدادات ============

func settings(tab: String) -> void:
	var back: Callable = title if game.mode == "menu" else menu
	var v := open("settings", "الإعدادات", "gear", 700.0, GOLD, func() -> void:
		game.save()
		game.apply_settings()
		back.call())
	var S: Dictionary = game.S["set"]
	var t := row(v, 8)
	for q in [["screen", "الشاشة", "screen"], ["ctl", "التحكم", "pad"], ["snd", "الأصوات", "sound"], ["about", "معلومات", "info"]]:
		btn(t, q[1], func() -> void: settings(q[0]), GOLD if tab == q[0] else BOX2, INK if tab == q[0] else TXT, q[2], 52.0, 18).name = q[0]
	var s := scroll(v, 14)
	match tab:
		"screen":
			_pick(s, "جودة الصورة", [["خفيفة", 0], ["متوسطة", 1], ["عالية", 2]], int(S["q"]), func(x: int) -> void:
				S["q"] = x
				game.apply_settings()
				settings(tab))
			_pick(s, "أعلى سرعة للصورة", [["30", 30], ["45", 45], ["60", 60], ["90", 90]], int(S["fps"]), func(x: int) -> void:
				S["fps"] = x
				game.apply_settings()
				settings(tab))
			_check(s, "ظل الشمس", bool(S["shadow"]), func(on: bool) -> void:
				S["shadow"] = on
				game.apply_settings()
				settings(tab))
			_check(s, "أرقام الأداء على الشاشة", bool(S["info"]), func(on: bool) -> void:
				S["info"] = on
				settings(tab))
			lab(s, "إذا اللعبة تتقطع: خلي الجودة خفيفة أول، وبعدها الظل", 17, SUB)
		"ctl":
			_slide(s, "سرعة الكاميرا", float(S["sens"]), 0.4, 2.0, func(x: float) -> void: S["sens"] = x)
			_slide(s, "حجم الأزرار", float(S["size"]), 0.8, 1.3, func(x: float) -> void:
				S["size"] = x
				game.pad.big = x)
		"snd":
			for q in [["all", "الصوت كله"], ["fx", "المؤثرات"], ["eng", "السيارات"], ["people", "الناس والمدينة"], ["music", "الموسيقى والراديو"]]:
				_slide(s, q[1], float(S["vol"].get(q[0], game.snd.vol[q[0]])), 0.0, 1.0, func(x: float) -> void:
					S["vol"][q[0]] = x
					game.snd.vol[q[0]] = x
					game.snd.apply())
		_:
			lab(s, "مزاد السيارات، نسخة " + game.live.name_v(), 24)
			lab(s, "هذي نسخة تجربة للمدينة الجديدة. تقدمها منفصل عن النسخة 4.0", 19, SUB).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lab(s, "أصحاب المجسمات", 22, GOLD)
			var l := lab(s, FileAccess.get_file_as_string("res://data/credits.txt"), 16, SUB, HORIZONTAL_ALIGNMENT_RIGHT)
			l.text_direction = Control.TEXT_DIRECTION_LTR
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _pick(p: Node, t: String, l: Array, now: int, cb: Callable) -> void:
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 14))
	p.add_child(bx)
	var v := col(bx, 10)
	lab(v, t, 21)
	var r := row(v, 8)
	for q in l:
		var on: bool = q[1] == now
		btn(r, q[0], func() -> void: cb.call(q[1]), GOLD if on else BOX2, INK if on else TXT, "", 48.0, 19)


func _check(p: Node, t: String, on: bool, cb: Callable) -> void:
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 14))
	p.add_child(bx)
	var r := row(bx, 10)
	var l := lab(r, t, 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := btn(r, "شغّال" if on else "طافي", func() -> void: cb.call(not on), GREEN if on else BOX2, Color.WHITE, "", 46.0, 18)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 120


func _slide(p: Node, t: String, v0: float, lo: float, hi: float, cb: Callable) -> void:
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(BOX, 16, Color.TRANSPARENT, 14))
	p.add_child(bx)
	var v := col(bx, 6)
	var r := row(v)
	var l := lab(r, t, 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := lab(r, "%d%%" % int(v0 * 100.0), 19, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = v0
	s.custom_minimum_size.y = 34
	s.layout_direction = Control.LAYOUT_DIRECTION_LTR
	s.focus_mode = Control.FOCUS_NONE
	var tr := sb(BOX2, 5, Color.TRANSPARENT, 5)
	s.add_theme_stylebox_override("slider", tr)
	s.add_theme_stylebox_override("grabber_area", sb(GOLD, 5, Color.TRANSPARENT, 5))
	s.add_theme_stylebox_override("grabber_area_highlight", sb(GOLD, 5, Color.TRANSPARENT, 5))
	s.value_changed.connect(func(x: float) -> void:
		n.text = "%d%%" % int(x * 100.0)
		cb.call(x))
	v.add_child(s)


# ============ الحساب ============

func account(note: String) -> void:
	var A: Node = game.acc
	var back: Callable = title if game.mode == "menu" else menu
	var v := open("account", "حسابي", "user", 600.0, GOLD, func() -> void:
		if A.st == "wait":
			A.stop_wait()
		back.call())
	var s := scroll(v, 14)
	if note != "":
		var l := lab(s, note, 20, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var white := Color("f3f5f7")
	match str(A.st):
		"wait":
			lab(s, "كمّل الدخول بالمتصفح", 28, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			lab(s, "من يكتبلك «تم الدخول» ارجع للعبة", 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			btn(s, "افتح المتصفح مرة ثانية", func() -> void:
				if A.prov == "google":
					A._web()
				else:
					A.login(A.prov), BOX2, TXT)
			btn(s, "إلغاء", func() -> void:
				A.stop_wait()
				account(""), BOX2, TXT)
		"in":
			lab(s, A.title(), 30, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			lab(s, "تقدمك ينحفظ بحسابك ويرجع على أي جهاز", 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			btn(s, "تسجيل خروج", func() -> void:
				ask("تسجيل خروج؟", "تقدمك محفوظ، ويرجع من تدخل مرة ثانية", "اي، سجّل خروج", A.out, func() -> void: account("")), RED, Color.WHITE, "exit")
		"out":
			lab(s, "حسابك انفتح على جهاز ثاني", 27, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			btn(s, "كمّل هنا", func() -> void: A._enter(), GREEN, Color.WHITE)
			btn(s, "العب كضيف", func() -> void:
				A.st = "guest"
				A.tok = {}
				A._keep()
				back.call(), BOX2, TXT)
		_:
			lab(s, "سجّل حتى يبقى تقدمك محفوظ", 27, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			lab(s, "سياراتك وفلوسك ترجعلك على أي جهاز", 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			btn(s, "ادخل بـ Google", func() -> void: A.login("google"), white, INK, "google", 62.0, 23).name = "google"
			if A.last_err != "":
				btn(s, "ادخل بـ Google من المتصفح", func() -> void: A._web(), BOX2, TXT, "google", 54.0, 20)
			btn(s, "ادخل بـ Discord", func() -> void: A.login("discord"), Color("5865f2"), Color.WHITE, "discord", 62.0, 23).name = "discord"
			btn(s, "العب كضيف", func() -> void:
				A.asked = true
				A._keep()
				if game.mode == "menu":
					play()
				else:
					close(), BOX2, TXT, "user", 58.0, 21).name = "guest"
	btn(v, "الخصوصية", func() -> void: OS.shell_open(A.URL + "/functions/v1/login/privacy"), Color(BOX, 0.6), SUB, "", 42.0, 17)
