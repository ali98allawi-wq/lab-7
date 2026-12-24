extends Control
# دائرة المستوى وجوّاها شريط الدم، جوّه الخريطة

var game: Variant = null


func _draw() -> void:
	if game == null:
		return
	var deep := Color("083f4a")
	var f: Font = game.font
	var v: float = clampf(game.life.blood / 100.0, 0.0, 1.0)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(deep, 0.92)
	s.set_corner_radius_all(12)
	draw_style_box(s, Rect2(34, 12, size.x - 34, 42))
	var r := Rect2(72, 23, size.x - 84, 20)
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1, 1, 1, 0.16)
	b.set_corner_radius_all(8)
	draw_style_box(b, r)
	if v > 0.02:
		var q := StyleBoxFlat.new()
		q.bg_color = Color("e8432e") if v > 0.3 else Color("ff2f2f")
		q.set_corner_radius_all(8)
		draw_style_box(q, Rect2(r.position, Vector2(maxf(16.0, r.size.x * v), r.size.y)))
	draw_string(f, Vector2(r.position.x, r.position.y + 16), "الدم %d%%" % roundi(v * 100.0), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color.WHITE)
	var c := Vector2(33, 33)
	draw_circle(c, 32.0, Color.WHITE)
	draw_circle(c, 29.5, deep)
	draw_arc(c, 25.0, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 6.0)
	var k: float = clampf(game.xp / game.xp_need(), 0.0, 1.0)
	if k > 0.01:
		draw_arc(c, 25.0, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color("ffc93c"), 6.0)
	draw_string(f, Vector2(c.x - 24, c.y + 9), str(game.level), HORIZONTAL_ALIGNMENT_CENTER, 48, 25, Color.WHITE)
