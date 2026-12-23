extends RefCounted
# السيارات والفلوس: المزاد، المعرض، البانزين، التصليح، الصبغ، الغسل، الحجي المحترف، الكراج

const Cars = preload("res://cars.gd")
const Face = preload("res://face.gd")
const INK := Color("0b2f38")
const SEL := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("0c8f92")
const MAX := 6
const PART := {"e": 0.28, "b": 0.2, "p": 0.1}
const LBL := {"e": "المحرك", "b": "البدي", "p": "الصبغ", "d": "النظافة"}
const PAINTS := ["e8432e", "1f7fd1", "ffb11f", "1fa56b", "8a4fd0", "f4f1e8", "2c3a42", "0f1518", "c0c8cc", "7a1f2b", "ff7ab0", "0b6b6b"]
# كل تعديل: الاسم والسعر بالألف
const MODS := {
	"r": {"n": "الرنگات", "o": [["عادي", 0], ["نجمة فضي", 350], ["ذهبي", 600], ["أسود رياضي", 500], ["قرص كروم", 450]]},
	"h": {"n": "الارتفاع", "o": [["عادي", 0], ["تنزيل", 400], ["رفع", 700], ["وحش بتايرات كبار", 1800]]},
	"o": {"n": "السقف", "o": [["مغلقة", 0], ["كشف", 1500]]},
	"t": {"n": "التظليل", "o": [["مفتوح", 0], ["خفيف", 100], ["وسط", 150], ["داكن", 200]]},
	"s": {"n": "السبويلر", "o": [["أصلي", 0], ["صغير", 200], ["جناح كبير", 450]]},
	"n": {"n": "النيون", "o": [["بدون", 0], ["أزرق", 250], ["أحمر", 250], ["أخضر", 250], ["بنفسجي", 250], ["أبيض", 250]]},
}
const MOD_KEYS := ["r", "h", "o", "t", "s", "n"]

var game: Variant = null
var au: Dictionary = {}
var lot: Dictionary = {}
var rivals: Array = []
var stock: Array = []
var stage_node: Node3D
var sec: float = 0.0
var l_price: Label
var l_clock: Label
var l_note: Label
var l_cond: Label
var faces: Array = []
var btns: HBoxContainer
var mod_tab: String = "r"
var pick: Dictionary = {}
var show_tab: String = "sell"


# ============ السيارة وقيمتها ============

func new_car(kind: String, lo: float, hi: float) -> Dictionary:
	return {"k": kind, "c": Cars.COLORS.pick_random(), "e": snappedf(randf_range(lo, hi), 0.01), "b": snappedf(randf_range(lo, hi), 0.01), "p": snappedf(randf_range(lo, hi), 0.01), "d": snappedf(randf_range(0.3, 1.0), 0.01), "f": 0.6, "paid": 0, "offers": 3, "offer": {}, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}, "own": []}


# يكمل الناقص بسيارة محفوظة من نسخة قديمة
func fix(c: Dictionary) -> Dictionary:
	var kind: String = str(c.get("k", "hatch"))
	var n: Dictionary = new_car(kind if Cars.DATA.has(kind) else "hatch", 0.6, 0.7)
	for k in n:
		if c.has(k) and k != "m":
			n[k] = c[k]
	var m: Dictionary = c.get("m", {})
	for k in MOD_KEYS:
		n["m"][k] = int(m.get(k, 0))
	n["k"] = kind if Cars.DATA.has(kind) else "hatch"
	n["paid"] = int(n["paid"])
	n["offers"] = int(n["offers"])
	return n


func value(c: Dictionary) -> int:
	var v: float = float(Cars.DATA[c["k"]]["v"]) * 1000.0 * (0.38 + 0.28 * c["e"] + 0.2 * c["b"] + 0.1 * c["p"] + 0.04 * c["d"])
	for k in MOD_KEYS:
		v += float(MODS[k]["o"][int(c["m"][k])][1]) * 0.6
	return roundi(v / 10.0) * 10


