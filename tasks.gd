extends RefCounted
# ثلاث مهمات كل يوم (يوم حقيقي)، ولكل وحدة هدية تنستلم من أيقونة المهمات

const ALL := [
	{"k": "km", "n": "سوق %d كيلومتر", "need": 5, "gift": 200},
	{"k": "taxi", "n": "وصّل %d ركاب بالتكسي", "need": 2, "gift": 250},
	{"k": "food", "n": "وصّل %d طلبات", "need": 2, "gift": 250},
	{"k": "eat", "n": "كُل أو اشرب %d مرات", "need": 3, "gift": 120},
	{"k": "wash", "n": "اغسل سيارتك", "need": 1, "gift": 200},
	{"k": "hello", "n": "سلّم على %d ناس", "need": 5, "gift": 120},
	{"k": "dance", "n": "سوي %d رقصات", "need": 2, "gift": 100},
	{"k": "place", "n": "زور %d محلات", "need": 4, "gift": 180},
	{"k": "fuel", "n": "عبّي بانزين من المحطة", "need": 1, "gift": 150},
	{"k": "fix", "n": "صلّح سيارتك عند الفيتر", "need": 1, "gift": 250},
	{"k": "cab", "n": "اركب تكسي أو اعبر بالبلم", "need": 1, "gift": 150},
	{"k": "deal", "n": "اشتري أو بيع سيارة", "need": 1, "gift": 350},
]

var game: Variant = null
var day: String = ""
# {i رقم المهمة، c العدد، got استلمها}
var l: Array = []
var seen: Array = []


func today() -> String:
	return Time.get_date_string_from_system()


func check_day() -> void:
	if day == today() and l.size() == 3:
		return
	day = today()
	l = []
	seen = []
	var ids: Array = range(ALL.size())
	var r := RandomNumberGenerator.new()
	r.seed = hash(day + str(game.pid))
	while l.size() < 3:
		var i: int = ids[r.randi() % ids.size()]
		ids.erase(i)
		l.append({"i": i, "c": 0.0, "got": false})


func title(q: Dictionary) -> String:
	var a: Dictionary = ALL[q["i"]]
	return a["n"] % a["need"] if str(a["n"]).contains("%d") else a["n"]


func full(q: Dictionary) -> bool:
	return float(q["c"]) >= float(ALL[q["i"]]["need"]) - 0.001


# شكد مهمة خلصت وهديتها بعدها ما مستلمة
func ready() -> int:
	var n: int = 0
	for q in l:
		n += int(full(q) and not q["got"])
	return n


func did(k: String, n: float = 1.0, what: String = "") -> void:
	if game.mode != "play":
		return
	check_day()
	if what != "":
		if seen.has(k + what):
			return
		seen.append(k + what)
	for q in l:
		if ALL[q["i"]]["k"] != k or full(q):
			continue
		q["c"] = float(q["c"]) + n
		if full(q):
			game.sounds.hit("level")
			game.note("خلصت المهمة: %s. استلم هديتك" % title(q), "tasks")


func claim(q: Dictionary) -> void:
	if not full(q) or q["got"]:
		return
	q["got"] = true
	var g: int = int(ALL[q["i"]]["gift"])
	game.cash += g
	game.add_xp(20.0, true)
	game.sounds.hit("cash")
	game.toast("استلمت %s" % game.money(g))
	game._save()


func save() -> Dictionary:
	return {"day": day, "l": l, "seen": seen}


func load_from(d: Dictionary) -> void:
	day = str(d.get("day", ""))
	seen = d.get("seen", []) if d.get("seen") is Array else []
	l = []
	for q in d.get("l", []):
		if q is Dictionary:
			l.append({"i": clampi(int(q.get("i", 0)), 0, ALL.size() - 1), "c": float(q.get("c", 0)), "got": bool(q.get("got", false))})
	check_day()
