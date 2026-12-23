extends Control
# الخريطة الصغيرة والكبيرة

const City = preload("res://city.gd")

var game: Variant = null
var full: bool = false
# أماكن الأسماء بالخريطة الكبيرة، للفحص
var names: Array = []


func _draw() -> void:
	if game == null or game.map_tex == null:
		return
	if full:
		_draw_full()
	else:
		_draw_mini()


func _route(w: float) -> void:
	if game.nav.path.size() < 2:
		return
	var pts := PackedVector2Array(game.nav.path)
	draw_polyline(pts, Color("083f4a"), w * 1.7)
	draw_polyline(pts, Color("ffc93c"), w)


# التكسي مالتي: صفرة وعليها سيارة، وتنبض لما يوصل ينتظرني
func _cab(p: Vector2, big: float) -> void:
	var r: Node = game.rides
	if r.cst == "here":
		var k: float = fmod(game.tm * 0.9, 1.0)
		draw_arc(p, (10.0 + 22.0 * k) * big, 0, TAU, 28, Color(1.0, 0.79, 0.24, 1.0 - k), 4.0 * big, true)
	draw_circle(p, 14.0 * big, Color("083f4a"))
	draw_circle(p, 12.0 * big, Color("ffc93c"))
	var ink := Color("0b2f38")
	draw_rect(Rect2(p + Vector2(-8, -1) * big, Vector2(16, 6) * big), ink)
	draw_rect(Rect2(p + Vector2(-5, -6) * big, Vector2(10, 5) * big), ink)
	draw_rect(Rect2(p + Vector2(-2, -9) * big, Vector2(4, 3) * big), ink)
	for x in [-4.5, 4.5]:
		draw_circle(p + Vector2(x, 5) * big, 2.6 * big, Color.WHITE)


func _cab_shown() -> bool:
	return game.rides.cab != null and (game.rides.cst == "come" or game.rides.cst == "here")


