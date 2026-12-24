extends RefCounted
# الجنطة وأغراضها: أكل وشرب، لفافات، عدة تصليح، ودبات البانزين بالصندوق

const BIG := 20
const PRICE := 50
const CANS := 3
const CAN_K := 0.15
# b دم يرجع، p السعر، ic الأيقونة، where المحل
const ITEMS := [
	{"id": "water", "n": "قنينة ماء", "p": 1, "b": 6, "ic": "water", "at": "market"},
	{"id": "cola", "n": "مشروب غازي", "p": 1, "b": 5, "ic": "cola", "at": "market"},
	{"id": "laban", "n": "لبن", "p": 2, "b": 9, "ic": "cola", "at": "market"},
	{"id": "chips", "n": "چبس", "p": 1, "b": 4, "ic": "snack", "at": "market"},
	{"id": "samoon", "n": "صمون وجبن", "p": 2, "b": 10, "ic": "snack", "at": "market"},
	{"id": "dates", "n": "تمر", "p": 5, "b": 14, "ic": "snack", "at": "market"},
	{"id": "band", "n": "لفافة", "p": 15, "b": 40, "ic": "band", "at": "clinic"},
	{"id": "tools", "n": "عدة تصليح", "p": 60, "b": 0, "ic": "wrench", "at": "fix"},
]

var game: Variant = null


# القسم داخل الجنطة
static func group(id: String) -> String:
	return "heal" if id == "band" else ("car" if id == "tools" or id == "can" else "eat")


func near_car() -> bool:
	return game.in_car or (not game.garage.is_empty() and game.pos2().distance_to(Vector2(game.car_x, game.car_z)) < 7.0)


# استخدام أي غرض، والدبة من ضمنها
func put(id: String) -> void:
	if id == "can":
		pour()
	else:
		use(id)


var has: bool = false
var cans: int = 0


static func item(id: String) -> Dictionary:
	for q in ITEMS:
		if q["id"] == id:
			return q
	return {}


func have(id: String) -> int:
	return int(game.bag.get(id, 0))


func count() -> int:
	var n: int = 0
	for q in ITEMS:
		n += have(q["id"])
	return n


# شكد بعد يشيل من هذا الغرض. بدون جنطة: ماي وحدة وغرض واحد
func room(id: String) -> int:
	if has:
		return maxi(0, BIG - count())
	if id == "water":
		return maxi(0, 1 - have("water"))
	return maxi(0, 1 - (count() - have("water")))


func add(id: String, n: int = 1) -> int:
	var k: int = mini(n, room(id))
	if k > 0:
		game.bag[id] = have(id) + k
	return k


func take(id: String) -> void:
	game.bag[id] = maxi(0, have(id) - 1)
	if game.bag[id] == 0:
		game.bag.erase(id)


func get_bag() -> void:
	has = true
	game._make_me()
	game._save()


func use(id: String) -> void:
	if have(id) <= 0:
		return
	var q: Dictionary = item(id)
	if id == "tools":
		var c: Dictionary = game.my_car()
		if not near_car():
			game.toast("قرّب من سيارتك حتى تصلحها")
			return
		if float(c["b"]) > 0.95 and float(c["e"]) > 0.95:
			game.toast("سيارتك ما تحتاج تصليح")
			return
		take(id)
		c["b"] = minf(1.0, float(c["b"]) + 0.3)
		c["e"] = minf(1.0, float(c["e"]) + 0.2)
		game.sounds.hit("weld")
		game.toast("تصلحت السيارة: البدي %d%%، المحرك %d%%" % [roundi(c["b"] * 100.0), roundi(c["e"] * 100.0)])
		return
	if game.life.blood >= 99.5:
		game.toast("دمك مليان")
		return
	take(id)
	game.life.heal(float(q["b"]))
	game.sounds.hit("eat")
	game.tasks.did("eat")
	game.toast("%s، الدم صار %d%%" % [q["n"], roundi(game.life.blood)])


# ============ دبات البانزين ============

func can_button() -> bool:
	return cans > 0 and game.in_car and float(game.my_car()["f"]) <= 0.0


func pour() -> void:
	if cans <= 0:
		return
	var c: Dictionary = game.my_car()
	if c["k"] == "bike":
		game.toast("البايسكل ما يحتاج بانزين")
		return
	if not near_car():
		game.toast("قرّب من سيارتك حتى تعبّيها")
		return
	if float(c["f"]) > 1.0 - CAN_K:
		game.toast("الخزان بعده مليان")
		return
	cans -= 1
	c["f"] = float(c["f"]) + CAN_K
	game.sounds.hit("click")
	game.toast("تعبّى البانزين، يزيدك تقريباً %d كم. بقى عندك %d دبة" % [roundi(CAN_K * (90.0 if game.Cars.TWO.has(c["k"]) else 75.0)), cans])


func save() -> Dictionary:
	return {"has": has, "cans": cans}


func load_from(d: Dictionary) -> void:
	has = bool(d.get("has", false))
	cans = clampi(int(d.get("cans", 0)), 0, CANS)
	var b: Dictionary = {}
	for q in ITEMS:
		var n: int = clampi(int(game.bag.get(q["id"], 0)), 0, BIG)
		if n > 0:
			b[q["id"]] = n
	game.bag = b
