extends Control
# عصا المشي: حلقة شفافة، وكرة بيها أربع أسهم. لما يركض تصير أسهمها صفرة لفوگ

var ball: bool = false
var hot: bool = false


func set_hot(h: bool) -> void:
	if h != hot:
		hot = h
		queue_redraw()


func _tri(c: Vector2, d: Vector2, s: float, col: Color) -> void:
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([c + d * s, c - d * s * 0.45 + n * s * 0.95, c - d * s * 0.45 - n * s * 0.95]), col)


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = size.x / 2.0 - 3.0
	if not ball:
		draw_circle(c, r, Color(0.03, 0.05, 0.07, 0.16))
		draw_arc(c, r, 0, TAU, 72, Color(1, 1, 1, 0.50), 3.0, true)
		draw_arc(c, r - 7.0, 0, TAU, 72, Color(1, 1, 1, 0.12), 1.5, true)
		return
	draw_circle(c, r, Color(0.05, 0.06, 0.07, 0.42))
	draw_arc(c, r, 0, TAU, 48, Color("ffd23c") if hot else Color(1, 1, 1, 0.80), 3.0, true)
	if hot:
		for i in 3:
			var y: float = 13.0 - i * 12.0
			draw_polyline(PackedVector2Array([c + Vector2(-14, y + 4), c + Vector2(0, y - 8), c + Vector2(14, y + 4)]), Color(1.0, 0.82, 0.24, 0.55 + 0.22 * i), 5.0, true)
	else:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_tri(c + d * 22.0, d, 8.0, Color(1, 1, 1, 0.85))
