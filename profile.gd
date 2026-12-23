extends Control
# أعلى اليسار: دائرة المستوى مع شريط الخبرة، الاسم، الفلوس، الجوع والعطش

var game: Variant = null


func _bar(x: float, y: float, w: float, v: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, 9), Color(1, 1, 1, 0.2))
	draw_rect(Rect2(x, y, w * clampf(v / 100.0, 0.0, 1.0), 9), Color("e8432e") if v < 20.0 else c)


func _draw() -> void:
	if game == null:
		return
	var deep := Color("083f4a")
	var s := StyleBoxFlat.new()
	s.bg_color = deep
	s.set_corner_radius_all(14)
	draw_style_box(s, Rect2(56, 6, 264, 96))
	var f: Font = game.font
	draw_string(f, Vector2(116, 36), game.pname, HORIZONTAL_ALIGNMENT_RIGHT, 192, 24, Color.WHITE)
	draw_string(f, Vector2(116, 64), game.money(game.cash), HORIZONTAL_ALIGNMENT_RIGHT, 192, 21, Color("ffc93c"))
	# شوكة للجوع وقطرة للعطش
	draw_rect(Rect2(118, 78, 3, 14), Color.WHITE)
	draw_rect(Rect2(113, 76, 2, 7), Color.WHITE)
	draw_rect(Rect2(124, 76, 2, 7), Color.WHITE)
	draw_rect(Rect2(113, 82, 13, 2), Color.WHITE)
	_bar(134, 81, 72, game.hunger, Color("ffb11f"))
	draw_circle(Vector2(222, 87), 5.0, Color("7fd8ff"))
	draw_colored_polygon(PackedVector2Array([Vector2(217.5, 85), Vector2(222, 75), Vector2(226.5, 85)]), Color("7fd8ff"))
	_bar(234, 81, 72, game.thirst, Color("4fc3f7"))
	var c := Vector2(54, 54)
	draw_circle(c, 52.0, Color.WHITE)
	draw_circle(c, 49.0, deep)
	draw_arc(c, 42.0, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 9.0)
	var k: float = clampf(game.xp / game.xp_need(), 0.0, 1.0)
	if k > 0.01:
		draw_arc(c, 42.0, -PI / 2.0, -PI / 2.0 + TAU * k, 48, Color("ffc93c"), 9.0)
	draw_string(f, Vector2(c.x - 34, c.y + 13), str(game.level), HORIZONTAL_ALIGNMENT_CENTER, 68, 36, Color.WHITE)
