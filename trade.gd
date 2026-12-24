extends RefCounted
# السيارات والفلوس: المزاد، المعرض، البانزين، التصليح، الصبغ، الغسل، الحجي المحترف، الكراج

const Cars = preload("res://cars.gd")
const Face = preload("res://face.gd")
const People = preload("res://people.gd")
const Talk = preload("res://talk.gd")
const RIDES := [["bike", "d9a21a"], ["scooter", "31566e"], ["chopper", "8e1220"], ["tour", "0e2742"], ["race", "17432f"]]
const TAXI := ["taxi", "d9a21a"]
const BIGS := [["tipper", "d9a21a"], ["semi", "8e1220"]]
const INK := Color("f3f7f7")
const SUB := Color("9fc3c7")
const SEL := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("0c8f92")
const MAX := 6
const PART := {"e": 0.28, "b": 0.2, "p": 0.1}
const LBL := {"e": "المحرك", "b": "البدي", "p": "الصبغ", "d": "النظافة"}
const PAINTS := ["e8432e", "1f7fd1", "ffb11f", "1fa56b", "8a4fd0", "f4f1e8", "2c3a42", "0f1518", "c0c8cc", "7a1f2b", "ff7ab0", "0b6b6b"]
const PAINT_N := ["أحمر", "أزرق", "أصفر", "أخضر", "بنفسجي", "أبيض", "رصاصي غامق", "أسود", "فضي", "ماروني", "وردي", "أخضر مزرق"]
# كل تعديل: الاسم والسعر بالألف
const MODS := {
	"r": {"n": "الرنگات", "o": [["عادي", 0], ["نجمة فضي", 350], ["ذهبي", 600], ["أسود رياضي", 500], ["قرص كروم", 450]]},
	"h": {"n": "الارتفاع", "o": [["عادي", 0], ["تنزيل", 400], ["رفع", 700], ["وحش بتايرات كبار", 1800]]},
	"t": {"n": "التظليل", "o": [["مفتوح", 0], ["خفيف", 100], ["وسط", 150], ["داكن", 200]]},
	"s": {"n": "السبويلر", "o": [["أصلي", 0], ["صغير", 200], ["جناح كبير", 450]]},
	"n": {"n": "النيون", "o": [["بدون", 0], ["أزرق", 250], ["أحمر", 250], ["أخضر", 250], ["بنفسجي", 250], ["أبيض", 250]]},
}
const MOD_KEYS := ["r", "h", "t", "s", "n"]

var game: Variant = null
var au: Dictionary = {}
var lot: Dictionary = {}
var rivals: Array = []
var stock: Array = []
var stage_car: Node3D
var lot_seed: int = 0
var lot_sold: Array = []
var lot_list: Array = []
var lot_key: int = -1
var talk: Dictionary = {}
var busy_fix: bool = false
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
var g_pick: int = 0


# ============ السيارة وقيمتها ============

func new_car(kind: String, lo: float, hi: float) -> Dictionary:
	return {"k": kind, "c": Cars.COLORS.pick_random(), "e": snappedf(randf_range(lo, hi), 0.01), "b": snappedf(randf_range(lo, hi), 0.01), "p": snappedf(randf_range(lo, hi), 0.01), "d": snappedf(randf_range(0.3, 1.0), 0.01), "f": 0.6, "paid": 0, "offers": 3, "offer": {}, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}, "own": []}


# يكمل الناقص بسيارة محفوظة من نسخة قديمة
func fix(c: Dictionary) -> Dictionary:
	var kind: String = str(c.get("k", "sedan"))
	var n: Dictionary = new_car(kind if Cars.DATA.has(kind) else "sedan", 0.6, 0.7)
	for k in n:
		if c.has(k) and k != "m":
			n[k] = c[k]
	var m: Dictionary = c.get("m", {})
	for k in MOD_KEYS:
		n["m"][k] = int(m.get(k, 0))
	n["k"] = kind if Cars.DATA.has(kind) else "sedan"
	var at: Variant = c.get("at")
	if at is Array and at.size() >= 3 and is_finite(float(at[0])) and is_finite(float(at[1])) and is_finite(float(at[2])):
		n["at"] = [float(at[0]), float(at[1]), float(at[2])]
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


func wealth() -> int:
	var w: int = game.cash
	for c in game.garage:
		w += value(c)
	return w


# ============ أدوات الواجهة ============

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


