extends RefCounted
# الصفحات الكاملة: الملابس، الفندق، المحلات، المعرض، التعديل. تستعمل قطع ui.gd

const Cars = preload("res://cars.gd")
const Data = preload("res://goods.gd")
const Folk = preload("res://folk.gd")
const INK := Color("0e1217")
const BOX := Color("1a2028")
const BOX2 := Color("242c36")
const LINE := Color("37424f")
const TXT := Color("f3f5f7")
const SUB := Color("9aa7b4")
const GOLD := Color("ffc233")
const GREEN := Color("2fbf71")
const RED := Color("e5484d")
const BLUE := Color("3b82f6")
const GEM := Color("ffd45e")
var ui: Control = null
var game: Node = null
static var pj: Dictionary = {}
static var pb := PackedByteArray()
static var pt: Dictionary = {}
static var pi: Dictionary = {}
static var plk := Mutex.new()


# صور القطع تنفك بخيط ثاني من بداية اللعبة
static func warm() -> void:
	tex("gem")
	var l: Array = []
	for o in Data.WEAR:
		if not pt.has(o[1]):
			l.append(o[1])
	var j: Dictionary = pj
	var b: PackedByteArray = pb
	WorkerThreadPool.add_task(func() -> void:
		for k in l:
			if j.has(k):
				var i := Image.new()
				if i.load_webp_from_buffer(b.slice(int(j[k][0]), int(j[k][0]) + int(j[k][1]))) == OK:
					i.generate_mipmaps()
					plk.lock()
					pi[k] = i
					plk.unlock())


# صورة من الملف المجمع
static func tex(k: String) -> Texture2D:
	if pt.has(k):
		return pt[k]
	if pj.is_empty():
		var f := FileAccess.open("res://data/pics.bin", FileAccess.READ)
		if f == null:
			return null
		pj = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
		pb = f.get_buffer(f.get_length() - f.get_position())
	if not pj.has(k):
		return null
	plk.lock()
	var i: Image = pi.get(k)
	pi.erase(k)
	plk.unlock()
	if i == null:
		i = Image.new()
		if i.load_webp_from_buffer(pb.slice(int(pj[k][0]), int(pj[k][0]) + int(pj[k][1]))) != OK:
			return null
		i.generate_mipmaps()
	pt[k] = ImageTexture.create_from_image(i)
	return pt[k]


func shade(c: Color, r: int = 14, line: Color = Color.TRANSPARENT, pad: int = 12) -> StyleBoxFlat:
	return ui.sb(c, r, line, pad)


