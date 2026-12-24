extends RefCounted
# شاشة الشخصية: صنعها أول مرة، شراء شخصية ثانية من العيادة، ومحل الملابس. كلها بصور

const People = preload("res://people.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
const PRICE := 250
const NAMES_M := ["علي", "كرار", "مصطفى", "حسين", "سيف", "أحمد", "حيدر", "يوسف", "مهدي", "عباس", "عمر", "ليث", "سجاد", "مرتضى", "أمير", "زيد", "حمزة", "أيمن", "باقر", "نبيل", "رامي", "وسام"]
const NAMES_F := ["زهراء", "نور", "فاطمة", "رقية", "شهد", "مريم", "تبارك", "سارة", "دعاء", "هدى", "آية", "زينب", "رسل", "بنين", "حنين", "غدير", "ملاك", "ريام", "أسماء", "نرجس"]

var game: Variant = null
# first, buy, shop
var kind: String = ""
var tab: String = "look"
var done: Callable = Callable()
var g: String = "m"
var skin: String = ""
var face: Dictionary = {}
var wear: Dictionary = {}
var pre: int = 0
var move: int = 0
var age: int = 22
var pick: String = ""
# الجنطة ضمن الي اختاره
var want_bag: bool = false
var sc: ScrollContainer
var sy: int = 0
var was: Dictionary = {}


func on() -> bool:
	return kind != ""


func open(k: String, cb: Callable = Callable()) -> void:
	kind = k
	done = cb
	tab = "look" if k != "shop" else "shirt"
	sy = 0
	pick = ""
	want_bag = false
	g = game.gender
	skin = game.skin
	face = game.face.duplicate()
	wear = game.wear.duplicate()
	move = game.idle_i
	age = game.age
	if k == "first":
		if game.pname == "لاعب":
			game.pname = NAMES_M.pick_random()
		_stage()
		g = "m"
		pre = 0
		_apply(0)
		wear = _wear_of(People.START_M[0])
	elif k == "buy":
		pre = -1
	_dress()
	show()


# نوگف جوّه كراج حويدر حتى تنصنع الشخصية هناك
func _stage() -> void:
	var p: Dictionary = game.city.places[0]
	game.stage_p = Vector2(p["x"], p["in"].position.y + 10.5)
	game.stage_h = 0.0
	game.fc_pos = Vector3.ZERO
	game.front.show_cast(false)
	game.shops.build(p)
	for m in game.shops.cur["marks"]:
		if m.has("node") and is_instance_valid(m["node"]):
			m["node"].visible = false


func _unstage() -> void:
	if not game.shops.cur.is_empty():
		for m in game.shops.cur["marks"]:
			if m.has("node") and is_instance_valid(m["node"]):
				m["node"].visible = true
	if game.mode == "menu":
		game.shops.clear()
	game.stage_p = game.SHOW
	game.stage_h = PI
	game.fc_pos = Vector3.ZERO
	game.front.show_cast(true)


func _apply(i: int) -> void:
	pre = i
	var p: Dictionary = People.presets(g)[i]
	skin = p["skin"]
	face = People.preset_face(p)


func _wear_of(q: Array) -> Dictionary:
	return {"shirt": q[0], "pants": q[1], "cover": wear.get("cover", "none") if g == "f" and kind == "first" else "none", "glass": "none"}


func look() -> Dictionary:
	return People.look(g, skin, wear, face)


# الشخصية الحقيقية على الشاشة تتبدل ويه كل ضغطة
func _dress() -> void:
	game.menus.over = look()
	game._make_me()
	if kind != "shop" and tab == "move":
		game.me_node.dance_on(6 + move)


func close() -> void:
	var k: String = kind
	kind = ""
	game.menus.over = {}
	if k == "first":
		_unstage()
	game._make_me()
	game.close_now()


# ============ الشاشة ============

func show() -> void:
	if is_instance_valid(sc) and sc.is_inside_tree():
		sy = sc.scroll_vertical
	var foc: Dictionary = {"t": "me", "d": 3.5, "h": 1.45, "yaw": 0.28, "look": 0.98}
	if kind == "first":
		foc["yaw"] = 0.18
	if tab == "look":
		foc.merge({"d": 2.35, "h": 1.62, "look": 1.3}, true)
	elif tab == "cover" or tab == "glass":
		foc.merge({"d": 1.7, "h": 1.65, "look": 1.5}, true)
	if kind != "first":
		# وجهه للشاشة مو للبايع
		foc["face"] = 0.0
		foc["yaw"] = 0.12
	var tt: String = {"first": "سوّي شخصيتك", "buy": "شخصية جديدة", "shop": "محل الملابس"}[kind]
	var box: VBoxContainer = game._open(tt, true, close, foc)
	game.menus.over = look()
	var tabs: Array = [["look", "الشكل"], ["wear", "الملابس"], ["move", "الحركة"]]
	if kind == "buy":
		tabs = [["look", "الشكل"], ["move", "الحركة"]]
	elif kind == "shop":
		tabs = [["shirt", "القميص"], ["pants", "البنطلون"], ["cover", "الراس"], ["glass", "النظارات"], ["bag", "الجنطة"]]
	var r: HBoxContainer = game._hbox(box)
	for q in tabs:
		var id: String = q[0]
		var b: Button = game._button(r, q[1], GOLD if tab == id else Color.WHITE, func() -> void:
			tab = id
			sy = 0
			pick = ""
			_dress()
			show())
		b.custom_minimum_size.y = 52
		b.add_theme_font_size_override("font_size", 22)
	sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var pg := VBoxContainer.new()
	pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pg.add_theme_constant_override("separation", 10)
	sc.add_child(pg)
	match tab:
		"look":
			_page_look(pg)
		"wear":
			_page_wear(pg)
		"move":
			_page_move(pg)
		"bag":
			_page_bag(pg)
		_:
			_page_shop(pg)
	sc.set_deferred("scroll_vertical", sy)
	_foot(box)


func _tiles(pg: VBoxContainer, n: int) -> GridContainer:
	var gr: GridContainer = game._grid(pg, n)
	gr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return gr


# مربع بيه صورة، وجوّه اسم أو سعر
func _tile(gr: GridContainer, l: Dictionary, cut: String, txt: String, sel: bool, cb: Callable, h: float = 168.0) -> Button:
	var b: Button = game._button(gr, "", GOLD if sel else Color.WHITE, cb)
	b.custom_minimum_size = Vector2(0, h)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = game._style(Color("1d5160") if sel else Color("16404d"), 14, 4 if sel else 0)
		sb.border_color = GOLD
		b.add_theme_stylebox_override(st, sb)
	var low: float = 34.0 if txt != "" else 6.0
	if not l.is_empty():
		var p := TextureRect.new()
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.offset_left = 5.0
		p.offset_right = -5.0
		p.offset_top = 5.0
		p.offset_bottom = -low
		b.add_child(p)
		game.thumb.put(p, l, cut)
	if txt != "":
		var t: Label = game._label(b, txt, 19, GOLD if sel else TXT)
		t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		t.offset_top = -34.0
		t.offset_bottom = -3.0
		t.clip_text = true
	return b


# مربع بأيقونة مرسومة
func _icon_tile(gr: GridContainer, ic: String, txt: String, sel: bool, cb: Callable, h: float = 128.0) -> Button:
	var b: Button = _tile(gr, {}, "", txt, sel, cb, h)
	var p: Control = game.IconPad.new()
	p.kind = ic
	p.bare = true
	p.tone = Color("16404d")
	p.size = Vector2(76, 76)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(p)
	b.resized.connect(func() -> void:
		p.position = Vector2((b.size.x - 76.0) / 2.0, (b.size.y - 34.0 - 76.0) / 2.0 + 3.0))
	return b


func _page_look(pg: VBoxContainer) -> void:
	var r: HBoxContainer = game._hbox(pg)
	for q in [["m", "ذكر"], ["f", "أنثى"]]:
		var x: String = q[0]
		game._button(r, q[1], GOLD if g == x else Color.WHITE, func() -> void:
			if g != x:
				var old: Array = NAMES_F if x == "m" else NAMES_M
				g = x
				if kind == "first":
					if old.has(game.pname):
						game.pname = (NAMES_M if x == "m" else NAMES_F).pick_random()
					wear = _wear_of((People.START_F if x == "f" else People.START_M)[0])
				else:
					_fit_wear()
				_apply(0)
				_dress()
			show()).custom_minimum_size.y = 52
	var gr: GridContainer = _tiles(pg, 3)
	var l: Array = People.presets(g)
	for i in l.size():
		var n: int = i
		var w: Dictionary = wear.duplicate()
		w["cover"] = "none"
		w["glass"] = "none"
		_tile(gr, People.look(g, l[i]["skin"], w, People.preset_face(l[i])), "face", "", pre == i, func() -> void:
			_apply(n)
			_dress()
			show())
	if kind != "first":
		return
	game._line(pg)
	game._label(pg, "الاسم", 21, SUB)
	var r2: HBoxContainer = game._hbox(pg)
	var e: LineEdit = game._edit(r2, game.pname, 14)
	e.text_changed.connect(func(t: String) -> void:
		game.pname = t.strip_edges() if t.strip_edges() != "" else "لاعب")
	var d: Button = game._button(r2, "", TEAL, func() -> void:
		var o: String = game.pname
		while game.pname == o:
			game.pname = (NAMES_F if g == "f" else NAMES_M).pick_random()
		e.text = game.pname)
	d.name = "dice"
	d.size_flags_horizontal = Control.SIZE_SHRINK_END
	d.custom_minimum_size = Vector2(76, 60)
	var ic: Control = game.IconPad.new()
	ic.kind = "dice"
	ic.bare = true
	ic.tone = TEAL
	ic.size = Vector2(76, 60)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_child(ic)
	var r3: HBoxContainer = game._hbox(pg)
	var al: Label = game._label(r3, "العمر", 23, TXT)
	al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var num: Label = game._label(r3, str(age), 30, GOLD)
	num.custom_minimum_size = Vector2(90, 0)
	var pl: Button = game._button(r3, "+", TEAL, func() -> void:
		age = mini(80, age + 1)
		num.text = str(age))
	var mi: Button = game._button(r3, "-", Color("245563"), func() -> void:
		age = maxi(18, age - 1)
		num.text = str(age))
	r3.move_child(pl, 1)
	for b in [pl, mi]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size = Vector2(76, 56)


func _page_wear(pg: VBoxContainer) -> void:
	var gr: GridContainer = _tiles(pg, 3)
	for q in (People.START_F if g == "f" else People.START_M):
		var o: Array = q
		var w: Dictionary = _wear_of(q)
		_tile(gr, People.look(g, skin, w, face), "full", "", wear["shirt"] == q[0], func() -> void:
			wear = _wear_of(o)
			_dress()
			show(), 205.0)
	if g == "f":
		game._line(pg)
		game._label(pg, "الحجاب، على راحتج", 21, SUB)
		var g2: GridContainer = _tiles(pg, 3)
		for q in People.COVER_F:
			var id: String = q[0]
			var w: Dictionary = wear.duplicate()
			w["cover"] = id
			_tile(g2, People.look(g, skin, w, face), "face", str(q[1]).replace("حجاب ", ""), wear["cover"] == id, func() -> void:
				wear["cover"] = id
				_dress()
				show(), 150.0)


func _page_move(pg: VBoxContainer) -> void:
	game._label(pg, "تسويها شخصيتك لما توگف 4 ثواني", 21, SUB)
	var gr: GridContainer = _tiles(pg, 2)
	for i in People.MOVES.size():
		var n: int = i
		_icon_tile(gr, People.MOVES[i][1], People.MOVES[i][0], move == i, func() -> void:
			move = n
			game.me_node.beat = 0.0
			game.me_node.dance_on(6 + n)
			show())


# ============ المحل ============

func _list(c: String) -> Array:
	return {"shirt": People.shirts(g), "pants": People.PANTS, "cover": People.covers(g), "glass": People.GLASS}[c]


func _mine(c: String, q: Array) -> bool:
	return int(q[q.size() - 1]) == 0 or game.owned.has(c + ":" + str(q[0]))


# القطع الي اختارها وتختلف عن لبسه: [القسم، القطعة]
func _picked() -> Array:
	var l: Array = []
	for c in ["shirt", "pants", "cover", "glass"]:
		if str(wear.get(c, "")) != str(game.wear.get(c, "")):
			l.append([c, People.find(_list(c), str(wear[c]))])
	return l


# مجموع الي ما عنده
func total() -> int:
	var t: int = game.kit.PRICE if want_bag and not game.kit.has else 0
	for q in _picked():
		if not _mine(q[0], q[1]):
			t += int(q[1][q[1].size() - 1])
	return t


func _page_shop(pg: VBoxContainer) -> void:
	var gr: GridContainer = _tiles(pg, 3)
	var cut: String = {"shirt": "top", "pants": "legs", "cover": "face", "glass": "face"}[tab]
	for q in _list(tab):
		var id: String = q[0]
		var w: Dictionary = wear.duplicate()
		w[tab] = id
		if tab == "pants" and People.top_of(g, w["shirt"]) == "robe":
			w["shirt"] = game.wear["shirt"] if People.top_of(g, game.wear["shirt"]) != "robe" else "white"
		var see: Dictionary = w.duplicate()
		if tab == "glass":
			see["cover"] = "none" if g == "m" else w["cover"]
		var own: bool = _mine(tab, q)
		var txt: String = "لابسه" if game.wear[tab] == id else ("عندك" if own else game.money(int(q[q.size() - 1])))
		_tile(gr, People.look(g, skin, see, face), "full" if People.top_of(g, id) == "robe" and tab == "shirt" else cut, txt, wear[tab] == id, func() -> void:
			# ضغطة ثانية على نفس القطعة تلغيها
			if wear[tab] == id:
				wear[tab] = game.wear[tab]
			else:
				wear = w
			pick = id
			_dress()
			show(), 176.0)


func _page_bag(pg: VBoxContainer) -> void:
	var t: Label = game._label(pg, "تشيل %d غرض، وتبين على ظهرك. وبدونها تشيل ماي وغرض واحد بس." % game.kit.BIG, 23, TXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_icon_tile(_tiles(pg, 1), "pack", "عندك" if game.kit.has else game.money(game.kit.PRICE), want_bag or game.kit.has, func() -> void:
		want_bag = not want_bag and not game.kit.has
		show(), 200.0)


func _foot(box: VBoxContainer) -> void:
	if kind == "shop":
		var l: Label = game._label(box, "رصيدك %s" % game.money(game.cash), 21, SUB)
		l.custom_minimum_size.y = 26
		var n: int = _picked().size() + (1 if want_bag else 0)
		var sum: int = total()
		var tx: String = "اختار قطع وتجربها عليك"
		if n > 0:
			tx = "البسها" if sum == 0 else ("اشتري القطعة، %s" % game.money(sum) if n == 1 else "اشتري %d قطع، المجموع %s" % [n, game.money(sum)])
		var b: Button = game._button(box, tx, RED, func() -> void:
			if sum > 0 and not game.pay(sum):
				return
			for q in _picked():
				if not _mine(q[0], q[1]):
					game.owned.append(str(q[0]) + ":" + str(q[1][0]))
					game.add_xp(8.0)
			game.wear = wear.duplicate()
			if want_bag:
				game.kit.get_bag()
				want_bag = false
			game._save_settings()
			if sum > 0:
				game.menus._thanks("مبروك {n}، <تلبسها/تلبسيها> بالعافية!")
			pick = ""
			_dress()
			show())
		b.name = "buy_all"
		b.disabled = n == 0
		b.custom_minimum_size.y = 66
		return
	if kind == "buy":
		var c: Button = game._button(box, "اشتري الشخصية، %s" % game.money(PRICE), RED, func() -> void:
			if game.pay(PRICE):
				_keep()
				close()
				game.toast("مبروك الشخصية الجديدة! اسمك وفلوسك وسياراتك مثل ما هي"))
		c.disabled = pre < 0
		c.custom_minimum_size.y = 66
		return
	var f: Button = game._button(box, "التالي" if tab != "move" else "تمام، يلا نلعب", RED, func() -> void:
		if tab != "move":
			tab = "wear" if tab == "look" else "move"
			sy = 0
			_dress()
			show()
			return
		_keep()
		var cb: Callable = done
		close()
		cb.call())
	f.custom_minimum_size.y = 68
	f.add_theme_font_size_override("font_size", 28)


# شخصية بجنس ثاني: الدشداشة والعباية تتبدل بقميص
func _fit_wear() -> void:
	if People.top_of(g, wear["shirt"]) == "robe" and People.find(People.shirts(g), wear["shirt"])[0] != wear["shirt"]:
		wear["shirt"] = "red"
	if People.find(People.covers(g), wear["cover"])[0] != wear["cover"]:
		wear["cover"] = "none"


func _keep() -> void:
	game.gender = g
	game.skin = skin
	game.face = face.duplicate()
	game.wear = wear.duplicate()
	game.idle_i = move
	game.age = age
	# ملابس البداية ملكه
	if kind == "first":
		for c in ["shirt", "pants", "cover"]:
			var k: String = c + ":" + str(wear[c])
			if not game.owned.has(k):
				game.owned.append(k)
	game._save_settings()
