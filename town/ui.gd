extends Control
# كل القوائم: نفس الشكل والألوان. لوحة على اليمين، والمعروض يبقى مبين على اليسار

const Cars = preload("res://cars.gd")
const Data = preload("res://goods.gd")
const Pages = preload("res://pages.gd")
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
var pg: Pages
const Gate = preload("res://gate.gd")
const Pals = preload("res://pals.gd")
var gate: Gate
var pals: Pals


func _ready() -> void:
	pg = Pages.new()
	pg.ui = self
	pg.game = game
	gate = Gate.new()
	gate.ui = self
	gate.game = game
	pals = Pals.new()
	pals.ui = self
	pals.game = game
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
	get_tree().node_added.connect(_soft)
	tips = VBoxContainer.new()
	tips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tips.layout_direction = Control.LAYOUT_DIRECTION_LTR
	tips.anchor_left = 0.5
	tips.anchor_right = 0.5
	tips.offset_left = -330
	tips.offset_right = 330
	tips.offset_top = 172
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


# السكرول بالإصبع من أي مكان: أي زر جوّه قائمة يمرر السحبة للقائمة
func _soft(n: Node) -> void:
	if not (n is Control) or n is ScrollBar or n is Slider or n is LineEdit or n is ScrollContainer:
		return
	var p: Node = n.get_parent()
	for i in 14:
		if p == null or p == self:
			return
		if p is ScrollContainer:
			if n.mouse_filter == Control.MOUSE_FILTER_STOP:
				n.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		p = p.get_parent()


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
	# أيقونات جديدة خارج اللوحة القديمة
	var x: Texture2D = Pages.tex("ic_" + k) if not ic.has(k) else null
	t.texture = x if x != null else a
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
	if game.net != null:
		game.net.eye(0)
	game.stage_clear()
	if on_close.is_valid():
		var c: Callable = on_close
		on_close = Callable()
		c.call()
	elif game.mode == "menu" and gate.view == "lobby" and gate.root != null:
		gate.lobby()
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
	header(v, title_t, icon_k, tint, back)
	return v


# رأس الصفحة: الاسم والفلوس والعملة النادرة والإغلاق
func header(v: VBoxContainer, title_t: String, icon_k: String, tint: Color, back: Callable = Callable()) -> void:
	var h := row(v, 9)
	h.custom_minimum_size.y = 52
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", sb(tint, 14, Color.TRANSPARENT, 8))
	bx.custom_minimum_size = Vector2(50, 50)
	bx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bx.add_child(pic(icon_k, 32, INK))
	h.add_child(bx)
	var tl := lab(h, title_t, 28)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.clip_text = true
	if game.mode != "menu":
		var m := PanelContainer.new()
		m.add_theme_stylebox_override("panel", sb(BOX, 14, Color.TRANSPARENT, 10))
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mr := row(m, 6)
		mr.add_child(pic("cash", 24, Color("7ee2a0")))
		lab(mr, Data.full(int(game.S["money"]), int(game.S.get("cent", 0))), 20)
		h.add_child(m)
		var gm := PanelContainer.new()
		gm.add_theme_stylebox_override("panel", sb(BOX, 14, Color.TRANSPARENT, 10))
		gm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var gr := row(gm, 6)
		gr.add_child(pg.gem(28))
		lab(gr, str(int(game.S["gem"])), 20)
		h.add_child(gm)
	var bg := btn(h, "", func() -> void: game.rec.send(), BOX2, SUB, "bug", 50.0)
	bg.size_flags_horizontal = Control.SIZE_SHRINK_END
	bg.custom_minimum_size = Vector2(56, 50)
	bg.name = "bug"
	var x := btn(h, "", back if back.is_valid() else close, BOX2, TXT, "back" if back.is_valid() else "close", 50.0)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	x.custom_minimum_size = Vector2(56, 50)
	x.name = "close"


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
	tips.offset_top = 172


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
		win = gate.art("load")
		bar = win.get_meta("bar")
		(win.get_meta("head") as Label).text = "Akkr Start"
		(win.get_meta("line") as Label).text = "نجهز المدينة"
		(win.get_meta("num") as Label).text = "نسخة " + game.live.name_v()
	bar.value = k


func title() -> void:
	gate.title()