# يوگف السيارة بنص المحل ويوجه الكاميرا عليها
func _bay() -> Dictionary:
	var c: Dictionary = game.shops.cur
	if not c.is_empty() and game.in_car and c.has("shut"):
		game.car_x = c["x"]
		game.car_z = float(c["z0"]) + 12.0
		game.v = 0.0
	return {"t": "car", "d": 7.2, "h": 2.5, "yaw": 0.75, "look": 0.75}


func tick(dt: float) -> void:
	if is_instance_valid(stage_car) and stage_car.is_inside_tree():
		stage_car.rotation.y += dt * 0.45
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
	# المنافسين من الناس الكاعدين بالقاعة
	rivals = []
	var crowd: Array = []
	for n in game.shops.cur.get("npcs", []):
		if n.has("sit"):
			crowd.append(n)
	crowd.shuffle()
	for i in 3:
		if i < crowd.size():
			rivals.append({"n": crowd[i]["n"], "look": crowd[i]["look"], "npc": crowd[i]})
		else:
			var fem: bool = randf() < 0.35
			rivals.append({"n": (game.WOMEN if fem else game.MEN).pick_random(), "look": People.random_look("f" if fem else "m")})
	_stage()
	au = {}


# السيارة على مسرح المزاد
func _stage() -> void:
	if is_instance_valid(stage_car):
		stage_car.queue_free()
	var c: Dictionary = game.shops.cur
	if not c.has("stage"):
		return
	stage_car = game.cars.make_player(lot, game.menus.look())
	stage_car.get_meta("driver").visible = false
	stage_car.position = c["stage"]
	stage_car.rotation.y = 0.7
	c["node"].add_child(stage_car)


func _crowd(i: int, t: String) -> void:
	if i >= 0 and i < 3 and rivals[i].has("npc"):
		game.shops.say(rivals[i]["npc"], t, "raise")


func _host(t: String) -> void:
	if game.shops.cur.has("seller"):
		game.shops.say(game.shops.cur["seller"], t, "talk")


func open_auction() -> void:
	if lot.is_empty() or lot.get("gone", false):
		new_lot()
	elif not is_instance_valid(stage_car) or not stage_car.is_inside_tree():
		_stage()
	var foc: Dictionary = {}
	if game.shops.cur.has("stage"):
		foc = {"t": game.shops.cur["stage"], "d": 8.2, "h": 3.4, "yaw": 0.0, "look": 0.9}
	var side: VBoxContainer = game._open("مزاد السيارات", true, game.close_dialog, foc)
	var top := _row(side)
	var nm: Label = game._label(top, "%s، %s" % [title(lot), Cars.DATA[lot["k"]]["t"]], 30, INK)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_clock = game._label(top, "20", 38, Color.WHITE)
	l_clock.add_theme_stylebox_override("normal", game._style(Color("245563"), 30))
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
				game.take_car(game.garage.size() - 1)
				game.close_dialog()
				game.toast("سيارتك برّه المزاد، والقديمة راحت لكراج حويدر"))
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
	_host("نفتح على %s، منو يزيد؟" % game.money(au["price"]))
	_au_show()


func _bid(who: int, n: int) -> void:
	if au.is_empty() or au["done"]:
		return
	if who == 3 and game.garage.size() >= MAX:
		game.toast("كراجك مليان (6 سيارات)، بيع وحدة أول")
		return
	if who == 3 and _next_price(n) > game.cash:
		game.toast("رصيدك ما يكفي لهذا السعر")
		return
	au["price"] = _next_price(n)
	au["lead"] = who
	au["left"] = maxi(au["left"], 6)
	au["wait"] = randi_range(1, 3)
	game.sounds.hit("click", 1.4 if who == 3 else 0.8)
	if who < 3:
		_crowd(who, ["عليّ!", "أزيد!", "إلي!", game.money(au["price"])].pick_random())
	else:
		game.act_me("raise", "عليّ بـ" + game.money(au["price"]))
	_host("وصلت %s، منو يزيد؟" % game.money(au["price"]))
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
			game.tasks.did("deal")
			_host("مبروك %s!" % game.pname)
		else:
			game.sounds.hit("door")
			_host("انباعت، على بركة الله")
		for n in game.shops.cur.get("npcs", []):
			if n.has("sit") and randf() < 0.7:
				n["act"] = "clap"
				n["act_t"] = 2.5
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


# ============ المعرض من جوّه: شراء وبيع سيارتك ============

