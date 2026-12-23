extends RefCounted
# نوافذ: الشخصية، الملابس، المطعم، السوبرماركت، الحلاق، الملف

const People = preload("res://people.gd")
const Talk = preload("res://talk.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const SEL := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
# h جوع، t عطش، p السعر بالألف
const FOOD := [
	{"id": "kebab", "n": "كباب عراقي", "p": 12, "h": 60, "t": 0, "c": "8a4a26"}, {"id": "masgouf", "n": "سمك مسكوف", "p": 25, "h": 100, "t": 0, "c": "c98a4a"},
	{"id": "dolma", "n": "دولمة", "p": 10, "h": 55, "t": 0, "c": "5b6b3a"}, {"id": "falafel", "n": "فلافل", "p": 3, "h": 30, "t": 0, "c": "a8703a"},
	{"id": "tea", "n": "شاي عراقي", "p": 1, "h": 0, "t": 20, "c": "7a2a12"}, {"id": "pom", "n": "عصير رمان", "p": 4, "h": 5, "t": 55, "c": "a81f3a"},
]
const MARKET := [
	{"id": "water", "n": "قنينة ماء", "p": 1, "h": 0, "t": 40}, {"id": "cola", "n": "مشروب غازي", "p": 1, "h": 3, "t": 30},
	{"id": "laban", "n": "لبن", "p": 2, "h": 10, "t": 40}, {"id": "chips", "n": "چبس", "p": 1, "h": 15, "t": -5},
	{"id": "samoon", "n": "صمون وجبن", "p": 2, "h": 30, "t": 0}, {"id": "dates", "n": "تمر", "p": 5, "h": 40, "t": 0},
]
const BAG := 10

var game: Variant = null
# تجربة قبل الشراء
var try_wear: Dictionary = {}
var try_face: Dictionary = {}
var first: bool = false


func look() -> Dictionary:
	return People.look(game.gender, game.skin, game.wear if try_wear.is_empty() else try_wear, game.face if try_face.is_empty() else try_face)


func _end_try() -> void:
	try_wear = {}
	try_face = {}
	game._make_me()


# ============ الشخصية ============

func open_character(done: Callable = Callable()) -> void:
	first = done.is_valid()
	_character(done)


func _character(done: Callable) -> void:
	var out: Callable = done if done.is_valid() else game.close_now
	var box: VBoxContainer = game._open("شخصيتك", true, out, {"t": "me", "d": 3.3, "h": 1.45, "yaw": 0.35, "look": 1.0})
	var side: VBoxContainer = game._scroll(box)
	game._label(side, "الاسم", 22, SUB)
	var e: LineEdit = game._edit(side, game.pname, 14)
	e.text_changed.connect(func(t: String) -> void:
		game.pname = t.strip_edges() if t.strip_edges() != "" else "لاعب")
	var r: HBoxContainer = game._hbox(side)
	for q in [["m", "ذكر"], ["f", "أنثى"]]:
		var g: String = q[0]
		game._button(r, q[1], SEL if game.gender == g else Color.WHITE, func() -> void:
			if game.gender != g:
				game.gender = g
				var w: Dictionary = People.default_wear(g)
				game.wear["cover"] = w["cover"]
				if People.top_of(g, game.wear["shirt"]) == "robe":
					game.wear["shirt"] = "red"
				game.face = People.default_face(g)
			game._make_me()
			_character(done))
	game._line(side)
	game._label(side, "لون البشرة", 22, SUB)
	var r2: HBoxContainer = game._hbox(side)
	for c in People.SKINS:
		var hex: String = c
		game._button(r2, "✓" if game.skin == hex else "", Color(hex), func() -> void:
			game.skin = hex
			game._make_me()
			_character(done))
	game._line(side)
	game._label(side, "الشعر" if first else "الشعر واللحية تغيّرهم عند علي العراقي", 22, SUB)
	if first:
		var gr: GridContainer = game._grid(side, 3)
		for q in People.hairs(game.gender):
			var id: String = q[0]
			game._button(gr, q[1], SEL if game.face["hair"] == id else Color.WHITE, func() -> void:
				game.face["hair"] = id
				if game.gender == "f":
					game.wear["cover"] = "none"
				game._make_me()
				_character(done))
	game._label(side, "غطاء الراس والملابس الي عندك", 22, SUB)
	var g2: GridContainer = game._grid(side, 3)
	for cat in [["cover", People.covers(game.gender)], ["shirt", People.shirts(game.gender)], ["pants", People.PANTS], ["glass", People.GLASS]]:
		var cid: String = cat[0]
		for q in cat[1]:
			var id2: String = q[0]
			if int(q[q.size() - 1]) > 0 and not game.owned.has(cid + ":" + id2):
				continue
			if (cid == "glass" or cid == "cover") and id2 == "none" and game.wear[cid] == "none":
				continue
			var nm: String = {"shirt": "" if People.top_of("m", id2) == "robe" else "قميص ", "pants": "بنطلون ", "cover": "", "glass": "نظارة "}[cid] + q[1]
			if id2 == "none":
				nm = "بدون غطاء" if cid == "cover" else "بدون نظارة"
			game._button(g2, nm, SEL if game.wear[cid] == id2 else Color.WHITE, func() -> void:
				game.wear[cid] = id2
				game._make_me()
				_character(done))
	game._button(box, "تمام، يلا نلعب" if first else "حفظ", TEAL, out)


# ============ الملابس ============

func _wear_items(cat: String, list: Array) -> Array:
	var out: Array = []
	for q in list:
		out.append({"k": q[0], "n": q[1], "p": int(q[q.size() - 1]), "own": int(q[q.size() - 1]) == 0 or game.owned.has(cat + ":" + q[0])})
	return out


func open_clothes() -> void:
	try_wear = game.wear.duplicate()
	game.cart.open({
		"title": "محل الملابس", "base": game.wear.duplicate(), "focus": {"t": "me", "d": 3.3, "h": 1.5, "yaw": 0.3, "look": 1.05, "face": 0.0},
		"cats": [
			{"id": "shirt", "n": "القميص والثوب", "kind": "pick", "items": _wear_items("shirt", People.shirts(game.gender))},
			{"id": "pants", "n": "البنطلون", "kind": "pick", "items": _wear_items("pants", People.PANTS)},
			{"id": "cover", "n": "غطاء الراس", "kind": "pick", "items": _wear_items("cover", People.covers(game.gender))},
			{"id": "glass", "n": "النظارات", "kind": "pick", "items": _wear_items("glass", People.GLASS)},
		],
		"preview": func(s: Dictionary, _id: String) -> void:
			try_wear = s.duplicate()
			game._make_me(),
		"buy": func(s: Dictionary, _q: Dictionary) -> void:
			for c in s:
				if not game.owned.has(c + ":" + s[c]):
					game.owned.append(c + ":" + s[c])
			game.wear = s.duplicate()
			game.add_xp(8.0)
			_thanks("مبروك {n}، <تلبسها/تلبسيها> بالعافية!")
			game.cart.finish(),
		"done": _end_try,
	})


func _thanks(t: String) -> void:
	if game.shops.cur.has("seller"):
		game.shops.tell(game.shops.cur["seller"], [t], "wave")


# ============ المطعم ============

func open_food() -> void:
	var it: Array = []
	for q in FOOD:
		var i: String = ""
		if q["h"] > 0:
			i += "   شبع %d" % q["h"]
		if q["t"] > 0:
			i += "   ري %d" % q["t"]
		it.append({"k": q["id"], "n": q["n"], "p": q["p"], "info": i, "max": 5})
	game.cart.open({
		"title": "مطعم بغداد", "focus": {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.25, "look": 1.1, "face": 0.0}, "act": "تنفيذ وأكل",
		"note": func() -> String:
			return "الشبع %d%%   الارتواء %d%%" % [int(game.hunger), int(game.thirst)],
		"cats": [{"id": "f", "n": "الأكل", "kind": "qty", "items": it}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			var h: float = 0.0
			var t: float = 0.0
			var col: Array = []
			for f in FOOD:
				var n: int = int(q.get(f["id"], 0))
				h += f["h"] * n
				t += f["t"] * n
				if n > 0:
					col.append(f["c"])
			game.cart.finish()
			_thanks("بالعافية! <تفضل اكعد/تفضلي اكعدي>، الأكل <يوصلك/يوصلج>")
			game.dine(h, t, col),
	})


# ============ السوبرماركت ============

func open_market() -> void:
	var it: Array = []
	for q in MARKET:
		var have: int = int(game.bag.get(q["id"], 0))
		it.append({"k": q["id"], "n": q["n"], "p": q["p"], "max": BAG - have, "info": "   عندك %d" % have})
	game.cart.open({
		"title": game.shops.cur["p"]["n"], "focus": {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.25, "look": 1.1, "face": 0.0 if game.me_z < float(game.shops.cur["z0"]) + 9.0 else -PI / 2.0},
		"note": func() -> String:
			return "الي تشتريه يروح للحقيبة، وتستخدمه من ملفك فوق.",
		"cats": [{"id": "m", "n": "البضاعة", "kind": "qty", "items": it}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			for k in q:
				game.bag[k] = int(game.bag.get(k, 0)) + int(q[k])
			_thanks("بالعافية <عليك/عليج>!")
			game.cart.finish()
			game.toast("الأغراض صارت بحقيبتك"),
	})


# ============ الحلاق ============

func open_barber(men: bool) -> void:
	if (game.gender == "m") != men:
		var who: Dictionary = game.shops.bt.get(men, {}).get("by", {})
		if not who.is_empty():
			game.shops.tell(who, ["<تفضل/تفضلي> للقسم الثاني عيني"], "talk")
		game.toast("هذا قسم النساء، قسم الرجال بالجهة الثانية" if not men else "هذا قسم الرجال، قسم النساء بالجهة الثانية")
		return
	game.wait_turn(men)


func _hair_items(list: Array, key: String) -> Array:
	var out: Array = []
	for q in list:
		out.append({"k": q[0], "n": q[1], "p": int(q[2]), "own": int(q[2]) == 0 or game.face[key] == q[0]})
	return out


func _color_items(key: String) -> Array:
	var out: Array = []
	for q in People.HAIRC:
		out.append({"k": q[0], "n": q[1], "c": q[0], "p": maxi(5, int(q[2])), "own": game.face[key] == q[0]})
	return out


# اللاعب كاعد على الكرسي
func barber_cart(men: bool) -> void:
	try_face = game.face.duplicate()
	try_wear = game.wear.duplicate()
	try_wear["cover"] = "none"
	game._make_me()
	var cats: Array = [
		{"id": "hair", "n": "الشعر", "kind": "pick", "items": _hair_items(People.hairs(game.gender), "hair")},
		{"id": "hairc", "n": "لون الشعر", "kind": "color", "items": _color_items("hairc")},
	]
	if men:
		cats.append({"id": "beard", "n": "اللحية", "kind": "pick", "items": _hair_items(People.BEARD, "beard")})
		cats.append({"id": "beardc", "n": "لون اللحية", "kind": "color", "items": _color_items("beardc")})
		cats.append({"id": "mus", "n": "الشوارب", "kind": "pick", "items": _hair_items(People.MUS, "mus")})
		cats.append({"id": "musc", "n": "لون الشوارب", "kind": "color", "items": _color_items("musc")})
	var by: Dictionary = game.shops.bt.get(men, {}).get("by", {})
	if not by.is_empty():
		game.shops.tell(by, ["<تفضل/تفضلي> {n}، شلون <تحب/تحبين>؟"], "talk")
	game.cart.open({
		"title": "حلاقة علي العراقي" if men else "قسم النساء", "base": game.face.duplicate(), "cats": cats, "busy": "جاري الحلاقة...",
		"focus": {"t": "me", "d": 1.95, "h": 1.55, "yaw": 0.4, "look": 1.22},
		"preview": func(s: Dictionary, _id: String) -> void:
			try_face = s.duplicate()
			game.sounds.hit("snip")
			game._make_me(),
		"buy": func(s: Dictionary, _q: Dictionary) -> void:
			_cut(s, by),
		"done": func() -> void:
			_end_try()
			game.leave_chair(men),
	})


func _cut(s: Dictionary, by: Dictionary) -> void:
	game.cart.lock = true
	game.cart.show()
	for i in 6:
		if game.dialog == null:
			break
		game.sounds.hit("snip", randf_range(0.9, 1.2))
		if not by.is_empty():
			by["act"] = "work"
			by["act_t"] = 0.8
		await game.get_tree().create_timer(0.42).timeout
	game.face = s.duplicate()
	game.cart.lock = false
	game.add_xp(8.0)
	game.cart.finish()
	if not by.is_empty():
		game.shops.tell(by, ["نعيماً {n}، <طالع/طالعة> تخبّل!"], "clap")
	if game.wear["cover"] != "none":
		game.toast("نعيماً! شعرك تحت غطاء الراس، تشيله من ملفك فوق")


# ============ الملف والحقيبة ============

func open_profile() -> void:
	var box: VBoxContainer = game._open(game.pname, true, game.close_now, {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.3, "look": 1.05})
	var side: VBoxContainer = game._scroll(box)
	game._label(side, "المستوى %d،  الخبرة %d من %d" % [game.level, int(game.xp), int(game.xp_need())], 25, SEL)
	game._label(side, "الشبع %d%%   الارتواء %d%%" % [int(game.hunger), int(game.thirst)], 23, TXT)
	game._label(side, "رصيدك %s" % game.money(game.cash), 25, TXT)
	game._line(side)
	game._label(side, "الحقيبة، اضغط حتى تستخدم", 22, SUB)
	var grid: GridContainer = game._grid(side, 2)
	var any: bool = false
	for q in MARKET:
		var it: Dictionary = q
		var id: String = it["id"]
		var have: int = int(game.bag.get(id, 0))
		if have <= 0:
			continue
		any = true
		game._button(grid, "%s × %d" % [it["n"], have], Color.WHITE, func() -> void:
			game.bag[id] = have - 1
			game.eat(it)
			open_profile())
	if not any:
		game._label(side, "فارغة. اشتري من السوبرماركت.", 21, TXT)
	game._button(box, "الاسم والشخصية", TEAL, func() -> void:
		open_character())
