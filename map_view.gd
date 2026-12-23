extends Control
# الخريطة الصغيرة والكبيرة

const City = preload("res://city.gd")

var game: Variant = null
var full: bool = false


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


func _tip(p: Vector2, s: float, a: float) -> void:
	draw_set_transform(p, a, Vector2.ONE)
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, s * 0.8), Vector2(0, s * 0.4), Vector2(-s * 0.75, s * 0.8)])
	draw_circle(Vector2.ZERO, s * 1.25, Color.WHITE)
	draw_colored_polygon(pts, Color("e8432e"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_mini() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("e6c78e"))
	var me: Vector2 = game.pos2()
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
		var cq: Vector2 = c + ((Vector2(game.car_x, game.car_z) - me) * k).rotated(rot)
		draw_circle(cq, 8.0, Color.WHITE)
		draw_circle(cq, 6.0, Color("ffb11f"))
	for id in game.net.players:
		var fp: Vector2 = c + ((game.net.where(id) - me) * k).rotated(rot)
		fp = fp.clamp(Vector2(14, 14), size - Vector2(14, 14))
		draw_circle(fp, 9.0, Color.WHITE)
		draw_circle(fp, 7.0, Color("1f7fd1"))
	_tip(c, 11.0, game.cam_h - game.heading())
	draw_rect(Rect2(Vector2.ZERO, size), Color("083f4a"), false, 8.0)


func map_scale() -> float:
	return minf(size.x / City.WX, size.y / City.WZ)


func _draw_full() -> void:
	var k: float = map_scale()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	draw_texture_rect(game.map_tex, Rect2(Vector2.ZERO, Vector2(City.WX, City.WZ)), false)
	_route(16.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p in game.city.places:
		var q := Vector2(p["x"], p["z"] - 30.0) * k
		draw_circle(q, 14.0, Color.WHITE)
		draw_circle(q, 11.0, Color(p["c"]))
		var at := q + Vector2(-90, 34)
		draw_string_outline(game.font, at, p["n"], HORIZONTAL_ALIGNMENT_CENTER, 180, 18, 8, Color.WHITE)
		draw_string(game.font, at, p["n"], HORIZONTAL_ALIGNMENT_CENTER, 180, 18, Color("0b2f38"))
	if not game.nav.target.is_empty() and game.nav.target["id"] == "":
		draw_circle(game.nav.target["p"] * k, 10.0, Color("e8432e"))
	for id in game.net.players:
		var fp: Vector2 = game.net.where(id) * k
		draw_circle(fp, 12.0, Color.WHITE)
		draw_circle(fp, 9.0, Color("1f7fd1"))
		draw_string_outline(game.font, fp + Vector2(-90, -16), game.net.players[id]["n"], HORIZONTAL_ALIGNMENT_CENTER, 180, 20, 8, Color.WHITE)
		draw_string(game.font, fp + Vector2(-90, -16), game.net.players[id]["n"], HORIZONTAL_ALIGNMENT_CENTER, 180, 20, Color("1f7fd1"))
	_tip(game.pos2() * k, 12.0, PI - game.heading())


func _gui_input(event: InputEvent) -> void:
	if not full:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var w: Vector2 = event.position / map_scale()
		if w.x <= City.WX and w.y <= City.WZ:
			game.map_tap(w)
			accept_event()
