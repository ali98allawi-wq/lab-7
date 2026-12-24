extends Node
# فندق باب الشرجي: حجز الغرف بالليلة، والصعود للغرفة والنزول منها، والنوم.
# الحجوزات عند صاحب العالم حتى ما ياخذ اثنين نفس الغرفة، والكل عنده نسخة منها

const City = preload("res://city.gd")
const Buf = preload("res://meshbuf.gd")
const M3d = preload("res://m3d.gd")
const KINDS := [
	{"n": "غرفة عادية", "p": 75, "list": [101, 102, 103, 104, 105, 106], "t": "سرير مزدوج وتلفزيون وشباك على الشارع"},
	{"n": "جناح ملكي", "p": 350, "list": [201, 202], "t": "بالطابق الأعلى، إطلالة على المدينة وأثاث فخم"},
]
# برّه المدينة والبحر حتى ما يطلع شي منها بالغرفة
const FAR := 9000.0
const NOON := 12.0

var game: Variant = null
# رقم الغرفة -> {p: صاحبها، n: اسمه، u: لحد أي ساعة}
var rooms: Dictionary = {}
var up: int = 0
var node: Node3D
var near: Dictionary = {}
var pick: int = 0
var nights: int = 1
var sure: bool = false
var stand_t: float = 0.0
var off_ring: bool = true
var tick: float = 0.0
var warned: float = -1.0
var fade: ColorRect
var fade_lbl: Label
var busy: bool = false
var sleeping: bool = false
var naps: Dictionary = {}
# طلب مرسل لصاحب العالم وننتظر جوابه
var ask: Dictionary = {}
var ask_no: int = 0
var said: String = ""
var walls: Dictionary = {}
var sky_m: StandardMaterial3D
var lights: MeshInstance3D


# ============ الوقت والحجز ============

func now() -> float:
	return float(game.days) * 24.0 + float(game.hour)


static func kind_of(no: int) -> int:
	return 1 if no > 200 else 0


# رقم غرفة هذا اللاعب إذا حجزه بعده شغال
func room_of(id: String) -> int:
	for k in rooms:
		if rooms[k]["p"] == id and float(rooms[k]["u"]) > now():
			return int(k)
	return 0


func mine() -> int:
	return room_of(game.pid)


func left() -> float:
	var no: int = mine()
	return 0.0 if no == 0 else float(rooms[str(no)]["u"]) - now()


func free_rooms(kind: int) -> Array:
	var out: Array = []
	for no in KINDS[kind]["list"]:
		var r: Dictionary = rooms.get(str(no), {})
		if r.is_empty() or float(r["u"]) <= now():
			out.append(no)
	return out


# التسليم 12 الظهر. الي يحجز بآخر الليل ما ينطرد بعد شوية: لازم 8 ساعات على الأقل
func _until(from: float, n: int) -> float:
	var d: float = floorf(from / 24.0) * 24.0 + NOON
	while d < from + 8.0:
		d += 24.0
	return d + 24.0 * (n - 1)


# يحجز أو يمدد، ويرجع رقم الغرفة أو 0. يشتغل بس عند صاحب العالم
func _book(kind: int, n: int, id: String, nm: String) -> int:
	n = clampi(n, 1, 14)
	var no: int = room_of(id)
	if no > 0:
		if float(rooms[str(no)]["u"]) - now() + 24.0 * n > 24.0 * 31.0:
			return 0
		rooms[str(no)]["u"] = float(rooms[str(no)]["u"]) + 24.0 * n
		return no
	if kind < 0 or kind >= KINDS.size():
		return 0
	var l: Array = free_rooms(kind)
	if l.is_empty():
		return 0
	no = l[0]
	rooms[str(no)] = {"p": id, "n": nm, "u": _until(now(), n)}
	return no


