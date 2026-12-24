extends Control
# الخريطة الصغيرة والكبيرة: صورة المدينة من فوگ، وعليها رمز ملون لكل مكان

const City = preload("res://city.gd")
const IconPad = preload("res://icon_pad.gd")
# مفتاح الرموز: المجموعة، الأيقونة، اللون، الاسم
const KEYS := [
	["home", "home", "ff9b2f", "كراج حويدر"], ["auction", "gavel", "ff5a48", "مزاد السيارات"], ["show", "car", "56dcee", "معارض الحبيبية"],
	["fuel", "pump", "56dcee", "محطات البانزين"], ["fix", "wrench", "b98bff", "الفيتر حمودي بلايس"], ["tune", "tune", "b98bff", "الحجي المحترف"],
	["paint", "paint", "b98bff", "الصبّاغ"], ["wash", "hose", "56dcee", "غسل وتلميع"], ["food", "food", "ffd23c", "مطعم بغداد"],
	["market", "bag", "4fd07a", "السوبرماركت"], ["clinic", "heart", "ff6f8f", "عيادة طالب الممرض"], ["clothes", "shirt", "4fd07a", "محل الملابس"],
	["hotel", "bed", "ffd23c", "فندق باب الشرجي"], ["mosque", "mosque", "7de8a0", "الجامع"], ["boat", "boat", "56dcee", "محطات البلم"], ["park", "letter_p", "f3f5f5", "البارك"]]

var game: Variant = null
var full: bool = false
# كل رمز: المجموعة، الاسم، المكان، ورقم المحل
var marks: Array = []
# الخريطة الكبيرة: التكبير، ونقطة المدينة الي بنص الشاشة
var zoom: float = 0.0
var mid: Vector2 = Vector2.ZERO
var touch: Dictionary = {}
var moved: float = 0.0
var pinch: float = 0.0
var foot: Panel
var foot_l: Label


func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if full:
		foot = Panel.new()
		foot.add_theme_stylebox_override("panel", game._style(Color(0.05, 0.08, 0.1, 0.78), 12))
		foot.size = Vector2(330, 56)
		foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(foot)
		var k: IconPad = IconPad.new()
		k.kind = "pin"
		k.bare = true
		k.fit = true
		k.col = Color("ff4a38")
		k.size = Vector2(38, 38)
		k.position = Vector2(8, 9)
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot.add_child(k)
		foot_l = game._label(foot, "", 19, Color.WHITE)
		foot_l.position = Vector2(48, 0)
		foot_l.size = Vector2(222, 56)
		foot_l.clip_text = true
		var x: Button = game._mini(foot, "bin", "map_clear")
		x.size = Vector2(42, 42)
		x.position = Vector2(280, 7)
		x.pressed.connect(func() -> void:
			game.nav.clear()
			refresh())
		mid = game.map_pos(game.pos2())
		resized.connect(refresh)
	refresh()


# نبني الرموز مرة وحدة، وبعدها بس نحرك أماكنها
func _make() -> void:
	for p in game.city.places:
		marks.append({"g": p["ty"], "n": p["n"], "p": Vector2(p["x"], p["z"] - 14.0), "id": p["id"]})
	marks.append({"g": "mosque", "n": "الجامع", "p": game.city.MOSQUE, "id": ""})
	for d in game.city.docks:
		marks.append({"g": "boat", "n": d["n"], "p": Vector2(d["x"], d["z"]), "id": ""})
	for s in game.park.spots:
		marks.append({"g": "park", "n": s["n"], "p": s["p"], "id": ""})
	for m in marks:
		for q in KEYS:
			if q[0] != m["g"]:
				continue
			var k: IconPad = IconPad.new()
			k.kind = q[1]
			k.bare = true
			k.fit = true
			k.col = Color(q[2])
			k.ink = Color("0c0f12")
			k.tone = Color("0c0f12")
			var z: float = (24.0 if m["g"] == "park" else 34.0) * (1.0 if full else 0.8)
			k.size = Vector2(z, z)
			k.mouse_filter = Control.MOUSE_FILTER_IGNORE
			k.show_behind_parent = false
			add_child(k)
			m["i"] = k
	if foot != null:
		foot.move_to_front()


func refresh() -> void:
	if game == null or game.park == null or game.park.spots.is_empty():
		return
	if marks.is_empty():
		_make()
	if full:
		_clamp()
		_place()
		foot.visible = not game.nav.target.is_empty()
		foot.position = Vector2(12, size.y - 68.0)
		if foot.visible:
			foot_l.text = game.nav.target["n"]
	queue_redraw()


# أقل تكبير يملي الشاشة بالمدينة
func _fit() -> float:
	return maxf(size.x / City.WX, size.y / City.WZ)


func map_scale() -> float:
	return maxf(zoom, _fit())


