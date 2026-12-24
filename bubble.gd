extends Control
# كلام الناس: فقاعة على الشاشة نفسها، تبقى كاملة وما يغطيها حايط ولا تطلع برّه الشاشة

const MAX := 5

var game: Variant = null
# كل Label3D بيه كلام: نقرا نصه ومكانه، وهو نفسه ما ينرسم
var src: Array = []
var pool: Array = []
# أسماء اللاعبين فوگ راسهم: دائرة المستوى والاسم
var names: Array = []
var draws: Array = []


func setup() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in MAX:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.02, 0.17, 0.21, 0.88)
		s.set_corner_radius_all(14)
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 7
		s.content_margin_bottom = 9
		p.add_theme_stylebox_override("panel", s)
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", game.font)
		l.add_theme_font_size_override("font_size", 23)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
		p.visible = false
		add_child(p)
		pool.append({"p": p, "l": l, "t": "", "of": 0})


func track(l: Label3D) -> Label3D:
	l.layers = 0
	src.append(l)
	return l


func name_tag(l: Label3D) -> Label3D:
	l.layers = 0
	l.set_meta("nm", true)
	l.set_meta("lvl", 1)
	names.append(l)
	return l


func _draw() -> void:
	var f: Font = game.font
	for q in draws:
		var r: Rect2 = q[0]
		# اسم صغير بدون لوحة: دائرة المستوى، وبصفها الاسم بحافة غامقة
		var c: Vector2 = r.position + Vector2(8, r.size.y / 2.0)
		draw_circle(c, 8.0, Color("ffc93c"))
		draw_circle(c, 6.4, Color("083f4a"))
		draw_string(f, c + Vector2(-8, 3.6), str(q[2]), HORIZONTAL_ALIGNMENT_CENTER, 16, 9, Color.WHITE)
		draw_string_outline(f, r.position + Vector2(19, 13), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.02, 0.05, 0.07, 0.85))
		draw_string(f, r.position + Vector2(19, 13), q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


# كل اسم بمكانه، وإذا اثنين تراكبوا الأبعد يصعد فوگ
func _names(used: Array) -> void:
	var cam: Camera3D = game.cam
	var had: bool = not draws.is_empty()
	draws = []
	var k: Vector2 = size / Vector2(game.sv.size)
	var list: Array = []
	for i in range(names.size() - 1, -1, -1):
		var l: Variant = names[i]
		if not is_instance_valid(l):
			names.remove_at(i)
			continue
		if not game.names_on or game.mode != "play" or game.dialog != null or l.text == "" or not l.is_visible_in_tree():
			continue
		var at: Vector3 = l.global_position
		var d: float = cam.global_position.distance_to(at)
		if d > 42.0 or cam.is_position_behind(at):
			continue
		list.append([d, l, at])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q in list:
		var l: Label3D = q[1]
		var w: float = game.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
		var s: Vector2 = cam.unproject_position(q[2]) * k
		if s.x < -40.0 or s.x > size.x + 40.0 or s.y < 0.0 or s.y > size.y:
			continue
		var r := Rect2((s - Vector2(w / 2.0, 20.0)).round(), Vector2(w, 18.0))
		var ok: bool = true
		for turn in 6:
			ok = true
			for u in used:
				if r.grow(2.0).intersects(u):
					r.position.y = u.position.y - r.size.y - 3.0
					ok = false
			if ok:
				break
		# ما إله مكان بدون ما يركب على شي: ما نرسمه
		if not ok or r.position.y < 4.0:
			continue
		used.append(r)
		draws.append([r, l.text, l.get_meta("lvl")])
	if had or not draws.is_empty():
		queue_redraw()


func _process(_dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	var cam: Camera3D = game.cam
	var area: Vector2 = size
	var list: Array = []
	for i in range(src.size() - 1, -1, -1):
		var l: Variant = src[i]
		if not is_instance_valid(l):
			src.remove_at(i)
			continue
		if l.text == "" or not l.is_visible_in_tree():
			continue
		var at: Vector3 = l.global_position
		var d: float = cam.global_position.distance_to(at)
		if d > minf(28.0, maxf(8.0, l.visibility_range_end)) or cam.is_position_behind(at):
			continue
		list.append([d, l, at])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var k: Vector2 = area / Vector2(game.sv.size)
	# لوحات الشاشة نفسها: الفقاعة تنزل جوّاها وما تدخل وراها
	var used: Array = []
	for n in [game.profile, game.nav_box, game.mini, game.clock, game.toast_lbl, game.cash_box, game.chat_box, game.task_lbl]:
		if n.is_visible_in_tree():
			used.append(Rect2(n.position, n.size))
	var fix: Array = used.duplicate()
	for i in MAX:
		var q: Dictionary = pool[i]
		var p: PanelContainer = q["p"]
		if i >= list.size() or game.mode != "play" or game.dialog != null and list[i][0] > 9.0:
			p.visible = false
			continue
		var l: Label3D = list[i][1]
		var lb: Label = q["l"]
		if q["t"] != l.text:
			q["t"] = l.text
			lb.text = l.text
			lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if l.text.length() > 30 else TextServer.AUTOWRAP_OFF
			lb.custom_minimum_size = Vector2(330.0 if l.text.length() > 30 else 0.0, 0.0)
			p.reset_size()
		p.visible = true
		var z: Vector2 = p.get_combined_minimum_size()
		p.size = z
		var s: Vector2 = cam.unproject_position(list[i][2]) * k
		var hi: float = 74.0
		var r: float = area.x - 14.0 if game.dialog == null else area.x * 0.49
		var pos := Vector2(clampf(s.x - z.x / 2.0, 14.0, maxf(14.0, r - z.x)), clampf(s.y - z.y - 24.0, hi, area.y - z.y - 20.0))
		# ما تركب فقاعة فوق الثانية
		for turn in 3:
			for u in used:
				if Rect2(pos, z).grow(3.0).intersects(u):
					pos.y = u.end.y + 5.0
		used.append(Rect2(pos, z))
		fix.append(Rect2(pos, z))
		p.position = pos.round()
	_names(fix)