func open_show() -> void:
	while stock.size() < 3:
		var q: Dictionary = new_car(Cars.KINDS.pick_random(), 0.7, 1.0)
		q["d"] = 1.0
		stock.append(q)
	var c: Dictionary = game.my_car()
	var idx: int = int(pick.get("i", 0))
	var cu: Dictionary = game.shops.cur
	var foc: Dictionary = {"t": "me", "d": 4.2, "h": 1.7, "yaw": 0.5, "look": 1.1}
	_unstage()
	var goods: Array = stock.duplicate()
	# التكسي سيارة صالون: ويه السيارات مو ويه الشاحنات
	var tx: Dictionary = new_car(TAXI[0], 1.0, 1.0)
	tx["c"] = TAXI[1]
	tx["d"] = 1.0
	tx["f"] = 1.0
	goods.append(tx)
	if show_tab == "two" or show_tab == "big":
		goods = []
		for r in (RIDES if show_tab == "two" else BIGS):
			var t: Dictionary = new_car(r[0], 1.0, 1.0)
			t["c"] = r[1]
			t["d"] = 1.0
			t["f"] = 1.0
			goods.append(t)
	idx = clampi(idx, 0, goods.size() - 1)
	if show_tab != "sell" and cu.has("z1"):
		stage_car = game.cars.make_player(goods[idx], game.menus.look())
		stage_car.get_meta("driver").visible = false
		stage_car.position = Vector3(cu["x"], 0.16, float(cu["z1"]) - 6.0)
		cu["node"].add_child(stage_car)
		var gl: float = Cars.DATA[goods[idx]["k"]]["l"]
		foc = {"t": stage_car.position, "d": 3.0 + gl * 2.0, "h": 1.3 + gl * 0.6, "yaw": PI, "look": 0.8}
	var side: VBoxContainer = game._open(cu["p"]["n"] if not cu.is_empty() else "المعرض", true, _show_close, foc)
	var tabs := _row(side)
	game._button(tabs, "بيع سيارتك", SEL if show_tab == "sell" else Color.WHITE, func() -> void:
		show_tab = "sell"
		open_show())
	game._button(tabs, "سيارات", SEL if show_tab == "buy" else Color.WHITE, func() -> void:
		show_tab = "buy"
		open_show())
	game._button(tabs, "ماطورات", SEL if show_tab == "two" else Color.WHITE, func() -> void:
		show_tab = "two"
		pick["i"] = 0
		open_show())
	game._button(tabs, "شاحنات", SEL if show_tab == "big" else Color.WHITE, func() -> void:
		show_tab = "big"
		pick["i"] = 0
		open_show())
	game._line(side)
	if show_tab != "sell":
		var pr: GridContainer = game._grid(side, 3)
		for i in goods.size():
			var n: int = i
			game._button(pr, title(goods[i]), SEL if i == idx else Color.WHITE, func() -> void:
				pick["i"] = n
				open_show())
		var s: Dictionary = goods[idx]
		var price: int = roundi(value(s) * 1.12 / 10.0) * 10
		specs(side, s)
		game._label(side, game.money(price), 42, SEL)
		_wrap(side, "سعر المعرض ثابت وكلشي مضمون. للتفاوض شوف سيارات الكراج برّه.", 20)
		if price > game.cash:
			game._label(side, "ناقصك " + game.money(price - game.cash), 22, Color("ff9a7a"))
		var bb: Button = game._button(side, "تنفيذ الشراء", RED, func() -> void:
			if game.garage.size() >= MAX:
				game.toast("كراجك مليان (6 سيارات)، بيع وحدة أول")
			elif game.pay(price):
				s["paid"] = price
				game.garage.append(s)
				if show_tab == "buy" and idx < stock.size():
					stock.remove_at(idx)
				_unstage()
				game.take_car(game.garage.size() - 1)
				game.add_xp(30.0)
				game.tasks.did("deal")
				game.close_now()
				game.toast("مبروك! سيارتك برّه، والقديمة راحت لكراج حويدر")
				_scene(true, title(s), price, cu.get("seller", {})))
		_off(bb, price > game.cash)
		return
	game._label(side, "%s، كلفتك %s" % [title(c), game.money(int(c["paid"]))], 26, INK)
	specs(side, c)
	game._label(side, "قيمتها " + game.money(value(c)), 34, SEL)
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
	game._label(side, ("ربحك " if gain >= 0 else "خسارتك ") + game.money(absi(gain)), 26, Color("5fd39a") if gain >= 0 else Color("ff9a7a"))
	var r := _row(side)
	game._button(r, "ارفض", Color.WHITE, func() -> void:
		c["offer"] = {}
		if c["offers"] > 0:
			_offer(c)
		open_show())
	game._button(r, "بيع", TEAL, func() -> void:
		var tt: String = title(c)
		var pp: int = int(o["p"])
		var bn: String = str(o["n"])
		game.cash += int(o["p"])
		game.garage.remove_at(game.cur)
		game.sounds.hit("cash")
		game.add_xp(30.0)
		game.tasks.did("deal")
		game.take_car(0)
		game.close_now()
		game.toast("انباعت! ووصلتلك سيارتك الثانية")
		_scene(false, tt, pp, {"n": bn}))