func clean(d: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not (d is Dictionary):
		return out
	for k in d:
		var no: int = str(k).to_int()
		var r: Variant = d[k]
		if (KINDS[0]["list"].has(no) or KINDS[1]["list"].has(no)) and r is Dictionary and is_finite(float(r.get("u", 0.0))):
			out[str(no)] = {"p": str(r.get("p", "")).substr(0, 16), "n": str(r.get("n", "")).substr(0, 14), "u": float(r.get("u", 0.0))}
	return out


# ============ الشبكة ============

func ruler() -> bool:
	return game.net.state != "client"


func share() -> void:
	if game.net.state == "host" and not game.net.players.is_empty():
		_rooms.rpc(rooms)


@rpc("authority", "call_remote", "reliable")
func _rooms(d: Dictionary) -> void:
	rooms = clean(d)


@rpc("any_peer", "call_remote", "reliable")
func _ask(token: int, kind: int, n: int, id: String, nm: String) -> void:
	if not ruler():
		return
	var from: int = multiplayer.get_remote_sender_id()
	var no: int = _book(kind, n, id.substr(0, 16), nm.substr(0, 14))
	share()
	_answer.rpc_id(from, token, no)


@rpc("authority", "call_remote", "reliable")
func _answer(token: int, no: int) -> void:
	if ask.is_empty() or int(ask["id"]) != token:
		# وصل الجواب بعد ما بطلنا: نرجّع الي انحجز حتى ما تبقى غرفة بدون دفع
		if no > 0:
			_undo.rpc_id(1, no, game.pid, -1)
		return
	var a: Dictionary = ask
	ask = {}
	_done(no, a["cost"], a["n"], a["had"])


# n = -1 يعني نشيل الحجز كله، وإلا ننقص ليالي التمديد
@rpc("any_peer", "call_remote", "reliable")
func _undo(no: int, id: String, n: int) -> void:
	if not ruler() or not rooms.has(str(no)) or rooms[str(no)]["p"] != id:
		return
	if n > 0:
		rooms[str(no)]["u"] = float(rooms[str(no)]["u"]) - 24.0 * n
	else:
		rooms.erase(str(no))
	share()


# دخلنا عالم صاحبنا: قائمته هي الصح، وإذا عندنا حجز قديم نطلب يرجع إلنا
func joined(d: Variant, was: Dictionary, was_now: float) -> void:
	rooms = clean(d)
	if mine() == 0:
		for k in was:
			if was[k]["p"] == game.pid and float(was[k]["u"]) > was_now:
				_claim.rpc_id(1, int(k), minf(float(was[k]["u"]) - was_now, 24.0 * 31.0), game.pid, game.pname)
	restore()


@rpc("any_peer", "call_remote", "reliable")
func _claim(no: int, hours: float, id: String, nm: String) -> void:
	if not ruler() or not is_finite(hours) or hours <= 0.0 or room_of(id) > 0:
		return
	var l: Array = free_rooms(kind_of(no))
	if l.is_empty():
		return
	rooms[str(no if l.has(no) else l[0])] = {"p": id.substr(0, 16), "n": nm.substr(0, 14), "u": now() + minf(hours, 24.0 * 31.0)}
	share()


@rpc("any_peer", "call_remote", "reliable")
func _nap(on: bool) -> void:
	naps[multiplayer.get_remote_sender_id()] = on


@rpc("authority", "call_remote", "reliable")
func _morning(dn: int) -> void:
	game.days = maxi(0, dn)
	_wake_up()


# ============ لوحة الكاشير والتلفون ============

func open(phone: bool = false) -> void:
	said = ""
	sure = false
	nights = 1
	_panel(phone)


func _hours(h: float) -> String:
	var n: int = maxi(1, ceili(h))
	if n < 24:
		return "%d ساعة" % n
	return "%d يوم و %d ساعة" % [n / 24, n % 24] if n % 24 > 0 else "%d يوم" % (n / 24)


func _panel(phone: bool) -> void:
	var foc: Dictionary = {"t": "me", "d": 3.4, "h": 1.6, "yaw": 0.45, "look": 1.05}
	var side: VBoxContainer = game._open("فندق باب الشرجي" if not phone else "تلفون الاستقبال", true, _close, foc)
	var no: int = mine()
	var k: int = pick
	if no > 0:
		k = kind_of(no)
		game._label(side, "غرفتك %d" % no, 36, Color("ffc93c"))
		game._label(side, KINDS[k]["n"], 24, Color("f3f7f7"))
		game._label(side, "باقي على التسليم %s، والتسليم 12 الظهر" % _hours(left()), 22, Color("9fc3c7"))
		game._line(side)
		game._label(side, "تمديد الحجز", 24, Color("f3f7f7"))
	else:
		game._label(side, "اختار نوع الغرفة", 24, Color("f3f7f7"))
		var r: HBoxContainer = game._hbox(side)
		for i in KINDS.size():
			var q: int = i
			game._button(r, "%s\n%s لليلة" % [KINDS[i]["n"], game.money(KINDS[i]["p"])], Color("ffc93c") if i == pick else Color.WHITE, func() -> void:
				pick = q
				said = ""
				_panel(phone))
		game._label(side, KINDS[k]["t"], 20, Color("9fc3c7"))
		var fr: int = free_rooms(k).size()
		if fr > 0:
			game._label(side, "الفارغ منها %d من %d" % [fr, KINDS[k]["list"].size()], 22, Color("5fd39a"))
		else:
			var soon: float = 9999.0
			for n2 in KINDS[k]["list"]:
				soon = minf(soon, float(rooms[str(n2)]["u"]) - now())
			game._label(side, "كلها محجوزة، أول وحدة تفرغ بعد %s" % _hours(soon), 22, Color("ff9a7a"))
		game._line(side)
		game._label(side, "عدد الليالي", 24, Color("f3f7f7"))
	var r2: HBoxContainer = game._hbox(side)
	game._button(r2, "+", Color("0c8f92"), func() -> void:
		nights = mini(7, nights + 1)
		said = ""
		_panel(phone))
	game._button(r2, "%d" % nights, Color.WHITE, func() -> void: pass)
	game._button(r2, "-", Color.WHITE, func() -> void:
		nights = maxi(1, nights - 1)
		said = ""
		_panel(phone))
	var cost: int = int(KINDS[k]["p"]) * nights
	game._label(side, "المجموع " + game.money(cost), 32, Color("ffc93c"))
	game._label(side, "رصيدك " + game.money(game.cash), 20, Color("9fc3c7"))
	if said != "":
		game._label(side, said, 22, Color("ff9a7a"))
	var full: bool = no == 0 and free_rooms(k).is_empty()
	if not ask.is_empty():
		game._button(side, "الكاشير يشيك على الحجز...", Color("33505a"), func() -> void: pass)
	elif not full:
		game._button(side, "مدّد الحجز" if no > 0 else "احجز وادفع", Color("e8432e"), func() -> void:
			_pay(phone))
	if no > 0 and not phone:
		game._button(side, "متأكد؟ الفلوس ما ترجع" if sure else "سلّم الغرفة", Color.WHITE, func() -> void:
			if not sure:
				sure = true
				_panel(phone)
				return
			_checkout(no)
			game.close_now())


func _close() -> void:
	ask = {}
	game.close_now()


func _tell(l: Array, act: String = "talk") -> void:
	var cu: Dictionary = game.shops.cur
	if cu.has("seller") and cu["p"]["ty"] == "hotel":
		game.shops.tell(cu["seller"], l, act)


func _pay(phone: bool) -> void:
	var no: int = mine()
	var k: int = kind_of(no) if no > 0 else pick
	var cost: int = int(KINDS[k]["p"]) * nights
	if game.cash < cost:
		said = "رصيدك ما يكفي، ناقصك %s. ما انسحب منك شي." % game.money(cost - game.cash)
		_tell(["العفو {n}، رصيدك ما يكفي لهاي الغرفة", "ما يخالف {n}، <شوف/شوفي> غرفة أرخص أو <قلل/قللي> الليالي"])
		_panel(phone)
		return
	if ruler():
		_done(_book(k, nights, game.pid, game.pname), cost, nights, no > 0, phone)
		share()
		return
	ask_no += 1
	ask = {"id": ask_no, "cost": cost, "n": nights, "had": no > 0, "t": 5.0, "phone": phone}
	_ask.rpc_id(1, ask_no, k, nights, game.pid, game.pname)
	_panel(phone)


# وصل قرار الحجز: ندفع بس إذا نجح
func _done(no: int, cost: int, n: int, had: bool, phone: bool = false) -> void:
	if no == 0:
		said = "ما صار الحجز، ممكن أحد سبقك أو وصلت أقصى مدة. ما انسحب منك شي."
		_tell(["العفو {n}، هاي الغرفة انحجزت هسه"])
		if game.dialog != null:
			_panel(phone)
		return
	if not game.pay(cost):
		if ruler():
			_undo(no, game.pid, n if had else -1)
		else:
			_undo.rpc_id(1, no, game.pid, n if had else -1)
		return
	warned = -1.0
	game.sounds.hit("cash")
	game.add_xp(8.0)
	if had:
		_tell(["تمدد حجزك {n}، <تدلل/تدللين>"], "wave")
		game.toast("تمدد حجز غرفتك %d" % no)
	else:
		_tell(["أهلاً <بيك/بيج> {n}، غرفتك جاهزة. <اصعد/اصعدي> من يم المصعد"], "wave")
		game.toast("انحجزت غرفتك %d. الدائرة الصفرة يم المصعد تصعّدك إلها" % no)
	if game.dialog != null:
		game.close_now()
	game._save()


func _checkout(no: int) -> void:
	if ruler():
		rooms.erase(str(no))
		share()
	else:
		rooms.erase(str(no))
		_undo.rpc_id(1, no, game.pid, -1)
	_tell(["نورت الفندق {n}، <تعال/تعالي> مرة ثانية"], "wave")
	game.toast("سلّمت الغرفة %d" % no)
	game._save()


# ============ الصعود والنزول ============

func place() -> Dictionary:
	return game.city.places[game.city.place_no("hotel") - 1]


func origin(no: int) -> Vector2:
	return Vector2(FAR + (no % 100) * 60.0 + (600.0 if no > 200 else 0.0), 700.0)


# أماكن الدوائر بالغرفة: الباب والسرير والتلفون، والجناح أكبر
static func spots(no: int) -> Dictionary:
	if no > 200:
		return {"down": [5.2, 3.4], "bed": [0.25, 0.35], "phone": [2.1, -1.15], "in": [3.9, 2.9]}
	return {"down": [3.6, 3.1], "bed": [0.25, 0.35], "phone": [2.1, -1.15], "in": [2.4, 2.6]}


func in_room() -> bool:
	return up > 0


func _fade(t: String, mid: Callable) -> void:
	if busy:
		return
	busy = true
	if fade == null:
		fade = ColorRect.new()
		fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		fade.color = Color("061f26")
		fade.mouse_filter = Control.MOUSE_FILTER_STOP
		fade_lbl = Label.new()
		fade_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		fade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fade_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fade_lbl.add_theme_font_override("font", game.font)
		fade_lbl.add_theme_font_size_override("font_size", 40)
		fade_lbl.add_theme_color_override("font_color", Color("ffc93c"))
		fade.add_child(fade_lbl)
		game.ui.add_child(fade)
	fade.move_to_front()
	fade_lbl.text = t
	fade.visible = true
	fade.modulate.a = 0.0
	game.joy = Vector2.ZERO
	var tw: Tween = create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.35)
	tw.tween_callback(mid)
	tw.tween_interval(0.7)
	tw.tween_property(fade, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void:
		fade.visible = false
		busy = false)