func cost(c: Dictionary, x: String) -> int:
	return maxi(50, roundi(float(Cars.DATA[c["k"]]["v"]) * 1000.0 * PART[x] * (1.0 - c[x]) * 0.55 / 10.0) * 10)


func title(c: Dictionary) -> String:
	return Cars.DATA[c["k"]]["n"]


func cond(c: Dictionary, hide: bool = false) -> String:
	var t: String = "المحرك " + ("؟" if hide else "%d%%" % roundi(c["e"] * 100.0))
	for k in ["b", "p", "d"]:
		t += "   %s %d%%" % [LBL[k], roundi(c[k] * 100.0)]
	return t


func near_car() -> bool:
	var p: Dictionary = game.near_place
	return game.in_car or Vector2(game.car_x - p["x"], game.car_z - p["z"]).length() < 30.0


func wealth() -> int:
	var w: int = game.cash
	for c in game.garage:
		w += value(c)
	return w


# ============ أدوات الواجهة ============

func _side(box: VBoxContainer, c: Dictionary) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.size_flags_stretch_ratio = 0.85
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffd58a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 30, 0)
	sun.light_energy = 0.6
	vp.add_child(sun)
	var fl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 3.6
	cm.bottom_radius = 3.6
	cm.height = 0.1
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("0c8f92")
	cm.material = fm
	fl.mesh = cm
	vp.add_child(fl)
	stage_node = Node3D.new()
	stage_node.rotation.y = 0.6
	vp.add_child(stage_node)
	stage_node.add_child(game.cars.make_player(c, game.menus.look()))
	var cam := Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.3, 7.4), Vector3(0, 0.75, 0), Vector3.UP)
	cam.make_current()
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	return side


