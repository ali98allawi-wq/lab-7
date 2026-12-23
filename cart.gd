extends RefCounted
# نص الشاشة للخيارات والنص الثاني للاعب أو السيارة. سلة، زائد وناقص، مجموع، وتنفيذ

const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")

var game: Variant = null
var cfg: Dictionary = {}
var base: Dictionary = {}
var sel: Dictionary = {}
var qty: Dictionary = {}
var tab: int = 0
var lock: bool = false
var warn: String = ""
var asking: bool = false
var sy: int = 0
var sc: ScrollContainer


# title, cats[{id,n,kind,items[{k,n,p,own,c,info}]}], base, preview, buy, focus, act, note
func open(c: Dictionary) -> void:
	cfg = c
	base = c.get("base", {}).duplicate()
	sel = base.duplicate()
	qty = {}
	tab = 0
	lock = false
	warn = ""
	asking = false
	sy = 0
	show()


func active() -> bool:
	return not cfg.is_empty() and game.dialog != null


func _item(cat: Dictionary, k: Variant) -> Dictionary:
	for q in cat["items"]:
		if q["k"] == k:
			return q
	return {}


# محتوى السلة
func lines() -> Array:
	var out: Array = []
	for cat in cfg["cats"]:
		var id: String = cat["id"]
		if cat["kind"] == "qty":
			for q in cat["items"]:
				var n: int = int(qty.get(q["k"], 0))
				if n > 0:
					out.append({"n": q["n"], "p": int(q["p"]) * n, "c": n, "cat": id, "k": q["k"], "kind": "qty"})
		elif sel.get(id) != base.get(id):
			var it: Dictionary = _item(cat, sel[id])
			if not it.is_empty():
				out.append({"n": "%s: %s" % [cat["n"], it["n"]], "p": 0 if it.get("own", false) else int(it["p"]), "c": 1, "cat": id, "k": it["k"], "kind": "pick"})
	return out


func total() -> int:
	var t: int = 0
	for q in lines():
		t += q["p"]
	return t


func _pick(id: String, k: Variant) -> void:
	if lock:
		return
	sel[id] = k
	warn = ""
	if cfg.has("preview"):
		cfg["preview"].call(sel, id)
	show()


func _add(k: Variant, d: int, mx: int) -> void:
	# خيار "فوّل" يلغي الدبات والعكس، حتى ما يندفع مرتين
	if d > 0 and cfg.get("one", "") != "":
		for x in qty.keys():
			# الدبة الي تبقى وياك ما الها علاقة بالخزان
			if x != "can" and k != "can" and (x == cfg["one"]) != (k == cfg["one"]):
				qty[x] = 0
	qty[k] = clampi(int(qty.get(k, 0)) + d, 0, mx)
	warn = ""
	show()


func _remove(q: Dictionary) -> void:
	if lock:
		return
	if q["kind"] == "qty":
		_add(q["k"], -1, 99)
	else:
		_pick(q["cat"], base[q["cat"]])


func show() -> void:
	if is_instance_valid(sc) and sc.is_inside_tree():
		sy = sc.scroll_vertical
	var box: VBoxContainer = game._open(cfg["title"], true, close_request, cfg.get("focus", {}))
	if asking:
		_ask(box)
		return
	if cfg.has("note") and lines().is_empty():
		var nt: Label = game._label(box, cfg["note"].call(), 21, SUB)
		nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cats: Array = cfg["cats"]
	if cats.size() > 1:
		var tg := GridContainer.new()
		tg.columns = mini(cats.size(), 3 if cats.size() != 4 else 4)
		tg.add_theme_constant_override("h_separation", 6)
		tg.add_theme_constant_override("v_separation", 6)
		box.add_child(tg)
		for i in cats.size():
			var n: int = i
			var b: Button = game._button(tg, cats[i]["n"], GOLD if i == tab else Color.WHITE, func() -> void:
				tab = n
				sy = 0
				show())
			b.custom_minimum_size.y = 50
			b.add_theme_font_size_override("font_size", 21)
	sc = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	var cat: Dictionary = cats[tab]
	if cat["kind"] == "qty":
		for q in cat["items"]:
			_qty_row(list, q)
	else:
		_grid(list, cat)
	sc.set_deferred("scroll_vertical", sy)
	game._line(box)
	_footer(box)


func _qty_row(list: VBoxContainer, q: Dictionary) -> void:
	var p := PanelContainer.new()
	var st: StyleBoxFlat = game._style(Color("16404d"), 12)
	st.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_child(p)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	var a: Label = game._label(v, q["n"], 24, TXT)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var b: Label = game._label(v, game.money(int(q["p"])) + q.get("info", ""), 19, GOLD)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var k: Variant = q["k"]
	var mx: int = int(q.get("max", 9))
	var n: int = int(qty.get(k, 0))
	var pl: Button = game._button(r, "+", TEAL, func() -> void:
		_add(k, 1, mx))
	var c: Label = game._label(r, str(n), 28, TXT)
	c.custom_minimum_size = Vector2(44, 0)
	var mi: Button = game._button(r, "-", Color("245563"), func() -> void:
		_add(k, -1, mx))
	for x in [pl, mi]:
		x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size = Vector2(62, 54)
	pl.disabled = n >= mx
	mi.disabled = n <= 0