func go_up() -> void:
	var no: int = mine()
	if no == 0 or busy or game.in_car:
		return
	game.sounds.hit("slide")
	_fade("المصعد... غرفة %d" % no, func() -> void:
		_enter(no)
		var o: Vector2 = origin(no)
		_put(o.x + spots(no)["in"][0], o.y + spots(no)["in"][1], -PI * 0.65))


func go_down(t: String = "المصعد... الاستقبال") -> void:
	if busy:
		return
	game.sounds.hit("slide")
	_fade(t, _to_lobby)


func _to_lobby() -> void:
	_leave()
	var p: Dictionary = place()
	_put(p["x"] + 14.0, p["in"].position.y + 6.4, 0.0)
	game.shops.chk = 0.0


func _put(x: float, z: float, h: float) -> void:
	game.me_x = x
	game.me_z = z
	game.me_h = h
	game.cam_h = h
	game.yaw = 0.0
	game.tick = 0.0
	off_ring = false
	stand_t = 0.0


func _enter(no: int) -> void:
	_leave()
	up = no
	game.shops.clear()
	node = Node3D.new()
	var o: Vector2 = origin(no)
	node.position = Vector3(o.x, 0.0, o.y)
	game.add_child(node)
	if no > 200:
		_suite()
	else:
		_plain(no)
	_solid(no)
	for k in ["down", "bed", "phone"]:
		_ring(spots(no)[k][0], spots(no)[k][1], 0.5 if k != "down" else 0.62)