func _clamp() -> void:
	zoom = clampf(zoom if zoom > 0.0 else _fit() * 1.9, minf(size.x / City.WX, size.y / City.WZ), 1.7)
	var h: Vector2 = size / 2.0 / zoom
	var w := Vector2(City.WX, City.WZ)
	mid.x = w.x / 2.0 if h.x * 2.0 >= w.x else clampf(mid.x, h.x, w.x - h.x)
	mid.y = w.y / 2.0 if h.y * 2.0 >= w.y else clampf(mid.y, h.y, w.y - h.y)


func to_screen(w: Vector2) -> Vector2:
	return (w - mid) * zoom + size / 2.0


func to_world(p: Vector2) -> Vector2:
	return (p - size / 2.0) / zoom + mid


func _place() -> void:
	# من بعيد الرموز أصغر حتى ما تتزاحم، والبارك يبين بس لما نقرب
	var s: float = clampf(0.62 + zoom * 0.55, 0.7, 1.15)
	for m in marks:
		var k: IconPad = m["i"]
		k.visible = not game.map_hide.has(m["g"]) and (m["g"] != "park" or zoom > 0.42)
		k.scale = Vector2(s, s)
		k.position = to_screen(m["p"]) - k.size * s / 2.0


# أقرب مكان من هذي المجموعة يصير الوجهة
func go_near(g: String) -> void:
	var me: Vector2 = game.map_pos(game.pos2())
	var best: Dictionary = {}
	for m in marks:
		if m["g"] == g and (best.is_empty() or me.distance_to(m["p"]) < me.distance_to(best["p"])):
			best = m
	if not best.is_empty():
		_aim(best)
		mid = best["p"]
		zoom = maxf(zoom, 0.6)
		refresh()


func _aim(m: Dictionary) -> void:
	if m["id"] != "":
		game._go_place(m["id"])
	else:
		game.nav.set_point(m["p"].x, m["p"].y)
		game.nav.target["n"] = m["n"]
		game.nav.update(game.pos2())


func tap(p: Vector2) -> void:
	# شريط الوجهة والسلة مو من الخريطة
	if foot != null and foot.visible and Rect2(foot.position, foot.size).has_point(p):
		return
	var best: Dictionary = {}
	var bd: float = 30.0
	for m in marks:
		var d: float = to_screen(m["p"]).distance_to(p)
		if m["i"].visible and d < bd:
			bd = d
			best = m
	if best.is_empty():
		var w: Vector2 = to_world(p)
		if not Rect2(0, 0, City.WX, City.WZ).has_point(w):
			return
		game.nav.set_point(w.x, w.y)
		game.nav.update(game.pos2())
	else:
		_aim(best)
	game.sounds.hit("click")
	refresh()


func _draw() -> void:
	if game == null or game.map_tex == null:
		return
	if marks.is_empty():
		refresh()
	if full:
		_draw_full()
	else:
		_draw_mini()


func _route(w: float) -> void:
	if game.nav.path.size() < 2:
		return
	var pts := PackedVector2Array(game.nav.path)
	draw_polyline(pts, Color("2b1c04"), w * 1.6)
	draw_polyline(pts, Color("ffb41f"), w)


# التكسي مالتي: صفرة وعليها سيارة، وتنبض لما يوصل ينتظرني
func _cab(p: Vector2, big: float) -> void:
	var r: Node = game.rides
	if r.cst == "here":
		var k: float = fmod(game.tm * 0.9, 1.0)
		draw_arc(p, (10.0 + 22.0 * k) * big, 0, TAU, 28, Color(1.0, 0.79, 0.24, 1.0 - k), 4.0 * big, true)
	draw_circle(p, 14.0 * big, Color("0c0f12"))
	draw_circle(p, 12.0 * big, Color("ffc93c"))
	var ink := Color("0b2f38")
	draw_rect(Rect2(p + Vector2(-8, -1) * big, Vector2(16, 6) * big), ink)
	draw_rect(Rect2(p + Vector2(-5, -6) * big, Vector2(10, 5) * big), ink)
	draw_rect(Rect2(p + Vector2(-2, -9) * big, Vector2(4, 3) * big), ink)
	for x in [-4.5, 4.5]:
		draw_circle(p + Vector2(x, 5) * big, 2.6 * big, Color.WHITE)


func _cab_shown() -> bool:
	return game.rides.cab != null and (game.rides.cst == "come" or game.rides.cst == "here")


# سهم أصفر بحافة سودة
func _tip(p: Vector2, s: float, a: float) -> void:
	draw_set_transform(p, a, Vector2.ONE)
	for q in [[1.32, Color("0c0f12")], [1.0, Color("ffe23c")]]:
		var k: float = s * q[0]
		draw_colored_polygon(PackedVector2Array([Vector2(0, -k * 1.1), Vector2(k * 0.8, k * 0.85), Vector2(0, k * 0.45), Vector2(-k * 0.8, k * 0.85)]), q[1])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _my_car(p: Vector2, s: float) -> void:
	draw_circle(p, s * 1.35, Color("0c0f12"))
	draw_circle(p, s, Color("ff8a1f"))