func _tip(p: Vector2, s: float, a: float) -> void:
	draw_set_transform(p, a, Vector2.ONE)
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, s * 0.8), Vector2(0, s * 0.4), Vector2(-s * 0.75, s * 0.8)])
	draw_circle(Vector2.ZERO, s * 1.25, Color.WHITE)
	draw_colored_polygon(pts, Color("e8432e"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_mini() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("e6c78e"))
	var me: Vector2 = game.map_pos(game.pos2())
	var c := Vector2(size.x * 0.5, size.y * 0.62)
	var rot: float = game.cam_h - PI
	var k: float = 0.42
	draw_set_transform(c, rot, Vector2(k, k))
	draw_texture_rect(game.map_tex, Rect2(-me, Vector2(City.WX, City.WZ)), false)
	draw_set_transform(c + (-me * k).rotated(rot), rot, Vector2(k, k))
	_route(12.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p in game.city.places:
		var q: Vector2 = c + ((Vector2(p["x"], p["z"]) - me) * k).rotated(rot)
		var on: bool = game.nav.target.get("id", "") == p["id"]
		var inside: bool = Rect2(Vector2(10, 10), size - Vector2(20, 20)).has_point(q)
		if not inside and not on:
			continue
		q = q.clamp(Vector2(14, 14), size - Vector2(14, 14))
		draw_circle(q, 11.0, Color.WHITE)
		draw_circle(q, 8.0, Color(p["c"]))
	if not game.in_car:
		if game.park.pulse > 0.0:
			var pk: Vector2 = (c + ((game.park._where(game.park.pick) - me) * k).rotated(rot)).clamp(Vector2(16, 16), size - Vector2(16, 16))
			var pt: float = fmod(game.tm * 1.1, 1.0)
			draw_arc(pk, 8.0 + 20.0 * pt, 0, TAU, 28, Color(1.0, 0.79, 0.24, 1.0 - pt), 4.0, true)
			draw_circle(pk, 7.0, Color("ffc93c"))
		var cq: Vector2 = c + ((Vector2(game.car_x, game.car_z) - me) * k).rotated(rot)
		draw_circle(cq, 8.0, Color.WHITE)
		draw_circle(cq, 6.0, Color("ffb11f"))
	_tip(c, 11.0, game.cam_h - game.heading())
	if _cab_shown():
		var tp: Vector3 = game.rides.cab.position
		_cab((c + ((Vector2(tp.x, tp.z) - me) * k).rotated(rot)).clamp(Vector2(18, 18), size - Vector2(18, 18)), 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("083f4a"), false, 8.0)


func map_scale() -> float:
	return minf(size.x / City.WX, size.y / City.WZ)


func _draw_full() -> void:
	var k: float = map_scale()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	draw_texture_rect(game.map_tex, Rect2(Vector2.ZERO, Vector2(City.WX, City.WZ)), false)
	_route(16.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# النقاط بالأول، وبعدين كل اسم بأول مكان فارغ حوله
	var used: Array = []
	var todo: Array = []
	for p in game.city.places:
		var q := Vector2(p["x"], p["z"] - 30.0) * k
		draw_circle(q, 14.0, Color.WHITE)
		draw_circle(q, 11.0, Color(p["c"]))
		used.append(Rect2(q - Vector2(14, 14), Vector2(28, 28)))
		todo.append([q, p["n"], 16, Color("0b2f38"), 14.0])
	for d in game.city.docks:
		var dq := Vector2(d["x"], d["z"]) * k
		draw_circle(dq, 9.0, Color.WHITE)
		draw_circle(dq, 6.5, Color("0c6f78"))
		used.append(Rect2(dq - Vector2(9, 9), Vector2(18, 18)))
		todo.append([dq, d["n"], 14, Color("0b4f58"), 9.0])
	# علامات البارك
	for s in game.park.spots:
		var sq: Vector2 = s["p"] * k
		draw_rect(Rect2(sq - Vector2(6, 6), Vector2(12, 12)), Color("16181a"))
		draw_string(game.font, sq + Vector2(-6, 5), "P", HORIZONTAL_ALIGNMENT_CENTER, 12, 13, Color.WHITE)
	names = []
	for t in todo:
		var q: Vector2 = t[0]
		var z := Vector2(game.font.get_string_size(t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2]).x, t[2] + 5.0)
		var g: float = t[4] + 3.0
		var best := Rect2(q + Vector2(-z.x / 2.0, g), z)
		var ok: bool = false
		for o in [Vector2(-z.x / 2.0, g), Vector2(-z.x / 2.0, -g - z.y), Vector2(g, -z.y / 2.0), Vector2(-g - z.x, -z.y / 2.0), Vector2(g, g * 0.6), Vector2(-g - z.x, g * 0.6), Vector2(g, -g * 0.6 - z.y), Vector2(-g - z.x, -g * 0.6 - z.y), Vector2(-z.x / 2.0, g + z.y), Vector2(-z.x / 2.0, -g - z.y * 2.0)]:
			var r := Rect2(q + o, z)
			if r.position.x < 2.0 or r.end.x > size.x - 2.0 or r.position.y < 2.0 or r.end.y > size.y - 2.0:
				continue
			ok = true
			for u in used:
				if r.grow(1.0).intersects(u):
					ok = false
					break
			if ok:
				best = r
				break
		used.append(best)
		names.append([best, ok])
		var at := Vector2(best.position.x, best.position.y + t[2])
		draw_string_outline(game.font, at, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], 7, Color.WHITE)
		draw_string(game.font, at, t[1], HORIZONTAL_ALIGNMENT_LEFT, -1, t[2], t[3])
	if not game.nav.target.is_empty() and game.nav.target["id"] == "":
		draw_circle(game.nav.target["p"] * k, 10.0, Color("e8432e"))
	if _cab_shown():
		_cab(Vector2(game.rides.cab.position.x, game.rides.cab.position.z) * k, 1.0)
	_tip(game.map_pos(game.pos2()) * k, 12.0, PI - game.heading())


func _gui_input(event: InputEvent) -> void:
	if not full:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = event.position / map_scale()
		if w.x <= City.WX and w.y <= City.WZ:
			game.map_tap(w)
			accept_event()
