extends Node3D
# البارك: علامات P بالساحات وبعض الشوارع. توگف عليها تطلع سياراتك: استدعاء أو وين وگفت

const Cars = preload("res://cars.gd")
const Buf = preload("res://meshbuf.gd")
const C := 140.0
const FEE := 50
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
# بارك بأرض الميناء والساحل والمطار
const YARD := [[1500.0, 2150.0, "الميناء"], [3090.0, 765.0, "الميناء الشمالي"], [1720.0, 2945.0, "الميناء الجنوبي"], [3140.0, 2120.0, "حي النهر"], [3362.0, 1702.0, "الكورنيش"]]

var game: Variant = null
# {p مكان الوگوف، c مكان السيارة، h اتجاهها}
var spots: Array = []
var mesh: ArrayMesh
var glow: ArrayMesh
var on_spot: int = -1
# نبض مكان السيارة بالخريطة: ثواني باقية
var pulse: float = 0.0
# سياراتي الثانية الي بقت بالشارع: رقمها -> مجسمها
var out: Dictionary = {}
var tm: float = 0.0
var pick: int = 0


func setup() -> void:
	for p in game.city.places:
		var s: Dictionary = _yard(p)
		if not s.is_empty():
			spots.append(s)
	for q in YARD:
		for t in 40:
			var w := Vector2(q[0] + (t % 8) * 4.0 - 14.0, q[1] + (t / 8) * 5.0 - 10.0)
			var y: float = game.ground_y(w)
			if absf(y) < 0.3 and absf(game.ground_y(w + Vector2(4.2, 2.6)) - y) < 0.1 and absf(game.ground_y(w + Vector2(4.2, -2.6)) - y) < 0.1 and _free(w, 1.4) and _free(w + Vector2(4.2, 0), 2.4):
				spots.append({"p": w, "c": w + Vector2(4.2, 0), "h": 0.0, "n": q[2]})
				break
	_meshes()
	for s in spots:
		var n := Node3D.new()
		n.position = Vector3(s["p"].x, game.ground_y(s["p"]), s["p"].y)
		add_child(n)
		for m in [mesh, glow]:
			var i := MeshInstance3D.new()
			i.mesh = m
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.visibility_range_end = 75.0 if m == mesh else 45.0
			n.add_child(i)
			if m == mesh:
				s["i"] = i


# مكان فارغ بساحة المحل: للواگف وللسيارة يمه
func _yard(p: Dictionary) -> Dictionary:
	var dz: float = p["door"]["z"] if p.has("door") else float(p["z"]) + 8.0
	for z in [16.0, 13.0, 19.0, 10.0, 22.0]:
		for x in [22.0, -22.0, 28.0, -28.0, 34.0, -34.0, 16.0, -16.0]:
			var s: float = signf(x)
			var a := Vector2(p["x"] + x, dz + z)
			var b := Vector2(p["x"] + x + 4.2 * s, dz + z)
			if a.y > float(p["rz"]) - 13.0:
				continue
			if _free(a, 1.4) and _free(b, 1.6) and _free(b + Vector2(0, 2.0), 1.5) and _free(b - Vector2(0, 2.0), 1.5):
				return {"p": a, "c": b, "h": 0.0, "n": p["n"]}
	return {}


func _free(q: Vector2, r: float) -> bool:
	return game._hit(q.x, q.y, r, 2).z == 0.0