# مشهد التوقيع. البيع نفسه خلص قبله، فإذا تخطاه أو انطفت اللعبة ما يخسر شي
func _scene(buy: bool, car: String, price: int, who: Dictionary) -> void:
	var lk: Dictionary = who.get("look", {})
	if lk.is_empty():
		lk = preload("res://people.gd").random_look("m")
	game.scene.deal(buy, car, price, lk, str(who.get("n", "البائع")))


func _show_close() -> void:
	_unstage()
	game.close_now()


func _unstage() -> void:
	if is_instance_valid(stage_car):
		stage_car.queue_free()
	stage_car = null


func _offer(c: Dictionary) -> void:
	c["offers"] = int(c["offers"]) - 1
	c["offer"] = {"n": (game.MEN + game.WOMEN).pick_random(), "p": roundi(value(c) * randf_range(0.9, 1.14) / 10.0) * 10}


# شريط حالة لكل جزء
func specs(box: VBoxContainer, c: Dictionary, hide: bool = false) -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	box.add_child(g)
	for k in ["e", "b", "p", "d"]:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(v)
		var unk: bool = hide and k == "e"
		var l: Label = game._label(v, "%s %s" % [LBL[k], "؟" if unk else "%d%%" % roundi(c[k] * 100.0)], 20, INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 10)
		pb.value = 0.0 if unk else c[k] * 100.0
		pb.add_theme_stylebox_override("background", game._style(Color("0b2229"), 5))
		pb.add_theme_stylebox_override("fill", game._style(RED if c[k] < 0.5 else Color("2bb5a8"), 5))
		v.add_child(pb)
	game._label(box, "%s، السرعة %d كم/س" % [Cars.DATA[c["k"]]["t"], int(Cars.DATA[c["k"]]["mx"])], 20, SUB)


# ============ كراج المعارض: تفاوض ويه صاحب السيارة ============

func lot_cars() -> Array:
	var key: int = lot_seed
	if lot_key != key:
		lot_key = key
		lot_list = []
		var rg := RandomNumberGenerator.new()
		rg.seed = key
		for i in 18:
			var q: Array = []
			for k in 4:
				q.append(snappedf(rg.randf_range(0.3, 1.0), 0.01))
			var c: Dictionary = new_car(Cars.KINDS[rg.randi() % Cars.KINDS.size()], 0.5, 0.6)
			c["c"] = PAINTS[rg.randi() % PAINTS.size()]
			c["e"] = q[0]
			c["b"] = q[1]
			c["p"] = q[2]
			c["d"] = q[3]
			if rg.randf() < 0.3:
				c["m"]["r"] = 1 + rg.randi() % 4
			var v: float = value(c)
			c["ask"] = roundi(v * rg.randf_range(1.08, 1.32) / 50.0) * 50
			c["min"] = roundi(v * rg.randf_range(0.84, 1.0) / 50.0) * 50
			c["who"] = game.MEN[rg.randi() % game.MEN.size()]
			lot_list.append(c)
	for i in lot_list.size():
		lot_list[i]["sold"] = lot_sold.has(i)
	return lot_list


# كل يوم باللعبة: سيارات جديدة بالكراج والمعرض، والزباين يرجعون
func new_day(sd: int) -> void:
	lot_seed = sd
	lot_sold = []
	stock = []
	for c in game.garage:
		if c["offer"].is_empty():
			c["offers"] = 3
	if not game.shops.cur.is_empty() and game.shops.cur["p"]["ty"] == "show" and game.dialog == null and not game.shops.inside:
		game.shops.clear()


