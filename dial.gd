extends Control
# عداد السرعة جوّه بالنص: الرقم، البانزين على اليسار، صحة السيارة على اليمين، وشرطات السرعة

const FUEL := Vector2(46, 42)
const FIX := Vector2(254, 42)

var game: Variant = null
var kmh: int = 0
var fuel: float = 1.0
var hp: float = 1.0
var top: float = 180.0
var gear: String = "N"
var own: bool = true
var hot: float = 0.0
var side: int = 0
var tm: float = 0.0


func press(s: int) -> void:
	side = s
	hot = 1.0


func _process(dt: float) -> void:
	if not visible:
		return
	tm += dt
	hot = maxf(0.0, hot - dt * 3.0)
	queue_redraw()


func _col(v: float) -> Color:
	return Color("ff4a38") if v < 0.18 else (Color("ffc93c") if v < 0.45 else Color("62e04a"))


func _ring(c: Vector2, v: float, s: int) -> void:
	var col: Color = _col(v)
	# الفارغ ينبض حتى ينتبهله اللاعب
	var a: float = 1.0 if v > 0.08 else 0.55 + 0.45 * sin(tm * 7.0)
	draw_circle(c, 26.0, Color(0.05, 0.06, 0.07, 0.5))
	draw_arc(c, 23.0, 0, TAU, 44, Color(1, 1, 1, 0.16), 5.0, true)
	if v > 0.01:
		draw_arc(c, 23.0, -PI / 2.0, -PI / 2.0 + TAU * v, 44, Color(col, a), 5.0, true)
	else:
		draw_arc(c, 23.0, 0, TAU, 44, Color(col, a), 5.0, true)
	if hot > 0.0 and side == s:
		draw_arc(c, 28.0, 0, TAU, 44, Color(1.0, 0.82, 0.2, hot), 4.0, true)


func _draw() -> void:
	if game == null:
		return
	var f: Font = game.font
	var w := Color(0.95, 0.96, 0.96)
	draw_set_transform(Vector2(150, 0), 0.0, Vector2.ONE)
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.16, 1), Vector2(158, 0)))
	draw_string_outline(f, Vector2(-60, 54), str(kmh), HORIZONTAL_ALIGNMENT_CENTER, 120, 50, 8, Color(0.03, 0.05, 0.06, 0.75))
	draw_string(f, Vector2(-60, 54), str(kmh), HORIZONTAL_ALIGNMENT_CENTER, 120, 50, w)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string_outline(f, Vector2(76, 58), "كم/س", HORIZONTAL_ALIGNMENT_CENTER, 44, 15, 6, Color(0.03, 0.05, 0.06, 0.75))
	draw_string(f, Vector2(76, 58), "كم/س", HORIZONTAL_ALIGNMENT_CENTER, 44, 15, w)
	var g := StyleBoxFlat.new()
	g.bg_color = Color("ffc93c")
	g.set_corner_radius_all(4)
	draw_style_box(g, Rect2(87, 18, 22, 22))
	draw_string(f, Vector2(87, 35), gear, HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color("16181a"))
	for i in 26:
		var on: bool = float(kmh) / top * 26.0 > i
		draw_rect(Rect2(85 + i * 5.0, 68, 3.4, 9), (Color("62e04a") if i < 17 else (Color("ffc93c") if i < 22 else Color("ff4a38"))) if on else Color(1, 1, 1, 0.22))
	if not own:
		return
	_ring(FUEL, fuel, 0)
	var c: Vector2 = FUEL
	draw_rect(Rect2(c + Vector2(-9, -10), Vector2(12, 20)), w)
	draw_rect(Rect2(c + Vector2(-6, -7), Vector2(6, 5)), Color("262b30"))
	draw_polyline(PackedVector2Array([c + Vector2(3, 1), c + Vector2(7, 2), c + Vector2(7, 8), c + Vector2(10, 7), c + Vector2(10, -4), c + Vector2(6, -8)]), w, 2.4, true)
	_ring(FIX, hp, 1)
	c = FIX
	draw_line(c + Vector2(-8, 8), c + Vector2(4, -4), w, 4.5, true)
	draw_arc(c + Vector2(6, -6), 5.0, -0.3, 4.9, 12, w, 3.4, true)
	draw_line(c + Vector2(8, 8), c + Vector2(2, 2), w, 4.0, true)
	draw_line(c + Vector2(-9, -9), c + Vector2(-3, -3), w, 4.0, true)
	var n: int = game.kit.cans
	for q in [[FUEL, n], [FIX, game.kit.have("tools")]]:
		if q[1] > 0:
			var b: Vector2 = q[0] + Vector2(20, -20)
			draw_circle(b, 10.0, Color("08281c"))
			draw_circle(b, 8.6, Color("5fe3a1"))
			draw_string(f, b + Vector2(-9, 5), str(mini(q[1], 9)), HORIZONTAL_ALIGNMENT_CENTER, 18, 13, Color("08281c"))


# 0 بانزين، 1 تصليح، -1 ولا وحدة
func hit(p: Vector2) -> int:
	if not is_visible_in_tree() or not own:
		return -1
	var q: Vector2 = get_global_transform().affine_inverse() * p
	return 0 if q.distance_to(FUEL) < 36.0 else (1 if q.distance_to(FIX) < 36.0 else -1)