func _wrap(parent: Node, t: String, fs: int) -> Label:
	var l: Label = game._label(parent, t, fs, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	parent.add_child(r)
	return r


func _off(b: Button, d: bool) -> void:
	b.disabled = d


func _need_car() -> bool:
	if near_car():
		return false
	var box: VBoxContainer = game._open(game.near_place["n"])
	_wrap(box, "جيب سيارتك للموقع أول، وبعدين ادخل.", 28)
	return true


func tick(dt: float) -> void:
	if is_instance_valid(stage_node) and stage_node.is_inside_tree():
		stage_node.rotation.y += dt * 0.5
	if au.is_empty() or au["done"]:
		return
	if game.dialog == null:
		au = {}
		return
	sec += dt
	if sec >= 1.0:
		sec -= 1.0
		_second()


func busy() -> bool:
	return not au.is_empty() and not au["done"] and au["lead"] == 3


# ============ المزاد ============

func new_lot() -> void:
	var ks: Array = []
	for k in Cars.KINDS:
		if Cars.DATA[k]["v"] * 750.0 < maxf(game.cash, 10000.0):
			ks.append(k)
	lot = new_car(ks.pick_random(), 0.15, 0.95)
	lot["seen"] = false
	# كل سيارة تجي ويه منافسين جدد
	var men: Array = game.MEN.duplicate()
	var women: Array = game.WOMEN.duplicate()
	men.shuffle()
	women.shuffle()
	rivals = []
	for i in 3:
		var fem: bool = randf() < 0.35
		var st: String = ["hijab", "long"].pick_random() if fem else ["short", "short", "cap", "shemagh"].pick_random()
		var hc: String = "231815"
		if st == "hijab":
			hc = ["6d38b0", "1d2f5c", "c76b8f", "0c8f92", "20292e"].pick_random()
		elif st == "shemagh":
			hc = "f4f1e8"
		elif st == "cap":
			hc = ["ffb11f", "e8432e", "1f7fd1"].pick_random()
		rivals.append({"n": women.pop_back() if fem else men.pop_back(), "look": {"skin": ["f0c9a0", "d99a68", "b97a4a", "c98a58"].pick_random(), "hc": hc, "style": st, "shirt": Cars.COLORS.pick_random()}})
	au = {}


func open_auction() -> void:
	if lot.is_empty() or lot.get("gone", false):
		new_lot()
	var side: VBoxContainer = _side(game._open("مزاد السيارات"), lot)
	var top := _row(side)
	var nm: Label = game._label(top, "%s، %s" % [title(lot), Cars.DATA[lot["k"]]["t"]], 30, INK)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_clock = game._label(top, "20", 38, Color.WHITE)
	l_clock.add_theme_stylebox_override("normal", game._style(Color("083f4a"), 30))
	l_clock.custom_minimum_size = Vector2(76, 60)
	l_cond = _wrap(side, "", 22)
	l_note = game._label(side, "", 22, INK)
	l_price = game._label(side, "", 40, RED)
	var fr := _row(side)
	fr.alignment = BoxContainer.ALIGNMENT_CENTER
	faces = []
	var all: Array = rivals.duplicate()
	all.append({"n": "أنت", "look": game.menus.look()})
	for q in all:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fr.add_child(v)
		var f: Face = Face.new()
		f.look = q["look"]
		f.custom_minimum_size = Vector2(84, 84)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(f)
		game._label(v, q["n"], 21, INK)
		faces.append(f)
	btns = _row(side)
	_au_show()


func _next_price(n: int) -> int:
	return int(au["price"]) if (au["lead"] < 0 and n == 1) else int(au["price"]) + int(au["step"]) * n


func _au_show() -> void:
	l_cond.text = cond(lot, not lot["seen"])
	for c in btns.get_children():
		c.queue_free()
	if au.is_empty():
		var a: Dictionary = lot.duplicate()
		var b: Dictionary = lot.duplicate()
		if not lot["seen"]:
			a["e"] = 0.2
			b["e"] = 0.95
		l_note.text = "قيمتها بالسوق"
		l_price.text = game.money(value(a)) if lot["seen"] else "%.1f إلى %.1f مليون" % [value(a) / 1000.0, value(b) / 1000.0]
		game._button(btns, "تخطّي", Color.WHITE, func() -> void:
			new_lot()
			open_auction())
		var ib: Button = game._button(btns, "فحص المحرك\n100 ألف", Color.WHITE, func() -> void:
			if game.pay(100):
				lot["seen"] = true
				_au_show())
		_off(ib, lot["seen"])
		game._button(btns, "ابدأ المزاد", RED, _au_start)
		return
	l_clock.text = str(au["left"])
	l_price.text = game.money(au["price"])
	for i in 4:
		faces[i].lead = au["lead"] == i
		faces[i].gone = i < 3 and au["mx"][i] < au["price"] + au["step"]
		faces[i].queue_redraw()
	if au["done"]:
		l_note.text = "مبروك، صارت إلك!" if au["lead"] == 3 else ("محد اشتراها" if au["lead"] < 0 else "أخذها " + rivals[au["lead"]]["n"])
		if au["lead"] == 3:
			game._button(btns, "سوقها هسه", TEAL, func() -> void:
				game.swap_car(game.garage.size() - 1)
				game.close_dialog()
				game.toast("سيارتك برّه، والقديمة راحت لكراج حويدر"))
		game._button(btns, "السيارة التالية", RED, func() -> void:
			new_lot()
			open_auction())
		return
	l_note.text = "محد زايد بعد" if au["lead"] < 0 else ("أنت المتصدر" if au["lead"] == 3 else "المتصدر " + rivals[au["lead"]]["n"])
	for n in [1, 2, 5]:
		var k: int = n
		var p: int = _next_price(k)
		var bb: Button = game._button(btns, "%s\n%s" % [game.money(p), "زايد" if k == 1 else ("أقوى" if k == 2 else "اضرب بقوة")], RED if k == 1 else SEL, func() -> void:
			_bid(3, k))
		_off(bb, au["lead"] == 3 or p > game.cash)


func _au_start() -> void:
	var v: int = value(lot)
	au = {"price": roundi(v * 0.45 / 50.0) * 50, "step": maxi(100, roundi(Cars.DATA[lot["k"]]["v"] * 25.0 / 50.0) * 50), "lead": -1, "left": 20, "mx": [v * randf_range(0.6, 1.02), v * randf_range(0.6, 1.02), v * randf_range(0.6, 1.02)], "done": false, "wait": 2}
	sec = 0.0
	_au_show()


func _bid(who: int, n: int) -> void:
	if au.is_empty() or au["done"]:
		return
	if who == 3 and game.garage.size() >= MAX:
		game.toast("كراجك مليان (6 سيارات)، بيع وحدة أول")
		return
	au["price"] = _next_price(n)
	au["lead"] = who
	au["left"] = maxi(au["left"], 6)
	au["wait"] = randi_range(1, 3)
	game.sounds.hit("click", 1.4 if who == 3 else 0.8)
	_au_show()


func _second() -> void:
	au["left"] -= 1
	if au["left"] <= 0:
		au["done"] = true
		lot["gone"] = true
		if au["lead"] == 3:
			var c: Dictionary = lot.duplicate(true)
			c.erase("seen")
			c.erase("gone")
			c["paid"] = au["price"]
			game.cash -= au["price"]
			game.garage.append(c)
			game.sounds.hit("cash")
			game.add_xp(30.0)
		else:
			game.sounds.hit("door")
		for q in game.garage:
			if q["offer"].is_empty():
				q["offers"] = 3
		_au_show()
		game._save()
		return
	au["wait"] -= 1
	if au["wait"] <= 0:
		var nx: int = _next_price(1)
		var ready: Array = []
		for i in 3:
			if i != au["lead"] and au["mx"][i] >= nx:
				ready.append(i)
		if not ready.is_empty() and randf() < 0.75:
			_bid(ready.pick_random(), 1)
			return
	l_clock.text = str(au["left"])


# ============ المعرض ============

func open_show() -> void:
	while stock.size() < 3:
		var q: Dictionary = new_car(Cars.KINDS.pick_random(), 0.7, 1.0)
		q["d"] = 1.0
		stock.append(q)
	var c: Dictionary = game.my_car()
	var here: bool = near_car()
	var idx: int = clampi(int(pick.get("i", 0)), 0, 2)
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), c if show_tab == "sell" else stock[idx])
	var tabs := _row(side)
	game._button(tabs, "بيع سيارتك", SEL if show_tab == "sell" else Color.WHITE, func() -> void:
		show_tab = "sell"
		open_show())
	game._button(tabs, "اشتري", SEL if show_tab == "buy" else Color.WHITE, func() -> void:
		show_tab = "buy"
		open_show())
	if show_tab == "buy":
		var pr := _row(side)
		for i in 3:
			var n: int = i
			game._button(pr, title(stock[i]), SEL if i == idx else Color.WHITE, func() -> void:
				pick["i"] = n
				open_show())
		var s: Dictionary = stock[idx]
		var price: int = roundi(value(s) * 1.12 / 10.0) * 10
		_wrap(side, cond(s), 22)
		game._label(side, "السرعة %d كم/س" % int(Cars.DATA[s["k"]]["mx"]), 22, INK)
		game._label(side, game.money(price), 40, RED)
		var bb: Button = game._button(side, "اشتريها", RED, func() -> void:
			if game.pay(price):
				s["paid"] = price
				game.garage.append(s)
				stock.remove_at(idx)
				game.swap_car(game.garage.size() - 1)
				game.add_xp(30.0)
				game.close_dialog()
				game.toast("مبروك! سيارتك برّه، والقديمة راحت لكراج حويدر"))
		_off(bb, price > game.cash or game.garage.size() >= MAX)
		return
	if not here:
		_wrap(side, "جيب السيارة الي تريد تبيعها ويّاك.", 26)
		return
	game._label(side, "%s، كلفتك %s" % [title(c), game.money(c["paid"])], 26, INK)
	_wrap(side, cond(c), 22)
	game._label(side, "قيمتها " + game.money(value(c)), 34, RED)
	if game.garage.size() < 2:
		_wrap(side, "هاي سيارتك الوحيدة. اشتري غيرها أول وبعدين بيعها.", 24)
		return
	var o: Dictionary = c["offer"]
	if o.is_empty():
		var sb: Button = game._button(side, "اعرضها على الزباين" if c["offers"] > 0 else "ماكو زباين، يرجعون بعد المزاد الجاي", RED, func() -> void:
			_offer(c)
			open_show())
		_off(sb, c["offers"] <= 0)
		return
	var gain: int = int(o["p"]) - int(c["paid"])
	game._label(side, "%s يعرض %s" % [o["n"], game.money(int(o["p"]))], 30, INK)
	game._label(side, ("ربحك " if gain >= 0 else "خسارتك ") + game.money(absi(gain)), 26, Color("1f8a55") if gain >= 0 else RED)
	var r := _row(side)
	game._button(r, "ارفض", Color.WHITE, func() -> void:
		c["offer"] = {}
		if c["offers"] > 0:
			_offer(c)
		open_show())
	game._button(r, "بيع", TEAL, func() -> void:
		game.cash += int(o["p"])
		game.garage.remove_at(game.cur)
		game.sounds.hit("cash")
		game.add_xp(30.0)
		game.swap_car(0)
		game.close_dialog()
		game.toast("انباعت! ووصلتلك سيارتك الثانية"))