func _leave() -> void:
	if sleeping:
		_awake()
	up = 0
	near = {}
	if is_instance_valid(node):
		node.queue_free()
	node = null


func reset() -> void:
	_leave()
	ask = {}
	naps = {}
	busy = false
	off_ring = true
	if fade != null:
		fade.visible = false


# بعد تحميل الحفظ: إذا جان نايم بالغرفة نرجعه إلها، وإذا خلص حجزه نوگفه بالاستقبال
func restore() -> void:
	if game.me_x < City.WX + 200.0:
		return
	var no: int = mine()
	if no > 0:
		if up != no:
			_enter(no)
			var o: Vector2 = origin(no)
			_put(o.x + spots(no)["in"][0], o.y + spots(no)["in"][1], -PI * 0.65)
	else:
		_to_lobby()


func _ring(x: float, z: float, r: float) -> void:
	var o := Buf.new()
	for i in 24:
		var a: float = TAU * i / 24.0
		var b: float = TAU * (i + 1) / 24.0
		o.quad(Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(b) * r, 0.0, cos(b) * r), Vector3(sin(b) * r * 0.82, 0.0, cos(b) * r * 0.82), Vector3(sin(a) * r * 0.82, 0.0, cos(a) * r * 0.82), Color.WHITE)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = Color("ffc93c")
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(am)
	mi.position = Vector3(x, 0.05, z)
	node.add_child(mi)


# جدران وأثاث الغرفة: تنضاف مرة وحدة لكل غرفة
func _solid(no: int) -> void:
	if walls.has(no):
		return
	walls[no] = true
	var o: Vector2 = origin(no)
	var i: int = floori(o.x / City.C)
	var j: int = floori(o.y / City.C)
	# سميكة حتى الكاميرا ما تعبر الحايط
	# حدود الغرفة: يسار، ورا، يمين، گدام
	var b: Array = [-3.0, -2.5, 6.0, 4.5] if no > 200 else [-3.6, -2.5, 4.4, 4.0]
	for w in [[b[0] - 7.0, b[1] - 7.0, b[2] + 7.0, b[1]], [b[0] - 7.0, b[3], b[2] + 7.0, b[3] + 7.0], [b[0] - 7.0, b[1] - 0.5, b[0], b[3] + 0.5], [b[2], b[1] - 0.5, b[2] + 7.0, b[3] + 0.5]]:
		game.city.add_col(i, j, o.x + w[0], o.y + w[1], o.x + w[2], o.y + w[3])
	var f: Array = [[-0.75, -2.5, 1.25, -0.3], [1.5, -2.5, 2.0, -1.85], [-1.5, -2.5, -1.0, -1.85]]
	if no > 200:
		f += [[5.45, -1.1, 6.0, 0.2], [-2.45, 0.45, -1.6, 1.35], [-1.7, 1.3, -1.2, 1.8], [-2.7, -2.1, -2.1, -1.4], [-2.6, 1.6, -2.3, 1.9], [0.0, 3.55, 2.6, 4.5], [0.7, 2.35, 1.9, 2.95], [-3.0, 2.9, -2.35, 4.5], [0.3, 0.95, 2.3, 1.35]]
	else:
		f += [[-3.6, 1.5, -2.95, 3.3], [3.75, -0.6, 4.4, 0.8], [-1.4, 3.5, 1.2, 4.0], [-3.3, -0.35, -2.5, 0.45], [-3.3, -1.95, -2.5, -1.15]]
	for q in f:
		game.city.add_prop(i, j, o.x + q[0], o.y + q[1], o.x + q[2], o.y + q[3])