func _draw_mini() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("d8bd8a"))
	var me: Vector2 = game.map_pos(game.pos2())
	var c := Vector2(size.x * 0.5, size.y * 0.6)
	var rot: float = game.cam_h - PI
	var k: float = 0.62
	draw_set_transform(c, rot, Vector2(k, k))
	draw_texture_rect(game.map_tex, Rect2(-me, Vector2(City.WX, City.WZ)), false)
	draw_set_transform(c + (-me * k).rotated(rot), rot, Vector2(k, k))
	_route(9.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for m in marks:
		var q: Vector2 = c + ((m["p"] - me) * k).rotated(rot)
		var on: bool = m["id"] != "" and game.nav.target.get("id", "") == m["id"]
		var i: IconPad = m["i"]
		i.visible = on or (Rect2(Vector2(-12, -12), size + Vector2(24, 24)).has_point(q) and not game.map_hide.has(m["g"]))
		if i.visible:
			if on:
				q = q.clamp(Vector2(14, 14), size - Vector2(14, 14))
			i.position = q - i.size / 2.0
	if not game.nav.target.is_empty() and game.nav.target["id"] == "":
		_my_car((c + ((game.nav.target["p"] - me) * k).rotated(rot)).clamp(Vector2(10, 10), size - Vector2(10, 10)), 5.0)
	if not game.in_car:
		if game.park.pulse > 0.0:
			var pk: Vector2 = (c + ((game.park._where(game.park.pick) - me) * k).rotated(rot)).clamp(Vector2(16, 16), size - Vector2(16, 16))
			var pt: float = fmod(game.tm * 1.1, 1.0)
			draw_arc(pk, 8.0 + 20.0 * pt, 0, TAU, 28, Color(1.0, 0.79, 0.24, 1.0 - pt), 4.0, true)
			draw_circle(pk, 7.0, Color("ffc93c"))
		_my_car(c + ((Vector2(game.car_x, game.car_z) - me) * k).rotated(rot), 6.0)
	_tip(c, 9.5, game.cam_h - game.heading())
	if _cab_shown():
		var tp: Vector3 = game.rides.cab.position
		_cab((c + ((Vector2(tp.x, tp.z) - me) * k).rotated(rot)).clamp(Vector2(18, 18), size - Vector2(18, 18)), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.07, 0.85), false, 4.0)


func _draw_full() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("d8bd8a"))
	draw_set_transform(size / 2.0 - mid * zoom, 0.0, Vector2(zoom, zoom))
	draw_texture_rect(game.map_tex, Rect2(Vector2.ZERO, Vector2(City.WX, City.WZ)), false)
	_route(5.0 / zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not game.nav.target.is_empty() and game.nav.target["id"] == "":
		_my_car(to_screen(game.nav.target["p"]), 7.0)
	if not game.in_car:
		_my_car(to_screen(Vector2(game.car_x, game.car_z)), 7.0)
	if _cab_shown():
		_cab(to_screen(Vector2(game.rides.cab.position.x, game.rides.cab.position.z)), 1.0)
	_tip(to_screen(game.map_pos(game.pos2())), 12.0, PI - game.heading())


func _zoom_at(p: Vector2, k: float) -> void:
	var w: Vector2 = to_world(p)
	zoom = clampf(zoom * k, minf(size.x / City.WX, size.y / City.WZ), 1.7)
	mid = w - (p - size / 2.0) / zoom
	refresh()


# إصبع يسحب، إصبعين يكبرون ويصغرون، وضغطة تختار
func _gui_input(e: InputEvent) -> void:
	if not full:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if touch.is_empty():
				moved = 0.0
			touch[e.index] = e.position
			if touch.size() == 2:
				moved = 99.0
				pinch = touch.values()[0].distance_to(touch.values()[1])
		else:
			if touch.size() == 1 and moved < 14.0:
				tap(e.position)
			touch.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and touch.has(e.index):
		touch[e.index] = e.position
		moved += e.relative.length()
		if touch.size() >= 2:
			var a: Vector2 = touch.values()[0]
			var b: Vector2 = touch.values()[1]
			var d: float = a.distance_to(b)
			if pinch > 10.0 and d > 10.0:
				_zoom_at((a + b) / 2.0, d / pinch)
			pinch = d
		elif moved > 14.0:
			mid -= e.relative / zoom
			refresh()
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			tap(e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(e.position, 1.2)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(e.position, 1.0 / 1.2)
		accept_event()
