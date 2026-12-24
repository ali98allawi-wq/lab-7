extends Control
# سحب الغرض من الجنطة على الشخص أو السيارة: دائرة خضرة بالمكان الصح، وحمرة بالغلط

const IconPad = preload("res://icon_pad.gd")
const GREEN := Color("35d07f")
const RED := Color("f0432f")

var game: Variant = null
# المربعات: [الزر، رقم الغرض، الأيقونة]
var tiles: Array = []
var zone: ScrollContainer
var done: Callable
var finger: int = -1
var id: String = ""
var on: bool = false
var from: Vector2
var at: Vector2
var pic: IconPad
var tag: Label


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic = IconPad.new()
	pic.bare = true
	pic.size = Vector2(84, 84)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.visible = false
	add_child(pic)
	tag = game._label(self, "", 21, Color.WHITE)
	tag.size = Vector2(200, 34)
	tag.add_theme_color_override("font_outline_color", Color("0b1216"))
	tag.add_theme_constant_override("outline_size", 9)
	tag.visible = false


# مكان الهدف على الشاشة
func _spot(w: Vector3) -> Vector2:
	if game.cam.is_position_behind(w):
		return Vector2(-999, -999)
	return game.cam.unproject_position(w) * (size.x / float(game.sv.size.x))


func me_at() -> Vector2:
	return car_at() if game.in_car else _spot(game.me_node.global_position + Vector3(0, 1.05, 0))


func car_at() -> Vector2:
	return _spot(Vector3(game.car_x, 0.8, game.car_z))


# 0 ماكو شي تحت الإصبع، 1 المكان الصح، -1 المكان الغلط
func over(p: Vector2) -> int:
	var for_car: bool = id == "can" or id == "tools"
	var m: bool = p.distance_to(me_at()) < 105.0
	var c: bool = p.distance_to(car_at()) < 150.0 and game.kit.near_car()
	if game.in_car:
		return 1 if c or m else 0
	if m and c:
		return 1
	if m:
		return -1 if for_car else 1
	if c:
		return 1 if for_car else -1
	return 0


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and finger < 0:
			if zone == null or not zone.get_global_rect().has_point(e.position):
				return
			for q in tiles:
				if q[0].get_global_rect().has_point(e.position):
					finger = e.index
					id = q[1]
					pic.set_kind(q[2])
					from = e.position
		elif not e.pressed and e.index == finger:
			finger = -1
			if on:
				var k: int = over(e.position)
				_stop()
				get_viewport().set_input_as_handled()
				if k == 1:
					game.kit.put(id)
				elif k == -1:
					game.toast("ما يصير هنا")
				done.call_deferred()
	elif e is InputEventScreenDrag and e.index == finger:
		var d: Vector2 = e.position - from
		# لليسار يعني يسحب الغرض، ولفوگ وجوّه يعني يقلّب القائمة
		if not on and d.x < -18.0 and absf(d.x) > absf(d.y):
			on = true
			pic.visible = true
			tag.visible = true
			game.sounds.hit("click")
		elif not on and absf(d.y) > 24.0:
			finger = -1
		if on:
			at = e.position
			get_viewport().set_input_as_handled()
			_move()
	elif on and e is InputEventMouse:
		get_viewport().set_input_as_handled()


func _stop() -> void:
	on = false
	pic.visible = false
	tag.visible = false
	queue_redraw()


func _move() -> void:
	pic.position = at - Vector2(42, 74)
	var k: int = over(at)
	tag.text = ["", "استخدام", "ما يصير هنا"][k]
	tag.position = at + Vector2(-100, 34)
	queue_redraw()


func _process(_dt: float) -> void:
	if on:
		_move()


func _draw() -> void:
	if not on:
		return
	var k: int = over(at)
	var for_car: bool = id == "can" or id == "tools"
	# مكان الغرض الصح ينور
	var t: Vector2 = car_at() if for_car else me_at()
	if not for_car or game.kit.near_car():
		var u: float = fmod(game.tm * 0.9, 1.0)
		draw_arc(t, 52.0 + 26.0 * u, 0, TAU, 40, Color(GREEN, 0.8 * (1.0 - u)), 4.0, true)
	var c: Color = [Color(0.05, 0.06, 0.07), GREEN, RED][k]
	draw_circle(at - Vector2(0, 32), 52.0, Color(c, 0.42 if k == 0 else 0.5))
	draw_arc(at - Vector2(0, 32), 52.0, 0, TAU, 48, Color(1, 1, 1, 0.7) if k == 0 else c, 4.0, true)