func _suite() -> void:
	var h: Dictionary = M3d.head("suite")
	for r in h["l"]:
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, M3d.arrays("suite", r, false))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = game.cars.clear_glass if int(r["g"]) == 1 else game.cars.paint_mat("suite", "ffffff")
		node.add_child(mi)
	M3d.let_go()
	# هيكل الجناح ومكان الگعدة
	var o := Buf.new()
	var wl: String = "8d8378"
	o.box(1.5, -0.05, 1.0, 9.0, 0.05, 7.0, "8a5f38")
	for i in 14:
		o.box(-2.7 + i * 0.65, 0.0, 1.0, 0.015, 0.004, 7.0, "6d4827")
	o.box(1.5, 3.0, 1.0, 9.2, 0.1, 7.2, "f1ebdf")
	o.box(1.5, 0, -2.56, 9.1, 3.0, 0.1, wl)
	o.box(1.5, 0, 4.56, 9.1, 3.0, 0.1, wl)
	o.box(6.06, 0, 1.0, 0.1, 3.0, 7.1, "a0958a")
	o.box(-3.06, 0, 3.5, 0.1, 3.0, 2.1, wl)
	o.box(-3.06, 0, -2.45, 0.1, 3.0, 0.3, wl)
	for w in [[1.5, -2.49, 9.0, 0.03], [1.5, 4.49, 9.0, 0.03], [5.99, 1.0, 0.03, 7.0]]:
		o.box(w[0], 0, w[1], w[2], 0.1, w[3], "4a3524")
		o.box(w[0], 2.9, w[1], w[2], 0.03, w[3], "e0b43a")
	for i in 9:
		o.box(-2.5 + i, 0.1, -2.5, 0.02, 2.85, 0.02, "c39a4a")
	# سجادة وقنفة طويلة وميز وتلفزيون مقابل
	o.box(1.3, 0.0, 2.75, 3.6, 0.014, 2.5, "3f5a56")
	o.box(1.3, 0.004, 2.75, 3.35, 0.014, 2.25, "d9cdb6")
	o.box(1.3, 0.1, 4.05, 2.6, 0.32, 0.85, "2f5d56")
	o.box(1.3, 0.35, 4.36, 2.6, 0.5, 0.22, "2f5d56")
	for s in [-1.0, 1.0]:
		o.box(1.3 + s * 1.2, 0.1, 4.05, 0.2, 0.5, 0.85, "2a534d")
		o.box(1.3 + s * 0.55, 0.42, 3.98, 1.02, 0.13, 0.72, "3a6d65")
		o.box(1.3 + s * 0.85, 0.55, 4.18, 0.42, 0.36, 0.14, "d8a13a")
	o.box(1.3, 0.34, 2.65, 1.15, 0.045, 0.55, "f0ece2")
	for s in [-0.48, 0.48]:
		o.box(1.3 + s, 0.0, 2.65, 0.05, 0.34, 0.45, "c39a4a")
	o.cyl(1.05, 0.385, 2.65, 0.1, 0.13, 0.07, 14, "ffffff")
	o.box(1.55, 0.385, 2.65, 0.26, 0.03, 0.18, "7a3b2e")
	# حاجز التلفزيون بين الگعدة والسرير
	o.box(1.3, 0, 1.15, 2.0, 0.5, 0.36, "4a3524")
	o.box(1.3, 0.62, 1.12, 1.6, 0.9, 0.06, "10151a")
	o.box(1.3, 0.5, 1.12, 0.3, 0.14, 0.16, "10151a")
	o.quad_uv(Vector3(0.54, 0.66, 1.155), Vector3(2.06, 0.66, 1.155), Vector3(2.06, 1.48, 1.155), Vector3(0.54, 1.48, 1.155), Color("2a6f8a"), Buf.GLOW)
	# كنتور
	o.box(-2.7, 0, 3.7, 0.6, 2.3, 1.5, "5a3d27")
	for s in [-0.37, 0.37]:
		o.box(-2.39, 0.06, 3.7 + s, 0.02, 2.15, 0.71, "6d4a30")
		o.box(-2.37, 1.0, 3.7 + s * 0.2, 0.03, 0.24, 0.03, "e0b43a")
	# الباب ولوحة
	o.box(5.99, 0, 3.4, 0.06, 2.2, 1.1, "2b1b10")
	o.box(5.96, 0.03, 3.4, 0.05, 2.1, 0.96, "4d3018")
	o.box(5.92, 1.0, 3.05, 0.05, 0.05, 0.14, "e0b43a")
	o.box(1.3, 1.35, 4.48, 1.7, 0.95, 0.04, "e0b43a")
	o.box(1.3, 1.4, 4.46, 1.58, 0.85, 0.04, "3b7f86")
	for q in [[0.2, 0.4], [1.3, 2.7], [4.3, 2.0], [4.3, -1.2]]:
		o.cyl(q[0], 2.94, q[1], 0.16, 0.17, 0.06, 14, "ffffff")
		o.quad_uv(Vector3(q[0] - 0.12, 2.935, q[1] + 0.12), Vector3(q[0] + 0.12, 2.935, q[1] + 0.12), Vector3(q[0] + 0.12, 2.935, q[1] - 0.12), Vector3(q[0] - 0.12, 2.935, q[1] - 0.12), Color("fff3d0"), Buf.GLOW)
	var mo := MeshInstance3D.new()
	mo.mesh = o.mesh(game.mat)
	node.add_child(mo)
	_view(-3.4, 0.0, -2.5, 5.0, 3.0)
	if game.gfx_safe < 1:
		for q in [[-1.25, 1.3, -1.8], [1.75, 1.3, -1.8], [-2.2, 1.5, 1.6], [1.4, 2.3, 2.6]]:
			_light(q[0], q[1], q[2], 1.4, 4.0)