func open_lot(q: Dictionary) -> void:
	var c: Dictionary = q["c"]
	if talk.get("i", -1) != q["i"]:
		talk = {"i": q["i"], "ask": int(c["ask"]), "offer": roundi(int(c["ask"]) * 0.85 / 50.0) * 50, "say": "السيارة نظيفة، أريد بيها %s" % game.money(int(c["ask"])), "left": 4}
	var foc: Dictionary = {"t": Vector3(q["x"], 0.1, q["z"]), "d": 7.0, "h": 2.4, "yaw": 0.7 if q["x"] < game.shops.cur["x"] else -0.7, "look": 0.8}
	var side: VBoxContainer = game._open("%s، صاحبها %s" % [title(c), c["who"]], true, game.close_now, foc)
	specs(side, c)
	game._line(side)
	var row := _row(side)
	var l1: Label = game._label(row, "السعر المطلوب", 23, SUB)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game._label(row, game.money(talk["ask"]), 34, SEL)
	var bub := PanelContainer.new()
	var st: StyleBoxFlat = game._style(Color("245563"), 14)
	st.set_content_margin_all(12)
	bub.add_theme_stylebox_override("panel", st)
	side.add_child(bub)
	var sl: Label = _wrap(bub, "%s: %s" % [c["who"], talk["say"]], 23)
	sl.custom_minimum_size = Vector2(0, 64)
	if talk["left"] <= 0:
		_wrap(side, "ما يريد يتفاوض بعد. جرّب سيارة ثانية.", 22)
		return
	game._label(side, "عرضك", 22, SUB)
	var step: int = maxi(50, roundi(int(c["ask"]) * 0.01 / 50.0) * 50)
	var r := _row(side)
	for x in [[5, "+ +"], [1, "+"], [0, ""], [-1, "-"], [-5, "- -"]]:
		var d: int = int(x[0]) * step
		if x[0] == 0:
			var ol: Label = game._label(r, game.money(talk["offer"]), 30, INK)
			ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ol.size_flags_stretch_ratio = 2.4
			continue
		game._button(r, x[1], Color("245563") if x[0] < 0 else TEAL, func() -> void:
			talk["offer"] = clampi(int(talk["offer"]) + d, 100, int(talk["ask"]))
			open_lot(q))
	if talk["offer"] > game.cash:
		game._label(side, "ناقصك " + game.money(talk["offer"] - game.cash), 21, Color("ff9a7a"))
	var b: Button = game._button(side, "اعرض السعر على البائع", RED, func() -> void:
		_bargain(q))
	b.custom_minimum_size.y = 64
	_off(b, talk["offer"] > game.cash)
	game._button(side, "اشتري بالسعر المطلوب", Color.WHITE, func() -> void:
		talk["offer"] = talk["ask"]
		_bargain(q))


func _bargain(q: Dictionary) -> void:
	if q["sold"]:
		game.close_now()
		game.toast("انباعت السيارة قبلك")
		return
	var c: Dictionary = q["c"]
	var o: int = int(talk["offer"])
	var ask: int = int(talk["ask"])
	var low: int = int(c["min"])
	game.act_me("talk", "أنطيك %s" % game.money(o))
	if o >= ask or (o >= low and (o >= (ask + low) / 2 or randf() < 0.45)):
		_buy_lot(q, o)
		return
	talk["left"] = int(talk["left"]) - 1
	# السبب حسب أحسن شي بالسيارة
	var best: String = "e"
	for k in ["b", "p"]:
		if c[k] > c[best]:
			best = k
	var why: String = "%s %d%%" % [LBL[best], roundi(c[best] * 100.0)]
	if o < low * 0.7:
		talk["left"] = int(talk["left"]) - 1
		talk["say"] = ["هذا السعر يضحك عيني، %s وتنطيني هيچ؟" % why, "لا والله، بهذا السعر ما أبيع حتى التايرات"].pick_random()
	elif o < low:
		var nw: int = maxi(low, roundi((ask * 0.75 + o * 0.25) / 50.0) * 50)
		talk["ask"] = mini(ask, nw)
		talk["say"] = ["قليل، السيارة %s. آخر كلام %s" % [why, game.money(talk["ask"])], "ما يخالف <أنزّلك/أنزّلج> إلى %s، لأن %s" % [game.money(talk["ask"]), why]].pick_random()
	else:
		talk["ask"] = maxi(o, roundi((ask + o) / 2.0 / 50.0) * 50)
		talk["say"] = "قريب! خليها %s وعلى بركة الله" % game.money(talk["ask"])
	if talk["left"] <= 0:
		talk["say"] = "<ضيّعت/ضيّعتي> وقتي، ما أبيعها <إلك/إلج> هسه."
	talk["say"] = Talk.fill(talk["say"], false, game.gender == "f", game.pname)
	if q.has("seller"):
		game.shops.say(q["seller"], talk["say"], "talk")
	open_lot(q)


