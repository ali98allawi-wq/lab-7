extends Control
# أزرار مرسومة: دواسات، ترس، راديو، هورن، باب

var kind: String = "gas"
var down: bool = false
var lit: bool = false
var value: float = 1.0


func set_down(d: bool) -> void:
	if d != down:
		down = d
		queue_redraw()


func _box(r: Rect2, c: Color, rad: int, border: Color = Color.TRANSPARENT, bw: int = 0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rad)
	s.border_color = border
	s.set_border_width_all(bw)
	draw_style_box(s, r)


func _draw() -> void:
	if kind == "gas" or kind == "brake":
		_pedal()
		return
	if kind == "fuel":
		_box(Rect2(Vector2.ZERO, size), Color("083f4a"), 10)
		_box(Rect2(34, 9, size.x - 44, size.y - 18), Color(1, 1, 1, 0.2), 4)
		if value > 0.02:
			_box(Rect2(34, 9, (size.x - 44) * value, size.y - 18), Color("e8432e") if value < 0.2 else Color("ffc93c"), 4)
		draw_rect(Rect2(10, 7, 11, size.y - 13), Color.WHITE)
		draw_rect(Rect2(12, 9, 7, 5), Color("083f4a"))
		draw_line(Vector2(21, 10), Vector2(26, 14), Color.WHITE, 2.5)
		draw_line(Vector2(26, 14), Vector2(26, size.y - 8), Color.WHITE, 2.5)
		return
	var c: Vector2 = size / 2.0
	_box(Rect2(Vector2.ZERO, size), Color("083f4a"), 16, Color(1, 1, 1, 0.35), 2)
	var w := Color("ffc93c") if lit else Color.WHITE
	match kind:
		"gear":
			for i in 8:
				var d := Vector2.from_angle(i * PI / 4.0)
				draw_line(c + d * 10.0, c + d * 20.0, w, 7.0)
			draw_circle(c, 14.0, w)
			draw_circle(c, 6.0, Color("083f4a"))
		"radio":
			_box(Rect2(c.x - 20, c.y - 8, 40, 26), w, 5)
			draw_line(Vector2(c.x - 12, c.y - 8), Vector2(c.x + 12, c.y - 20), w, 3.0)
			draw_circle(Vector2(c.x - 9, c.y + 5), 7.0, Color("083f4a"))
			for i in 3:
				draw_line(Vector2(c.x + 3, c.y - 1 + i * 6), Vector2(c.x + 15, c.y - 1 + i * 6), Color("083f4a"), 2.5)
		"horn":
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 18, c.y - 7), Vector2(c.x - 6, c.y - 7), Vector2(c.x + 8, c.y - 17), Vector2(c.x + 8, c.y + 17), Vector2(c.x - 6, c.y + 7), Vector2(c.x - 18, c.y + 7)]), w)
			draw_arc(Vector2(c.x + 8, c.y), 10.0, -0.9, 0.9, 10, w, 3.0)
			draw_arc(Vector2(c.x + 8, c.y), 17.0, -0.8, 0.8, 12, w, 3.0)


# دواسة معدنية بخطوط مطاط سودة
func _pedal() -> void:
	var off: float = 8.0 if down else 0.0
	var r := Rect2(Vector2(6, 4 + off), size - Vector2(12, 16))
	_box(Rect2(Vector2(6, 12), size - Vector2(12, 14)), Color(0, 0, 0, 0.45), 16)
	_box(r, Color("7f8d93") if down else Color("a9b6bb"), 16, Color("e4ecee"), 3)
	_box(r.grow(-11.0), Color("2a363b"), 9)
	var g: Rect2 = r.grow(-18.0)
	var n: int = 7 if kind == "gas" else 4
	var step: float = g.size.y / n
	for i in n:
		_box(Rect2(g.position.x, g.position.y + i * step + step * 0.2, g.size.x, step * 0.5), Color("5d6d74"), 4)
