extends Node
# بين لاعبين: تحويل فلوس، بيع سيارات بمعارض الحبيبية، وسباق برهان

const Cars = preload("res://cars.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
const ME := {"t": "me", "d": 3.8, "h": 1.6, "yaw": 0.3, "look": 1.05}
const NEAR := 10.0

var game: Variant = null
# التحويل: كل مرة [الوقت، المبلغ]
const CAP := 500
const WINDOW := 3600.0
var sent: Array = []
var to: int = 0
var price: int = 0
# سيارتي المعروضة: {price}
var mine: Dictionary = {}
var ask_p: int = 0
# المعروض عند الباقين: رقم اللاعب -> {car, price}
var shop: Dictionary = {}
var view: int = 0
var offer: int = 0
var said: String = ""
# عرض وصلني على سيارتي
var bid: Dictionary = {}
# عرضي على سيارة، وفلوسه محجوزة
var wait_in: Dictionary = {}
var no: int = 0
var tell_t: float = 0.0
# السباق
var race: Dictionary = {}
var ask: Dictionary = {}
var r_to: String = ""
var bet: int = 0


func _near(car: bool = false) -> Array:
	var out: Array = []
	for id in game.net.players:
		var q: Dictionary = game.net.players[id]
		if q["s"].size() >= 20 and game.net.where(id).distance_to(game.pos2()) < (30.0 if car else NEAR):
			if not car or q["s"][3] > 0.5:
				out.append(id)
	return out


func name_of(id: int) -> String:
	return game.net.players[id]["n"] if game.net.players.has(id) else "صاحبك"


func _none(box: VBoxContainer, t: String) -> void:
	var l: Label = game._label(box, t, 25, TXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _friends(pg: Node, l: Array, again: Callable) -> void:
	if not l.has(to):
		to = l[0]
	game._label(pg, "ويه منو؟", 21, SUB).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var g: GridContainer = game._grid(pg, 3)
	for id in l:
		var n: int = id
		game._button(g, name_of(id), GOLD if to == id else Color.WHITE, func() -> void:
			to = n
			again.call())


# ناقص وزائد بمبالغ كبيرة
func _amount(pg: Node, t: String, v: int, steps: Array, cb: Callable) -> void:
	var r: HBoxContainer = game._hbox(pg)
	var l: Label = game._label(r, t, 23, TXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game._label(r, "بدون رهان" if v == 0 else game.money(v), 28, GOLD)
	var r2: HBoxContainer = game._hbox(pg)
	for s in steps:
		var d: int = s
		var b: Button = game._button(r2, ("+" if d > 0 else "-") + game.money(absi(d)).replace(" مليون", "م").replace(" ألف", "ا"), TEAL if d > 0 else Color("245563"), func() -> void:
			cb.call(maxi(0, v + d)))
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size.y = 52


# ============ تحويل فلوس للي يمّي ============

# الي بقى من سقف التحويل: نحسب بالوقت الحقيقي، ساعة = 10 ساعات باللعبة
func left() -> int:
	var now: float = Time.get_unix_time_from_system()
	sent = sent.filter(func(q: Array) -> bool: return now - float(q[0]) < WINDOW and float(q[0]) <= now + 5.0)
	var n: int = CAP
	for q in sent:
		n -= int(q[1])
	return maxi(0, n)


func open_people() -> void:
	var box: VBoxContainer = game._open("أصحابي القريبين", true, game.close_now, ME)
	var pg: VBoxContainer = game._scroll(box)
	var l: Array = _near()
	if l.is_empty():
		_none(pg, "ماكو لاعب يمّك. قرّب من صاحبك لحد 10 متر وافتحها مرة ثانية.")
		return
	for id in l:
		var n: int = id
		var b: Button = game._button(pg, "%s   المستوى %d" % [name_of(id), int(game.net.players[id].get("lvl", 1))], Color.WHITE, func() -> void:
			to = n
			price = mini(100, mini(left(), game.cash))
			open_send())
		b.name = "friend"
		b.custom_minimum_size.y = 66


func open_send() -> void:
	if not game.net.players.has(to):
		open_people()
		return
	var box: VBoxContainer = game._open("تحويل إلى %s" % name_of(to), true, open_people, ME)
	var pg: VBoxContainer = game._scroll(box)
	var top: int = mini(left(), game.cash)
	price = clampi(price, 0, top)
	var a: Label = game._label(pg, game.money(price), 46, GOLD)
	var s := HSlider.new()
	s.max_value = maxi(top, 1)
	s.step = 5
	s.value = price
	s.custom_minimum_size = Vector2(0, 56)
	s.editable = top > 0
	game.options.dress(s)
	pg.add_child(s)
	var r: HBoxContainer = game._hbox(pg)
	for q in [50, 100, 250, 500]:
		var k: int = q
		var b: Button = game._button(r, str(q), Color("245563"), func() -> void:
			s.value = mini(k, top))
		b.disabled = k > top
	game._label(pg, "رصيدك %s" % game.money(game.cash), 21, SUB)
	_none(pg, "تگدر تحوّل بعد %s. السقف 500 ألف كل 10 ساعات باللعبة." % game.money(left()))
	var go: Button = game._button(box, "حوّل", RED, _send)
	go.name = "send"
	go.custom_minimum_size.y = 66
	go.disabled = price <= 0
	s.value_changed.connect(func(v: float) -> void:
		price = int(v)
		a.text = game.money(price)
		go.disabled = price <= 0)


func _send() -> void:
	price = clampi(price, 0, mini(left(), game.cash))
	if price <= 0:
		return
	if not _near().has(to):
		game.toast("صاحبك ابتعد، قرّب منه لحد 10 متر")
		return
	game.cash -= price
	sent.append([Time.get_unix_time_from_system(), price])
	_got_cash.rpc_id(to, price)
	game.sounds.hit("cash")
	game.note("حوّلت %s إلى %s" % [game.money(price), name_of(to)])
	game.close_now()
	game._save()


@rpc("any_peer", "call_remote", "reliable")
func _got_cash(k: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	k = clampi(k, 0, CAP)
	if k <= 0 or not game.net.players.has(id):
		return
	game.cash += k
	game.sounds.hit("cash")
	game.note("%s حوّلك %s" % [name_of(id), game.money(k)])
	game._save()


# ============ البيع بين اللاعبين: بمعارض الحبيبية بس ============

func _show() -> Dictionary:
	for p in game.city.places:
		if p["id"] == "show1":
			return p
	return game.city.places[0]


func at_show() -> bool:
	var p: Dictionary = _show()
	var q: Vector2 = game.pos2()
	return absf(q.x - float(p["x"])) < 66.0 and q.y > float(p["z"]) - 66.0 and q.y < float(p["rz"]) + 4.0


# زر المكان: اعرض سيارتي، أو مواصفات سيارة الي گدامي
func near() -> Dictionary:
	if game.in_car or not at_show() or game.net.players.is_empty():
		return {}
	var p: Vector2 = game.pos2()
	var f := Vector2(sin(game.me_h), cos(game.me_h))
	for id in shop:
		if not game.net.players.has(id):
			continue
		var d: Vector2 = game.net.where(id) - p
		if d.length() < 3.6 and (d.length() < 0.8 or f.dot(d.normalized()) > 0.5):
			return {"act": "deal_see", "id": id, "t": "مواصفات السيارة"}
	if not mine.is_empty():
		return {"act": "deal_off", "t": "ألغي العرض"}
	if p.distance_to(Vector2(game.car_x, game.car_z)) < 14.0 and not game.shops.inside:
		return {"act": "deal_on", "t": "اعرض سيارتي"}
	return {}


func act(a: String, id: int = 0) -> void:
	match a:
		"deal_on":
			ask_p = game.trade.value(game.my_car())
			open_sell()
		"deal_off":
			_stop_sell("شلت العرض")
		"deal_see":
			offer = int(shop[id]["price"]) if shop.has(id) else 0
			said = ""
			open_buy(id)


func open_sell() -> void:
	var c: Dictionary = game.my_car()
	var box: VBoxContainer = game._open("اعرض %s للبيع" % game.trade.title(c), true, game.close_now, {"t": "car", "d": 7.4, "h": 2.4, "yaw": 0.7, "look": 0.8})
	var pg: VBoxContainer = game._scroll(box)
	if game.garage.size() < 2:
		_none(pg, "عندك سيارة وحدة بس، ما تنباع حتى ما تبقى بلا سيارة.")
		return
	game.trade.specs(pg, c)
	game._label(pg, "قيمتها بالسوق %s" % game.money(game.trade.value(c)), 21, SUB)
	_amount(pg, "سعرك", ask_p, [-5000, -500, 500, 5000], func(v: int) -> void:
		ask_p = clampi(v, 100, 200000)
		open_sell())
	_none(pg, "ابقى واگف هنا. الي يريد يشتري يوگف گدامك ويشوف المواصفات ويتعامل وياك.")
	var b: Button = game._button(box, "اعرضها", RED, func() -> void:
		mine = {"price": ask_p, "t": 0.0}
		game.close_now()
		game.toast("سيارتك معروضة، ننتظر المشتري")
		_tell())
	b.name = "sell"
	b.custom_minimum_size.y = 66


func _tell(to_id: int = 0) -> void:
	var c: Dictionary = {} if mine.is_empty() else game.my_car()
	if to_id == 0:
		_shop.rpc(c, int(mine.get("price", 0)))
	else:
		_shop.rpc_id(to_id, c, int(mine.get("price", 0)))


func _stop_sell(t: String) -> void:
	if mine.is_empty():
		return
	mine = {}
	bid = {}
	_tell()
	if t != "":
		game.toast(t)


@rpc("any_peer", "call_remote", "reliable")
func _shop(c: Dictionary, k: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if c.is_empty():
		shop.erase(id)
		if view == id:
			view = 0
			game.close_now()
			game.toast("%s شال العرض" % name_of(id))
		return
	shop[id] = {"car": game.trade.fix(c), "price": clampi(k, 100, 200000)}


# المشتري: نفس التعامل ويه البايع بالمعرض
func open_buy(id: int) -> void:
	if not shop.has(id):
		return
	var c: Dictionary = shop[id]["car"]
	var ask_k: int = int(shop[id]["price"])
	var box: VBoxContainer = game._open("%s، صاحبها %s" % [game.trade.title(c), name_of(id)], true, func() -> void:
		view = 0
		game.close_now(), {"t": Vector3(game.net.where(id).x, 0.1, game.net.where(id).y), "d": 5.4, "h": 1.9, "yaw": 0.6, "look": 1.0})
	view = id
	var pg: VBoxContainer = game._scroll(box)
	game.trade.specs(pg, c)
	game._label(pg, "قيمتها بالسوق %s" % game.money(game.trade.value(c)), 21, SUB)
	var r: HBoxContainer = game._hbox(pg)
	game._label(r, "السعر المطلوب", 22, SUB).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game._label(r, game.money(ask_k), 32, GOLD)
	if said != "":
		_none(pg, "%s: %s" % [name_of(id), said])
	if not wait_in.is_empty():
		_none(pg, "عرضت %s، ننتظر جواب %s..." % [game.money(int(wait_in["price"])), name_of(id)])
		return
	offer = clampi(offer, 100, ask_k)
	_amount(pg, "عرضك", offer, [-1000, -100, 100, 1000], func(v: int) -> void:
		offer = clampi(v, 100, ask_k)
		open_buy(id))
	var full: bool = game.garage.size() >= 6
	if full:
		_none(pg, "كراجك مليان (6 سيارات)، بيع وحدة أول")
	elif offer > game.cash:
		_none(pg, "ناقصك %s" % game.money(offer - game.cash))
	var b: Button = game._button(box, "اعرض السعر على %s" % name_of(id), RED, func() -> void:
		_do_bid(id, offer))
	b.name = "bid"
	b.custom_minimum_size.y = 64
	b.disabled = full or offer > game.cash
	var b2: Button = game._button(box, "اشتري بالسعر المطلوب", Color.WHITE, func() -> void:
		_do_bid(id, ask_k))
	b2.disabled = full or ask_k > game.cash


func _do_bid(id: int, k: int) -> void:
	if not shop.has(id) or not wait_in.is_empty() or k > game.cash:
		return
	no += 1
	# نحجز الفلوس لحد ما يجاوب
	game.cash -= k
	wait_in = {"from": id, "no": no, "price": k, "t": 42.0}
	_bid.rpc_id(id, no, k)
	game.act_me("talk", "أنطيك %s" % game.money(k))
	open_buy(id)


# البايع: وصل عرض
@rpc("any_peer", "call_remote", "reliable")
func _bid(n: int, k: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if mine.is_empty() or not bid.is_empty() or not game.net.players.has(id) or game.in_car:
		_answer.rpc_id(id, n, "no", 0)
		return
	bid = {"from": id, "no": n, "price": clampi(k, 0, 200000), "t": 38.0, "back": int(mine["price"])}
	open_bid()


func open_bid() -> void:
	if bid.is_empty():
		return
	var id: int = bid["from"]
	var box: VBoxContainer = game._open("%s يريد يشتري" % name_of(id), true, _no, ME)
	var pg: VBoxContainer = game._scroll(box)
	game._label(pg, game.trade.title(game.my_car()), 26, TXT)
	game._label(pg, "ينطيك %s" % game.money(bid["price"]), 38, GOLD)
	game._label(pg, "طلبت %s   قيمتها %s" % [game.money(int(mine["price"])), game.money(game.trade.value(game.my_car()))], 20, SUB)
	game._line(pg)
	_amount(pg, "سعر ثاني", int(bid["back"]), [-1000, -100, 100, 1000], func(v: int) -> void:
		bid["back"] = clampi(v, 100, 200000)
		open_bid())
	game._button(pg, "رد بهذا السعر", TEAL, func() -> void:
		var d: Dictionary = bid
		bid = {}
		mine["price"] = int(d["back"])
		_tell()
		_answer.rpc_id(d["from"], d["no"], "back", int(d["back"]))
		game.close_now()).name = "back"
	var r: HBoxContainer = game._hbox(box)
	game._button(r, "أرفض", Color("245563"), _no).custom_minimum_size.y = 66
	game._button(r, "موافق، بعت", RED, _yes).custom_minimum_size.y = 66


func _no() -> void:
	if not bid.is_empty() and game.net.players.has(bid["from"]):
		_answer.rpc_id(bid["from"], bid["no"], "no", 0)
	bid = {}
	game.close_now()


func _yes() -> void:
	if bid.is_empty() or mine.is_empty() or game.garage.size() < 2:
		return
	var d: Dictionary = bid
	bid = {}
	mine = {}
	if not game.net.players.has(d["from"]):
		game.close_now()
		game.toast("المشتري طلع من المدينة")
		_tell()
		return
	var c: Dictionary = game.my_car()
	var at: Array = [game.car_x, game.car_z, game.car_h]
	var nm: String = game.trade.title(c)
	game.garage.remove_at(game.cur)
	game.cash += int(d["price"])
	# سيارتي الثانية تصير وياي: من مكانها بالشارع، أو من كراج حويدر
	game.cur = 0
	var w: Vector2 = game.park._where_of(game.garage[0])
	var h: float = float(game.garage[0]["at"][2]) if game.garage[0].has("at") else 0.0
	game.garage[0].erase("at")
	game.park.reset()
	game.take_car(0, w, h)
	_sold.rpc_id(d["from"], d["no"], c, at)
	_tell()
	game.close_now()
	game.sounds.hit("cash")
	game.add_xp(30.0)
	game.tasks.did("deal")
	game.note("بعت %s إلى %s بـ%s" % [nm, name_of(d["from"]), game.money(int(d["price"]))])
	game.scene.deal(false, nm, int(d["price"]), game.net.players[d["from"]]["me"].look.duplicate(), name_of(d["from"]))
	game._save()


# جواب البايع: رفض أو سعر ثاني
@rpc("any_peer", "call_remote", "reliable")
func _answer(n: int, k: String, p: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if wait_in.is_empty() or wait_in["from"] != id or wait_in["no"] != n:
		return
	game.cash += int(wait_in["price"])
	wait_in = {}
	said = "لا والله، بهذا السعر ما أبيع" if k == "no" else "خليها %s وعلى بركة الله" % game.money(clampi(p, 100, 200000))
	if view == id and shop.has(id):
		open_buy(id)
	else:
		game.toast("%s: %s" % [name_of(id), said])


# تمّت: السيارة صارت ملكي، بمكانها
@rpc("any_peer", "call_remote", "reliable")
func _sold(n: int, c: Dictionary, at: Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if wait_in.is_empty() or wait_in["from"] != id or wait_in["no"] != n:
		return
	var k: int = int(wait_in["price"])
	wait_in = {}
	shop.erase(id)
	view = 0
	c = game.trade.fix(c)
	c.erase("at")
	c["paid"] = k
	game.close_now()
	game.garage.append(c)
	game.park.leave()
	var p := Vector2(game.pos2())
	if at.size() >= 3 and is_finite(float(at[0])) and is_finite(float(at[1])) and is_finite(float(at[2])):
		var q := Vector2(float(at[0]), float(at[1]))
		if q.distance_to(p) < 60.0:
			game.take_car(game.garage.size() - 1, q, float(at[2]))
	if game.cur != game.garage.size() - 1:
		game.take_car(game.garage.size() - 1, p + Vector2(3.0, 0.0))
	game.add_xp(35.0)
	game.tasks.did("deal")
	game.sounds.hit("cash")
	var nm: String = game.trade.title(c)
	game.note("صارت %s ملكك بـ%s" % [nm, game.money(k)])
	game.scene.deal(true, nm, k, game.net.players[id]["me"].look.duplicate() if game.net.players.has(id) else {}, name_of(id))
	game._save()


func _refund(d: Dictionary) -> void:
	game.cash += int(d["price"])
	game.toast("ما وصل جواب، وفلوسك رجعت")


# ============ السباق ============

func _places() -> Array:
	var l: Array = []
	for p in game.city.places:
		var d: float = game.pos2().distance_to(Vector2(p["x"], p["rz"]))
		if d > 450.0:
			l.append([d, p])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return l


func open_race() -> void:
	var box: VBoxContainer = game._open("سباق", true, game.close_now, {"t": "car", "d": 7.4, "h": 2.4, "yaw": 0.7, "look": 0.8})
	var pg: VBoxContainer = game._scroll(box)
	if not race.is_empty():
		_none(pg, "أنت بسباق هسه ويه %s" % race["n"])
		game._button(box, "انسحب من السباق", RED, func() -> void:
			_quit_race()
			game.close_now())
		return
	if not game.in_car:
		_none(pg, "اصعد سيارتك أول، وصاحبك هم.")
		return
	var l: Array = _near(true)
	if l.is_empty():
		_none(pg, "ماكو صاحب بسيارته يمك. لازم اثنينكم بالسيارات وقريبين لحد 30 متر.")
		return
	_friends(pg, l, open_race)
	game._line(pg)
	game._label(pg, "لوين؟", 21, SUB).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var ps: Array = _places()
	var ids: Array = ps.map(func(q: Array) -> String: return q[1]["id"])
	if not ids.has(r_to):
		r_to = ids[0]
	var g: GridContainer = game._grid(pg, 2)
	for q in ps:
		var id: String = q[1]["id"]
		var b: Button = game._button(g, "%s  %.1f كم" % [q[1]["n"], q[0] / 1000.0], GOLD if r_to == id else Color.WHITE, func() -> void:
			r_to = id
			open_race())
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size.y = 50
	_amount(pg, "الرهان من كل واحد", bet, [-1000, -100, 100, 1000], func(v: int) -> void:
		bet = mini(v, game.cash)
		open_race())
	game._button(box, "تحدّى %s" % name_of(to), RED, func() -> void:
		bet = mini(bet, game.cash)
		_race_ask.rpc_id(to, r_to, bet)
		ask = {"to": to, "id": r_to, "bet": bet, "t": 25.0}
		game.close_now()
		game.toast("دزينا التحدي إلى %s" % name_of(to))).custom_minimum_size.y = 66


func _spot(id: String) -> Vector2:
	for p in game.city.places:
		if p["id"] == id:
			return Vector2(p["x"], float(p["rz"]) - 4.4)
	return Vector2.INF


func _pn(id: String) -> String:
	for p in game.city.places:
		if p["id"] == id:
			return p["n"]
	return ""


@rpc("any_peer", "call_remote", "reliable")
func _race_ask(place: String, b: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not game.net.players.has(id) or _spot(place) == Vector2.INF:
		return
	b = clampi(b, 0, 1000000)
	if not race.is_empty() or not game.in_car or game.dialog != null or game.cash < b:
		_race_no.rpc_id(id, "رصيده ما يكفي" if game.cash < b else "مشغول هسه")
		return
	var box: VBoxContainer = game._open("تحدي سباق", true, func() -> void:
		_race_no.rpc_id(id, "ما قبل التحدي")
		game.close_now(), {"t": "car", "d": 7.4, "h": 2.4, "yaw": 0.7, "look": 0.8})
	game._label(box, "%s يتحداك!" % name_of(id), 34, GOLD)
	game._label(box, "إلى %s" % _pn(place), 27, TXT)
	game._label(box, "الرهان %s من كل واحد" % game.money(b) if b > 0 else "بدون رهان", 25, SUB)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	var r: HBoxContainer = game._hbox(box)
	game._button(r, "لا", Color("245563"), func() -> void:
		_race_no.rpc_id(id, "ما قبل التحدي")
		game.close_now()).custom_minimum_size.y = 70
	game._button(r, "قبلت التحدي", RED, func() -> void:
		game.close_now()
		_race_yes.rpc_id(id, place, b)
		_begin(id, place, b)).custom_minimum_size.y = 70


@rpc("any_peer", "call_remote", "reliable")
func _race_no(why: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if ask.get("to", 0) == id:
		ask = {}
		game.toast("%s: %s" % [name_of(id), why.substr(0, 40)])


@rpc("any_peer", "call_remote", "reliable")
func _race_yes(place: String, b: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if ask.get("to", 0) != id or ask["id"] != place or ask["bet"] != b:
		_race_quit.rpc_id(id)
		return
	ask = {}
	game.close_now()
	_begin(id, place, b)


func _begin(id: int, place: String, b: int) -> void:
	if game.jobs.active():
		game.jobs.stop()
	game.cash -= mini(b, game.cash)
	race = {"to": id, "n": name_of(id), "id": place, "bet": b, "at": _spot(place), "t": -4.0, "me": 0.0, "his": 0.0, "end": 0.0}
	game.v = 0.0
	game._go_place(place)
	game.jobs._set_ring(race["at"], false)
	game.profile.queue_redraw()


# السيارتين ثابتين لحد ما يخلص العد
func held() -> bool:
	return not race.is_empty() and float(race["t"]) < 0.0


func text() -> String:
	if race.is_empty():
		return ""
	if race["t"] < 0.0:
		return "السباق يبدي بعد %d" % ceili(-race["t"])
	var his: float = 0.0
	if game.net.players.has(race["to"]):
		his = game.net.car_at(race["to"]).distance_to(race["at"])
	return "سباق إلى %s   أنت %s   %s %s" % [_pn(race["id"]), game._dist_text(game.pos2().distance_to(race["at"])), race["n"], game._dist_text(his)]


func _quit_race() -> void:
	if race.is_empty():
		return
	if game.net.players.has(race["to"]):
		_race_quit.rpc_id(race["to"])
	_over("انسحبت من السباق", 0)


@rpc("any_peer", "call_remote", "reliable")
func _race_quit() -> void:
	if race.get("to", 0) == multiplayer.get_remote_sender_id():
		_over("%s انسحب، أنت الفائز!" % race["n"], int(race["bet"]) * 2)


@rpc("any_peer", "call_remote", "reliable")
func _race_fin(sec: float) -> void:
	if race.get("to", 0) == multiplayer.get_remote_sender_id() and is_finite(sec):
		race["his"] = maxf(1.0, sec)
		race["end"] = 1.6 if race["me"] > 0.0 else 0.0
		if race["me"] <= 0.0:
			_over("%s وصل قبلك. حظ أوفر!" % race["n"], 0)


func _over(t: String, win: int) -> void:
	race = {}
	game.jobs._set_ring(Vector2.INF, true)
	game.nav.clear()
	if win > 0:
		game.cash += win
		game.sounds.hit("level")
		t += " ربحت %s" % game.money(win)
	game.note(t)
	game.profile.queue_redraw()
	game._save()


func _process(dt: float) -> void:
	if game == null or not game.ready_ok or game.mode != "play":
		return
	if not mine.is_empty():
		# ركب سيارته أو طلع من المعارض: العرض ينشال
		if game.in_car or not at_show():
			_stop_sell("طلعت من المعارض، والعرض انشال")
		else:
			tell_t -= dt
			if tell_t <= 0.0:
				tell_t = 3.0
				_tell()
	if not bid.is_empty():
		bid["t"] -= dt
		if bid["t"] <= 0.0 or not game.net.players.has(bid["from"]):
			_no()
	for id in shop.keys():
		if not game.net.players.has(id):
			shop.erase(id)
	if not wait_in.is_empty():
		wait_in["t"] -= dt
		if wait_in["t"] <= 0.0:
			_refund(wait_in)
			wait_in = {}
	if not ask.is_empty():
		ask["t"] -= dt
		if ask["t"] <= 0.0:
			ask = {}
	if race.is_empty():
		return
	if not game.net.players.has(race["to"]):
		_over("%s طلع من المدينة، أنت الفائز!" % race["n"], int(race["bet"]) * 2)
		return
	var was: float = race["t"]
	race["t"] = was + dt
	if was < 0.0:
		game.v = 0.0
		if ceili(-was) != ceili(-race["t"]):
			game.sounds.hit("click" if race["t"] < 0.0 else "horn")
			game.big("%d" % ceili(-race["t"]) if race["t"] < 0.0 else "انطلق!")
		return
	if race["me"] <= 0.0 and game.in_car and game.pos2().distance_to(race["at"]) < 7.0:
		race["me"] = race["t"]
		_race_fin.rpc_id(race["to"], race["t"])
		race["end"] = 1.6
	if race["end"] > 0.0:
		race["end"] -= dt
		if race["end"] <= 0.0:
			var win: bool = race["his"] <= 0.0 or race["me"] < race["his"] or (race["me"] == race["his"] and multiplayer.get_unique_id() < int(race["to"]))
			if win:
				_over("وصلت الأول! فزت على %s." % race["n"], int(race["bet"]) * 2)
			else:
				_over("%s وصل قبلك بلحظة" % race["n"], 0)
	elif race["t"] > 420.0:
		_over("انتهى وقت السباق، والرهان رجع", int(race["bet"]))


func reset() -> void:
	mine = {}
	bid = {}
	shop = {}
	view = 0
	if not wait_in.is_empty():
		_refund(wait_in)
	wait_in = {}
	ask = {}
	if not race.is_empty():
		_quit_race()


func save() -> Dictionary:
	left()
	# عرض معلّق وقت الحفظ: فلوسه إلي
	return {"sent": sent, "hold": int(wait_in.get("price", 0))}


func load_from(d: Dictionary) -> void:
	sent = []
	if d.get("sent") is Array:
		for q in d["sent"]:
			if q is Array and q.size() == 2:
				sent.append([float(q[0]), int(q[1])])
	game.cash += clampi(int(d.get("hold", 0)), 0, 200000)
