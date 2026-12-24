extends Control
# أزرار اللمس: عصا على اليسار، أزرار على اليمين. نفس مكان اليد بالسيارة

signal tap(k: String)
var font: Font
var driving: bool = false
var stick := Vector2.ZERO
var look := Vector2.ZERO
var held: Dictionary = {}
var fingers: Dictionary = {}
var can_ride: bool = false
var speed: int = 0
var info: String = ""
var run_lock: bool = false
var near_wall: bool = false
const SR := 92.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()
	get_viewport().size_changed.connect(_fit)


# حجم الشاشة الحقيقي: بدونه الأزرار تروح برّه الشاشة
func _fit() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	queue_redraw()


func spots() -> Dictionary:
	var w: float = size.x
	var h: float = size.y
	if driving:
		return {"left": [Vector2(118, h - 128), 58.0], "right": [Vector2(268, h - 128), 58.0], "gas": [Vector2(w - 104, h - 150), 66.0], "brake": [Vector2(w - 252, h - 108), 56.0], "hand": [Vector2(w - 262, h - 246), 42.0], "exit": [Vector2(w - 70, h - 300), 40.0], "back": [Vector2(w - 56, 56), 32.0]}
	var d: Dictionary = {"jump": [Vector2(w - 108, h - 120), 58.0], "run": [Vector2(w - 240, h - 96), 46.0], "back": [Vector2(w - 56, 56), 32.0]}
	if can_ride:
		d["ride"] = [Vector2(w - 92, h - 262), 48.0]
	return d


func base() -> Vector2:
	return Vector2(168, size.y - 168)


func _input(e: InputEvent) -> void:
	var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
	if e is InputEventScreenTouch:
		var p: Vector2 = inv * e.position
		if e.pressed:
			var s: Dictionary = spots()
			for k in s:
				if p.distance_to(s[k][0]) < s[k][1] * 1.18:
					fingers[e.index] = [k, p]
					held[k] = true
					tap.emit(k)
					queue_redraw()
					return
			if not driving and p.x < size.x * 0.42 and p.y > size.y * 0.35:
				fingers[e.index] = ["stick", base() if p.distance_to(base()) < 150.0 else p]
				_stick(p, fingers[e.index][1])
			else:
				fingers[e.index] = ["look", p]
		elif fingers.has(e.index):
			var k: String = fingers[e.index][0]
			fingers.erase(e.index)
			held.erase(k)
			if k == "stick":
				stick = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var p: Vector2 = inv * e.position
		var f: Array = fingers[e.index]
		if f[0] == "stick":
			_stick(p, f[1])
		elif f[0] == "look":
			look += p - Vector2(f[1])
			f[1] = p
		elif driving and (f[0] == "left" or f[0] == "right"):
			# ينزلق الإصبع من سهم لسهم بدون ما يرفعه
			var k2: String = "left" if p.x < 193.0 else "right"
			if k2 != f[0]:
				held.erase(f[0])
				held[k2] = true
				f[0] = k2
		queue_redraw()


func _stick(p: Vector2, b: Vector2) -> void:
	stick = ((p - b) / SR).limit_length(1.0)


func clear() -> void:
	fingers = {}
	held = {}
	stick = Vector2.ZERO


func _ring(c: Vector2, r: float, on: bool) -> void:
	draw_circle(c, r, Color(0.05, 0.06, 0.07, 0.50 if on else 0.26))
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.75 if on else 0.32), 2.0, true)


func _word(c: Vector2, t: String, s: int, col: Color = Color(1, 1, 1, 0.92)) -> void:
	var z: Vector2 = font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, s)
	draw_string(font, c + Vector2(-z.x / 2.0, s * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)


func _draw() -> void:
	var w := Color(1, 1, 1, 0.92)
	var s: Dictionary = spots()
	for k in s:
		var c: Vector2 = s[k][0]
		var r: float = s[k][1]
		_ring(c, r, held.has(k) or (k == "run" and run_lock))
		match k:
			"left", "right":
				var d: float = -1.0 if k == "left" else 1.0
				draw_polyline(PackedVector2Array([c + Vector2(-9 * d, -19), c + Vector2(11 * d, 0), c + Vector2(-9 * d, 19)]), w, 7.0, true)
			"gas":
				_pedal(c, 24, 72)
			"brake":
				_pedal(c, 52, 36)
			"hand":
				draw_arc(c, 17, 0, TAU, 32, w, 3.0, true)
				_word(c, "P", 22)
			"jump":
				if near_wall:
					draw_polyline(PackedVector2Array([c + Vector2(-20, 20), c + Vector2(4, 20), c + Vector2(4, -8), c + Vector2(24, -8)]), w, 5.0, true)
					draw_polyline(PackedVector2Array([c + Vector2(-16, 0), c + Vector2(-8, -12), c + Vector2(0, 0)]), w, 4.0, true)
				else:
					draw_polyline(PackedVector2Array([c + Vector2(-18, 4), c + Vector2(0, -16), c + Vector2(18, 4)]), w, 6.0, true)
					draw_line(c + Vector2(-16, 18), c + Vector2(16, 18), w, 5.0, true)
			"run":
				for i in 2:
					var o := Vector2(-10 + i * 16, 0)
					draw_polyline(PackedVector2Array([c + o + Vector2(-6, -13), c + o + Vector2(7, 0), c + o + Vector2(-6, 13)]), w, 5.0, true)
			"ride", "exit":
				_word(c, "اركب" if k == "ride" else "انزل", 21)
			"back":
				_word(c, "رجّع", 15)
	if not driving:
		var b: Vector2 = base()
		for f in fingers.values():
			if f[0] == "stick":
				b = f[1]
		_ring(b, SR, stick.length() > 0.88)
		# الحد بين المشي والهرولة
		draw_arc(b, SR * 0.54, 0, TAU, 40, Color(1, 1, 1, 0.14), 1.5, true)
		draw_circle(b + stick * SR, 34, Color(1, 1, 1, 0.45))
	else:
		_word(Vector2(size.x / 2.0, size.y - 62), str(speed), 46)
		_word(Vector2(size.x / 2.0, size.y - 26), "كم/س", 16, Color(1, 1, 1, 0.7))
	draw_string(font, Vector2(18, 26), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.75))


func _pedal(c: Vector2, a: float, b: float) -> void:
	var r := Rect2(c - Vector2(a, b) / 2.0, Vector2(a, b))
	draw_rect(r, Color(1, 1, 1, 0.85), true)
	var y: float = r.position.y + 7
	while y < r.end.y - 4:
		draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y), Color(0.1, 0.1, 0.1, 0.7), 2.5)
		y += 8