# منظر المدينة من الشباك: نهار أو ليل حسب وقت اللعبة
func _view(x: float, y: float, z: float, w: float, h: float) -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 9
	var o := Buf.new()
	var li := Buf.new()
	var a := Color("7cc4e4")
	var b := Color("f3e2c0")
	for i in 6:
		var y0: float = y + h * i / 6.0
		o.quad(Vector3(x, y0, z + w), Vector3(x, y0, z), Vector3(x, y0 + h / 6.0, z), Vector3(x, y0 + h / 6.0, z + w), b.lerp(a, i / 5.0))
	for row in 2:
		var n: int = 11 if row == 0 else 8
		for i in n:
			var bw: float = w / n
			var bh: float = h * (rg.randf_range(0.34, 0.62) if row == 0 else rg.randf_range(0.14, 0.4))
			var c: Color = [Color("c9b99a"), Color("b9a582")][i % 2] if row == 0 else [Color("d9b98a"), Color("cf9f73"), Color("e5c6b0")][i % 3]
			var bx: float = x + 0.012 * (row + 1)
			var z0: float = z + i * bw + bw * 0.04
			var z1: float = z0 + bw * 0.92
			o.quad(Vector3(bx, y, z1), Vector3(bx, y, z0), Vector3(bx, y + bh, z0), Vector3(bx, y + bh, z1), c)
			var ny: int = maxi(2, int(bh / h * 14.0))
			for q in ny:
				for e in 3:
					var wz: float = z0 + bw * (0.12 + e * 0.27)
					var wy: float = y + bh * (q + 0.35) / ny
					var win := [Vector3(bx + 0.004, wy, wz + bw * 0.15), Vector3(bx + 0.004, wy, wz), Vector3(bx + 0.004, wy + bh * 0.42 / ny, wz), Vector3(bx + 0.004, wy + bh * 0.42 / ny, wz + bw * 0.15)]
					o.quad(win[0], win[1], win[2], win[3], Color("6f93a3"))
					if rg.randf() < 0.45:
						for k in 4:
							win[k].x += 0.004
						li.quad(win[0], win[1], win[2], win[3], Color("ffdf9a"))
	sky_m = StandardMaterial3D.new()
	sky_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_m.vertex_color_use_as_albedo = true
	sky_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lm: StandardMaterial3D = sky_m.duplicate()
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(sky_m)
	node.add_child(mi)
	lights = MeshInstance3D.new()
	lights.mesh = li.mesh(lm)
	node.add_child(lights)
	_daylight()


func _daylight() -> void:
	if up == 0 or sky_m == null or not is_instance_valid(lights):
		return
	sky_m.albedo_color = Color.WHITE.lerp(Color(0.10, 0.13, 0.26), clampf(game.dark, 0.0, 1.0))
	lights.visible = game.dark > 0.45


