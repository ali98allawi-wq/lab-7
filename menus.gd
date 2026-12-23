extends RefCounted
# نوافذ: الشخصية، المطعم، السوبرماركت، والعيادة

const People = preload("res://people.gd")
const Talk = preload("res://talk.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const SEL := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
# b كم يرجّع من الدم، p السعر بالألف
const FOOD := [
	{"id": "kebab", "n": "كباب عراقي", "p": 12, "b": 35, "c": "8a4a26"}, {"id": "masgouf", "n": "سمك مسكوف", "p": 25, "b": 60, "c": "c98a4a"},
	{"id": "dolma", "n": "دولمة", "p": 10, "b": 30, "c": "5b6b3a"}, {"id": "falafel", "n": "فلافل", "p": 3, "b": 14, "c": "a8703a"},
	{"id": "tea", "n": "شاي عراقي", "p": 1, "b": 6, "c": "7a2a12"}, {"id": "pom", "n": "عصير رمان", "p": 4, "b": 16, "c": "a81f3a"},
]
const HEAL := 30

var game: Variant = null
# شكل ثاني للتجربة بشاشة الشخصية
var over: Dictionary = {}


func look() -> Dictionary:
	var l: Dictionary = People.look(game.gender, game.skin, game.wear, game.face) if over.is_empty() else over.duplicate()
	l["pack"] = game.kit.has and game.mode == "play"
	return l


func _thanks(t: String) -> void:
	if game.shops.cur.has("seller"):
		game.shops.tell(game.shops.cur["seller"], [t], "wave")


# ============ المطعم ============

func open_food() -> void:
	var it: Array = []
	for q in FOOD:
		it.append({"k": q["id"], "n": q["n"], "p": q["p"], "info": "   دم +%d" % q["b"], "max": 5})
	game.cart.open({
		"title": "مطعم بغداد", "focus": {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.25, "look": 1.1, "face": 0.0}, "act": "تنفيذ وأكل",
		"note": func() -> String:
			return "دمك %d%%" % roundi(game.life.blood),
		"cats": [{"id": "f", "n": "الأكل", "kind": "qty", "items": it}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			var h: float = 0.0
			var col: Array = []
			for f in FOOD:
				var n: int = int(q.get(f["id"], 0))
				h += f["b"] * n
				if n > 0:
					col.append(f["c"])
					game.tasks.did("eat", n)
			game.cart.finish()
			_thanks("بالعافية! <تفضل اكعد/تفضلي اكعدي>، الأكل <يوصلك/يوصلج>")
			game.dine(h, col),
	})


# غرض ينشترى ويروح للجنطة. الي ما يصير إله مكان ترجع فلوسه
func pack(q: Dictionary) -> void:
	var back: int = 0
	var got: int = 0
	for k in q:
		var n: int = int(q[k])
		if n <= 0:
			continue
		var ok: int = game.kit.add(k, n)
		got += ok
		back += (n - ok) * int(game.Kit.item(k)["p"])
	if back > 0:
		game.cash += back
		game.toast("ماكو مكان! بدون جنطة تشيل ماي وغرض واحد. رجعت %s" % game.money(back) if not game.kit.has else "الجنطة مليانة، رجعت %s" % game.money(back))
	elif got > 0:
		game.toast("الأغراض صارت بجنطتك" if game.kit.has else "صار بجيبك")


func items(at: String) -> Array:
	var it: Array = []
	for q in game.Kit.ITEMS:
		if q["at"] == at:
			it.append({"k": q["id"], "n": q["n"], "p": q["p"], "max": game.kit.room(q["id"]), "info": "%s   عندك %d" % ["   دم +%d" % q["b"] if q["b"] > 0 else "", game.kit.have(q["id"])]})
	return it


# ============ السوبرماركت ============

func open_market() -> void:
	game.cart.open({
		"title": game.shops.cur["p"]["n"], "focus": {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.25, "look": 1.1, "face": 0.0 if game.me_z < float(game.shops.cur["z0"]) + 9.0 else -PI / 2.0},
		"note": func() -> String:
			return "بجنطتك %d من %d" % [game.kit.count(), game.kit.BIG] if game.kit.has else "بدون جنطة تشيل ماي وغرض واحد. الجنطة من محل الملابس بـ50 ألف.",
		"cats": [{"id": "m", "n": "البضاعة", "kind": "qty", "items": items("market")}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			pack(q)
			_thanks("بالعافية <عليك/عليج>!")
			game.cart.finish(),
	})


# ============ العيادة ============

func open_clinic() -> void:
	var it: Array = [{"k": "heal", "n": "علاج كامل", "p": HEAL, "max": 1 if game.life.blood < 99.5 else 0, "info": "   الدم 100%"}]
	it.append_array(items("clinic"))
	game.cart.open({
		"title": "عيادة طالب الممرض", "focus": {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.25, "look": 1.1, "face": 0.0},
		"note": func() -> String:
			return "دمك %d%%" % roundi(game.life.blood),
		"cats": [{"id": "c", "n": "العلاج", "kind": "qty", "items": it}],
		"buy": func(_s: Dictionary, q: Dictionary) -> void:
			if int(q.get("heal", 0)) > 0:
				game.life.heal(100.0)
				game.sounds.hit("level")
				game.toast("تعالجت، الدم 100%")
			q.erase("heal")
			pack(q)
			_thanks("سلامتك {n}، <دير/ديري> بالك على <حالك/حالج>")
			game.cart.finish(),
	})
