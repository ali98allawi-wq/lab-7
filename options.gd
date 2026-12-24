extends RefCounted
# الإعدادات: أيقونات على الجنب وصفحة واسعة، أشرطة سحب ومربعات صح

const Pics = preload("res://pics.gd")
const Version = preload("res://version.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
const TABS := [["draw", "الرسوميات", "paint"], ["ctl", "التحكم", "stickic"], ["snd", "الصوت", "louder"], ["city", "المدينة", "home"], ["upd", "التحديث", "down"]]

var game: Variant = null
var tab: String = "draw"
var sc: ScrollContainer
var sy: int = 0


func open() -> void:
	sy = 0
	show()


func show() -> void:
	if is_instance_valid(sc) and sc.is_inside_tree():
		sy = sc.scroll_vertical
	var box: VBoxContainer = game._open("الإعدادات")
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var rail := VBoxContainer.new()
	rail.custom_minimum_size = Vector2(150, 0)
	rail.add_theme_constant_override("separation", 8)
	row.add_child(rail)
	for q in TABS:
		var id: String = q[0]
		var on: bool = tab == id
		var b: Button = game._button(rail, "", Color.WHITE, func() -> void:
			tab = id
			sy = 0
			sc = null
			show())
		b.name = "tab_" + id
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(150, 90)
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = game._style(Color("2a6474") if on else Color("133844"), 12, 0)
			sb.border_color = GOLD
			sb.border_width_left = 5 if on else 0
			b.add_theme_stylebox_override(st, sb)
		var k: Control = game.IconPad.new()
		k.kind = q[2]
		k.bare = true
		k.tone = Color("2a6474") if on else Color("133844")
		k.size = Vector2(62, 62)
		k.lit = on
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(k)
		var l: Label = game._label(b, q[1], 19, GOLD if on else TXT)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -34.0
		l.offset_bottom = -5.0
		b.resized.connect(func() -> void:
			k.position = Vector2((b.size.x - 62.0) / 2.0, (b.size.y - 34.0 - 62.0) / 2.0 + 3.0))
	sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	var pg := VBoxContainer.new()
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pg.add_theme_constant_override("separation", 12)
	sc.add_child(pg)
	call("_" + tab, pg)
	sc.set_deferred("scroll_vertical", sy)


# ============ القطع ============

func _head(pg: Node, t: String) -> void:
	game._label(pg, t, 22, SUB).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _line(pg: Node, t: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.custom_minimum_size = Vector2(0, 58)
	r.add_theme_constant_override("separation", 16)
	pg.add_child(r)
	var l: Label = game._label(r, t, 25, TXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game._line(pg)
	return r


# شكل الشريط
func dress(s: HSlider) -> void:
	s.layout_direction = Control.LAYOUT_DIRECTION_LTR
	s.scrollable = false
	s.focus_mode = Control.FOCUS_NONE
	var a: StyleBoxFlat = game._style(Color(1, 1, 1, 0.16), 7)
	a.content_margin_top = 7
	a.content_margin_bottom = 7
	s.add_theme_stylebox_override("slider", a)
	for k in ["grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(k, game._style(GOLD, 7))
	var im := Image.create_empty(46, 46, false, Image.FORMAT_RGBA8)
	for y in 46:
		for x in 46:
			var d: float = Vector2(x - 22.5, y - 22.5).length()
			im.set_pixel(x, y, Color(1, 1, 1, clampf(22.0 - d, 0.0, 1.0)))
	var gt := ImageTexture.create_from_image(im)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(k, gt)


func slide(pg: Node, t: String, v: float, lo: float, hi: float, fmt: Callable, cb: Callable) -> HSlider:
	var r: HBoxContainer = _line(pg, t)
	var n: Label = game._label(r, fmt.call(v), 25, GOLD)
	n.custom_minimum_size = Vector2(120, 0)
	var s := HSlider.new()
	s.layout_direction = Control.LAYOUT_DIRECTION_LTR
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = v
	s.custom_minimum_size = Vector2(400, 58)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dress(s)
	s.value_changed.connect(func(x: float) -> void:
		n.text = fmt.call(x)
		cb.call(x))
	r.add_child(s)
	return s


func check(pg: Node, t: String, v: bool, cb: Callable) -> Button:
	var r: HBoxContainer = _line(pg, t)
	var b: Button = game._button(r, "✓" if v else "", TEAL if v else Color("0b2229"), func() -> void:
		cb.call(not v)
		show())
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(56, 52)
	b.add_theme_font_size_override("font_size", 32)
	for st in ["normal", "hover"]:
		var sb: StyleBoxFlat = game._style(TEAL if v else Color("0b2229"), 10, 3)
		sb.border_color = Color("9fc3c7")
		b.add_theme_stylebox_override(st, sb)
	return b


func _pct(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


# بطاقة بصورة أو أيقونة
func _card(r: Node, t: String, pic: Texture2D, ic: String, on: bool, good: bool, cb: Callable) -> Button:
	var b: Button = game._button(r, "", Color.WHITE, cb)
	b.custom_minimum_size = Vector2(0, 190)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = game._style(Color("245563") if on else Color("133844"), 14, 4 if on else 0)
		sb.border_color = GOLD
		b.add_theme_stylebox_override(st, sb)
	if pic != null:
		var p := TextureRect.new()
		p.texture = pic
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.offset_left = 8.0
		p.offset_right = -8.0
		p.offset_top = 44.0
		p.offset_bottom = -8.0
		b.add_child(p)
	elif ic != "":
		var k: Control = game.IconPad.new()
		k.kind = ic
		k.bare = true
		k.tone = Color("245563") if on else Color("133844")
		k.size = Vector2(110, 110)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(k)
		b.resized.connect(func() -> void:
			k.position = Vector2((b.size.x - 110.0) / 2.0, 58.0))
	var l: Label = game._label(b, t + ("  (مناسب لجهازك)" if good else ""), 20, GOLD if on else TXT)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 6.0
	l.offset_bottom = 40.0
	return b


# ============ الصفحات ============

func _draw(pg: VBoxContainer) -> void:
	_head(pg, "جودة الرسم")
	var r: HBoxContainer = game._hbox(pg)
	for i in 3:
		var n: int = i
		_card(r, game.QUALITY[i]["n"], Pics.tex("q%d" % i), "tune", game.quality == i, game.best_q() == i, func() -> void:
			game.auto_q = false
			game.gfx = {}
			game.set_quality(n)
			show())
	check(pg, "تلقائي: ينزل وحده إذا اللعبة ثگلت", game.auto_q, func(x: bool) -> void:
		game.auto_q = x)
	var top: Dictionary = game.gfx_max()
	slide(pg, "مسافة الرؤية", game.gfx_far(), 180.0, top["far"], func(v: float) -> String:
		return "%d م" % roundi(v), func(v: float) -> void:
		game.gfx["far"] = v
		game.gfx_apply())
	slide(pg, "دقة الصورة", game.gfx_scale(), 0.5, top["scale"], _pct, func(v: float) -> void:
		game.gfx["scale"] = v
		game.gfx_apply())
	slide(pg, "عدد الناس والسيارات", game.gfx_crowd(), 0.2, 1.0, _pct, func(v: float) -> void:
		game.gfx["crowd"] = v
		game.gfx_apply())
	check(pg, "تنعيم الحواف", game.gfx.get("smooth", game.quality > 0 or game.fps_ok), func(x: bool) -> void:
		game.gfx["smooth"] = x
		game.gfx_apply())
	check(pg, "تفاصيل السيارات القريبة", game.gfx.get("near", game.quality > 0), func(x: bool) -> void:
		game.gfx["near"] = x
		game.gfx_apply())
	game._button(pg, "رجّع الإعدادات المناسبة", TEAL, func() -> void:
		game.gfx = {}
		game.auto_q = true
		game.set_quality(game.best_q())
		show())
	_head(pg, "الشاشة")
	check(pg, "أسماء اللاعبين", game.names_on, func(x: bool) -> void:
		game.names_on = x)
	check(pg, "احمرار الأطراف عند الضربة", game.red_on, func(x: bool) -> void:
		game.red_on = x)
	check(pg, "عدّاد FPS", game.show_fps, func(x: bool) -> void:
		game.show_fps = x)
	if game.gfx_note != "":
		game._label(pg, "كرت الشاشة: " + game.gfx_note, 18, SUB)


func _ctl(pg: VBoxContainer) -> void:
	_head(pg, "سياقة السيارة")
	var r: HBoxContainer = game._hbox(pg)
	for q in [[1, "سهمين", "arrows"], [0, "الستيرن", "wheelic"], [2, "العصا", "stickic"]]:
		var n: int = q[0]
		_card(r, q[1], null, q[2], game.steer_kind == n, false, func() -> void:
			game.steer_kind = n
			show())
	_head(pg, "عصا المشي")
	var r2: HBoxContainer = game._hbox(pg)
	game._button(r2, "ثابتة بمكانها", Color.WHITE if game.joy_float else GOLD, func() -> void:
		game.joy_float = false
		game._knob()
		show())
	game._button(r2, "تطلع وين ما تلمس", GOLD if game.joy_float else Color.WHITE, func() -> void:
		game.joy_float = true
		game._knob()
		show())
	slide(pg, "حجم العصا والستيرن", game.joy_size, 0.7, 1.6, _pct, func(v: float) -> void:
		game.joy_size = v
		game._stick_home()
		game._knob())
	slide(pg, "حجم كل الأزرار", game.pad_all, 0.7, 1.5, _pct, func(v: float) -> void:
		game.pad_all = v
		game._place_pads())
	game._button(pg, "تعديل كل زر: الحجم والمكان", TEAL, game.open_edit)
	_head(pg, "الكاميرا")
	slide(pg, "حساسية يمين ويسار", game.sens.x, 0.3, 2.0, _pct, func(v: float) -> void:
		game.sens.x = v)
	slide(pg, "حساسية فوگ وجوّه", game.sens.y, 0.0, 2.0, _pct, func(v: float) -> void:
		game.sens.y = v)
	_head(pg, "أخرى")
	check(pg, "أسهم الطريق الصفرة", game.arrows_on, func(x: bool) -> void:
		game.arrows_on = x)
	check(pg, "اهتزاز الموبايل عند الدعمة", game.vibrate, func(x: bool) -> void:
		game.vibrate = x
		if x:
			Input.vibrate_handheld(120))


func _snd(pg: VBoxContainer) -> void:
	for q in [["all", "الصوت العام"], ["music", "الموسيقى والراديو"], ["eng", "صوت السيارة"], ["fx", "المؤثرات"], ["people", "الناس والمدينة"]]:
		var ch: String = q[0]
		slide(pg, q[1], game.sounds.vol[ch], 0.0, 1.0, _pct, func(v: float) -> void:
			game.sounds.vol[ch] = v
			game.sounds.apply())
	check(pg, "الراديو يشتغل وحده بالسيارة", game.radio_auto, func(x: bool) -> void:
		game.radio_auto = x)
	check(pg, "كتم الدردشة", game.chat_off, func(x: bool) -> void:
		game.chat_off = x
		game._chat_show())


func _city(pg: VBoxContainer) -> void:
	if game.mode != "play":
		var l0: Label = game._label(pg, "كل الي على نفس الواي فاي أو الهوتسبوت يتشاوفون بالمدينة وحدهم، لحد 6 لاعبين. وإذا أنت وحدك تلعب عادي.", 24, TXT)
		l0.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		game._button(pg, "الخروج من اللعبة", Color.WHITE, func() -> void:
			game._ask_exit(show))
		return
	var names: String = game.pname + " (أنت)"
	for id in game.net.players:
		names += "، " + game.net.players[id]["n"]
	game._label(pg, game.Store.CITY_N, 32, GOLD)
	var l: Label = game._label(pg, "الموجودين هسه: " + names, 24, TXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var h: Label = game._label(pg, "أصحابك على نفس الواي فاي أو الهوتسبوت يطلعون عندك وحدهم أول ما يدخلون المدينة. ما يحتاج إنترنت.", 21, SUB)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game._line(pg)
	game._button(pg, "القائمة الرئيسية", TEAL, func() -> void:
		game.close_now()
		game.to_menu())
	game._button(pg, "الخروج من اللعبة", Color.WHITE, func() -> void:
		game._ask_exit(show))
	game._label(pg, "كل شي ينحفظ وحده", 20, SUB)


func _upd(pg: VBoxContainer) -> void:
	game._label(pg, "النسخة %s (رقم %d)" % [Version.NAME, Version.BUILD], 28, TXT)
	game.upd_lbl = game._label(pg, "", 24, TXT)
	game.upd_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	game.upd_lbl.custom_minimum_size = Vector2(0, 150)
	game.upd_row = game._hbox(pg)
	game.upd_state = ""
	game._upd_show()
	if FileAccess.file_exists("user://update_status"):
		game._label(pg, "عند الفتح: " + FileAccess.get_file_as_string("user://update_status"), 19, SUB)