func _grid(list: VBoxContainer, cat: Dictionary) -> void:
	var id: String = cat["id"]
	var g := GridContainer.new()
	var color: bool = cat["kind"] == "color"
	g.columns = 5 if color else 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	list.add_child(g)
	for q in cat["items"]:
		var k: Variant = q["k"]
		var on: bool = sel.get(id) == k
		var worn: bool = base.get(id) == k
		var t: String = ""
		if color:
			t = "✓" if on else ""
		else:
			t = q["n"] + "\n" + ("الحالي" if worn else ("عندك" if q.get("own", false) else ("مجاني" if int(q["p"]) == 0 else game.money(int(q["p"])))))
		var b: Button = game._button(g, t, Color(q["c"]) if color else (GOLD if on else Color.WHITE), func() -> void:
			_pick(id, k))
		b.custom_minimum_size = Vector2(0, 66)
		b.add_theme_font_size_override("font_size", 21)
		b.disabled = lock
		if color and on:
			for s in ["normal", "hover"]:
				var sb: StyleBoxFlat = game._style(Color(q["c"]), 12, 4)
				sb.border_color = GOLD
				b.add_theme_stylebox_override(s, sb)
		elif color and lock:
			b.add_theme_stylebox_override("disabled", game._style(Color(Color(q["c"]), 0.3), 12))


func _footer(box: VBoxContainer) -> void:
	var ls: Array = lines()
	if cfg.has("busy") and lock:
		game._label(box, cfg["busy"], 24, GOLD)
	var show_n: int = mini(ls.size(), 2)
	for i in show_n:
		var q: Dictionary = ls[ls.size() - 1 - i]
		var r := HBoxContainer.new()
		box.add_child(r)
		var a: Label = game._label(r, q["n"] + (" × %d" % q["c"] if q["c"] > 1 else ""), 20, TXT)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		game._label(r, "مجاناً" if q["p"] == 0 else game.money(q["p"]), 20, GOLD)
		var x: Button = game._button(r, "شيل", Color("245563"), func() -> void:
			_remove(q))
		x.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		x.custom_minimum_size = Vector2(76, 40)
		x.add_theme_font_size_override("font_size", 18)
	if ls.size() > show_n:
		game._label(box, "و%d غيرها بالسلة" % (ls.size() - show_n), 18, SUB)
	if warn != "":
		var w: Label = game._label(box, warn, 21, Color("ff9a7a"))
		w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var t: int = total()
	var tr := HBoxContainer.new()
	box.add_child(tr)
	var l1: Label = game._label(tr, "المجموع %s" % ("0" if t == 0 else game.money(t)), 27, GOLD if t <= game.cash else Color("ff9a7a"))
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l2: Label = game._label(tr, "رصيدك %s" % game.money(game.cash), 22, SUB)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var go: Button = game._button(box, cfg.get("act", "تنفيذ"), RED, run)
	go.disabled = lock or ls.is_empty()
	go.custom_minimum_size.y = 64
	go.add_theme_font_size_override("font_size", 28)


func run() -> void:
	if lock or lines().is_empty():
		return
	var t: int = total()
	if t > game.cash:
		warn = "الفلوس ما تكفي، ناقصك %s. شيل شي من السلة وكمّل." % game.money(t - game.cash)
		game.sounds.hit("door")
		show()
		return
	if t > 0:
		game.pay(t)
	var s: Dictionary = sel.duplicate()
	var q: Dictionary = qty.duplicate()
	var cb: Callable = cfg["buy"]
	base = sel.duplicate()
	qty = {}
	cb.call(s, q)


func close_request() -> void:
	if lock:
		return
	if asking or lines().is_empty():
		finish()
		return
	asking = true
	show()


func _ask(box: VBoxContainer) -> void:
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	game._label(box, "بطلت الشراء؟", 40, TXT)
	game._label(box, "بالسلة أشياء بـ" + game.money(total()), 24, SUB)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	box.add_child(r)
	game._button(r, "اي، بطلت", RED, finish)
	game._button(r, "لا، أكمّل", TEAL, func() -> void:
		asking = false
		show())
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp2)


# يطلع ويرجع الشكل مثل ما كان
func finish() -> void:
	asking = false
	var c: Dictionary = cfg
	cfg = {}
	game.close_now()
	if c.has("done"):
		c["done"].call()