func _meshes() -> void:
	var o := Buf.new()
	# حرف P ثخين بحافة غامقة
	for k in 2:
		var d: float = 0.0 if k == 0 else 0.07
		var col: String = "f3f5f5" if k == 0 else "16181a"
		var z: float = 0.20 if k == 0 else 0.16
		for q in [[-0.30, 0.0, 0.26, 1.5], [0.04, 1.26, 0.44, 0.24], [0.04, 0.62, 0.44, 0.24], [0.30, 0.72, 0.24, 0.68]]:
			o.box(q[0], 2.0 + q[1] - d, 0, q[2] + d * 2.0, q[3] + d * 2.0, z, col)
	mesh = o.mesh(game.city.mat)
	# عمود ضوء خفيف حول المكان
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a: float = TAU * i / 32.0
		var b: float = TAU * (i + 1) / 32.0
		var v: Array = [Vector3(cos(a), 0.05, sin(a)) * Vector3(1.35, 1, 1.35), Vector3(cos(b), 0.05, sin(b)) * Vector3(1.35, 1, 1.35)]
		for t in [[0, 0.0], [1, 0.0], [1, 1.0], [0, 0.0], [1, 1.0], [0, 1.0]]:
			st.set_color(Color(1, 1, 1, 0.42 * (1.0 - t[1])))
			st.add_vertex(v[t[0]] + Vector3(0, t[1] * 0.95, 0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow = st.commit()
	glow.surface_set_material(0, m)


func reset() -> void:
	for i in out:
		if is_instance_valid(out[i]):
			out[i].queue_free()
	out = {}
	on_spot = -1
	pulse = 0.0


func _process(dt: float) -> void:
	if game == null or not game.ready_ok or game.mode != "play":
		return
	pulse = maxf(0.0, pulse - dt)
	tm += dt
	var p: Vector2 = game.pos2()
	for s in spots:
		if absf(s["p"].x - p.x) < 60.0 and absf(s["p"].y - p.y) < 60.0:
			s["i"].rotation.y = tm * 0.9
	if Engine.get_process_frames() % 12 == 0:
		_cars(p)
	# الوگوف على العلامة يفتح القائمة مرة وحدة، ولازم يطلع منها حتى تنفتح ثاني
	var now: int = -1
	if not game.in_car:
		for i in spots.size():
			if spots[i]["p"].distance_to(p) < 1.35:
				now = i
	if now != on_spot:
		if now < 0 or (game.dialog == null and can()):
			on_spot = now
			if now >= 0:
				pick = game.cur
				open()


func can() -> bool:
	return not game.in_car and game.ent.is_empty() and game.buddy.st == "" and not game.rides.on_boat() and not game.life.busy() and not game.scene.on and game.me_path.is_empty() and game.wash.hold == ""


# ============ سياراتي الي بالشارع ============

func _cars(p: Vector2) -> void:
	for i in out.keys():
		if i >= game.garage.size() or i == game.cur or not game.garage[i].has("at") or _where(i).distance_to(p) > 95.0:
			if is_instance_valid(out[i]):
				out[i].queue_free()
			out.erase(i)
	for i in game.garage.size():
		if i != game.cur and game.garage[i].has("at") and not out.has(i) and _where(i).distance_to(p) < 80.0:
			var n: Node3D = game.cars.make_player(game.garage[i], game.menus.look(), 1)
			n.get_meta("driver").visible = false
			game.add_child(n)
			n.position = Vector3(_where(i).x, game.ground_y(_where(i)) + 0.01, _where(i).y)
			n.rotation.y = float(game.garage[i]["at"][2])
			out[i] = n
			return


# وين هاي السيارة هسه. الي ما عدها مكان بالشارع فهي بكراج حويدر
func _where_of(c: Dictionary) -> Vector2:
	if c.has("at") and c["at"] is Array and c["at"].size() >= 3:
		return Vector2(float(c["at"][0]), float(c["at"][1]))
	var h: Dictionary = game.city.places[0]
	return Vector2(h["x"] + 3.0, h["z"] + 12.0)


func _where(i: int) -> Vector2:
	if i == game.cur:
		return Vector2(game.car_x, game.car_z)
	var c: Dictionary = game.garage[i]
	if c.has("at") and c["at"] is Array and c["at"].size() >= 3:
		return Vector2(float(c["at"][0]), float(c["at"][1]))
	var h: Dictionary = game.city.places[0]
	return Vector2(h["x"] + 3.0, h["z"] + 12.0)


func boxes() -> Array:
	var l: Array = []
	for i in out:
		if is_instance_valid(out[i]):
			var d: Dictionary = Cars.DATA[game.garage[i]["k"]]
			l.append([out[i].position.x, out[i].position.z, out[i].rotation.y, d["l"], d["w"], 0.0, game.garage[i]["k"]])
	return l


# أقرب سيارة إلي واگفة بالشارع يمي، غير الي وياي
func near() -> int:
	var p: Vector2 = game.pos2()
	var best: int = -1
	var bd: float = p.distance_to(Vector2(game.car_x, game.car_z))
	for i in out:
		var d: float = p.distance_to(_where(i))
		if d < minf(bd, 2.4 + float(Cars.DATA[game.garage[i]["k"]]["l"])):
			bd = d
			best = i
	return best


# أبدّل على سيارة واگفة بالشارع، والي وياي تبقى بمكانها
func swap(i: int) -> void:
	leave()
	var a: Array = game.garage[i]["at"]
	game.garage[i].erase("at")
	if out.has(i):
		out[i].queue_free()
		out.erase(i)
	game.take_car(i, Vector2(float(a[0]), float(a[1])), float(a[2]))


# السيارة الحالية تبقى واگفة وين ما هي
func leave() -> void:
	game.garage[game.cur]["at"] = [snappedf(game.car_x, 0.01), snappedf(game.car_z, 0.01), snappedf(game.car_h, 0.001)]


# ============ الاستدعاء ============

func _busy_spot(s: Dictionary, me: int) -> bool:
	var l: Array = game.net.car_boxes() + boxes()
	if me != game.cur:
		l.append([game.car_x, game.car_z])
	for t in game.traffic:
		if t["id"] >= 0:
			l.append([t["x"], t["z"]])
	for b in l:
		if Vector2(b[0], b[1]).distance_to(s["c"]) < 4.6:
			return true
	return false


func nearest(i: int) -> Dictionary:
	var p: Vector2 = game.pos2()
	var best: Dictionary = {}
	var bd: float = 1e9
	for s in spots:
		var d: float = s["p"].distance_to(p)
		if d < bd and not _busy_spot(s, i):
			bd = d
			best = s
	return best


func summon(i: int) -> void:
	if i < 0 or i >= game.garage.size() or not can():
		return
	if game.jobs.active() or game.deal.held() or not game.deal.race.is_empty():
		game.toast("خلّص شغلك أو سباقك أول")
		return
	var s: Dictionary = nearest(i)
	if s.is_empty():
		game.toast("كل الباركات القريبة مليانة")
		return
	if not game.pay(FEE):
		return
	if game.buddy.towed():
		game.buddy._tie_all(game.buddy.me(), game.buddy.ropes[game.buddy.me()], false)
	if i != game.cur:
		leave()
	game.garage[i].erase("at")
	if out.has(i):
		out[i].queue_free()
		out.erase(i)
	game.close_now()
	game.take_car(i, s["c"], s["h"])
	game.car_x = s["c"].x
	game.car_z = s["c"].y
	game.sounds.hit("cash")
	pulse = 25.0
	show_way(i)
	game.toast("سيارتك وصلت، بارك %s" % s["n"])
	game._save()


func show_way(i: int) -> void:
	var w: Vector2 = _where(i)
	if w.distance_to(game.pos2()) < 18.0:
		return
	game.nav.set_point(w.x, w.y)
	game.nav.target["n"] = "سيارتك"
	game.nav.target["p"] = w
	game.nav.update(game.pos2())


# ============ القائمة ============

func open() -> void:
	pick = clampi(pick, 0, game.garage.size() - 1)
	var box: VBoxContainer = game._open("البارك", false, game.close_now)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var pg: VBoxContainer = game._scroll(row)
	pg.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pg.get_parent().size_flags_stretch_ratio = 1.75
	var gr: GridContainer = game._grid(pg, 3)
	for i in game.garage.size():
		var n: int = i
		var c: Dictionary = game.garage[i]
		var b: Button = game._button(gr, "", Color.WHITE, func() -> void:
			pick = n
			open())
		b.name = "car_%d" % i
		b.custom_minimum_size = Vector2(0, 176)
		for st in ["normal", "hover", "pressed"]:
			var sb: StyleBoxFlat = game._style(Color("2a3138") if pick != i else Color("37414a"), 10, 3 if pick == i else 1)
			sb.border_color = GOLD if pick == i else Color("55616b")
			b.add_theme_stylebox_override(st, sb)
		_pic(b, c, Rect2(8, 32, -8, -34))
		var t: Label = game._label(b, game.trade.title(c), 21, GOLD if pick == i else TXT)
		t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		t.offset_top = 5.0
		t.offset_bottom = 34.0
		var w: Label = game._label(b, "وياك" if i == game.cur else ("بالشارع" if c.has("at") else "بكراج حويدر"), 17, SUB)
		w.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		w.offset_top = -30.0
		w.offset_bottom = -4.0
	var c: Dictionary = game.garage[pick]
	var side := PanelContainer.new()
	var ps: StyleBoxFlat = game._style(Color("2b2f33"), 14, 2)
	ps.border_color = Color("55616b")
	ps.set_content_margin_all(14)
	side.add_theme_stylebox_override("panel", ps)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	side.add_child(v)
	game._label(v, game.trade.title(c), 30, GOLD)
	var hold := Control.new()
	hold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hold.custom_minimum_size = Vector2(0, 150)
	v.add_child(hold)
	_pic(hold, c, Rect2(0, 0, 0, 0))
	for q in [["البانزين", 1.0 if c["k"] == "bike" else c["f"]], ["صحة السيارة", c["b"]], ["النظافة", c["d"]]]:
		var r: HBoxContainer = game._hbox(v)
		var l: Label = game._label(r, q[0], 20, SUB)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		game._label(r, "%d%%" % roundi(float(q[1]) * 100.0), 22, TXT)
	game._label(v, "بعيدة عنك %s" % game._dist_text(_where(pick).distance_to(game.pos2())), 20, SUB)
	var b1: Button = game._button(v, "تعيين الإحداثيات", Color("3f5560"), func() -> void:
		var w: Vector2 = _where(pick)
		game.close_now()
		pulse = 25.0
		if w.distance_to(game.pos2()) < 18.0:
			game.toast("سيارتك يمّك")
		else:
			show_way(pick)
			game.toast("اتبع الأسهم الصفرة لسيارتك"))
	b1.name = "gps"
	b1.custom_minimum_size.y = 58
	var b2: Button = game._button(v, "استدعاء، %s" % game.money(FEE), RED, func() -> void:
		summon(pick))
	b2.name = "summon"
	b2.custom_minimum_size.y = 66
	b2.disabled = game.cash < FEE


func _pic(at: Control, c: Dictionary, m: Rect2) -> void:
	var p := TextureRect.new()
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_left = m.position.x
	p.offset_top = m.position.y
	p.offset_right = m.size.x
	p.offset_bottom = m.size.y
	at.add_child(p)
	game.thumb.put(p, {"car": {"k": c["k"], "c": c["c"], "p": c["p"], "d": 1.0, "m": c["m"], "e": 1.0, "b": 1.0, "f": 1.0}}, "car")