func _offer(c: Dictionary) -> void:
	c["offers"] = int(c["offers"]) - 1
	c["offer"] = {"n": (game.MEN + game.WOMEN).pick_random(), "p": roundi(value(c) * randf_range(0.9, 1.14) / 10.0) * 10}


# ============ الخدمات ============

func open_fuel() -> void:
	if _need_car():
		return
	var c: Dictionary = game.my_car()
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), c)
	var full: int = maxi(5, roundi((1.0 - c["f"]) * 60.0))
	game._label(side, "الخزان %d%%" % roundi(c["f"] * 100.0), 38, INK)
	var a: Button = game._button(side, "ربع خزان، 15 ألف", Color.WHITE, func() -> void:
		if game.pay(15):
			c["f"] = minf(1.0, c["f"] + 0.25)
			open_fuel())
	var b: Button = game._button(side, "فوّل الخزان، " + game.money(full), RED, func() -> void:
		if game.pay(full):
			c["f"] = 1.0
			open_fuel())
	_off(a, c["f"] > 0.97)
	_off(b, c["f"] > 0.97)


func open_fix() -> void:
	if _need_car():
		return
	var c: Dictionary = game.my_car()
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), c)
	game._label(side, "%s، قيمتها %s" % [title(c), game.money(value(c))], 28, INK)
	_wrap(side, cond(c), 22)
	for x in ["e", "b"]:
		var k: String = x
		var p: int = cost(c, k)
		var ok: bool = c[k] >= 0.99
		var b: Button = game._button(side, LBL[k] + " تمام" if ok else "صلّح %s، %s" % [LBL[k], game.money(p)], RED, func() -> void:
			if game.pay(p):
				c[k] = 1.0
				c["paid"] = int(c["paid"]) + p
				game.add_xp(6.0)
				open_fix())
		_off(b, ok or p > game.cash)
	_wrap(side, "المحرك الزين يخلي السيارة أسرع، والبدي يرفع سعرها.", 22)