# ============ اختيار المدينة ============
const CITIES := [["المدينة الجديدة", "شوارع وبحر وجبل", true], ["مدينة الجبل", "قريباً", false], ["مدينة الصحراء", "قريباً", false]]


func cities() -> void:
	var v := open("cities", "اختار المدينة", "map", 760.0, GOLD, gate.lobby if gate.view == "lobby" else title)
	var s := scroll(v, 12)
	for i in CITIES.size():
		var q: Array = CITIES[i]
		var on: bool = q[2]
		var b := Button.new()
		b.name = "city%d" % i
		b.custom_minimum_size.y = 128
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not on
		for z in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(z, sb(BOX if on else Color(BOX, 0.5), 18, GOLD if on else LINE, 12))
		s.add_child(b)
		var r := row(b, 18)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.offset_left = 16
		r.offset_right = -16
		r.offset_top = 10
		r.offset_bottom = -10
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var im: TextureRect = pg.photo("map", true)
		im.custom_minimum_size = Vector2(170, 0)
		im.modulate = Color.WHITE if on else Color(0.35, 0.38, 0.42)
		im.clip_contents = true
		r.add_child(im)
		var c := col(r, 2)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lab(c, q[0], 30, GOLD if on else SUB)
		lab(c, q[1], 19, SUB)
		if on:
			var n: int = game.net.others.size()
			lab(c, ("متصل. %d لاعب غيرك بيها" % n if n > 0 else "متصل. كن أول واحد يدخل") if game.net.joined else "السيرفر: محلي", 18, Color("7ee2a0") if game.net.joined else SUB)
			r.add_child(pic("back", 34, GOLD))
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			gate.enter() if gate.view == "title" else play())
	lab(v, "كل مدينة إلها سيرفر ولاعبين. الباقي يفتح من يكثرون اللاعبين", 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)


func play() -> void:
	dark("", func() -> void:
		if win != null:
			win.queue_free()
			win = null
		kind = ""
		gate.clear()
		game.begin())


# كاميرا البداية: تلف على المدينة بهدوء
func menu_cam(dt: float) -> void:
	if gate.root != null:
		gate.step(dt)
		return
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
	for q in [["map", "الخريطة", "map", map], ["bag", "الجنطة", "bag", bag], ["cars", "سياراتي", "car", garage], ["jobs", "الشغل", "jobs", work], ["docs", "المستندات", "key", func() -> void: game.lic.wallet()], ["task", "مهمات اليوم", "task", tasks], ["acts", "حركات", "dance", acts], ["pals", "الأصدقاء", "user", func() -> void: pals.open()], ["chat", "الدردشة", "chat", chat], ["guide", "شلون ألعب", "info", welcome], ["acc", "حسابي", "user", func() -> void: account("")], ["set", "الإعدادات", "gear", func() -> void: settings("screen")]]:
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


func use(k: String, again: bool = true) -> void:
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
	if again:
		bag()
	game.pad.queue_redraw()