func photo(k: String, cover: bool = false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(k)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ============ هيكل الصفحة ============
# w: عرض اللوحة من الشاشة. الباقي على اليسار للمعروض، وينسحب بالإصبع حتى يفتر

func shell(k: String, title_t: String, icon_k: String, tint: Color, w: float, back: Callable = Callable()) -> VBoxContainer:
	if ui.win != null:
		ui.win.queue_free()
	ui.kind = k
	game.pad.visible = false
	game.pad.clear()
	var win := Control.new()
	ui.win = win
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.layout_direction = Control.LAYOUT_DIRECTION_LTR
	ui.add_child(win)
	ui.move_child(win, 0)
	if w < 1.0:
		win.gui_input.connect(_turn)
		_zooms(win)
		game.st_x = -w
	var p := PanelContainer.new()
	p.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var bx: StyleBoxFlat = shade(Color(INK, 0.90 if w < 1.0 else 0.96), 0, Color.TRANSPARENT, 16)
	if w < 1.0:
		bx.border_width_left = 3
		bx.border_color = Color(tint, 0.9)
		bx.shadow_size = 18
		bx.shadow_color = Color(0, 0, 0, 0.35)
	p.add_theme_stylebox_override("panel", bx)
	p.anchor_left = 1.0 - w
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	win.add_child(p)
	var v: VBoxContainer = ui.col(p, 12)
	v.layout_direction = Control.LAYOUT_DIRECTION_RTL
	ui.tips.anchor_left = (1.0 - w) / 2.0 if w < 1.0 else 0.5
	ui.tips.anchor_right = ui.tips.anchor_left
	ui.tips.offset_top = 82.0 if w < 1.0 else ui.get_viewport_rect().size.y - 150.0
	if ui.bigl != null and is_instance_valid(ui.bigl):
		ui.bigl.queue_free()
	ui.header(v, title_t, icon_k, tint, back)
	return v


func _turn(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		game.st_auto = false
		game.st_yaw += e.relative.x * 0.009


func _zooms(win: Control) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.position = Vector2(24, 0)
	r.anchor_top = 1.0
	r.anchor_bottom = 1.0
	r.offset_top = -78
	r.offset_bottom = -22
	win.add_child(r)
	for q in [["zin", "plus", 1.25], ["zout", "minus", 0.8]]:
		var b: Button = ui.btn(r, "", func() -> void: game.st_zoom = clampf(game.st_zoom * float(q[2]), 0.75, 2.2), Color(INK, 0.6), TXT, q[1], 56.0)
		b.custom_minimum_size.x = 56
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.name = q[0]


func chip(p: Node, t: String, on: bool, cb: Callable, nm: String, tint: Color = GOLD, k: String = "", h: float = 46.0) -> Button:
	var b: Button = ui.btn(p, t, cb, tint if on else BOX2, INK if on else TXT, k, h, 18)
	b.name = nm
	return b


func price(p: Node, k: int, g: int, z: int = 18, al: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var r: HBoxContainer = ui.row(p, 5)
	r.alignment = BoxContainer.ALIGNMENT_CENTER if al == HORIZONTAL_ALIGNMENT_CENTER else BoxContainer.ALIGNMENT_BEGIN
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if g > 0:
		r.add_child(gem(z + 8))
		ui.lab(r, str(g), z, GEM)
	if k > 0:
		ui.lab(r, Data.cash(k), z, Color("7ee2a0"))
	if g <= 0 and k <= 0:
		ui.lab(r, "مجاني", z, Color("7ee2a0"))


func gem(z: float) -> TextureRect:
	var t := photo("gem")
	t.custom_minimum_size = Vector2(z, z)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t


func wipe(c: Node) -> void:
	for q in c.get_children():
		c.remove_child(q)
		q.queue_free()


# ============ الملابس ============
const CATS := [["top", "فوگاني", "p2"], ["bot", "تحتاني", "b2"], ["shoes", "أحذية", "h7"], ["hat", "شفقات", "cap_red"], ["glass", "نظارات", "gl_gold"], ["mask", "ماسكات", "mask_blue"], ["helm", "خوذ", "helm_moto"], ["bag", "جنط", "bag_army"]]
const SORTS := ["الأحدث", "الأندر", "الأرخص", "الأغلى"]
var cat: String = "top"
var mine: bool = false
var sort: int = 0
var rare: int = -1
var pick: String = ""
var wr: Dictionary = {}
var cart: Array = []
var cards: Dictionary = {}
var foot: VBoxContainer = null
var shown: String = ""


func has(id: String) -> bool:
	if id in game.S["have"]:
		return true
	var o: Array = Data.piece(id)
	return not o.is_empty() and int(o[3]) == 0 and int(o[5]) == 0


# الاسم، السعر، الندرة، السعر النادر
func about(id: String) -> Array:
	var o: Array = Data.piece(id)
	return [o[2], o[3], o[4], o[5]] if not o.is_empty() else ["", 0, 0, 0]


func slot(id: String) -> String:
	var o: Array = Data.piece(id)
	return "top" if o.is_empty() else ("hat" if o[0] == "helm" else str(o[0]))


func worn(id: String, w: Dictionary) -> bool:
	return str(w[slot(id)]) == id


func wear_open() -> void:
	game.look()
	wr = game.S["wear"].duplicate(true)
	cart = []
	cat = "top"
	pick = str(wr["top"])
	mine = false
	shown = ""
	wear()


func _model() -> void:
	game.st_focus = "head" if cat in ["hat", "glass", "mask", "helm"] or cat == "face" and f_tab != "body" else ("back" if cat == "bag" else "")
	if shown == str(wr) and game.stage != null:
		return
	shown = str(wr)
	var l: Dictionary = game.look_of(wr)
	l["mh"]["me"] = true
	# القطعة الجديدة تنبني بخيط، والقديمة تبقى ظاهرة لحد ما تجهز
	if game.stage != null:
		var key: String = shown
		var n: int = 0
		while n < 600 and Folk.mesh(l["mh"], 0, false) == null:
			n += 1
			await game.get_tree().process_frame
			if shown != key or game.stage == null:
				return
	game.stage_show("man", {"look": l})


func ids() -> Array:
	var l: Array = []
	for o in Data.WEAR:
		if o[0] == cat and str(wr["g"]) in str(o[8]):
			l.append(o[1])
	l = l.filter(func(i: String) -> bool: return (not mine or has(i)) and (rare < 0 or int(about(i)[2]) == rare))
	var cost := func(i: String) -> int: return int(about(i)[1]) + int(about(i)[3]) * 25
	match sort:
		0:
			if mine:
				l.sort_custom(func(a: String, b: String) -> bool: return game.S["have"].find(a) > game.S["have"].find(b))
		1:
			l.sort_custom(func(a: String, b: String) -> bool: return int(about(a)[2]) > int(about(b)[2]))
		2:
			l.sort_custom(func(a: String, b: String) -> bool: return cost.call(a) < cost.call(b))
		3:
			l.sort_custom(func(a: String, b: String) -> bool: return cost.call(a) > cost.call(b))
	return l


func wear() -> void:
	_model()
	if cat == "face":
		face()
		return
	var tint := Color("9a7bff")
	var v: VBoxContainer = shell("wear", "ملابسي" if game.mode == "menu" else ui._head()[0], "clothes", tint, 0.56)
	var r: HBoxContainer = ui.row(v, 8)
	chip(r, "المتجر", not mine, func() -> void:
		mine = false
		wear(), "shop", tint, "market")
	chip(r, "ملابسي", mine, func() -> void:
		mine = true
		wear(), "mine", tint, "clothes")
	chip(r, "شكلي", false, func() -> void:
		cat = "face"
		wear(), "cat_face", tint, "user")
	chip(r, SORTS[sort], false, func() -> void:
		sort = (sort + 1) % 4
		wear(), "sort", tint, "swap")
	chip(r, "كل الندرات" if rare < 0 else Data.RARE[rare][0], rare >= 0, func() -> void:
		rare = rare + 1 if rare < 5 else -1
		wear(), "rare", GOLD if rare < 0 else Color(str(Data.RARE[rare][1])))
	var b: HBoxContainer = ui.row(v, 12)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side: VBoxContainer = ui.col(b, 8)
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.custom_minimum_size.x = 92
	for q in CATS:
		_cat(side, q, tint)
	var s: VBoxContainer = ui.scroll(b)
	var g: GridContainer = ui.grid(s, 4, 10)
	cards = {}
	var l: Array = ids()
	for i in l:
		_card(g, i)
	if l.is_empty():
		var t: Label = ui.lab(s, "ما عندك شي بهذا القسم. شوف المتجر" if mine else "ماكو قطع بهاي الندرة", 21, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot = ui.col(v, 8)
	_foot()


func _cat(p: Node, q: Array, tint: Color) -> void:
	var on: bool = q[0] == cat
	var b := Button.new()
	b.name = "cat_" + q[0]
	b.custom_minimum_size = Vector2(92, 48)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, shade(Color(tint, 0.28) if on else BOX, 12, tint if on else Color.TRANSPARENT, 4))
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		cat = q[0]
		pick = ""
		game.st_auto = false
		game.st_yaw = PI * 0.86 if cat == "bag" else 0.25
		wear())
	var c: VBoxContainer = ui.col(b, 0)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := photo(q[2])
	t.custom_minimum_size.y = 28
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(t)
	ui.lab(c, q[1], 15, TXT if on else SUB, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(b)


func _style(id: String) -> void:
	var b: Button = cards[id]
	var on: bool = id == pick
	for z in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(z, shade(Color("46525f") if on else Color("2c3641"), 12, Color.WHITE if on else Color.TRANSPARENT, 4))


func _card(p: Node, id: String) -> void:
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(0, 168)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	cards[id] = b
	_style(id)
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		choose(id))
	var c: VBoxContainer = ui.col(b, 2)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 4
	c.offset_bottom = -8
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := photo(id)
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(t)
	p.add_child(b)
	var a: Array = about(id)
	var n: Label = ui.lab(c, a[0], 15, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	n.clip_text = true
	if has(id):
		ui.lab(c, "لابسه" if worn(id, game.S["wear"]) else "عندك", 15, GOLD if worn(id, game.S["wear"]) else SUB, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if gift(id):
			ui.lab(c, "مجاني", 16, Color("7ee2a0"), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			price(c, a[1], a[3], 16)
	var ln := ColorRect.new()
	ln.color = Color(str(Data.RARE[int(a[2])][1]))
	ln.anchor_top = 1.0
	ln.anchor_bottom = 1.0
	ln.anchor_right = 1.0
	ln.offset_top = -5
	ln.offset_left = 8
	ln.offset_right = -8
	ln.offset_bottom = -2
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ln)
	if id in cart:
		_mark(b)


func _mark(b: Button) -> void:
	var i: TextureRect = ui.pic("bag", 26, GOLD)
	i.name = "inbag"
	b.add_child(i)
	i.position = Vector2(8, 8)
	i.size = Vector2(26, 26)


func choose(id: String) -> void:
	var was: String = pick
	pick = id
	var s: String = slot(id)
	# ضغطة ثانية على نفس القطعة تنزعها
	if not s in ["top", "bot", "shoes"] and was == id and worn(id, wr):
		wr[s] = ""
	else:
		wr[s] = id
	for q in [was, id]:
		if cards.has(q):
			_style(q)
	_model()
	_foot()


# بالدروس كل الملابس مجانية (غير النادرة)، بس قطعة وحدة من كل جزء: الجديدة تشيل القديمة
func gift(id: String) -> bool:
	return game.free_at("clothes") and int(about(id)[3]) == 0


func _unmark(id: String) -> void:
	var m: Node = cards[id].get_node_or_null("inbag") if cards.has(id) and is_instance_valid(cards[id]) else null
	if m != null:
		m.queue_free()


func _sum() -> Array:
	var k: int = 0
	var g: int = 0
	for i in cart:
		var a: Array = about(i)
		k += 0 if gift(i) else int(a[1])
		g += int(a[3])
	return [k, g]


func _foot() -> void:
	wipe(foot)
	var r: HBoxContainer = ui.row(foot, 10)
	if pick != "":
		var a: Array = about(pick)
		var q: Array = Data.RARE[int(a[2])]
		ui.lab(r, a[0], 24)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", shade(Color(Color(str(q[1])), 0.22), 9, Color(str(q[1])), 5))
		pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ui.lab(pc, " %s " % q[0], 16, Color(str(q[1])).lightened(0.25))
		r.add_child(pc)
		if not has(pick):
			if gift(pick):
				ui.lab(r, "مجاني بالدروس", 21, Color("7ee2a0"))
			else:
				price(r, a[1], a[3], 21, HORIZONTAL_ALIGNMENT_LEFT)
	else:
		ui.lab(r, "اختار قطعة حتى تشوفها عليك", 20, SUB)
	var c: HBoxContainer = ui.row(foot, 10)
	if pick != "" and not has(pick):
		var inn: bool = pick in cart
		ui.btn(c, "شيلها من السلة" if inn else "حطها بالسلة", func() -> void:
			if inn:
				cart.erase(pick)
				_unmark(pick)
			else:
				if gift(pick):
					for i in cart.duplicate():
						if gift(i) and slot(i) == slot(pick):
							cart.erase(i)
							_unmark(i)
				cart.append(pick)
				if cards.has(pick):
					_mark(cards[pick])
			_foot(), RED if inn else GREEN, Color.WHITE, "minus" if inn else "plus", 58.0, 22).name = "add"
	else:
		var same: bool = str(wr) == str(game.S["wear"])
		var b: Button = ui.btn(c, "لابسه هسه" if same else "البس", save, GREEN, Color.WHITE, "check", 58.0, 22)
		b.disabled = same or not _all_mine()
		b.name = "put"
	var t: Array = _sum()
	var cb: Button = ui.btn(c, "السلة  %d" % cart.size() if cart.is_empty() else "السلة %d   %s" % [cart.size(), "مجاني" if t[0] == 0 and t[1] == 0 else Data.cash(t[0])], basket, GOLD if not cart.is_empty() else BOX2, INK if not cart.is_empty() else SUB, "bag", 58.0, 22)
	cb.disabled = cart.is_empty()
	cb.name = "cart"


func _all_mine() -> bool:
	for s in Data.CATS:
		if str(wr[s]) != "" and not has(str(wr[s])):
			return false
	return true


func save() -> void:
	if str(game.S["wear"]) != str(wr):
		ui.count("wear", 1)
	game.S["wear"] = wr.duplicate(true)
	game._make_me()
	game.me.visible = false
	game.save()
	ui.toast("تهنّى بيها")
	wear()


func basket() -> void:
	var v: VBoxContainer = shell("wear", "السلة", "bag", Color("9a7bff"), 0.56, wear)
	var s: VBoxContainer = ui.scroll(v)
	for id in cart:
		var a: Array = about(id)
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", shade(BOX, 14, Color.TRANSPARENT, 8))
		bx.mouse_filter = Control.MOUSE_FILTER_PASS
		s.add_child(bx)
		var r: HBoxContainer = ui.row(bx, 14)
		var t := photo(id)
		t.custom_minimum_size = Vector2(84, 84)
		r.add_child(t)
		var c: VBoxContainer = ui.col(r, 0)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ui.lab(c, a[0], 22)
		ui.lab(c, Data.RARE[int(a[2])][0], 16, Color(str(Data.RARE[int(a[2])][1])).lightened(0.2))
		if gift(id):
			ui.lab(r, "مجاني", 21, Color("7ee2a0"))
		else:
			price(r, a[1], a[3], 21)
		var x: Button = ui.btn(r, "", func() -> void:
			cart.erase(id)
			if cart.is_empty():
				wear()
			else:
				basket(), BOX2, RED, "close", 52.0)
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size.x = 56
	var q: Array = _sum()
	var r2: HBoxContainer = ui.row(v, 10)
	ui.lab(r2, "المجموع", 22, SUB)
	if q[0] == 0 and q[1] == 0:
		ui.lab(r2, "مجاني", 26, Color("7ee2a0"))
	else:
		price(r2, q[0], q[1], 26, HORIZONTAL_ALIGNMENT_LEFT)
	ui.btn(v, "اشتري الكل والبسها", func() -> void:
		if not game.pay_all(q[0], q[1]):
			return
		for id in cart:
			if gift(id):
				for i in game.S["gw"].duplicate():
					if slot(str(i)) == slot(id):
						game.S["gw"].erase(i)
						game.S["have"].erase(i)
				game.S["gw"].append(id)
				wr[slot(id)] = id
			else:
				ui.count("buy", 1)
			game.S["have"].append(id)
		game.S["free"] = false
		cart = []
		# الي مجربها وما شراها ترجع لقطعته القديمة
		for z in Data.CATS:
			if str(wr[z]) != "" and not has(str(wr[z])):
				wr[z] = game.S["wear"][z]
		save(), GREEN, Color.WHITE, "check", 62.0, 24).name = "buy"


# ============ شكلي: الجسم والوجه والشعر ============
const F_TABS := [["body", "الجسم"], ["face", "الوجه"], ["hair", "الشعر"], ["beard", "اللحية"], ["eye", "العيون"]]
var f_tab: String = "body"
# أول مرة: قبل دخول المدينة
var f_first: Callable = Callable()


func face() -> void:
	cat = "face"
	game.st_focus = "" if f_tab == "body" else "head"
	var tint := Color("9a7bff")
	var back: Callable = Callable() if not f_first.is_valid() else func() -> void: pass
	var v: VBoxContainer = shell("wear", "شكلي", "user", tint, 0.56, (func() -> void:
		cat = "top"
		pick = str(wr["top"])
		wear()) if not f_first.is_valid() else back)
	var r: HBoxContainer = ui.row(v, 8)
	for q in F_TABS:
		if q[0] == "beard" and wr["g"] == "f":
			continue
		chip(r, q[1], f_tab == q[0], func() -> void:
			f_tab = q[0]
			face(), "f_" + q[0], tint)
	var s: VBoxContainer = ui.scroll(v)
	match f_tab:
		"body":
			var g: HBoxContainer = ui.row(s, 8)
			for q in [["m", "رجال"], ["f", "نسوان"]]:
				chip(g, q[1], wr["g"] == q[0], func() -> void:
					if wr["g"] != q[0]:
						var n: Dictionary = Data.starter(q[0])
						n["skin"] = wr["skin"]
						n["hc"] = wr["hc"]
						wr = n
						_redo(), "g_" + q[0], tint, "", 52.0)
			_pics(s, "الجسم", Data.BODIES[wr["g"]].map(func(q: Array) -> Array: return [q[0], "body_" + q[0], q[1]]), "b", 4)
			_dots(s, "لون البشرة", range(5), Data.SKINS, "skin")
		"face":
			ui.lab(s, "اسحب حتى تغيّر ملامحك", 19, SUB)
			for q in Data.FACE:
				_bar(s, q[0], q[1])
			ui.btn(s, "رجّع الوجه عادي", func() -> void:
				wr["face"] = {}
				_redo(), BOX2, TXT, "flip", 50.0, 19)
		"hair":
			_dots(s, "لون الشعر", Data.HAIRC, Data.HAIRC, "hc")
			_pics(s, "القصة", Data.HAIRS[wr["g"]].map(func(q: String) -> Array: return [q, "hair_%s_%s" % [wr["g"], q], ""]), "hair", 4)
		"beard":
			_pics(s, "اللحية", Data.BEARDS.map(func(q: Array) -> Array: return [q[0], "beard_" + q[0], q[1]]), "beard", 4)
			chip(s, "الشوارب: موجودة" if wr["must"] else "الشوارب: بدون", wr["must"], func() -> void:
				wr["must"] = not wr["must"]
				_redo(), "must", tint, "", 52.0)
		"eye":
			_dots(s, "لون العيون", Data.EYES.map(func(q: Array) -> String: return q[0]), Data.EYES.map(func(q: Array) -> String: return q[1]), "eye")
			var c: Array = []
			for i in Data.BROWS.size():
				c.append([Data.BROWS[i], "", "شكل %d" % (i + 1)])
			_pics(s, "الحواجب", c, "brow", 4)
	var b: HBoxContainer = ui.row(v, 10)
	ui.btn(b, "شكل عشوائي", func() -> void:
		_dice()
		_redo(), BOX2, TXT, "swap", 58.0, 21).name = "dice"
	if f_first.is_valid():
		ui.btn(b, "كمّل", func() -> void:
			var cb: Callable = f_first
			f_first = Callable()
			game.S["wear"] = wr.duplicate(true)
			game._make_me()
			game.stage_clear()
			cb.call(), GREEN, Color.WHITE, "check", 58.0, 22).name = "put"
	else:
		ui.btn(b, "احفظ شكلي", func() -> void:
			for k in Data.CATS:
				if str(wr[k]) != "" and not has(str(wr[k])):
					wr[k] = Data.starter(wr["g"])[k]
			save(), GREEN, Color.WHITE, "check", 58.0, 22).name = "put"


func _redo() -> void:
	_model()
	var at: int = 0
	for n in ui.win.find_children("*", "ScrollContainer", true, false):
		at = n.scroll_vertical
	face()
	for n in ui.win.find_children("*", "ScrollContainer", true, false):
		n.set_deferred("scroll_vertical", at)


func _pics(p: Node, t: String, l: Array, k: String, n: int) -> void:
	ui.lab(p, t, 20, TXT)
	var g: GridContainer = ui.grid(p, n, 10)
	for q in l:
		var on: bool = str(wr[k]) == str(q[0])
		var b := Button.new()
		b.name = k + "_" + str(q[0])
		b.custom_minimum_size = Vector2(0, 142 if q[1] != "" else 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true
		for z in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(z, shade(Color("46525f") if on else Color("2c3641"), 12, Color("9a7bff") if on else Color.TRANSPARENT, 4))
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			wr[k] = q[0]
			_redo())
		var c: VBoxContainer = ui.col(b, 0)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		if q[1] != "":
			var i := photo(q[1])
			i.size_flags_vertical = Control.SIZE_EXPAND_FILL
			c.add_child(i)
		if q[2] != "":
			ui.lab(c, q[2], 16, TXT, HORIZONTAL_ALIGNMENT_CENTER)
		g.add_child(b)


func _dots(p: Node, t: String, l: Array, hex: Array, k: String) -> void:
	ui.lab(p, t, 20, TXT)
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 10)
	r.add_theme_constant_override("v_separation", 10)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(r)
	for i in l.size():
		var on: bool = str(wr[k]) == str(l[i])
		var b := Button.new()
		b.name = "%s_%s" % [k, l[i]]
		b.custom_minimum_size = Vector2(54, 54)
		b.focus_mode = Control.FOCUS_NONE
		for z in ["normal", "hover", "pressed"]:
			var bx: StyleBoxFlat = shade(Color(str(hex[i])), 27, Color.WHITE if on else Color(0, 0, 0, 0.35), 0)
			bx.set_border_width_all(4 if on else 2)
			b.add_theme_stylebox_override(z, bx)
		b.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			wr[k] = l[i]
			_redo())
		r.add_child(b)


func _bar(p: Node, k: String, t: String) -> void:
	var r: HBoxContainer = ui.row(p, 12)
	var l: Label = ui.lab(r, t, 18, TXT)
	l.custom_minimum_size.x = 130
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var s := HSlider.new()
	s.name = "s_" + k
	s.min_value = 0.0 if k == "old" else -1.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(wr["face"].get(k, 0.0))
	s.custom_minimum_size = Vector2(0, 40)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	r.add_child(s)
	# الوجه يتغير وإصبعه بعده على الشريط
	s.value_changed.connect(func(_x: float) -> void:
		if absf(s.value) < 0.03:
			wr["face"].erase(k)
		else:
			wr["face"][k] = snappedf(s.value, 0.05)
		_live())


var live_on: bool = false
var live_more: bool = false


# شكل ورا شكل بدون تراكم: يخلص الحالي وبعده ياخذ آخر قيمة
func _live() -> void:
	live_more = true
	if live_on:
		return
	live_on = true
	while live_more:
		live_more = false
		await _model()
	live_on = false


func _dice() -> void:
	var g: String = wr["g"]
	wr["b"] = Data.BODIES[g].pick_random()[0]
	wr["skin"] = [0, 1, 1, 1, 2, 2, 3].pick_random()
	wr["hair"] = Data.HAIRS[g].pick_random()
	wr["hc"] = [Data.HAIRC[0], Data.HAIRC[0], Data.HAIRC[1], Data.HAIRC[2]].pick_random()
	wr["brow"] = (Data.BROWS.slice(0, 4) if g == "m" else Data.BROWS.slice(4)).pick_random()
	wr["eye"] = ["brown", "brown", "brownlight", "green"].pick_random()
	wr["beard"] = Data.BEARDS.pick_random()[0] if g == "m" else ""
	wr["face"] = {}
	for q in Data.FACE:
		if q[0] != "old":
			wr["face"][q[0]] = snappedf(randf_range(-0.6, 0.6), 0.05)


# ============ الفندق ============
const ROOM_TABS := [["all", "الكل"], ["own", "مملوك"], ["sold", "مباع"], ["free", "شاغر"], ["rent", "الإيجار"]]
var h_tab: String = "all"
var h_page: int = 0
var h_n: int = 0


func room_state(n: int) -> String:
	var r: Dictionary = ui._my_room(n)
	return "free" if r.is_empty() else str(r["how"])


func left(t: float) -> String:
	var s: float = maxf(0.0, t - Time.get_unix_time_from_system())
	return "%d يوم" % int(ceilf(s / 86400.0)) if s > 86400.0 else "%d ساعة" % int(ceilf(s / 3600.0))


func hotel(tab: String = "", n: int = 0, page: int = -1) -> void:
	var tint := Color("e8b04a")
	if tab != "":
		h_tab = tab
		h_page = 0
	if n > 0:
		h_n = n
	if page >= 0:
		h_page = page
	var all: Array = ui._room_list()
	var l: Array = all.filter(func(q: int) -> bool: return h_tab == "all" or room_state(q) == h_tab)
	if h_n == 0 or not h_n in all:
		h_n = all[0]
	game.net.eye(ui.spot_i * 1000 + h_n)
	game.room.warm(1 if h_n < 300 else 2)
	var pages: int = maxi(1, int(ceilf(l.size() / 12.0)))
	h_page = clampi(h_page, 0, pages - 1)
	var v := shell("hotel", ui._head()[0], "hotel", tint, 1.0)
	var r: HBoxContainer = ui.row(v, 18)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# الجهة اليمنى: تفاصيل الغرفة المختارة
	var a := PanelContainer.new()
	a.add_theme_stylebox_override("panel", shade(BOX, 18, Color.TRANSPARENT, 14))
	a.custom_minimum_size.x = 430
	r.add_child(a)
	_room_info(ui.col(a, 9), h_n, tint)
	var b: VBoxContainer = ui.col(r, 12)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var t: HBoxContainer = ui.row(b, 8)
	for q in ROOM_TABS:
		var c: int = all.filter(func(z: int) -> bool: return q[0] == "all" or room_state(z) == q[0]).size()
		chip(t, "%s  %d" % [q[1], c], q[0] == h_tab, func() -> void: hotel(q[0]), "tab_" + q[0], tint, "", 50.0)
	var g: GridContainer = ui.grid(b, 4, 12)
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in range(h_page * 12, mini(l.size(), h_page * 12 + 12)):
		_room_tile(g, l[i])
	if l.is_empty():
		g.columns = 1
		var e: Label = ui.lab(g, {"own": "ما عندك غرفة ملك", "sold": "ماكو غرف مباعة", "rent": "ما عندك غرفة مؤجرة", "free": "كل الغرف مأخوذة"}.get(h_tab, ""), 24, SUB, HORIZONTAL_ALIGNMENT_CENTER)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var f: HBoxContainer = ui.row(b, 12)
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in [["prev", "right", -1], ["", "", 0], ["next", "left", 1]]:
		if q[2] == 0:
			var pl: Label = ui.lab(f, "صفحة %d من %d" % [h_page + 1, pages], 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
			pl.custom_minimum_size.x = 170
			continue
		var x: Button = ui.btn(f, "", func() -> void: hotel("", 0, h_page + int(q[2])), BOX2, TXT, q[1], 50.0)
		x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size.x = 84
		x.disabled = h_page + int(q[2]) < 0 or h_page + int(q[2]) >= pages
		x.name = q[0]


func _room_tile(p: Node, n: int) -> void:
	var st: String = room_state(n)
	var on: bool = n == h_n
	var cl: Color = {"free": BOX2, "rent": Color("1f4e9e"), "own": Color("1f6b45"), "sold": Color("8e2328")}[st]
	var b := Button.new()
	b.name = "r%d" % n
	b.custom_minimum_size = Vector2(0, 96)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	for z in ["normal", "hover", "pressed"]:
		var s: StyleBoxFlat = shade(cl, 14, Color.WHITE if on else Color(cl.lightened(0.25), 0.8), 8)
		s.set_border_width_all(4 if on else 1)
		b.add_theme_stylebox_override(z, s)
	b.pressed.connect(func() -> void:
		game.snd.hit("click", 1.0)
		hotel("", n))
	var c: VBoxContainer = ui.col(b, 0)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.lab(c, str(n), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	ui.lab(c, "الطابق %d" % (n / 100), 16, Color(1, 1, 1, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(b)


func _room_info(c: VBoxContainer, n: int, tint: Color) -> void:
	var st: String = room_state(n)
	var me_r: Dictionary = ui._my_room(n)
	var hold := PanelContainer.new()
	hold.add_theme_stylebox_override("panel", shade(Color.BLACK, 14, Color.TRANSPARENT, 0))
	hold.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	hold.custom_minimum_size.y = 190
	hold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hold.add_child(photo("room%d" % (1 if n < 300 else 2), true))
	c.add_child(hold)
	var h: HBoxContainer = ui.row(c, 10)
	ui.lab(h, "غرفة %d" % n, 30, tint)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var ey: int = game.net.eyes(ui.spot_i * 1000 + n)
	if ey > 0:
		h.add_child(ui.pic("eye", 26, GOLD))
		ui.lab(h, str(ey), 22, GOLD).name = "eyes"
	h.add_child(ui.pic("car", 26, TXT))
	ui.lab(h, "+%d" % Data.room_spots(n), 22)
	var p: Array = Data.room_price(n)
	var kv: Array = [["البناية", ui._head()[0]], ["الحالة", {"free": "شاغرة", "rent": "مؤجرة إلك، باقي " + left(float(me_r.get("end", 0.0))), "own": "ملكك", "sold": "مباعة"}[st]], ["المالك", {"free": "الفندق", "rent": "الفندق", "own": str(game.S["name"]) if str(game.S["name"]) != "" else "أنت", "sold": "لاعب"}[st]], ["النوع", "غرفة كلاسيكية" if n < 300 else "غرفة فخمة"], ["الإيجار بالأسبوع", Data.cash(p[0])], ["سعر الشراء", Data.cash(p[1])]]
	for q in kv:
		var r: HBoxContainer = ui.row(c, 8)
		var a: Label = ui.lab(r, q[0], 18, SUB)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.lab(r, q[1], 19, TXT if q[0] != "الحالة" else {"free": TXT, "rent": Color("7fb0ff"), "own": Color("7ee2a0"), "sold": Color("ff8a8a")}[st])
	var k: HBoxContainer = ui.row(c, 10)
	if st in ["own", "rent"]:
		ui.btn(k, "ادخل غرفتك", func() -> void: go(n, false), GREEN, Color.WHITE, "door", 58.0, 22).name = "go"
		if st == "rent":
			ui.btn(k, "مدد أسبوع", func() -> void:
				if game.pay(p[0]):
					me_r["end"] = float(me_r["end"]) + 604800.0
					game.save()
					hotel(), GOLD, INK, "", 58.0, 20).name = "more"
		return
	if st == "sold":
		var x: Button = ui.btn(k, "مقفولة", func() -> void: pass, BOX2, SUB, "lock", 58.0, 22)
		x.disabled = true
		return
	ui.btn(k, "عرض", func() -> void: go(n, true), BOX2, TXT, "eye", 58.0, 21).name = "view"
	ui.btn(k, "أجّرها أسبوع", func() -> void: _take(n, "rent", p[0]), GOLD, INK, "", 58.0, 20).name = "rent"
	ui.btn(k, "اشتريها", func() -> void: _take(n, "own", p[1]), GREEN, Color.WHITE, "", 58.0, 20).name = "own"


func _take(n: int, how: String, k: int) -> void:
	if not game.pay(k):
		return
	var r: Dictionary = {"h": ui.spot_i, "n": n, "how": how, "till": 0}
	if how == "rent":
		r["end"] = Time.get_unix_time_from_system() + 604800.0
	game.S["rooms"].append(r)
	game.save()
	hotel()
	ui.toast("غرفة %d صارت إلك" % n if how == "own" else "غرفة %d إلك أسبوع كامل" % n)


func go(n: int, visit: bool) -> void:
	var at: Dictionary = ui.spot
	ui.close()
	game.room.enter(at, n, visit)


# ============ المحلات: صيدلية وأسواق ومطعم ============
var g_k: String = ""


func goods() -> void:
	var h: Array = ui._head()
	var b: String = str(ui.spot["b"])
	var nm: String = {"s_cafe": "كوفي الضفة", "s_sweet": "حلويات العائلة", "s_food": "مطعم شط العرب"}.get(b, h[0])
	var tint := Color(str(h[2]))
	var l: Array = h[3]
	if b == "s_cafe":
		l = ["tea", "cake", "cola", "water"]
	elif b == "s_sweet":
		l = ["cake", "tea", "fruit"]
	if not g_k in l:
		g_k = l[0]
	var v := shell("goods", nm, h[1], tint, 1.0)
	var r: HBoxContainer = ui.row(v, 18)
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var d: Array = Data.ITEMS[g_k]
	var a := PanelContainer.new()
	a.add_theme_stylebox_override("panel", shade(BOX, 18, Color.TRANSPARENT, 18))
	a.custom_minimum_size.x = 400
	r.add_child(a)
	var c: VBoxContainer = ui.col(a, 12)
	var hp := PanelContainer.new()
	hp.add_theme_stylebox_override("panel", shade(Color(tint, 0.16), 18, Color(tint, 0.5), 18))
	hp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bg: TextureRect = ui.pic(d[1], 150, tint.lightened(0.15))
	bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hp.add_child(bg)
	c.add_child(hp)
	ui.lab(c, d[0], 32, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var t: Label = ui.lab(c, d[4], 20, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.lab(c, "عندك %d بالجنطة" % int(game.S["bag"].get(g_k, 0)), 19, TXT, HORIZONTAL_ALIGNMENT_CENTER)
	# بالدروس: حبة وحدة من كل غرض
	var fr: bool = game.free_here()
	var full: bool = fr and int(game.S["bag"].get(g_k, 0)) > 0
	var yb: Button = ui.btn(c, "عندك وحدة، تكفي للدروس" if full else ("خذها   مجاني" if fr else "اشتري   %s" % Data.cash(d[2])), func() -> void: _buy(g_k), GREEN, Color.WHITE, "check" if fr else "cash", 64.0, 24)
	yb.name = "buy"
	yb.disabled = full
	var s: VBoxContainer = ui.scroll(r)
	var g: GridContainer = ui.grid(s, 3, 14)
	for k in l:
		var q: Array = Data.ITEMS[k]
		var on: bool = k == g_k
		var x := Button.new()
		x.name = k
		x.custom_minimum_size = Vector2(0, 210)
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x.focus_mode = Control.FOCUS_NONE
		for z in ["normal", "hover", "pressed"]:
			x.add_theme_stylebox_override(z, shade(BOX2 if on else BOX, 18, Color.WHITE if on else Color.TRANSPARENT, 8))
		x.pressed.connect(func() -> void:
			game.snd.hit("click", 1.0)
			g_k = k
			goods())
		var m: VBoxContainer = ui.col(x, 6)
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.alignment = BoxContainer.ALIGNMENT_CENTER
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var i: TextureRect = ui.pic(q[1], 92, tint.lightened(0.1))
		i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m.add_child(i)
		ui.lab(m, q[0], 22, TXT, HORIZONTAL_ALIGNMENT_CENTER)
		if fr:
			ui.lab(m, "مجاني", 20, Color("7ee2a0"), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			price(m, q[2], 0, 20)
		g.add_child(x)


func _buy(k: String) -> void:
	var d: Array = Data.ITEMS[k]
	if game.free_here() and int(game.S["bag"].get(k, 0)) > 0:
		return
	if game.pay(game.due(d[2])):
		game.S["bag"][k] = int(game.S["bag"].get(k, 0)) + 1
		if not game.free_here():
			ui.count("buy", 1)
		goods()
		ui.toast("%s انحطت بالجنطة" % d[0])


# ============ مواصفات السيارة ============

func stats(k: String, m: Dictionary) -> Array:
	var d: Dictionary = Cars.DATA[k]
	var q := func(z: String) -> float: return float(m.get(z, 0))
	var top: float = float(d["mx"]) * (1.0 + 0.04 * q.call("en") + 0.02 * q.call("tu"))
	return [
		["السرعة", top / 330.0, "%d كم" % int(top)],
		["التسارع", float(d["acc"]) / 14.0 * (1.0 + 0.08 * q.call("en") + 0.10 * q.call("tu")), ""],
		["الفرامل", 0.55 + 0.12 * q.call("br"), ""],
		["التماسك", 0.55 + 0.12 * q.call("ti"), ""],
		["الثبات", (0.50 if int(m.get("h", 0)) != 1 else 0.58) - (0.12 if int(m.get("h", 0)) == 3 else 0.0) + 0.12 * q.call("su"), ""],
		["التحمل", 0.40 + 0.18 * q.call("ar"), ""],
	]


func bars(p: Node, now: Array, was: Array) -> void:
	var g: GridContainer = ui.grid(p, 2, 10)
	g.add_theme_constant_override("h_separation", 22)
	for i in now.size():
		var r: HBoxContainer = ui.row(g, 8)
		var l: Label = ui.lab(r, now[i][0], 17, SUB)
		l.custom_minimum_size.x = 70
		var b := Control.new()
		b.custom_minimum_size = Vector2(60, 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.layout_direction = Control.LAYOUT_DIRECTION_LTR
		var a: float = clampf(float(was[i][1]), 0.0, 1.0)
		var z: float = clampf(float(now[i][1]), 0.0, 1.0)
		var up: bool = z >= a
		for q in [[1.0, BOX2], [maxf(a, z), GREEN if up else RED], [minf(a, z), GOLD]]:
			var c := Panel.new()
			c.add_theme_stylebox_override("panel", shade(q[1], 5, Color.TRANSPARENT, 0))
			c.anchor_left = 1.0 - float(q[0])
			c.anchor_right = 1.0
			c.anchor_bottom = 1.0
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(c)
		r.add_child(b)
		var t: Label = ui.lab(r, now[i][2] if now[i][2] != "" else str(int(z * 100.0)), 16, TXT if absf(z - a) < 0.004 else (Color("7ee2a0") if up else Color("ff8a8a")))
		t.custom_minimum_size.x = 58


# ============ المعرض ============
var d_i: int = 0
var d_c: int = 0


func car_max() -> int:
	var n: int = 6
	for r in game.S["rooms"]:
		n += Data.room_spots(int(r["n"]))
	return n


func dealer(i: int) -> void:
	d_i = posmod(i, Data.CARS.size())
	var k: String = Data.CARS[d_i]
	var d: Dictionary = Cars.DATA[k]
	var h: Array = ui._head()
	var tint := Color(str(h[2]))
	var hex: String = Data.COLORS[d_c] if k != "taxi" else "e0a010"
	game.stage_show("car", {"k": k, "c": hex})
	var v := shell("cars", h[0], h[1], tint, 0.54)
	var r: HBoxContainer = ui.row(v)
	var a: Button = ui.btn(r, "", func() -> void: dealer(d_i - 1), BOX2, TXT, "right", 60.0)
	a.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	a.custom_minimum_size.x = 66
	a.name = "prev"
	var c: VBoxContainer = ui.col(r, 0)
	ui.lab(c, d["n"], 32, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	ui.lab(c, "%s   %d من %d" % [d["t"], d_i + 1, Data.CARS.size()], 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var b: Button = ui.btn(r, "", func() -> void: dealer(d_i + 1), BOX2, TXT, "left", 60.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 66
	b.name = "next"
	var s: VBoxContainer = ui.scroll(v, 14)
	var st: Array = stats(k, {})
	bars(s, st, st)
	if k != "taxi":
		ui.lab(s, "اللون", 20, SUB)
		ui._colors(s, d_c, func(x: int) -> void:
			d_c = x
			dealer(d_i))
	var own: int = game.S["cars"].filter(func(z: Dictionary) -> bool: return not z.get("lent", false)).size()
	var full: bool = own >= car_max()
	ui.lab(s, "سياراتك %d من %d موقف. الغرف تزيد المواقف" % [own, car_max()], 17, RED if full else SUB, HORIZONTAL_ALIGNMENT_CENTER)
	# أول سيارة بالسعر الرخيص، وبعدها كل المعارض تزيد خُمس السعر مرة وحدة
	var p: int = Data.car_price(k, Cars.DATA)
	if own > 0:
		p = int(round(p * 1.2))
	else:
		ui.lab(s, "أول سيارة بسعر خاص. بعدها تزيد الأسعار 20%", 17, Color("7ee2a0"), HORIZONTAL_ALIGNMENT_CENTER)
	var w: Button = ui.btn(v, "اشتري   %s" % Data.cash(p), func() -> void:
		if game.pay(p):
			var q: Dictionary = {"k": k, "c": hex, "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.6, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
			var at: Dictionary = ui.spot
			game.S["cars"].append(q)
			game.S["cur"] = game.S["cars"].size() - 1
			ui.close()
			game.parks.deal(q, at, func() -> void:
				game.add_xp(60)
				ui.big("مبروك السيارة", d["n"])
				game.save()), GREEN, Color.WHITE, "car", 62.0, 24)
	w.name = "buy"
	w.disabled = full
	if own > 1:
		ui.btn(v, "بيع سيارة من عندك", ui.sell, BOX2, TXT, "swap", 50.0, 19).name = "sell"


# ============ التعديل ============
const OUTER := [["c", "الصبغ", "paint"], ["h", "الارتفاع", "lift"], ["r", "الويلات", "rim"], ["t", "التظليل", "tint"], ["s", "الجناح", "speed"], ["n", "ضوا تحتها", "lamp"]]
var t_in: bool = false
var t_k: String = "c"
var t_m: Dictionary = {}
var t_c: String = ""


func tune_open() -> void:
	var q: Dictionary = game.card()
	if q.get("lent", false):
		ui.toast("هاي سيارة رجل الظل. عدّل سيارتك من تشتريها", true)
		return
	t_m = q["m"].duplicate()
	t_c = str(q["c"])
	t_in = false
	t_k = "c"
	tune()


func _opts(k: String) -> Array:
	for m in Data.MODS:
		if m[0] == k:
			return m[3]
	for m in Data.INNER:
		if m[0] == k:
			var l: Array = []
			for i in m[4].size():
				l.append(["أصلي" if i == 0 else "مرحلة %d" % i, m[4][i]])
			return l
	return []


func _mod_name(k: String) -> String:
	for m in Data.INNER + OUTER:
		if m[0] == k:
			return m[1]
	return ""


# شنو بالسلة: كل قطعة تغيرت عن الي بالسيارة
func changes() -> Array:
	var q: Dictionary = game.card()
	var l: Array = []
	if t_c != str(q["c"]):
		l.append(["c", "الصبغ", "لون جديد", 80])
	for k in t_m:
		if int(t_m[k]) != int(q["m"].get(k, 0)):
			var o: Array = _opts(k)
			if not o.is_empty():
				l.append([k, _mod_name(k), o[int(t_m[k])][0], int(o[int(t_m[k])][1])])
	return l


func tune() -> void:
	var q: Dictionary = game.card()
	var tint := Color("b05cff")
	game.stage_show("car", {"k": q["k"], "c": t_c, "m": t_m})
	game.car.visible = false
	var v := shell("tune", ui._head()[0], "tune", tint, 0.54)
	ui.on_close = func() -> void:
		if game.car != null:
			game.car.visible = true
	var r: HBoxContainer = ui.row(v, 8)
	chip(r, "برّه", not t_in, func() -> void:
		t_in = false
		t_k = "c"
		re_tune(), "outer", tint, "paint")
	chip(r, "جوّه", t_in, func() -> void:
		t_in = true
		t_k = "en"
		re_tune(), "inner", tint, "speed")
	bars(v, stats(q["k"], t_m), stats(q["k"], q["m"]))
	var b: HBoxContainer = ui.row(v, 12)
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var side: VBoxContainer = ui.col(b, 7)
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.custom_minimum_size.x = 158
	for m in (Data.INNER if t_in else (OUTER if not str(q["k"]) in Data.BIKES else [OUTER[0]])):
		var x := chip(side, m[1], m[0] == t_k, func() -> void:
			t_k = m[0]
			re_tune(), "k_" + m[0], tint, m[2], 50.0)
		x.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var s: VBoxContainer = ui.scroll(b, 10)
	if t_k == "c":
		ui._colors(s, Data.COLORS.find(t_c), func(i: int) -> void:
			t_c = Data.COLORS[i]
			re_tune())
		ui.lab(s, "كل صبغة  %s" % Data.cash(80), 18, SUB, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if t_in:
			for m in Data.INNER:
				if m[0] == t_k:
					ui.lab(s, m[3], 20, SUB)
		var o: Array = _opts(t_k)
		var g: GridContainer = ui.grid(s, 2, 10)
		for i in o.size():
			var on: bool = int(t_m.get(t_k, 0)) == i
			var fit: bool = int(q["m"].get(t_k, 0)) == i
			var x: Button = ui.btn(g, "", func() -> void:
				t_m[t_k] = i
				re_tune(), Color(tint, 0.30) if on else BOX, TXT, "", 92.0)
			if on:
				for z in ["normal", "hover"]:
					x.add_theme_stylebox_override(z, shade(Color(tint, 0.30), 14, Color.WHITE, 8))
			x.name = "o%d" % i
			var c: VBoxContainer = ui.col(x, 2)
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c.alignment = BoxContainer.ALIGNMENT_CENTER
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ui.lab(c, o[i][0], 22, TXT, HORIZONTAL_ALIGNMENT_CENTER)
			if fit:
				ui.lab(c, "مركّب", 17, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				price(c, int(o[i][1]), 0, 18)
	var l: Array = changes()
	var sum: int = 0
	for z in l:
		sum += int(z[3])
	var f: HBoxContainer = ui.row(v, 10)
	var cb: Button = ui.btn(f, "السلة  %d" % l.size(), tune_cart, BOX2, TXT if not l.is_empty() else SUB, "bag", 60.0, 21)
	cb.name = "cart"
	cb.disabled = l.is_empty()
	var y: Button = ui.btn(f, "نفّذ   %s" % Data.cash(sum), func() -> void: tune_do(sum), GREEN, Color.WHITE, "check", 60.0, 23)
	y.name = "do"
	y.disabled = l.is_empty()


func tune_do(sum: int) -> void:
	var q: Dictionary = game.card()
	if game.pay(sum):
		q["m"] = t_m.duplicate()
		q["c"] = t_c
		game.snd.hit("paint", 1.0)
		ui._rebuild(q)
		ui.toast("خلص التعديل")


func re_tune() -> void:
	ui.on_close = Callable()
	tune()


func tune_cart() -> void:
	var l: Array = changes()
	if l.is_empty():
		re_tune()
		return
	var v := shell("tune", "السلة", "bag", Color("b05cff"), 0.54, re_tune)
	var s: VBoxContainer = ui.scroll(v)
	var sum: int = 0
	var q: Dictionary = game.card()
	for z in l:
		sum += int(z[3])
		ui.item(s, "tune", z[1], z[2], "شيل  %s" % Data.cash(z[3]), func() -> void:
			if z[0] == "c":
				t_c = str(q["c"])
			else:
				t_m[z[0]] = int(q["m"].get(z[0], 0))
			game.stage_show("car", {"k": q["k"], "c": t_c, "m": t_m})
			tune_cart(), Color("b05cff"), true, RED)
	ui.btn(v, "نفّذ الكل   %s" % Data.cash(sum), func() -> void: tune_do(sum), GREEN, Color.WHITE, "check", 62.0, 24).name = "do"