func open_paint() -> void:
	if _need_car():
		return
	var c: Dictionary = game.my_car()
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), c)
	var p: int = maxi(100, cost(c, "p"))
	game._label(side, "صبغ كامل بـ" + game.money(p), 30, INK)
	var g := GridContainer.new()
	g.columns = 4
	side.add_child(g)
	for q in PAINTS:
		var hex: String = q
		var b: Button = game._button(g, "✓" if c["c"] == hex and c["p"] >= 0.99 else "", Color(hex), func() -> void:
			if game.pay(p):
				c["c"] = hex
				c["p"] = 1.0
				c["paid"] = int(c["paid"]) + p
				game._make_car()
				game.add_xp(6.0)
				open_paint())
		b.custom_minimum_size = Vector2(0, 84)


func open_wash() -> void:
	if _need_car():
		return
	var c: Dictionary = game.my_car()
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), c)
	game._label(side, "النظافة %d%%" % roundi(c["d"] * 100.0), 38, INK)
	var b: Button = game._button(side, "السيارة تلمع" if c["d"] > 0.97 else "غسل وتلميع، 25 ألف", RED, func() -> void:
		if game.pay(25):
			c["d"] = 1.0
			game._make_car()
			open_wash())
	_off(b, c["d"] > 0.97)


# ============ الحجي المحترف ============

