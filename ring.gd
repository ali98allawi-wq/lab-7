extends Control
# الدائرة الي تفتحها النقاط: أصحابي القريبين، والحركات

const R1 := 74.0
const R2 := 196.0

var game: Variant = null
var hot: int = -1
var hot_t: float = 0.0


func c0() -> Vector2:
	return size / 2.0


# -1 برّه، 0 الإغلاق، 1 الشخصية (يسار)، 2 الحركات (يمين)
func at(p: Vector2) -> int:
	var d: Vector2 = p - c0()
	if d.length() < R1:
		return 0
	if d.length() > R2:
		return -1
	return 1 if d.x < 0.0 else 2


func _process(dt: float) -> void:
	if hot_t > 0.0:
		hot_t -= dt
		queue_redraw()
		if hot_t <= 0.0:
			_go(hot)


func _go(k: int) -> void:
	game.close_now()
	match k:
		1:
			game.deal.open_people.call_deferred()
		2:
			if game._can_dance():
				game.panels.moves.call_deferred()
			else:
				game.toast("الحركات وأنت واگف على رجليك")


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hot_t <= 0.0:
		accept_event()
		tap(at(e.position))


func tap(k: int) -> void:
	game.sounds.hit("click")
	hot = maxi(k, 0)
	hot_t = 0.13
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = c0()
	draw_circle(c, R2, Color(0.06, 0.07, 0.08, 0.58))
	if hot_t > 0.0 and hot > 0:
		var p := PackedVector2Array()
		var a0: float = PI / 2.0 if hot == 1 else -PI / 2.0
		for i in 25:
			p.append(c + Vector2.from_angle(a0 + PI * i / 24.0) * R2)
		for i in 25:
			p.append(c + Vector2.from_angle(a0 + PI - PI * i / 24.0) * R1)
		draw_colored_polygon(p, Color(1.0, 0.82, 0.2, 0.35))
	draw_arc(c, R2, 0, TAU, 96, Color(1, 1, 1, 0.55), 2.0, true)
	draw_circle(c, R1, Color(0.32, 0.35, 0.37, 0.75))
	draw_arc(c, R1, 0, TAU, 72, Color("ffd23c") if hot == 0 and hot_t > 0.0 else Color(1, 1, 1, 0.55), 2.0, true)
	for s in [-1.0, 1.0]:
		draw_line(c + Vector2(0, R1 * s), c + Vector2(0, R2 * s), Color(1, 1, 1, 0.45), 2.0)