func _buy_lot(q: Dictionary, price: int) -> void:
	if game.garage.size() >= MAX:
		game.toast("كراجك مليان (6 سيارات)، بيع وحدة أول")
		return
	if not game.pay(price):
		return
	var c: Dictionary = fix(q["c"])
	c["paid"] = price
	game.garage.append(c)
	sold(q["i"])
	game.net.lot_sold(q["i"])
	game.me_lbl.text = ""
	if q.has("seller"):
		game.shops.tell(q["seller"], ["مبروكة <عليك، تستاهل/عليج، تستاهلين>!"], "clap")
	game.add_xp(35.0)
	game.tasks.did("deal")
	talk = {}
	game.close_now()
	game.take_car(game.garage.size() - 1, Vector2(q["x"], q["z"]), q["h"])
	game.toast("مبروك! السيارة صارت إلك، اصعدها")
	_scene(true, title(c), price, q.get("seller", {"n": q["c"].get("who", "البائع")}))


func sold(i: int) -> void:
	if not lot_sold.has(i):
		lot_sold.append(i)
	for q in game.shops.cur.get("lot", []):
		if q["i"] == i:
			q["sold"] = true
			if is_instance_valid(q.get("node")):
				q["node"].queue_free()
			var ps: Array = game.city.props.get(game.shops.cur["key"], [])
			for k in range(ps.size() - 1, -1, -1):
				if ps[k].has_point(Vector2(q["x"], q["z"])):
					ps.remove_at(k)
	# خلصت السيارات: دفعة جديدة
	var front: int = 0
	for k in lot_sold:
		if k < 8:
			front += 1
	if lot_sold.size() >= 14 or front >= 6:
		lot_sold = []
		lot_seed += 1


# ============ البانزين ============

