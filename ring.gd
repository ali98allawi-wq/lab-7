extends Control
# الدائرة الي تفتحها النقاط: أصحابي والحركات، وبالسيارة المفتاح واللايت والراديو.
# mode "radio": نفس الدائرة بس إذاعات، كل وحدة رمز ورقم

const IconPad = preload("res://icon_pad.gd")
const R1 := 70.0
const R2 := 204.0

var game: Variant = null
var mode: String = ""
var hot: int = -1
var hot_t: float = 0.0
# كل قطعة: [رقمها، الأيقونة، الكتابة، مضوية]
var items: Array = []
var pads: Array = []
var low: Array = []


func c0() -> Vector2:
	return size / 2.0


func setup() -> void:
	items = []
	if mode == "radio":
		for i in game.sounds.FM.size():
			items.append([i + 1, game.sounds.FM[i][2], game.sounds.FM[i][1], false])
	else:
		items = [[1, "face", "أصحابي", false], [2, "smile", "الحركات", false]]
		if game.in_car:
			var bike: bool = game.my_car()["k"] == "bike"
			if not bike:
				items.append([3, "key", "المفتاح", false])
			items.append([4, "lamp", "اللايت", false])
			if not bike:
				items.append([5, "radio", "الراديو", false])
	var n: int = items.size()
	for i in n:
		var a: float = mid(i)
		var z: float = 88.0 if n <= 5 else 70.0
		var c: Vector2 = c0() + Vector2.from_angle(a) * ((R1 + R2) / 2.0 + 2.0) - Vector2(0, 12)
		var k: IconPad = _pad(items[i][1], c, z)
		pads.append(k)
		var l: Label = game._label(self, items[i][2], 19 if mode == "" else 16, Color.WHITE)
		l.size = Vector2(120, 26)
		l.position = c + Vector2(-60, z / 2.0 - 7.0 if n <= 5 else 24.0)
	_pad("cross", c0() - Vector2(0, 10), 50.0)
	var cl: Label = game._label(self, "إغلاق", 17, Color.WHITE)
	cl.size = Vector2(100, 24)
	cl.position = c0() + Vector2(-50, 18)
	if mode == "radio":
		# تحت الدائرة: أنصي، أغاني الجهاز، أعلي
		for q in [["quieter", -96.0], ["phone", 0.0], ["louder", 96.0]]:
			var k: IconPad = _pad(q[0], c0() + Vector2(q[1], R2 + 52.0), 66.0)
			k.bare = false
			k.round = true
			low.append(k)
	_lit()


func _pad(ic: String, c: Vector2, z: float) -> IconPad:
	var k: IconPad = IconPad.new()
	k.kind = ic
	k.bare = true
	k.fit = true
	k.size = Vector2(z, z)
	k.position = c - k.size / 2.0
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(k)
	return k


# الي شغال هسه يصير أصفر
func _lit() -> void:
	for i in items.size():
		var on: bool = false
		if mode == "radio":
			on = game.radio_on and not game.music.on and game.radio_st == i
		else:
			match items[i][0]:
				3:
					on = game.engine_on()
				4:
					on = game.lamp() > 0.3
				5:
					on = game.music.has()
		pads[i].lit = on
		pads[i].queue_redraw()


func mid(i: int) -> float:
	return -PI / 2.0 + TAU * (i - 0.5) / items.size() if items.size() < 6 else -PI / 2.0 + TAU * i / items.size()


# -1 برّه، 0 الإغلاق، وغيرها رقم القطعة
func at(p: Vector2) -> int:
	var d: Vector2 = p - c0()
	if d.length() < R1:
		return 0
	if d.length() > R2:
		return -1
	var best: int = 0
	var bd: float = 9.0
	for i in items.size():
		var a: float = absf(angle_difference(d.angle(), mid(i)))
		if a < bd:
			bd = a
			best = items[i][0]
	return best


func _process(dt: float) -> void:
	if hot_t > 0.0:
		hot_t -= dt
		queue_redraw()
		if hot_t <= 0.0:
			_go(hot)


func _go(k: int) -> void:
	if mode == "radio":
		if k <= 0:
			game.close_now()
		else:
			# تبقى مفتوحة حتى يجرب ويسمع
			game.music.station(k - 1)
			_lit()
		return
	if k == 5:
		game._open_ring("radio")
		return
	game.close_now()
	match k:
		1:
			game.deal.open_people.call_deferred()
		2:
			if game._can_dance():
				game.panels.moves.call_deferred()
			else:
				game.toast("الحركات وأنت واگف على رجليك")
		3:
			if absf(game.v) > 3.0:
				game.toast("وقّف السيارة أول")
			else:
				game.engine(not game.engine_on())
		4:
			game.toggle_light()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and hot_t <= 0.0:
		accept_event()
		for i in low.size():
			if low[i].get_rect().grow(10.0).has_point(e.position):
				low[i].press()
				if i == 1:
					game.music.open.call_deferred()
				else:
					game.music.louder(-0.1 if i == 0 else 0.1)
				return
		tap(at(e.position))


func tap(k: int) -> void:
	game.sounds.hit("click")
	hot = maxi(k, 0)
	hot_t = 0.13
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = c0()
	var n: int = items.size()
	draw_circle(c, R2, Color(0.06, 0.07, 0.08, 0.62))
	var half: float = PI / maxi(n, 1)
	if hot_t > 0.0 and hot > 0:
		for i in n:
			if items[i][0] != hot:
				continue
			var p := PackedVector2Array()
			for q in 17:
				p.append(c + Vector2.from_angle(mid(i) - half + 2.0 * half * q / 16.0) * R2)
			for q in 17:
				p.append(c + Vector2.from_angle(mid(i) + half - 2.0 * half * q / 16.0) * R1)
			draw_colored_polygon(p, Color(1.0, 0.82, 0.2, 0.35))
	draw_arc(c, R2, 0, TAU, 96, Color(1, 1, 1, 0.55), 2.0, true)
	draw_circle(c, R1, Color(0.32, 0.35, 0.37, 0.75))
	draw_arc(c, R1, 0, TAU, 72, Color("ffd23c") if hot == 0 and hot_t > 0.0 else Color(1, 1, 1, 0.55), 2.0, true)
	for i in n:
		var d := Vector2.from_angle(mid(i) + half)
		draw_line(c + d * R1, c + d * R2, Color(1, 1, 1, 0.4), 2.0, true)