func open_tune() -> void:
	if _need_car():
		return
	var c: Dictionary = game.my_car()
	if pick.get("tab", "") != mod_tab:
		pick = {"tab": mod_tab, "v": int(c["m"][mod_tab])}
	var v: int = pick["v"]
	# معاينة قبل الدفع
	var pre: Dictionary = c.duplicate(true)
	pre["m"][mod_tab] = v
	var side: VBoxContainer = _side(game._open(game.near_place["n"]), pre)
	var g := GridContainer.new()
	g.columns = 3
	side.add_child(g)
	for q in MOD_KEYS:
		var k: String = q
		game._button(g, MODS[k]["n"], SEL if k == mod_tab else Color.WHITE, func() -> void:
			mod_tab = k
			open_tune())
	var line := ColorRect.new()
	line.color = Color(0.04, 0.25, 0.29, 0.25)
	line.custom_minimum_size = Vector2(0, 3)
	side.add_child(line)
	var g2 := GridContainer.new()
	g2.columns = 2
	side.add_child(g2)
	var opts: Array = MODS[mod_tab]["o"]
	for i in opts.size():
		var n: int = i
		var on: bool = int(c["m"][mod_tab]) == i
		game._button(g2, opts[i][0] + ("  ✓" if on else ""), SEL if i == v else Color.WHITE, func() -> void:
			pick["v"] = n
			open_tune())
	if int(c["m"][mod_tab]) == v:
		game._label(side, "هذا المركّب حالياً", 24, INK)
		return
	var key: String = mod_tab + str(v)
	var price: int = 0 if (v == 0 or c["own"].has(key)) else int(opts[v][1])
	var b: Button = game._button(side, "ركّب" + (" مجاناً" if price == 0 else "، " + game.money(price)), RED, func() -> void:
		if price > 0 and not game.pay(price):
			return
		if v > 0 and not c["own"].has(key):
			c["own"].append(key)
		c["m"][mod_tab] = v
		c["paid"] = int(c["paid"]) + price
		game._make_car()
		game.add_xp(10.0)
		open_tune())
	_off(b, price > game.cash)


# ============ كراج حويدر ============

func open_garage() -> void:
	var idx: int = clampi(int(pick.get("g", game.cur)), 0, game.garage.size() - 1)
	var c: Dictionary = game.garage[idx]
	var side: VBoxContainer = _side(game._open("كراج حويدر"), c)
	game._label(side, "ثروتك %s، والهدف 100 مليون" % game.money(wealth()), 24, INK)
	var g := GridContainer.new()
	g.columns = 3
	side.add_child(g)
	for i in game.garage.size():
		var n: int = i
		game._button(g, title(game.garage[i]) + ("  ✓" if i == game.cur else ""), SEL if i == idx else Color.WHITE, func() -> void:
			pick["g"] = n
			open_garage())
	game._label(side, "%s، قيمتها %s" % [title(c), game.money(value(c))], 28, INK)
	_wrap(side, cond(c) + "   البانزين %d%%" % roundi(c["f"] * 100.0), 22)
	var b: Button = game._button(side, "هاي سيارتك الحالية" if idx == game.cur else "سوق هاي", TEAL, func() -> void:
		game.swap_car(idx)
		pick.erase("g")
		game.close_dialog()
		game.toast("سيارتك برّه الكراج"))
	_off(b, idx == game.cur)