# شنو ينحط بالمربع
func slot_pick(i: int) -> void:
	var v := open("slot", "المربع رقم %d" % (i + 1), "bag", 560.0)
	lab(v, "اختار شي من الجنطة", 19, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var s := scroll(v)
	var g := grid(s, 3, 12)
	var put := func(k: String) -> void:
		# نفس الغرض ما ينحط بمربعين
		for z in 5:
			if k != "" and str(game.S["sl"][z]) == k:
				game.S["sl"][z] = ""
		game.S["sl"][i] = k
		game.save()
		close()
		game.pad.slots_on = true
		game.pad.queue_redraw()
	_tile(g, "حجارة", "stone", func() -> void: put.call("stone")).name = "stone"
	for k in game.Gun.ORDER:
		if game.S["guns"].has(k):
			_tile(g, game.Gun.G[k]["n"], k, func() -> void: put.call(k)).name = k
	for k in Data.ITEMS:
		var c: int = int(game.S["bag"].get(k, 0))
		if c > 0:
			var d: Array = Data.ITEMS[k]
			_tile(g, "%s  ×%d" % [d[0], c], d[1], func() -> void: put.call(k)).name = k
	if str(game.S["sl"][i]) != "":
		btn(v, "فرّغ المربع", func() -> void: put.call(""), BOX2, TXT, "close", 50.0, 19).name = "empty"


# مخطط السيارة من فوگ: مكاني أصفر، والفارغ ينضغط
func seats() -> void:
	var r: Node = game.ride
	var i: String = r.pas_i if game.mode == "pass" else game.net.id
	var m: Node3D = r.model_of(i)
	if m == null or not game.mode in ["drive", "pass"]:
		return
	var l: Array = m.get_meta("seats", [])
	var t: Dictionary = r.taken(i)
	var d: Dictionary = Cars.DATA[m.get_meta("kind", "sedan")]
	var v := open("seats", "المقاعد", "seat", 460.0)
	lab(v, "مكانك أصفر. اضغط على مقعد فارغ حتى تنتقل له", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var bx := Control.new()
	bx.layout_direction = Control.LAYOUT_DIRECTION_LTR
	bx.custom_minimum_size = Vector2(420, 430)
	bx.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bx)
	var two: bool = m.has_meta("two")
	var k: float = 400.0 / (float(d["l"]) * 2.0)
	var w: float = maxf(float(d["w"]) * 2.0 * k * (1.12 if not two else 1.0), 90.0)
	var off: float = float(d.get("off", 0.0))
	var mid := Vector2(210, 215)
	bx.draw.connect(func() -> void:
		var q := StyleBoxFlat.new()
		q.bg_color = Color("2c3644")
		q.border_color = Color(1, 1, 1, 0.45)
		q.set_border_width_all(3)
		q.corner_radius_top_left = int(w * 0.32)
		q.corner_radius_top_right = int(w * 0.32)
		q.corner_radius_bottom_left = int(w * 0.20)
		q.corner_radius_bottom_right = int(w * 0.20)
		q.anti_aliasing_size = 1.4
		if two:
			bx.draw_style_box(q, Rect2(mid - Vector2(26, 196), Vector2(52, 392)))
			return
		for z in [Vector2(-1, -0.60), Vector2(1, -0.60), Vector2(-1, 0.62), Vector2(1, 0.62)]:
			var c: Vector2 = mid + Vector2(z.x * (w / 2.0 - 2), z.y * 200.0)
			bx.draw_rect(Rect2(c - Vector2(9, 30), Vector2(18, 60)), Color("11161d"))
		bx.draw_style_box(q, Rect2(mid - Vector2(w / 2.0, 200), Vector2(w, 400)))
		# الجام من گدام وورا، والمصابيح
		var g := Color("6f8ba6")
		var y0: float = -(float(d["seat"][2]) + 0.95 - off) * k
		bx.draw_colored_polygon(PackedVector2Array([mid + Vector2(-w * 0.40, y0), mid + Vector2(w * 0.40, y0), mid + Vector2(w * 0.35, y0 + 26), mid + Vector2(-w * 0.35, y0 + 26)]), g)
		for z in [-1.0, 1.0]:
			bx.draw_circle(mid + Vector2(z * w * 0.36, -186), 7, Color("fff2c8"))
			bx.draw_circle(mid + Vector2(z * w * 0.36, 190), 6, Color("e5484d")))
	var add := func(s: int, x: float, z: float) -> void:
		var b := Button.new()
		b.name = "seat_%d" % s
		b.focus_mode = Control.FOCUS_NONE
		var mine: bool = t.get(s, "") == game.net.me_name() and (game.ride.pas_s if game.mode == "pass" else game.car.at_seat) == s
		var used: bool = t.has(s)
		var c: Color = GOLD if mine else (Color("55606e") if used else Color("2fbf71"))
		for q in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(q, sb(Color(c, 0.95 if q != "pressed" else 0.7), 14, Color(1, 1, 1, 0.5), 4))
		b.size = Vector2(56, 56)
		b.position = mid + Vector2(-x * k * (1.05 if not two else 1.0), -(z - off) * k) - Vector2(28, 28)
		bx.add_child(b)
		var p := pic("seat", 36, INK if mine else Color.WHITE)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p)
		b.disabled = used
		b.pressed.connect(func() -> void:
			r.pick_seat(s)
			seats())
	add.call(-1, float(d["seat"][0]), float(d["seat"][2]))
	for s in l.size():
		var p: Vector3 = l[s].position - Cars.Human.seat_off(false) * l[s].scale.x
		add.call(s, p.x, p.z)
	var names: Array = []
	for s in t:
		names.append(str(t[s]))
	lab(v, "بالسيارة: " + "، ".join(names) if not names.is_empty() else "السيارة فارغة", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# زر مربع بأيقونة بس: مثلث يشغّل، ومربع أحمر يطفي
func _play_btn(p: Node, lit: bool, cb: Callable) -> Button:
	var b := btn(p, "", cb, Color("e5484d") if lit else GREEN, Color.WHITE, "stop" if lit else "play", 54.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(58, 54)
	return b


# الراديو: محطاتنا، وموسيقى الجهاز
func radio() -> void:
	var v := open("radio", "الراديو", "radio", 600.0)
	var s := scroll(v, 8)
	var line := func(k: String, nm: String, desc: String, lit: bool, cb: Callable) -> Array:
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", sb(Color("24303d") if lit else BOX, 16, GOLD if lit else Color.TRANSPARENT, 10))
		bx.mouse_filter = Control.MOUSE_FILTER_PASS
		s.add_child(bx)
		var r := row(bx, 12)
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(pic(k, 36, GOLD if lit else SUB))
		var w := col(r, 0)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w.mouse_filter = Control.MOUSE_FILTER_PASS
		var a := lab(w, nm, 21, GOLD if lit else TXT)
		a.clip_text = true
		a.custom_minimum_size.x = 120
		if desc != "":
			lab(w, desc, 16, SUB)
		return [r, _play_btn(r, lit, cb)]
	for i in game.Sounds.FM.size():
		var f: Array = game.Sounds.FM[i]
		var lit: bool = game.fm == i and not game.tunes.on
		var z: Array = line.call("radio", f[3], "%s FM   %s" % [f[1], f[4]], lit, func() -> void:
			if lit:
				game.tunes.off()
			else:
				game.set_fm(i)
			radio())
		z[1].name = "fm_%d" % i
	# موسيقى الجهاز، ويمها أيقونة التلفون تضيف أغنية
	var hd := row(s, 10)
	hd.mouse_filter = Control.MOUSE_FILTER_PASS
	var ht := lab(hd, "موسيقى جهازك", 21, GOLD)
	ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var add := btn(hd, "", game.tunes.pick, GREEN, Color.WHITE, "addsong", 54.0)
	add.name = "add"
	add.size_flags_horizontal = Control.SIZE_SHRINK_END
	add.custom_minimum_size = Vector2(58, 54)
	if game.tunes.songs.is_empty():
		lab(s, "ماكو أغاني بعد", 17, SUB)
	for i in game.tunes.songs.size():
		var lit: bool = game.tunes.on and game.tunes.cur == i
		var z: Array = line.call("note", str(game.tunes.songs[i]["n"]), "", lit, func() -> void:
			if lit:
				game.tunes.off()
			else:
				game.tunes.play(i)
			radio())
		z[1].name = "song_%d" % i
		var x := btn(z[0], "", func() -> void:
			game.tunes.drop(i)
			radio(), BOX2, SUB, "close", 54.0)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size = Vector2(50, 54)


# ============ سياراتي ============

func garage() -> void:
	game.parks.menu(-1)


# ============ حركات ============

func acts() -> void:
	var v := open("acts", "الحركات", "smile", 480.0)
	var s := scroll(v, 12)
	var g := grid(s, 3, 12)
	_tile(g, "سلام", "shake", func() -> void:
		close()
		if game.mode != "walk" or game.me.mode != "walk" or game.lad_on or game.swim_on:
			return
		# واحد من أهل المدينة يمي: يسلم مباشرة. وإلا أمد إيدي وانتظر
		if game.net.around(3.0).is_empty() and game.life.shake():
			return
		game.me.offer()
		if game.net.others.size() > 0:
			toast("إيدك ممدودة. الي يمك يطلعله «سلم على %s»" % game.net.me_name())).name = "shake"
	for q in Data.ACTS:
		_tile(g, q[1], q[2], func() -> void:
			close()
			game.last_dance = q[0]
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
	var v := open("tasks", "مهمات اليوم", "task", 580.0, GOLD, gate.lobby if game.mode == "menu" else Callable())
	var s := scroll(v)
	for q in TASKS:
		if q[1] <= 0:
			continue
		var c: int = mini(q[1], int(game.S["tasks"].get(q[0], 0)))
		var got: bool = game.S["tasks"].has("got_" + q[0])
		item(s, q[3], q[2], "%d من %d" % [c, q[1]], "خلصت" if got else ("خذ %s" % Data.cash(q[4])), func() -> void:
			game.S["tasks"]["got_" + q[0]] = 1
			game.earn(q[4], 25, "هدية المهمة")
			if gifts() == 0 and TASKS.all(func(z: Array) -> bool: return game.S["tasks"].has("got_" + z[0])):
				game.gems(2, "خلصت كل المهمات")
			tasks(), GOLD, c >= q[1] and not got)
	lab(v, "المهمات تتجدد كل يوم باللعبة", 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ الشغل ============

# الشغل: نوعه فوگ، وتحته ثلاث مستويات بصورة
var work_k: String = "taxi"


func work() -> void:
	var J: Node = game.jobs
	if J.busy():
		work_k = J.now["k"]
	var v := open("work", "الشغل", "jobs", 900.0, Color("ff9d2e"))
	var tb := row(v, 8)
	for k in J.KINDS:
		var z: String = k
		btn(tb, J.KINDS[k][0], func() -> void:
			work_k = z
			work(), GOLD if k == work_k else BOX2, INK if k == work_k else TXT, J.KINDS[k][1], 50.0, 19).name = "tab_" + k
	if not game.lic.has("car"):
		lab(v, "تحتاج إجازة سيارات حتى تشتغل. دائرة الإجازات على الخريطة" if game.tale.lent().is_empty() else "تگدر تشتغل هسه بسيارة %s، وبعدها تحتاج إجازة سيارات" % game.tale.gn(), 18, Color("ffb199"), HORIZONTAL_ALIGNMENT_CENTER)
	var g := row(v, 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var may: bool = game.lic.has("car") or not game.tale.lent().is_empty()
	for i in 3:
		var t: Array = J.TIERS[i]
		var on: bool = int(game.S["lvl"]) >= int(t[0]) and may
		var pc := PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pc.add_theme_stylebox_override("panel", sb(BOX, 18, GOLD if on and J.tier(work_k) == i else LINE, 12))
		g.add_child(pc)
		var c := col(pc, 6)
		var im := TextureRect.new()
		im.texture = Pages.tex("job_%s%d" % [work_k, i + 1])
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.custom_minimum_size = Vector2(0, 128)
		im.modulate = Color.WHITE if on else Color(0.45, 0.45, 0.5)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(im)
		lab(c, "المستوى %s" % ["الأول", "الثاني", "الثالث"][i], 22, GOLD if on else SUB, HORIZONTAL_ALIGNMENT_CENTER)
		for q in [["الأجرة", "%s - %s دينار" % [Data.din(int(round(500.0 * float(t[3]) / 50.0)) * 50), Data.din(int(round(2500.0 * float(t[3]) / 50.0)) * 50)]], ["بالساعة", "%dK" % int(t[1])], ["الغرامة", "%dK" % int(t[2])], ["الخبرة", "%d لكل طلب" % int(t[4])]]:
			var r := row(c, 6)
			var a := lab(r, q[0], 16, SUB)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lab(r, q[1], 16, TXT, HORIZONTAL_ALIGNMENT_RIGHT)
		lab(c, str(t[5]), 15, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(sp)
		var run: bool = J.busy() and J.now["k"] == work_k and int(J.now["tr"]) == i
		var bt := btn(c, "إلغاء" if run else ("ابدي" if on else ("من مستوى %d" % int(t[0]) if int(game.S["lvl"]) < int(t[0]) else "تحتاج إجازة")), func() -> void:
			close()
			if run:
				J.cancel("انلغى الشغل")
			else:
				game.S["tier"][work_k] = i
				J.start(work_k), RED if run else GREEN, Color.WHITE, "", 50.0, 20)
		bt.name = work_k if i == 0 else "%s_%d" % [work_k, i + 1]
		bt.disabled = not on and not run
	lab(v, "خلصت %d طلب لحد هسه" % int(game.S["jobs"]), 17, SUB, HORIZONTAL_ALIGNMENT_CENTER)


# ============ المحلات ============

func shop(s: Dictionary, i: int) -> void:
	spot = s
	spot_i = i
	match str(s["k"]):
		"hotel":
			pg.h_n = 0
			pg.hotel("all")
		"cars":
			pg.dealer(0)
		"clothes":
			pg.wear_open()
		"clinic":
			clinic()
		"fix":
			fix()
		"wash":
			wash()
		"gas":
			gas()
		"tune":
			pg.tune_open()
		"jobs":
			work()
		"lic":
			game.lic.menu()
		"guns":
			game.guns.shop()
		_:
			pg.goods()


func _head() -> Array:
	return Data.SHOPS[spot["k"]]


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
	var p: int = maxi(2, int(need * (float(Cars.DATA[game.car.kind]["v"]) * 60.0 + 14.0)))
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


# ============ بيع السيارات ============

func sell() -> void:
	game.stage_clear()
	var v := open("sell", "بيع سيارة", "swap", 560.0, GOLD, func() -> void: pg.dealer(pg.d_i))
	var s := scroll(v)
	for i in game.S["cars"].size():
		var q: Dictionary = game.S["cars"][i]
		if q.get("lent", false):
			continue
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


# ============ الفندق ============

func _my_rooms() -> Array:
	var l: Array = []
	for r in game.S["rooms"]:
		if int(r["h"]) == spot_i:
			l.append(r)
	return l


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
	mtex = game.ui_map()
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
		var c: Node3D = game.ride.own()
		if c == null:
			if game.S["cars"].is_empty():
				toast("ما عندك سيارة بعد", true)
				return
			game.parks.find(game.S["cars"][game.S["cur"]])
			return
		if game.mode == "drive" and game.car == c:
			toast("أنت گاعد بيها")
			return
		# الشغل يبقى مثل ما هو: من توصل لسيارتك يرجع السهم لمكان الشغل
		var lt: bool = bool(c.get_meta("card").get("lent", false))
		game.nav.go(c.global_position, "سيارة " + game.tale.gn() if lt else "سيارتك", "car")
		game.nav.step(0.0)
		mo = mv.size / 2.0 - _uv(c.global_position.x, c.global_position.z) * mz
		_map_fix()
		toast("امشي ورا الأسهم لحد سيارتك"), BOX2, TXT, "car", 50.0, 19)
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
	for w in game.net.others.values():
		if not w["q"].is_empty():
			_pin(at.call(w["at"].x, w["at"].z), "user", Color("e056fd"), z * 0.85)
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


# ============ الدردشة ============
var chat_v: VBoxContainer = null


# مربع صغير على الشاشة: آخر ثلاث رسائل، وخانة كتابة
var cbox: VBoxContainer = null
var cline: LineEdit = null
var clist: VBoxContainer = null
var ckey: String = ""


func chat_box() -> void:
	cbox = VBoxContainer.new()
	cbox.name = "chatbox"
	cbox.layout_direction = Control.LAYOUT_DIRECTION_LTR
	cbox.add_theme_constant_override("separation", 5)
	cbox.position = Vector2(326, 14)
	cbox.custom_minimum_size.x = 444
	cbox.size.x = 444
	cbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.pad.add_child(cbox)
	clist = VBoxContainer.new()
	clist.add_theme_constant_override("separation", 3)
	clist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	cbox.add_child(r)
	cbox.add_child(clist)
	cline = LineEdit.new()
	cline.name = "cline"
	cline.placeholder_text = "اكتب رسالة..."
	cline.max_length = 90
	cline.custom_minimum_size = Vector2(0, 44)
	cline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cline.text_direction = Control.TEXT_DIRECTION_RTL
	cline.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cline.add_theme_font_size_override("font_size", 18)
	for q in ["normal", "focus"]:
		cline.add_theme_stylebox_override(q, sb(Color(INK, 0.45 if q == "normal" else 0.9), 9, GOLD if q == "focus" else Color(1, 1, 1, 0.16), 10))
	r.add_child(cline)
	var go := func(t: String) -> void:
		if t.strip_edges() == "":
			cline.release_focus()
			return
		if not game.net.linked():
			toast("ماكو اتصال هسه", true)
		elif game.net.say(t):
			cline.text = ""
			cline.release_focus()
			chat_fill()
		else:
			toast("شوية شوية، انتظر ثانية")
	cline.text_submitted.connect(go)
	var b := Button.new()
	b.name = "csend"
	b.custom_minimum_size = Vector2(56, 44)
	b.focus_mode = Control.FOCUS_NONE
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, sb(Color(INK, 0.55) if z != "pressed" else Color(GREEN, 0.9), 9, Color(1, 1, 1, 0.25), 4))
	var i := TextureRect.new()
	i.texture = Pages.tex("ic_send")
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.flip_h = true
	i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(i)
	b.pressed.connect(func() -> void: go.call(cline.text))
	r.add_child(b)
	mini_chat()


# آخر ثلاث رسائل
func mini_chat() -> void:
	if clist == null:
		return
	for c in clist.get_children():
		clist.remove_child(c)
		c.queue_free()
	var l: Array = game.net.log_l
	cbox.visible = not bool(game.S["set"].get("hush", false))
	for i in range(maxi(0, l.size() - 3), l.size()):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sb(Color(INK, 0.50), 9, Color.TRANSPARENT, 6))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := RichTextLabel.new()
		t.bbcode_enabled = true
		t.fit_content = true
		t.scroll_active = false
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.text_direction = Control.TEXT_DIRECTION_RTL
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.custom_minimum_size.x = 316
		t.add_theme_font_override("normal_font", font)
		t.add_theme_font_size_override("normal_font_size", 17)
		t.push_paragraph(HORIZONTAL_ALIGNMENT_RIGHT, Control.TEXT_DIRECTION_RTL)
		t.push_color(Color("7ee2a0") if l[i][2] else GOLD)
		t.add_text(str(l[i][0]) + ": ")
		t.pop()
		t.push_color(TXT)
		t.add_text(str(l[i][1]))
		p.add_child(t)
		clist.add_child(p)


# شلون تلعبون سوا بدون إنترنت
func near_help() -> void:
	var v := open("near", "اللعب بدون إنترنت", "user", 760.0, GOLD, func() -> void: settings("more"))
	var st: Label = lab(v, game.net.status(), 21, Color("7ee2a0") if game.net.linked() else GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var tm := Timer.new()
	tm.wait_time = 1.0
	tm.autostart = true
	tm.timeout.connect(func() -> void:
		st.text = game.net.status()
		st.add_theme_color_override("font_color", Color("7ee2a0") if game.net.linked() else GOLD))
	v.add_child(tm)
	var s := scroll(v, 10)
	var l: Array = [
		"واحد منكم بس يشغّل الهوتسبوت: إعدادات الجهاز، نقطة اتصال (Hotspot)، وشغلها",
		"الباقين: إعدادات الجهاز، Wi-Fi، واختاروا اسم جهازه واكتبوا الرمز",
		"إذا الجهاز گال ماكو إنترنت، اختاروا البقاء متصل",
		"كلكم افتحوا اللعبة وادخلوا المدينة. تشوفون بعض وحدكم خلال ثواني",
		"لازم كلكم بنفس نسخة اللعبة، وقريبين من بعض"]
	for i in l.size():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sb(BOX, 14, Color.TRANSPARENT, 12))
		s.add_child(p)
		var r := row(p, 14)
		lab(r, str(i + 1), 30, GOLD).custom_minimum_size.x = 34
		var t := lab(r, l[i], 20)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func chat() -> void:
	var N: Node = game.net
	N.fresh_n = 0
	var v := open("chat", "الدردشة", "chat", 600.0, Color("e056fd"))
	lab(v, N.status(), 18, Color("7ee2a0") if N.linked() else SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var r := row(v, 10)
	var e := LineEdit.new()
	e.placeholder_text = "اكتب رسالة"
	e.max_length = 90
	e.custom_minimum_size.y = 56
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_direction = Control.TEXT_DIRECTION_RTL
	e.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	e.add_theme_font_size_override("font_size", 22)
	for q in ["normal", "focus"]:
		e.add_theme_stylebox_override(q, sb(BOX2, 14, GOLD if q == "focus" else LINE, 12))
	e.name = "line"
	r.add_child(e)
	var go := func(t: String) -> void:
		if t.strip_edges() == "":
			return
		if not N.joined:
			toast("ماكو اتصال هسه", true)
		elif N.say(t):
			e.text = ""
		else:
			toast("شوية شوية، انتظر ثانية")
	e.text_submitted.connect(go)
	var b := btn(r, "ارسل", func() -> void: go.call(e.text), GREEN, Color.WHITE, "", 56.0, 21)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 110
	b.name = "send"
	var g := grid(v, 4, 8)
	for q in ["هلو شباب", "وينك؟", "تعال يمي", "نتسابق؟"]:
		btn(g, q, func() -> void: go.call(q), BOX2, TXT, "", 44.0, 18)
	chat_v = scroll(v, 8)
	chat_fill()


func chat_fill() -> void:
	mini_chat()
	game.net.fresh_n = 0
	if chat_v == null or not is_instance_valid(chat_v):
		return
	for c in chat_v.get_children():
		chat_v.remove_child(c)
		c.queue_free()
	var l: Array = game.net.log_l
	if l.is_empty():
		lab(chat_v, "ماكو رسايل بعد", 19, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(l.size() - 1, -1, -1):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", sb(Color("1f4a3a") if l[i][2] else BOX, 14, Color.TRANSPARENT, 10))
		p.mouse_filter = Control.MOUSE_FILTER_PASS
		var q := col(p, 0)
		lab(q, l[i][0], 16, GOLD)
		lab(q, l[i][1], 21).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chat_v.add_child(p)


# ============ الإعدادات ============

func settings(tab: String) -> void:
	gate.settings(tab)


# ============ الحساب ============

# حذف التقدم: سؤالين، لأن ما يرجع
func wipe_ask() -> void:
	var back := func() -> void: settings("me")
	ask("تحذف كل تقدمك؟", "الفلوس والسيارات والملابس والمستوى تنمسح، وتبدي من الصفر", "اي، كمّل", func() -> void:
		ask("آخر سؤال: متأكد؟", "بعد الحذف ما نگدر نرجّع أي شي. تسجيل دخولك يبقى", "احذف كلشي", func() -> void:
			dark("نبدي من جديد", func() -> void: game.start_over()), back), back)


func account(note: String) -> void:
	var A: Node = game.acc
	if game.mode == "menu" and gate.account(note):
		return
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
			var pn: String = "Google" if str(A.tok.get("prov", "")) == "google" else "Discord"
			var bx := PanelContainer.new()
			bx.add_theme_stylebox_override("panel", sb(Color(GREEN, 0.16), 16, GREEN, 14))
			s.add_child(bx)
			var br := row(bx, 14)
			br.add_child(pic("check", 40, GREEN))
			var bc := col(br, 0)
			lab(bc, "انت مسجّل بـ %s" % pn, 26, TXT)
			lab(bc, A.title(), 20, SUB)
			lab(s, "تقدمك ينحفظ بحسابك ويرجع على أي جهاز", 19, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			var bye := func() -> void: ask("تسجيل خروج؟", "تقدمك محفوظ، ويرجع من تدخل مرة ثانية", "اي، سجّل خروج", A.out, func() -> void: account(""))
			for q in [["google", "Google", white, INK], ["discord", "Discord", Color("5865f2"), Color.WHITE]]:
				var mine: bool = q[1] == pn
				btn(s, ("مسجّل بـ %s" if mine else "ادخل بـ %s") % q[1], func() -> void:
					if mine:
						ask("انت مسجّل بـ %s" % pn, "تريد تسجّل خروج؟", "اي، سجّل خروج", A.out, func() -> void: account(""))
					else:
						ask("انت مسجّل بـ %s" % pn, "حتى تدخل بـ %s لازم تسجّل خروج أول" % q[1], "سجّل خروج", A.out, func() -> void: account("")), q[2] if mine else Color(q[2], 0.45), q[3], q[0], 56.0, 21).name = q[0]
			btn(s, "تسجيل خروج", bye, RED, Color.WHITE, "exit").name = "out"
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
					gate.enter()
				else:
					close(), BOX2, TXT, "user", 58.0, 21).name = "guest"
	if A.st in ["in", "guest"] and game.S["made"]:
		btn(s, "احذف البيانات وابدي من جديد", wipe_ask, Color(RED, 0.22), RED.lightened(0.3), "flip", 50.0, 19).name = "wipe"
	btn(v, "الخصوصية", func() -> void: OS.shell_open(A.URL + "/functions/v1/login/privacy"), Color(BOX, 0.6), SUB, "", 42.0, 17)