func _light(x: float, y: float, z: float, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(x, y, z)
	l.omni_range = r
	l.light_energy = e
	l.light_color = Color("ffd9a0")
	node.add_child(l)


# غرفة عادية مرتبة: سرير وكومودينات وكنتور وتلفزيون وميز وشباك
func _plain(no: int) -> void:
	var o := Buf.new()
	var wl: String = ["efe3cd", "dfe7e4", "f0ddd0"][no % 3]
	var ac: String = ["0c6b70", "7a3b2e", "2f4f7a"][no % 3]
	o.box(0.4, -0.02, 0.75, 8.2, 0.03, 6.6, "a9793f")
	for i in 11:
		o.box(-3.3 + i * 0.755, 0.01, 0.75, 0.02, 0.005, 6.5, "8f6432")
	o.box(0.25, 0.012, 0.1, 3.4, 0.012, 2.6, ac)
	o.box(0.25, 0.018, 0.1, 3.1, 0.012, 2.3, "e9dcc0")
	o.box(0.4, 2.95, 0.75, 8.2, 0.1, 6.6, "faf6ec")
	for w in [[0.4, -2.55, 8.2, 0.1], [0.4, 4.05, 8.2, 0.1], [-3.65, 0.75, 0.1, 6.6], [4.45, 0.75, 0.1, 6.6]]:
		o.box(w[0], 0, w[1], w[2], 3.0, w[3], wl)
		o.box(w[0], 0, w[1], w[2] + 0.04, 0.12, w[3] + 0.04, "7a5a3a")
	# جدار ورا السرير
	o.box(0.25, 0.12, -2.48, 3.6, 2.5, 0.06, ac)
	for i in 7:
		o.box(-1.4 + i * 0.55, 0.12, -2.44, 0.03, 2.5, 0.03, "e0b43a")
	# السرير
	o.box(0.25, 0.08, -1.35, 1.95, 0.28, 2.1, "6b4024")
	o.box(0.25, 0.36, -1.35, 1.85, 0.24, 2.0, "ffffff")
	o.box(0.25, 0.4, -2.38, 2.05, 0.95, 0.12, "7a4a2b")
	o.box(0.25, 0.58, -0.95, 1.92, 0.08, 1.25, ac)
	o.box(0.25, 0.64, -0.62, 1.94, 0.04, 0.42, "e0b43a")
	for s in [-0.45, 0.45]:
		o.box(0.25 + s, 0.6, -2.0, 0.72, 0.16, 0.42, "f7f3ea")
	# كومودينات ولمبات
	for s in [-1.0, 1.0]:
		var kx: float = 0.25 + s * 1.5
		o.box(kx, 0.0, -2.15, 0.5, 0.52, 0.44, "7a4a2b")
		o.box(kx, 0.3, -1.92, 0.12, 0.03, 0.03, "e0b43a")
		o.cyl(kx, 0.52, -2.2, 0.06, 0.03, 0.24, 8, "e0b43a")
		o.cyl(kx, 0.76, -2.2, 0.15, 0.1, 0.2, 12, "ffe9b8")
		for e in 12:
			var a: float = TAU * e / 12.0
			var b: float = TAU * (e + 1) / 12.0
			o.quad_uv(Vector3(kx + sin(a) * 0.152, 0.77, -2.2 + cos(a) * 0.152), Vector3(kx + sin(b) * 0.152, 0.77, -2.2 + cos(b) * 0.152), Vector3(kx + sin(b) * 0.102, 0.95, -2.2 + cos(b) * 0.102), Vector3(kx + sin(a) * 0.102, 0.95, -2.2 + cos(a) * 0.102), Color("ffe2a0"), Buf.GLOW)
	# التلفون
	o.box(1.62, 0.52, -2.05, 0.2, 0.05, 0.16, "20292e")
	o.box(1.62, 0.57, -2.05, 0.22, 0.03, 0.05, "20292e")
	# كرسيين وميز صغير يم الشباك، وسجادة ثانية گدام التلفزيون
	for s in [-1.55, 0.05]:
		o.box(-2.95, 0.12, s, 0.72, 0.3, 0.72, ac)
		o.box(-3.24, 0.4, s, 0.16, 0.48, 0.72, ac)
		for e in [-0.32, 0.32]:
			o.box(-2.93, 0.4, s + e, 0.66, 0.18, 0.1, ac)
	o.cyl(-2.9, 0.0, -0.75, 0.05, 0.05, 0.46, 8, "e0b43a")
	o.cyl(-2.9, 0.46, -0.75, 0.27, 0.27, 0.04, 16, "ffffff")
	o.box(-0.1, 0.012, 2.6, 2.6, 0.012, 1.3, "c9b48f")
	# الكنتور
	o.box(-3.28, 0, 2.4, 0.6, 2.2, 1.6, "8a5a34")
	for s in [-0.4, 0.4]:
		o.box(-2.97, 0.06, 2.4 + s, 0.02, 2.05, 0.76, "9c6a40")
		o.box(-2.95, 1.0, 2.4 + s * 0.2, 0.03, 0.22, 0.03, "e0b43a")
	# ميز وكرسي ومراية
	o.box(4.08, 0.72, 0.05, 0.55, 0.05, 1.25, "8a5a34")
	for s in [-0.55, 0.55]:
		o.box(4.08, 0, 0.05 + s, 0.5, 0.72, 0.05, "8a5a34")
	o.box(3.7, 0.42, 0.05, 0.44, 0.06, 0.44, ac)
	o.box(3.7, 0, 0.05, 0.06, 0.42, 0.06, "20292e")
	o.box(4.37, 1.1, 0.05, 0.04, 1.0, 0.8, "e0b43a")
	o.box(4.34, 1.15, 0.05, 0.04, 0.9, 0.7, "c9e6ee")
	# التلفزيون على الحايط المقابل
	o.box(-0.1, 0, 3.78, 2.0, 0.45, 0.4, "7a4a2b")
	o.box(-0.1, 0.95, 3.97, 1.5, 0.86, 0.06, "10151a")
	o.quad_uv(Vector3(0.6, 1.0, 3.93), Vector3(-0.8, 1.0, 3.93), Vector3(-0.8, 1.76, 3.93), Vector3(0.6, 1.76, 3.93), Color("2a6f8a"), Buf.GLOW)
	# الشباك والستائر على اليسار
	o.box(-3.59, 0.9, -0.7, 0.05, 1.5, 1.7, "ffffff")
	_view(-3.55, 1.0, -1.45, 1.5, 1.3)
	o.box(-3.53, 1.0, -0.7, 0.05, 1.32, 0.04, "ffffff")
	for s in [-1.0, 1.0]:
		for i in 4:
			o.box(-3.48 + (i % 2) * 0.05, 0.25, -0.7 + s * (0.78 + i * 0.1), 0.06, 2.35, 0.1, ac if i % 2 == 0 else "dcd0b4")
	o.box(-3.48, 2.6, -0.7, 0.06, 0.05, 2.7, "e0b43a")
	# الباب
	o.box(4.37, 0, 3.1, 0.06, 2.15, 1.05, "4d3018")
	o.box(4.34, 0.03, 3.1, 0.05, 2.05, 0.92, "6b4024")
	o.box(4.3, 1.0, 2.75, 0.05, 0.05, 0.14, "e0b43a")
	# لوحة وإضاءة سقف
	o.box(-1.6, 1.3, 3.97, 0.9, 0.7, 0.05, "e0b43a")
	o.box(-1.6, 1.36, 3.94, 0.78, 0.58, 0.05, "1f8a9c")
	o.cyl(0.2, 2.86, 0.2, 0.32, 0.36, 0.09, 16, "ffffff")
	o.quad_uv(Vector3(-0.05, 2.855, 0.45), Vector3(0.45, 2.855, 0.45), Vector3(0.45, 2.855, -0.05), Vector3(-0.05, 2.855, -0.05), Color("fff3d0"), Buf.GLOW)
	var mi := MeshInstance3D.new()
	mi.mesh = o.mesh(game.mat)
	node.add_child(mi)
	var l := Label3D.new()
	l.text = str(no)
	l.font = game.font
	l.font_size = 64
	l.pixel_size = 0.003
	l.modulate = Color("ffc93c")
	l.position = Vector3(4.3, 1.75, 3.1)
	l.rotation.y = -PI / 2.0
	node.add_child(l)
	if game.gfx_safe < 1:
		_light(0.3, 2.4, 0.9, 1.0, 7.0)


# ============ كل إطار ============

func update(dt: float) -> void:
	near = {}
	if not ask.is_empty():
		ask["t"] = float(ask["t"]) - dt
		if ask["t"] <= 0.0:
			var ph: bool = ask["phone"]
			ask = {}
			said = "الكاشير ما رد، جرّب مرة ثانية. ما انسحب منك شي."
			if game.dialog != null:
				_panel(ph)
	tick -= dt
	if tick <= 0.0:
		tick = 0.5
		_slow()
	if busy:
		return
	var p: Vector2 = game.pos2()
	if up == 0:
		var on: bool = not game.shops.near.is_empty() and game.shops.near["act"] == "hotel_up"
		_stand(on, dt, go_up)
		return
	if sleeping:
		near = {"act": "hotel_wake", "t": "اصحى من النوم"}
		return
	var o: Vector2 = origin(up)
	var q := p - o
	var sp: Dictionary = spots(up)
	if q.distance_to(Vector2(sp["down"][0], sp["down"][1])) < 0.7:
		near = {"act": "hotel_down", "t": "انزل للاستقبال"}
	elif q.distance_to(Vector2(sp["bed"][0], sp["bed"][1])) < 0.75:
		near = {"act": "hotel_bed", "t": "نام للصبح"}
	elif q.distance_to(Vector2(sp["phone"][0], sp["phone"][1])) < 0.7:
		near = {"act": "hotel_phone", "t": "اتصل بالاستقبال ومدّد الحجز"}
	_stand(near.get("act", "") == "hotel_down", dt, go_down)


# الوگفة على الدائرة شوية تنقله وحدها. لازم يطلع منها أول إذا هو توه واصل
func _stand(on: bool, dt: float, go: Callable) -> void:
	if not on or game.dialog != null:
		stand_t = 0.0
		if not on:
			off_ring = true
		return
	if not off_ring:
		return
	stand_t += dt
	if stand_t > 0.9:
		stand_t = 0.0
		off_ring = false
		go.call()


func _slow() -> void:
	_daylight()
	if ruler():
		var gone: bool = false
		for k in rooms.keys():
			if float(rooms[k]["u"]) <= now():
				rooms.erase(k)
				gone = true
		if gone:
			share()
	if game.mode != "play":
		return
	var l: float = left()
	if l > 0.0 and l < 2.0 and warned < 0.0:
		warned = 1.0
		game.toast("باقي أقل من ساعتين على تسليم غرفتك. مدّد الحجز من التلفون أو الكاشير")
	if up > 0 and mine() != up and not busy and game.dialog == null:
		if mine() == 0:
			game.toast("خلص حجز الغرفة، نورت الفندق")
		go_down("خلص الحجز، ننزل للاستقبال")
	if sleeping and ruler() and game.net.online():
		var all: bool = true
		for id in game.net.players:
			all = all and bool(naps.get(id, false))
		if all:
			_skip()


# ============ النوم ============

func act(a: String) -> void:
	match a:
		"hotel":
			open()
		"hotel_up":
			go_up()
		"hotel_down":
			go_down()
		"hotel_phone":
			open(true)
		"hotel_bed":
			_sleep()
		"hotel_wake":
			_awake()


func _sleep() -> void:
	if up == 0 or busy or sleeping:
		return
	sleeping = true
	var o: Vector2 = origin(up)
	game.me_x = o.x + 0.25
	game.me_z = o.y + 0.3
	game.me_pose = "sleep"
	if game.net.online() and not game.net.players.is_empty():
		if game.net.state == "client":
			_nap.rpc_id(1, true)
		game.toast("نايم. الصبح يجي أسرع إذا كل اللاعبين ناموا")
	else:
		_fade("تصبح على خير...", _skip)


# الكل نايم: يصير الصبح
func _skip() -> void:
	if not sleeping:
		return
	game.skip_to(7.0)
	naps = {}
	if game.net.state == "host" and not game.net.players.is_empty():
		_morning.rpc(game.days)
	_wake_up()


func _wake_up() -> void:
	if not sleeping:
		return
	_awake()
	game.add_xp(6.0)
	game.toast("صباح الخير %s، نمت ومرتاح" % game.pname if game.gender == "m" else "صباح الخير %s، نمتي ومرتاحة" % game.pname)
	_daylight()
	game._save()


func _awake() -> void:
	sleeping = false
	game.me_pose = ""
	if is_instance_valid(game.me_node):
		game.me_node.rotation.x = 0.0
	if game.net.state == "client":
		_nap.rpc_id(1, false)


# بعد ما اللعبة تحط اللاعب بمكانه: النايم نمدده على السرير
func late() -> void:
	if not sleeping or up == 0:
		return
	var o: Vector2 = origin(up)
	var m: Node3D = game.me_node
	m.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	m.position = Vector3(o.x + 0.25, 0.86 if up < 200 else 0.92, o.y - 0.38)