func open_fuel() -> void:
	var c: Dictionary = game.my_car()
	if c["k"] == "bike":
		game.toast("البايسكل يمشي على رجليك، ما يحتاج بانزين")
		return
	var need: int = ceili((1.0 - c["f"]) * 10.0)
	var it: Array = []
	if need > 0:
		it = [{"k": "a", "n": "تعبئة 10%", "p": 6, "max": need}, {"k": "full", "n": "فوّل الخزان", "p": need * 6, "max": 1}]
	it.append({"k": "can", "n": "دبة تبقى وياك", "p": 12, "max": game.Kit.CANS - game.kit.cans, "info": "   عندك %d" % game.kit.cans})
	game.cart.open({
		"title": game.near_place["n"], "focus": {"t": "car", "d": 7.2, "h": 2.4, "yaw": 0.8, "look": 0.75},
		"note": func() -> String:
			return "الخزان %d%%. الدبة تستعملها لما يخلص البانزين بالطريق" % roundi(c["f"] * 100.0),
		"one": "full",
		"cats": [{"id": "fuel", "n": "بانزين", "kind": "qty", "items": it}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			game.kit.cans += int(q.get("can", 0))
			game.tasks.did("fuel")
			c["f"] = 1.0 if int(q.get("full", 0)) > 0 else minf(1.0, c["f"] + int(q.get("a", 0)) * 0.1)
			game.sounds.hit("pour")
			game.cart.finish()
			game.toast("البانزين %d%%، ووياك %d دبة" % [roundi(c["f"] * 100.0), game.kit.cans]),
	})


# ============ الفيتر حمودي ============

func open_fix() -> void:
	var c: Dictionary = game.my_car()
	var foc: Dictionary = _bay()
	var it: Array = []
	for k in ["e", "b"]:
		var full: bool = c[k] >= 0.99
		it.append({"id": k, "n": LBL[k], "kind": "pick", "items": [{"k": 0, "n": "خليه %d%%" % roundi(c[k] * 100.0), "p": 0, "own": true}] if full else [{"k": 0, "n": "خليه %d%%" % roundi(c[k] * 100.0), "p": 0, "own": true}, {"k": 1, "n": "تصليح نص", "p": maxi(30, cost(c, k) / 2)}, {"k": 2, "n": "تصليح كامل 100%", "p": cost(c, k)}]})
	game.cart.open({
		"title": "الفيتر حمودي بلايس", "focus": foc, "base": {"e": 0, "b": 0}, "cats": it + [{"id": "tools", "n": "عدة", "kind": "qty", "items": game.menus.items("fix")}], "busy": "حمودي يشتغل على السيارة...",
		"note": func() -> String:
			return "%s، قيمتها %s. %s" % [title(c), game.money(value(c)), cond(c)],
		"buy": func(s: Dictionary, q: Dictionary) -> void:
			game.menus.pack(q)
			if int(s["e"]) == 0 and int(s["b"]) == 0:
				game.cart.finish()
				return
			game.tasks.did("fix")
			_weld(c, s),
	})


func _weld(c: Dictionary, s: Dictionary) -> void:
	game.cart.lock = true
	game.cart.show()
	var se: Dictionary = game.shops.cur.get("seller", {})
	for i in 4:
		if game.dialog == null:
			break
		var at := Vector3(game.car_x + [-0.8, 0.8, 0.7, -0.6][i], 0.7, game.car_z + [1.9, -1.7, 1.2, -1.9][i])
		game.shops.fx("spark", at, Color("ffd27a"), 0.7)
		game.sounds.hit("weld")
		if not se.is_empty():
			se["act"] = "work"
			se["act_t"] = 1.2
		await game.get_tree().create_timer(0.85).timeout
	for k in ["e", "b"]:
		if s[k] == 2:
			c["paid"] = int(c["paid"]) + cost(c, k)
			c[k] = 1.0
		elif s[k] == 1:
			c["paid"] = int(c["paid"]) + cost(c, k) / 2
			c[k] = minf(1.0, c[k] + (1.0 - c[k]) / 2.0)
	game.cart.lock = false
	game.add_xp(8.0)
	game._make_car()
	game.cart.finish()
	if not se.is_empty():
		game.shops.say(se, "خلصت، السيارة صارت عروسة!", "wave")


# ============ الصبّاغ ============

func open_paint() -> void:
	var c: Dictionary = game.my_car()
	var p: int = maxi(100, cost(c, "p"))
	var it: Array = []
	for h in PAINTS:
		it.append({"k": h, "n": PAINT_N[PAINTS.find(h)], "c": h, "p": p, "own": false})
	var foc: Dictionary = _bay()
	game.cart.open({
		"title": "الصبّاغ", "focus": foc, "base": {"col": c["c"] if c["p"] >= 0.97 else ""}, "busy": "جاري الصبغ...",
		"note": func() -> String:
			return "صبغ كامل بـ%s. اختار لون وشوفه على السيارة." % game.money(p),
		"cats": [{"id": "col", "n": "الصبغ", "kind": "color", "items": it}],
		"preview": func(s: Dictionary, _id: String) -> void:
			# شال اللون من السلة: ترجع السيارة مثل ما كانت بدون رش
			if s["col"] == game.cart.base["col"]:
				game._make_car()
			else:
				_spray(c, s["col"]),
		"buy": func(s: Dictionary, _q: Dictionary) -> void:
			c["c"] = s["col"]
			c["p"] = 1.0
			c["paid"] = int(c["paid"]) + p
			game.add_xp(8.0)
			game._make_car()
			game.cart.finish()
			game.toast("مبروك الصبغ الجديد"),
		"done": func() -> void:
			game._make_car(),
	})


# بخار بنفس اللون واللون يتغير بالتدريج، والأصباغ تتوقف لما يخلص
func _spray(c: Dictionary, hex: String) -> void:
	game.cart.lock = true
	var se: Dictionary = game.shops.cur.get("seller", {})
	var from := Color(game.car_node.get_meta("tone", c["c"]))
	var to := Color(hex)
	game.shops.fx("steam", Vector3(game.car_x, 0.9, game.car_z), to, 2.6)
	game.sounds.hit("paint")
	if not se.is_empty():
		se["act"] = "work"
		se["act_t"] = 3.0
	for i in 6:
		await game.get_tree().create_timer(0.42).timeout
		if game.dialog == null:
			game.cart.lock = false
			return
		var pre: Dictionary = c.duplicate(true)
		pre["p"] = 1.0
		pre["d"] = 1.0
		pre["c"] = from.lerp(to, (i + 1) / 6.0).to_html(false)
		game.show_car(pre)
	game.cart.lock = false
	game.cart.show()


# ============ الحجي المحترف ============

func open_tune() -> void:
	var c: Dictionary = game.my_car()
	if Cars.TWO.has(c["k"]):
		game.toast("الحجي يعدّل السيارات بس، جيب سيارة")
		return
	var foc: Dictionary = _bay()
	var it: Array = []
	var b: Dictionary = {}
	for k in MOD_KEYS:
		var o: Array = MODS[k]["o"]
		var li: Array = []
		for i in o.size():
			li.append({"k": i, "n": o[i][0], "p": o[i][1], "own": i == 0 or c["own"].has(k + str(i))})
		it.append({"id": k, "n": MODS[k]["n"], "kind": "pick", "items": li})
		b[k] = int(c["m"][k])
	game.cart.open({
		"title": "الحجي المحترف", "focus": foc, "base": b, "cats": it, "busy": "الحجي يركّب التعديلات...",
		"note": func() -> String:
			return "كل اختيار ينطبق على سيارتك مباشرة. الدفع بس لما تضغط تنفيذ.",
		"preview": func(s: Dictionary, _id: String) -> void:
			var pre: Dictionary = c.duplicate(true)
			for k in MOD_KEYS:
				pre["m"][k] = s[k]
			game.sounds.hit("weld", 1.5)
			game.show_car(pre),
		"buy": func(s: Dictionary, _q: Dictionary) -> void:
			for k in MOD_KEYS:
				var n: int = s[k]
				if n > 0 and not c["own"].has(k + str(n)):
					c["own"].append(k + str(n))
					c["paid"] = int(c["paid"]) + int(MODS[k]["o"][n][1])
				c["m"][k] = n
			game.shops.fx("spark", Vector3(game.car_x, 0.8, game.car_z + 1.8), Color("9fdcff"), 0.9)
			game.sounds.hit("weld")
			game.add_xp(12.0)
			game._make_car()
			game.cart.finish()
			if game.shops.cur.has("seller"):
				game.shops.tell(game.shops.cur["seller"], ["<تستاهل/تستاهلين> {n}، صارت تخبّل!"], "wave"),
		"done": func() -> void:
			game._make_car(),
	})


# ============ كراج حويدر ============

func open_garage() -> void:
	g_pick = clampi(g_pick, 0, game.garage.size() - 1)
	var c: Dictionary = game.garage[g_pick]
	var cu: Dictionary = game.shops.cur
	var at := Vector3(cu["x"], 0.14, float(cu["z0"]) + 12.0)
	_unstage()
	game.car_node.visible = game.in_car or g_pick == game.cur or Vector2(game.car_x - at.x, game.car_z - at.z).length() > 5.0
	var mine: bool = g_pick == game.cur
	if game.in_car:
		_bay()
		game.show_car(c)
	elif not mine:
		stage_car = game.cars.make_player(c, game.menus.look())
		stage_car.get_meta("driver").visible = false
		stage_car.position = at
		cu["node"].add_child(stage_car)
	var foc: Dictionary = {"t": at if (game.in_car or not mine) else Vector3(game.car_x, 0.1, game.car_z), "d": 7.2, "h": 2.5, "yaw": 0.6, "look": 0.75}
	var side: VBoxContainer = game._open("كراج حويدر", true, _garage_close, foc)
	game._label(side, "ثروتك %s، والهدف 100 مليون" % game.money(wealth()), 22, SUB)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	side.add_child(g)
	for i in game.garage.size():
		var n: int = i
		game._button(g, title(game.garage[i]) + ("  ✓" if i == game.cur else ""), SEL if i == g_pick else Color.WHITE, func() -> void:
			g_pick = n
			open_garage())
	game._line(side)
	game._label(side, "%s، قيمتها %s" % [title(c), game.money(value(c))], 28, INK)
	specs(side, c)
	game._label(side, "البانزين %d%%" % roundi(c["f"] * 100.0), 21, SUB)
	var b: Button = game._button(side, "هاي سيارتك الحالية" if mine else "سوق هاي السيارة", TEAL, func() -> void:
		_unstage()
		game.take_car(g_pick, Vector2(at.x, at.z), 0.0)
		game.close_now()
		game.toast("سيارتك جاهزة، الباب مفتوح"))
	_off(b, mine)


func _garage_close() -> void:
	_unstage()
	game._make_car()
	game.close_now()
