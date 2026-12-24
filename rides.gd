extends Node
# اللاعب زبون: بلم يعبّره النهر، وتكسي ياخذه وين ما يريد

const City = preload("res://city.gd")
const Cars = preload("res://cars.gd")
const People = preload("res://people.gd")
const Nav = preload("res://nav.gd")
const Buf = preload("res://meshbuf.gd")
const C := 140.0
const BOAT_COST := 2
# أماكن الكعدة بالبلم: أول واحد للي استأجره
const SEATS := [Vector2(-0.34, 0.25), Vector2(0.34, 0.25), Vector2(-0.32, 1.15), Vector2(0.32, 1.15), Vector2(-0.34, -0.65), Vector2(0.34, -0.65)]
const DECK := 0.27
const SIT := City.SEA + DECK
const MEN := ["أبو علي", "حجي كاظم", "أبو سجاد", "عمو جاسم", "أبو زهراء", "حجي ستار"]

var game: Variant = null

# ---- البلم ----
# "" ماكو، in يركب، wait ينتظر أصحابه، go بالماي، out ينزل
var bst: String = ""
# الوجهة، والطريق وطوله
var bto: int = 0
var bway: Curve2D = null
var blen: float = 1.0
var bt: float = 0.0
var dock: int = -1
var with: int = 0
var seat: int = 0
var bpos: Vector2 = Vector2.ZERO
var bh: float = 0.0
var bv: float = 0.0
var bs: float = 0.0
var shade: ColorRect = null
var boat_mesh: ArrayMesh
# بلم كل شريعة، وبلم كل لاعب بالماي
var parked: Array = []
var live: Dictionary = {}

# ---- التكسي ----
# "" ماكو، come جاي، here ينتظرني، ride بالطريق، pull ينزّلني، off راح
var cst: String = ""
var cab: Node3D = null
var card: Dictionary = {}
var ct: float = 0.0
var way: Array = []
var wi: int = 0
var cv: float = 0.0
var cs: float = 0.0
var spin: float = 0.0
var full: float = 0.0
var done: float = 0.0
var fare: int = 0
var goal_n: String = ""
var goal: Dictionary = {}
var stuck: float = 0.0
var dodge: float = 0.0
var dodge_to: float = 0.0
var road: Nav
# الساحة الي يوگف بيها هسه أو رايح إلها: {p, dir, sx, zs, dx, i}. i رقم نقطة الدخول بالمسار
var yard: Dictionary = {}
var look_t: float = 0.0


func setup() -> void:
	road = Nav.new(game.city)
	_make_boat()
	for d in game.city.docks:
		var n: Node3D = _boat(MEN[parked.size() % MEN.size()], parked.size(), false)
		var p: Vector2 = _moor(d)
		n.position = Vector3(p.x, City.WATER, p.y)
		n.rotation.y = d["h"]
		parked.append(n)


func reset() -> void:
	if bst != "":
		var q: Vector2 = safe()
		game.me_x = q.x
		game.me_z = q.y
		game.me_pose = ""
	bst = ""
	dock = -1
	with = 0
	for id in live.keys():
		live[id].queue_free()
	live = {}
	drop_cab()


# ============ شكل البلم ============

# بدن خشب طويل، طرفينه مرفوعين مثل بلم دجلة
func _make_boat() -> void:
	var o := Buf.new()
	var zs: Array = [-4.1, -3.5, -2.4, -1.0, 0.6, 2.0, 3.1, 3.9, 4.6]
	var ws: Array = [0.10, 0.42, 0.72, 0.86, 0.88, 0.76, 0.50, 0.24, 0.03]
	var ts: Array = [0.98, 0.70, 0.52, 0.45, 0.45, 0.52, 0.72, 1.02, 1.42]
	var bs2: Array = [0.38, 0.05, -0.10, -0.14, -0.14, -0.10, 0.06, 0.40, 1.05]
	var out := Color("6e4522")
	var ins := Color("a87443")
	for i in zs.size() - 1:
		var za: float = zs[i]
		var zb: float = zs[i + 1]
		for m in [-1.0, 1.0]:
			var a0 := Vector3(ws[i] * 0.62 * m, bs2[i], za)
			var a1 := Vector3(ws[i] * m, ts[i], za)
			var b0 := Vector3(ws[i + 1] * 0.62 * m, bs2[i + 1], zb)
			var b1 := Vector3(ws[i + 1] * m, ts[i + 1], zb)
			var stripe: float = 0.72
			var a2: Vector3 = a0.lerp(a1, stripe)
			var b2: Vector3 = b0.lerp(b1, stripe)
			var th := Vector3(0.05 * m, 0, 0)
			if m > 0.0:
				o.quad(b0, a0, a2, b2, out)
				o.quad(b2, a2, a1, b1, Color("0c8f92"))
				o.quad(a0 - th, b0 - th, b1 - th, a1 - th, ins)
				o.quad(a1, a1 - th, b1 - th, b1, Color("e9d3a4"))
			else:
				o.quad(a0, b0, b2, a2, out)
				o.quad(a2, b2, b1, a1, Color("0c8f92"))
				o.quad(b0 - th, a0 - th, a1 - th, b1 - th, ins)
				o.quad(a1 - th, a1, b1, b1 - th, Color("e9d3a4"))
		# الگاع الخشب
		if i > 0 and i < zs.size() - 2:
			var y0: float = maxf(0.10, bs2[i] + 0.04)
			var y1: float = maxf(0.10, bs2[i + 1] + 0.04)
			o.quad(Vector3(-ws[i + 1] * 0.8, y1, zb), Vector3(ws[i + 1] * 0.8, y1, zb), Vector3(ws[i] * 0.8, y0, za), Vector3(-ws[i] * 0.8, y0, za), Color("8f6236"))
	# مساطب الكعدة وعليها مخدات
	for q in [-0.9, 0.0, 0.9]:
		var hw: float = 0.80 - absf(q - 0.1) * 0.08
		o.box(0, 0.42, q, hw * 2.0, 0.06, 0.42, "a97a45")
		o.box(0, 0.48, q, hw * 1.8, 0.07, 0.38, ["b5452c", "0c8f92", "b5452c"][int(q / 0.9) + 1])
	o.box(0, 0.45, -2.38, 1.2, 0.11, 0.40, "a97a45")
	# مكينة ورا وذراعها
	o.box(0, 0.62, -3.95, 0.34, 0.46, 0.36, "e8432e")
	o.box(0, 1.06, -3.95, 0.28, 0.07, 0.30, "f4f1ea")
	o.box(0, -0.35, -4.05, 0.12, 1.0, 0.16, "33505a")
	o.bar(Vector3(0, 0.80, -3.8), Vector3(0.10, 0.86, -2.95), 0.06, "20292d")
	boat_mesh = o.mesh(game.city.mat)


# رغوة خفيفة ورا المكينة
func _foam(n: Node3D) -> CPUParticles3D:
	var w := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = game.shops._dot()
	qm.material = m
	qm.orientation = PlaneMesh.FACE_Y
	w.mesh = qm
	w.amount = [16, 30, 44][game.quality]
	w.lifetime = 2.4
	w.local_coords = false
	w.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	w.emission_box_extents = Vector3(0.35, 0.0, 0.2)
	w.direction = Vector3(0, 0, -1)
	w.spread = 28.0
	w.flatness = 1.0
	w.gravity = Vector3.ZERO
	w.initial_velocity_min = 0.3
	w.initial_velocity_max = 0.9
	var g := Curve.new()
	g.add_point(Vector2(0.0, 0.5))
	g.add_point(Vector2(1.0, 2.6))
	g.max_value = 3.0
	w.scale_amount_curve = g
	var c := Gradient.new()
	c.set_color(0, Color(0.88, 0.97, 0.97, 0.55))
	c.set_color(1, Color(0.7, 0.9, 0.9, 0.0))
	w.color_ramp = c
	w.position = Vector3(0, 0.05, -4.4)
	w.emitting = false
	n.add_child(w)
	return w


func _boat(nm: String, look_id: int, trail: bool) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = boat_mesh
	n.add_child(mi)
	# البلّام كاعد ورا وإيده على ذراع المكينة
	var man: Node3D = game.cars.person(People.seeded(700 + look_id * 13, "m"))
	n.add_child(man)
	man.position = Vector3(-0.06, DECK - City.WATER, -2.30)
	man.state("sit")
	n.set_meta("man", man)
	var tag: Label3D = game.make_tag(nm, 1.75, Color.WHITE, 0.0036, 16.0)
	tag.position += Vector3(0, 0, -2.3)
	n.add_child(tag)
	if trail:
		n.set_meta("wake", _foam(n))
	game.add_child(n)
	return n


# وين يوگف البلم يم المسطبة، ومقدمته للجهة الثانية
func _moor(d: Dictionary) -> Vector2:
	return d["m"]


# أقرب محطة من نقطة
func _dock_at(p: Vector2) -> int:
	var b: int = 0
	for i in game.city.docks.size():
		if p.distance_to(_moor(game.city.docks[i])) < p.distance_to(_moor(game.city.docks[b])):
			b = i
	return b


# طريق البلم بالماي بين محطتين، منعم
func _sea_way(a: int, b: int) -> void:
	var l := PackedVector2Array(game.city.boats["%d%d" % [mini(a, b), maxi(a, b)]])
	if a > b:
		l.reverse()
	bway = Curve2D.new()
	bway.bake_interval = 4.0
	for i in l.size():
		var t := Vector2.ZERO
		if i > 0 and i < l.size() - 1:
			var u: Vector2 = l[i] - l[i - 1]
			var w: Vector2 = l[i + 1] - l[i]
			t = (u.normalized() + w.normalized()).normalized() * minf(u.length(), w.length()) * 0.33
		bway.add_point(l[i], -t, t)
	blen = bway.get_baked_length()


func _sea_len(a: int, b: int) -> float:
	var l: PackedVector2Array = game.city.boats["%d%d" % [mini(a, b), maxi(a, b)]]
	var s: float = 0.0
	for i in range(1, l.size()):
		s += l[i].distance_to(l[i - 1])
	return s


func boat_cost(a: int, b: int) -> int:
	return BOAT_COST + int(_sea_len(a, b) / 1500.0)


# وين يوديه البلم؟
func ask_boat() -> void:
	var i: int = game.city.pier_at(game.pos2())
	if i < 0 or bst != "":
		return
	var box: VBoxContainer = game._open("وين يوديك البلم؟", true, game.close_now)
	for k in game.city.docks.size():
		if k == i:
			continue
		var c: int = boat_cost(i, k)
		game._button(box, "%s   %s" % [game.city.docks[k]["n"], game.money(c)], Color.WHITE, func() -> void:
			game.close_now()
			_board(false, k))
	game._label(box, "تفتر حول المدينة وتباوع عليها، وتگدر تضغط تخطي", 18, game.SUB)


func _at(c: Vector2, h: float, s: Vector2) -> Vector2:
	return c + Vector2(cos(h), -sin(h)) * s.x + Vector2(sin(h), cos(h)) * s.y


# ============ ركوب البلم ============

func on_boat() -> bool:
	return bst != ""


# رقم ينشاف عند الباقين: 0 ماكو، 1 صاحب البلم، 2 وفوگ راكب وياه، 10 وفوگ تكسي
func code() -> float:
	if bst == "wait" or bst == "go":
		return float(1 + seat)
	if cab != null and cst != "off":
		return 10.0 + maxi(0, game.buddy.seat if game.buddy.drv == -1 else 0)
	return 0.0


func _boat_friend() -> int:
	var p: Vector2 = game.pos2()
	for id in game.net.players:
		var s: PackedFloat32Array = game.net.players[id]["s"]
		if s.size() >= 20 and int(s[19]) == 1 and absf(s[4]) < 0.5 and p.distance_to(Vector2(s[0], s[1])) < 14.0:
			return id
	return 0


func near() -> Dictionary:
	if bst == "go" or bst == "wait":
		if with != 0:
			return {"act": "ride_out", "t": "تخطي"} if bst == "go" else {}
		return {"act": "ride_skip", "t": "تخطي"} if bst == "go" else {"act": "ride_go", "t": "امشي هسه"}
	if cst == "ride" and game.buddy.st == "sit":
		return {"act": "ride_skip", "t": "تخطي"}
	if game.in_car or game.buddy.st != "" or bst != "" or game.me_pose != "":
		return {}
	if cst == "here" and game.pos2().distance_to(Vector2(cab.position.x, cab.position.z)) < 5.5:
		return {"act": "cab_in", "t": "اصعد بالتكسي"}
	var i: int = game.city.pier_at(game.pos2())
	if i >= 0:
		if _boat_friend() != 0:
			return {"act": "boat_with", "t": "اركب البلم ويه " + game.net.players[_boat_friend()]["n"]}
		return {"act": "boat", "t": "اركب البلم"}
	return {}


func act(a: String) -> void:
	match a:
		"boat":
			ask_boat()
		"boat_with":
			_board(true)
		"ride_go":
			bt = 100.0
		"ride_skip", "ride_out":
			skip()
		"cab_in":
			game.buddy.board_cab()


func _board(friend: bool, to: int = -1) -> void:
	var i: int = game.city.pier_at(game.pos2())
	if i < 0 or bst != "":
		return
	with = _boat_friend() if friend else 0
	if friend and with == 0:
		return
	if not friend:
		bto = to if to >= 0 and to != i else (i + 1) % game.city.docks.size()
		if not game.pay(boat_cost(i, bto)):
			return
		_sea_way(i, bto)
	dock = i
	seat = 0
	if with != 0:
		var used: Array = [0]
		for id in game.net.players:
			var s: PackedFloat32Array = game.net.players[id]["s"]
			if s.size() >= 20 and int(s[19]) > 1 and int(s[19]) < 10 and Vector2(s[0], s[1]).distance_to(game.net.where(with)) < 4.0:
				used.append(int(s[19]) - 1)
		while used.has(seat) and seat < SEATS.size() - 1:
			seat += 1
	var d: Dictionary = game.city.docks[i]
	bpos = _moor(d)
	bh = parked[i].rotation.y
	bv = 0.0
	bs = 0.0
	bt = 0.0
	bst = "in"
	_cut(_seated)
	game.run_lock = false
	game.me_v = 0.0
	game.sounds.hit("click")


# قطعة سريعة مثل المشاهد: تسود الشاشة لحظة، واللاعب صار بمكانه الجديد
func _cut(cb: Callable) -> void:
	if shade == null:
		shade = ColorRect.new()
		shade.color = Color("061f26")
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.ui.add_child(shade)
	shade.move_to_front()
	shade.visible = true
	shade.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(shade, "modulate:a", 1.0, 0.13)
	tw.tween_callback(cb)
	tw.tween_interval(0.10)
	tw.tween_property(shade, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void: shade.visible = false)


func _seated() -> void:
	if bst != "in":
		return
	bst = "wait"
	bt = 0.0
	game.me_pose = "sit"
	game.me_h = bh
	game.cam_h = bh
	game.yaw = 0.0
	game.sounds.step("road", 0.9)
	var fr: bool = false
	for id in game.net.players:
		fr = fr or game.net.where(id).distance_to(_moor(game.city.docks[dock])) < 30.0
	if not fr and with == 0:
		bt = 11.2
	elif with == 0:
		game.toast("البلم ينتظر أصحابك 12 ثانية")


func _ashore() -> void:
	if bst != "out":
		return
	var e: Dictionary = game.city.docks[dock]
	game.me_pose = ""
	game.me_x = e["x"]
	game.me_z = e["z"]
	game.me_g = City.RAFT
	game.me_y = 0.0
	game.me_h = atan2(-e["o"].x, -e["o"].y)
	game.cam_h = game.me_h
	game.yaw = 0.0
	game.sounds.step("road", 0.9)
	bst = ""
	with = 0
	game.toast("وصلت %s" % e["n"])
	game.add_xp(4.0)
	game.tasks.did("cab")
	game.tick = 0.0


func skip() -> void:
	if game.hotel.busy:
		return
	if cst == "ride":
		game.hotel._fade("توصل إلى %s" % goal_n, func() -> void:
			if cst == "ride" and way.size() > 1:
				_recheck()
				var a: Vector2 = way[-2]
				var b: Vector2 = way[-1]
				wi = way.size() - 1
				done = full
				cv = 0.0
				cab.position = Vector3(b.x, game.ground_y(b), b.y)
				cab.rotation.y = atan2(b.x - a.x, b.y - a.y)
				game.cam_h = cab.rotation.y)
		return
	if bst != "go":
		return
	game.hotel._fade("توصل إلى %s" % game.city.docks[bto]["n"], func() -> void:
		if bst == "go":
			with = 0
			bs = blen
			_land(false))


# cut: القطعة السريعة. التخطي عنده شاشته، فما يحتاجها
func _land(cut: bool = true) -> void:
	var t: int = bto
	var d: Dictionary = game.city.docks[t]
	bpos = _moor(d)
	bh = d["h"]
	bv = 0.0
	parked[t].rotation.y = bh
	bst = "out"
	bt = 0.0
	dock = t
	if cut:
		_cut(_ashore)
	else:
		_ashore()


# يرجع true إذا الحركة عندنا
func step(dt: float) -> bool:
	if bst == "":
		return false
	bt += dt
	game.me_v = 0.0
	game.v = 0.0
	var d: Dictionary = game.city.docks[dock]
	if with != 0:
		if not game.net.players.has(with) or int(game.net.players[with]["s"][19]) != 1:
			# صاحب البلم نزل أو طلع
			with = 0
			bto = _dock_at(bpos)
			if bst == "go" and (bpos.distance_to(_moor(game.city.docks[bto])) < 60.0 or bway == null):
				_land()
			elif bst == "go":
				_land()
		else:
			var s: PackedFloat32Array = game.net.players[with]["s"]
			var q: Node3D = live.get(with)
			if q != null:
				bpos = Vector2(q.position.x, q.position.z)
				bh = q.rotation.y
			bv = s[4]
			if bst == "wait" and absf(bv) > 0.5:
				bst = "go"
	match bst:
		"in":
			# واگف على المسطبة لحد ما تنقطع الصورة
			Cars.pose(game.me_node, "idle", game.tm)
			return true
		"wait":
			if bt > 12.0 and with == 0:
				bst = "go"
				bt = 0.0
				say("توكلنا على الله، تمسّك زين")
		"go":
			if with == 0:
				var top: float = minf(13.0, minf(1.0 + bs * 0.35, 0.8 + (blen - bs) * 0.24))
				bv = move_toward(bv, top, dt * 2.4)
				bs = minf(blen, bs + bv * dt)
				var np: Vector2 = bway.sample_baked(bs, true)
				var mv: Vector2 = bway.sample_baked(minf(blen, bs + 3.0), true) - bway.sample_baked(maxf(0.0, bs - 3.0), true)
				if mv.length() > 0.01:
					bh = lerp_angle(bh, atan2(mv.x, mv.y), minf(1.0, dt * 2.2))
				bpos = np
				if bs >= blen - 0.15:
					_land()
					return true
	var sp: Vector2 = _at(bpos, bh, SEATS[seat])
	game.me_x = sp.x
	game.me_z = sp.y
	game.me_h = bh
	Cars.pose(game.me_node, "sit", game.tm)
	return true


func say(t: String) -> void:
	game.toast(t)


# وين نحفظ اللاعب إذا طلع وهو بالماي أو بالتكسي
func safe() -> Vector2:
	if bst != "":
		var d: Dictionary = game.city.docks[dock]
		return d["in"]
	return Vector2(game.me_x, game.me_z)


func _wake(n: Node3D, v: float, dt: float) -> void:
	n.position.y = City.WATER + sin(game.tm * 1.7 + n.position.z) * 0.025
	n.rotation.z = lerpf(n.rotation.z, sin(game.tm * 1.1 + n.position.x) * 0.018, minf(1.0, dt * 4.0))
	n.rotation.x = lerpf(n.rotation.x, -clampf(v, 0.0, 9.0) * 0.006, minf(1.0, dt * 2.0))
	if n.has_meta("wake"):
		n.get_meta("wake").emitting = v > 2.0


# بلم كل واحد بالماي، وبلم الشريعات. تتنادى بعد ما اللاعبين ياخذون أماكنهم
func view(dt: float) -> void:
	# بعد ما الراكب يأشر للباب، حتى ينفتح وينسد وياه
	if cab != null:
		Cars.door_step(cab, dt)
	var on: Dictionary = {}
	if bst != "" and with == 0:
		on[0] = [bpos, bh, bv]
	for id in game.net.players:
		var s: PackedFloat32Array = game.net.players[id]["s"]
		if s.size() >= 20 and int(s[19]) == 1:
			var mp: Vector3 = game.net.players[id]["me"].position
			var h: float = game.net.players[id]["me"].rotation.y
			on[id] = [_at(Vector2(mp.x, mp.z), h, -SEATS[0]), h, s[4]]
	for id in live.keys():
		if not on.has(id):
			live[id].queue_free()
			live.erase(id)
	for id in on:
		if not live.has(id):
			live[id] = _boat(MEN[posmod(int(id), MEN.size())], posmod(int(id), 5), true)
		var n: Node3D = live[id]
		n.position.x = on[id][0].x
		n.position.z = on[id][0].y
		n.rotation.y = on[id][1]
		_wake(n, on[id][2], dt)
	# الي راكب وياه: نگعده بمقعده على البلم نفسه، حتى لو وصل مكانه متأخر من الشبكة
	for id in game.net.players:
		var s2: PackedFloat32Array = game.net.players[id]["s"]
		if s2.size() < 20 or int(s2[19]) < 2 or int(s2[19]) >= 10:
			continue
		var best: float = 9.0
		var at: Array = []
		for k in on:
			var far: float = on[k][0].distance_to(Vector2(s2[0], s2[1]))
			if far < best:
				best = far
				at = on[k]
		if not at.is_empty():
			var sp: Vector2 = _at(at[0], at[1], SEATS[clampi(int(s2[19]) - 1, 0, SEATS.size() - 1)])
			var fm: Node3D = game.net.players[id]["me"]
			fm.position = Vector3(sp.x, SIT, sp.y)
			fm.rotation.y = at[1]
	var me: Vector2 = game.pos2()
	for i in parked.size():
		var b: Node3D = parked[i]
		var c := Vector2(b.position.x, b.position.z)
		var free: bool = me.distance_to(c) < 320.0
		for id in on:
			if on[id][0].distance_to(c) < 9.0:
				free = false
				b.rotation.y = on[id][1] if on[id][2] > 0.5 else b.rotation.y
		b.visible = free
		if free:
			_wake(b, 0.0, dt)


# ============ التكسي ============

func why_not() -> String:
	if cab != null and cst != "off":
		return "التكسي مالتك موجود"
	if game.in_car or game.buddy.st != "" or bst != "":
		return "انزل أول وبعدين اطلب تكسي"
	if game.hotel.in_room() or game.shops.inside:
		return "اطلع للشارع وبعدين اطلب تكسي"
	return ""


func open() -> void:
	var w: String = why_not()
	if w != "":
		game.toast(w)
		return
	var box: VBoxContainer = game._scroll(game._open("وين تريد تروح؟", true, game.close_now))
	var l: Array = []
	for p in game.city.places:
		l.append([_price(p), p["n"], p])
	for d in game.city.docks:
		var q: Dictionary = {"dock": true, "n": d["n"], "x": d["in"].x, "z": d["in"].y}
		l.append([_price(q), d["n"], q])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e in l:
		if e[0] <= 0:
			continue
		var to: Dictionary = e[2]
		game._button(box, "%s   %s" % [e[1], game.money(e[0])], Color.WHITE, func() -> void:
			game.close_now()
			order(to))


func _route(p: Dictionary) -> bool:
	if p.has("dock"):
		road.set_point(p["x"], p["z"])
	else:
		road.set_place(p)
	var s: Dictionary = road.snap_road(game.me_x, game.me_z)
	road.update(s["p"])
	return road.path.size() > 1 and road.length > 90.0


# 0 يعني قريب، يوصله مشي
func _price(p: Dictionary) -> int:
	return 3 + ceili(road.length / 220.0) if _route(p) else 0


# من خط بنص الشارع إلى مسار على اليمين
func _lane(l: Array) -> Array:
	var out: Array = []
	for i in l.size():
		var a: Vector2 = l[maxi(i - 1, 0)]
		var b: Vector2 = l[i]
		var c: Vector2 = l[mini(i + 1, l.size() - 1)]
		var d1: Vector2 = (b - a).normalized() if i > 0 else (c - b).normalized()
		var d2: Vector2 = (c - b).normalized() if i < l.size() - 1 else d1
		var e: Dictionary = game.city.near_edge(b, true, 24.0)
		var w: float = game.city.lane(e["e"]) if not e.is_empty() and float(e["d"]) < 8.0 else 3.0
		var o1 := Vector2(-d1.y, d1.x) * w
		var o2 := Vector2(-d2.y, d2.x) * w
		out.append(b + ((o1 + o2) * 0.5 if d1.dot(d2) > 0.5 else o1 if d1.dot(d2) < -0.7 else o1 + o2))
	return out


func order(p: Dictionary) -> void:
	if why_not() != "":
		game.toast(why_not())
		return
	drop_cab()
	var cost: int = _price(p)
	if cost <= 0:
		game.toast("هذا قريب، روحله مشي")
		return
	if game.cash < cost:
		game.toast("رصيدك ما يكفي للأجرة %s" % game.money(cost))
		return
	fare = cost
	goal = p
	goal_n = p["n"]
	# هو بساحة محل؟ التكسي يدخله. وإذا لا، يوگف بالشارع يمه
	var here: Dictionary = _yard_at(game.pos2())
	var l: Array = road.path.duplicate()
	if not p.has("dock") and l.size() > 2:
		l.pop_back()
	yard = {}
	if not here.is_empty():
		var rp: Vector2 = road.snap_road(clampf(game.me_x, here["x"] - 12.0, here["x"] + 12.0), here["rz"])["p"]
		road.update(rp)
		var sd: float = _straight(road.path, here["rz"])
		if sd != 0.0:
			var y: Dictionary = _yard(here, sd, rp.x, game.me_z)
			if not y.is_empty():
				yard = y
				l = road.path.duplicate()
				if not p.has("dock") and l.size() > 2:
					l.pop_back()
	# يجي من ورا بنفس اتجاه الطريق
	var dir: Vector2 = (l[1] - l[0]).normalized()
	var first: Vector2 = l[0]
	if not yard.is_empty():
		dir = Vector2(yard["dir"], 0)
		var bk: Dictionary = road.snap_road(l[0].x - dir.x * float(yard["dx"]), l[0].y)
		first = bk["p"]
	var back: float = 12.0
	while back < 62.0 and game.city.road_d(first.x - dir.x * (back + 8.0), first.y - dir.y * (back + 8.0)) < -1.5:
		back += 8.0
	var lk: Dictionary = People.seeded(randi() % 9000, "m")
	card = {"car": game.trade.new_car("taxi", 1.0, 1.0), "drv": lk}
	card["car"]["c"] = game.trade.TAXI[1]
	cab = game.cars.make_player(card["car"], lk)
	game.add_child(cab)
	cab.get_meta("driver").visible = true
	way = _lane([first - dir * back, first])
	if yard.is_empty():
		card["next"] = _lane(l)
	else:
		way += _in(yard)
		# نلتحق بالشارع بعد مخرج الساحة
		var ex: float = l[0].x + dir.x * float(yard["dx"])
		while l.size() > 2 and (l[1].x - ex) * dir.x < 2.0:
			l.remove_at(0)
		l[0] = Vector2(road.snap_road(ex, l[0].y)["p"])
		card["next"] = _out(yard) + _lane(l)
	yard["i"] = 1
	_start(way)
	cab.position = Vector3(way[0].x, game.ground_y(way[0]), way[0].y)
	cab.rotation.y = atan2(dir.x, dir.y)
	cst = "come"
	ct = 0.0
	cv = 9.0
	game.net.push_card()
	game.sounds.hit("horn", 1.1)
	game.toast("التكسي جاي إلك" if yard.has("p") else "التكسي جاي، انتظره بالشارع")


# ============ ساحات المحلات ============

func _yard_at(q: Vector2) -> Dictionary:
	for p in game.city.places:
		if absf(q.x - float(p["x"])) < 47.0 and q.y > float(p["b"]) + 48.5 and q.y < float(p["rz"]) - 11.0:
			return p
	return {}


# الطريق يبدي مستقيم گدام المحل؟ يرجع الاتجاه 1 أو -1، أو 0
func _straight(l: Array, rz: float) -> float:
	for k in range(1, l.size()):
		if absf(l[k].y - rz) > 6.0:
			return 0.0
		if absf(l[k].x - l[0].x) > 36.0:
			return signf(l[k].x - l[0].x)
	return 0.0


func _clear(a: Vector2, b: Vector2) -> bool:
	# سيارات اللاعبين الواگفة بالساحة
	var cars: Array = [[Vector2(game.car_x, game.car_z), Cars.DATA[game.my_car()["k"]]["l"]]]
	for q in game.net.car_boxes():
		cars.append([Vector2(q[0], q[1]), q[3]])
	for q in cars:
		if Geometry2D.get_closest_point_to_segment(q[0], a, b).distance_to(q[0]) < 1.5 + float(q[1]) * 0.8:
			return false
	var n: int = maxi(1, ceili(a.distance_to(b)))
	for i in n + 1:
		var q: Vector2 = a.lerp(b, float(i) / n)
		if game._hit(q.x, q.y, 1.5, 2).z > 0.0:
			return false
	return true


# مسار داخل الساحة بدون ما يضرب شي: يدخل من جهة، يوگف مقابل المحل، ويطلع من الثانية
func _yard(p: Dictionary, d: float, sx: float, near_z: float) -> Dictionary:
	var top: float = float(p["door"]["z"]) + 7.0 if p.has("door") else float(p["b"]) + 56.0
	var low: float = float(p["rz"]) - 20.0
	var zs: Array = []
	var z: float = top
	while z <= low:
		zs.append(z)
		z += 2.5
	zs.sort_custom(func(a: float, b: float) -> bool: return absf(a - near_z) < absf(b - near_z))
	for q in zs:
		# ما يوگف على اللاعب نفسه
		if absf(q - game.me_z) < 2.8 and absf(sx - game.me_x) < 6.0:
			continue
		for dx in [18.0, 25.0, 32.0]:
			if absf(sx + d * dx - float(p["x"])) > 46.0 or absf(sx - d * dx - float(p["x"])) > 46.0:
				continue
			var y: Dictionary = {"p": p, "dir": d, "sx": sx, "zs": q, "dx": dx, "i": 1}
			if _yard_ok(y):
				return y
	return {}


func _yard_ok(y: Dictionary) -> bool:
	var a := Vector2(y["sx"] - y["dir"] * y["dx"], float(y["p"]["rz"]) - 9.0)
	var b := Vector2(a.x, y["zs"])
	var e := Vector2(y["sx"] + y["dir"] * y["dx"], y["zs"])
	return _clear(a, b) and _clear(b, e) and _clear(e, Vector2(e.x, a.y))


func _in(y: Dictionary) -> Array:
	return [Vector2(y["sx"] - y["dir"] * y["dx"], y["zs"]), Vector2(y["sx"], y["zs"])]


func _out(y: Dictionary) -> Array:
	return [Vector2(y["sx"], y["zs"]), Vector2(y["sx"] + y["dir"] * y["dx"], y["zs"])]


# آخر المشوار: إذا المحل گدامه ساحة فاضية ندخلها
func _aim_yard() -> void:
	yard = {}
	if goal.has("dock") or way.size() < 2:
		return
	var b: Vector2 = way[-1]
	var rv: Array = way.slice(maxi(0, way.size() - 14))
	rv.reverse()
	var d: float = -_straight(rv, goal["rz"])
	if d == 0.0:
		return
	var y: Dictionary = _yard(goal, d, float(goal["x"]), float(goal["door"]["z"]) + 11.0 if goal.has("door") else float(goal["z"]) + 14.0)
	if y.is_empty():
		return
	var ex: float = b.x - d * float(y["dx"])
	while way.size() > 2 and (way[-2].x - ex) * d > -3.0:
		way.pop_back()
	way[-1] = Vector2(ex, b.y)
	y["i"] = way.size() - 1
	y["road"] = b
	way += _in(y)
	yard = y
	_measure()


# السيارات المعروضة والأغراض تنحط لما نقرب، فنعيد الفحص قبل الدخول
func _recheck() -> void:
	if not yard.has("road") or wi > int(yard["i"]) or _yard_ok(yard):
		return
	way = way.slice(0, int(yard["i"]) + 1)
	way[-1] = yard["road"]
	yard = {}
	_aim_yard()
	_measure()


func _inside(p: Vector2) -> bool:
	return p.x > -8.0 and p.y > -8.0 and p.x < City.WX + 8.0 and p.y < City.WZ + 8.0


func _start(l: Array) -> void:
	way = l
	wi = 1
	done = 0.0
	dodge = 0.0
	dodge_to = 0.0
	_measure()


func _measure() -> void:
	var l: Array = way
	full = 0.0
	for i in range(1, l.size()):
		full += l[i].distance_to(l[i - 1])


func drop_cab() -> void:
	yard = {}
	if game.buddy.drv == -1 and game.buddy.st != "":
		game.buddy._fall()
	cst = ""
	if cab != null:
		cab.queue_free()
		cab = null
		card = {}
		if game.ready_ok and game.mode == "play":
			game.net.push_card()


func cancel() -> void:
	if cst == "come" or cst == "here":
		_leave()
		game.toast("انلغى التكسي")


func _leave() -> void:
	cst = "off"
	ct = 0.0
	var p := Vector2(cab.position.x, cab.position.z)
	var d := Vector2(sin(cab.rotation.y), cos(cab.rotation.y))
	if yard.has("p"):
		# يطلع من الساحة للشارع ويكمل بنفس الاتجاه
		var o: Array = _out(yard)
		var g: float = yard["dir"]
		var q: Vector2 = road.snap_road(o[1].x, yard["p"]["rz"])["p"]
		_start([p, o[1]] + _ahead(q, Vector2(g, 0)))
	else:
		_start([p] + _ahead(p, d))
	yard = {}
	game.net.push_card()


# نقاط لگدام على نفس الشارع، بمسار اليمين
func _ahead(p: Vector2, d: Vector2) -> Array:
	var n: Dictionary = road.snap_road(p.x, p.y)
	var e: Dictionary = game.city.edges[n["e"]]
	var m: float = 1.0 if d.dot(n["f"]) >= 0.0 else -1.0
	var l: Array = []
	var s: float = n["s"]
	for k in 12:
		s += m * 12.0
		if s < 2.0 or s > float(e["l"]) - 2.0:
			break
		var o: Array = game.city.on_edge(n["e"], s)
		var f: Vector2 = o[1] * m
		l.append(o[0] + Vector2(-f.y, f.x) * game.city.lane(n["e"]))
	return l if not l.is_empty() else [p + d * 20.0]


func text() -> String:
	match cst:
		"come":
			return "التكسي بالطريق إلك"
		"here":
			return "التكسي وصل، ينتظرك"
		"ride":
			return "رايحين إلى %s، باقي %s" % [goal_n, game._dist_text(maxf(0.0, full - done))]
	if bst == "go":
		return "رايح إلى %s" % game.city.docks[bto]["n"] if with == 0 else "راكب ويه صاحبك بالبلم"
	return ""


# زر انزل بنص الطريق: يوگف وينزّلك بالأجرة على گد المسافة
func ask_out() -> void:
	if cst == "ride":
		cst = "pull"
		if yard.has("p") and wi <= int(yard["i"]):
			yard = {}


func update(dt: float) -> void:
	if cab == null:
		return
	for q0 in cab.get_meta("doors", {}):
		Cars.door(cab, q0, 0.0)
	ct += dt
	match cst:
		"come":
			_run(dt)
			if full - done < 0.8 and cv < 0.4:
				cst = "here"
				ct = 0.0
				cv = 0.0
				game.sounds.hit("horn", 1.1)
				game.tick = 0.0
		"here":
			if game.buddy.drv == -1:
				ct = 0.0
				if game.buddy.st == "sit":
					cst = "ride"
					_start(card["next"])
					_aim_yard()
					game.toast("إلى %s، الأجرة %s" % [goal_n, game.money(fare)])
			elif ct > 75.0:
				game.toast("التكسي ما انتظر أكثر وراح")
				_leave()
		"ride":
			if game.buddy.drv != -1:
				_leave()
				return
			look_t -= dt
			if look_t <= 0.0:
				look_t = 0.6
				if full - done < 150.0:
					_recheck()
			_run(dt)
			if full - done < 0.8 and cv < 0.4:
				_arrive(1.0)
		"pull":
			cv = move_toward(cv, 0.0, dt * 6.0)
			_roll(dt, 0.0)
			if cv < 0.2:
				_arrive(clampf(done / maxf(full, 1.0), 0.15, 1.0))
		"paid":
			cv = 0.0
			if game.buddy.st == "" and ct > 1.0:
				_leave()
		"off":
			_run(dt)
			var p := Vector2(cab.position.x, cab.position.z)
			if ct > 14.0 or p.distance_to(game.pos2()) > 85.0 or full - done < 3.0 or p.x > City.WX:
				drop_cab()
				return
	if cab != null:
		Cars.lights(cab, game.dark, 1.0 if cv < 0.3 or cst == "pull" else 0.0)


func _arrive(k: float) -> void:
	cst = "paid"
	ct = 0.0
	cv = 0.0
	var c: int = maxi(2, roundi(fare * k))
	game.cash = maxi(0, game.cash - c)
	game.sounds.hit("cash")
	game.tasks.did("cab")
	game.toast("وصلت %s، دفعت %s" % [goal_n, game.money(c)] if k >= 1.0 else "نزلت بالطريق، دفعت %s" % game.money(c))
	if game.buddy.st == "sit":
		game.buddy.st = "out"
		game.buddy.t = 0.0


# السايق: يتبع المسار، يخفف باللفات، ويوگف إذا أكو شي گدامه
func _run(dt: float) -> void:
	var p := Vector2(cab.position.x, cab.position.z)
	var fw := Vector2(sin(cab.rotation.y), cos(cab.rotation.y))
	# نقطة گدامه على المسار
	var ld: float = 4.5 + cv * 0.42
	var aim: Vector2 = way[-1] + (way[-1] - way[-2]).normalized() * 6.0
	var corner: float = 1000.0
	var a: Vector2 = way[wi - 1]
	var b: Vector2 = way[wi]
	var seg: Vector2 = b - a
	var on: float = clampf((p - a).dot(seg.normalized()), 0.0, seg.length())
	if wi < way.size() - 1 and (seg.length() - on < 1.2 or seg.length() - on < 9.0 and (p - b).dot((way[wi + 1] - b).normalized()) > 0.6):
		wi += 1
		return
	var need: float = ld
	var at: Vector2 = a + seg.normalized() * on
	var i: int = wi
	while i < way.size():
		var l: float = at.distance_to(way[i])
		if need <= l:
			aim = at.lerp(way[i], need / maxf(l, 0.01))
			need = -1.0
			break
		need -= l
		at = way[i]
		i += 1
	if need > 0.0:
		aim = way[-1] + (way[-1] - way[-2]).normalized() * need
	# أقرب لفة
	var acc: float = seg.length() - on
	for j in range(wi, way.size() - 1):
		var d1: Vector2 = (way[j] - way[j - 1]).normalized()
		var d2: Vector2 = (way[j + 1] - way[j]).normalized()
		if d1.dot(d2) < 0.8:
			corner = acc
			break
		acc += way[j].distance_to(way[j + 1])
	var rest: float = seg.length() - on
	for j in range(wi + 1, way.size()):
		rest += way[j].distance_to(way[j - 1])
	done = full - rest
	var left: float = rest
	var want: float = 1000.0
	var bend: float = absf(wrapf(atan2(aim.x - p.x, aim.y - p.y) - cab.rotation.y, -PI, PI))
	want = minf(want, 5.2 + maxf(0.0, corner - 7.0) * 0.5)
	want = minf(want, lerpf(15.0, 5.0, clampf(bend * 2.2, 0.0, 1.0)))
	want = minf(want, sqrt(maxf(0.0, 2.0 * 2.6 * (left - 0.3))))
	if _blocked(p, fw):
		stuck += dt
		if stuck < 4.0:
			want = 0.0
		elif stuck > 7.0:
			stuck = 0.0
	else:
		stuck = 0.0
	cv = move_toward(cv, want, dt * (3.2 if want > cv else (9.0 if want <= 0.0 else 5.0)))
	if left < 0.8:
		cv = move_toward(cv, 0.0, dt * 8.0)
	# سيارة واگفة بدربه: يلف من جنبها ويرجع لخطه
	var sdir: Vector2 = seg.normalized()
	var rt := Vector2(sdir.y, -sdir.x)
	if corner > 24.0 and left > 24.0:
		_plan_dodge(a + sdir * on, sdir, rt)
	else:
		dodge_to = 0.0
	dodge = move_toward(dodge, dodge_to, dt * clampf(cv * 0.5, 1.2, 3.4))
	aim += rt * dodge
	var df: float = wrapf(atan2(aim.x - p.x, aim.y - p.y) - cab.rotation.y, -PI, PI)
	_roll(dt, clampf(2.0 * sin(df) / ld * 2.7, -0.62, 0.62))


func _roll(dt: float, st: float) -> void:
	cs = lerpf(cs, st, minf(1.0, dt * 8.0))
	cab.rotation.y += cv * tan(cs) / 2.7 * dt
	cab.position.x += sin(cab.rotation.y) * cv * dt
	cab.position.z += cos(cab.rotation.y) * cv * dt
	spin += cv * dt / float(cab.get_meta("r"))
	cab.position.y = lerpf(cab.position.y, game.ground_y(Vector2(cab.position.x, cab.position.z), cab.position.y + 0.3), minf(1.0, dt * 14.0))
	var lv: Vector3 = game.lean(cab.position.x, cab.position.z, cab.position.y, cab.rotation.y, 2.4)
	cab.rotation.x = lerpf(cab.rotation.x, lv.x, minf(1.0, dt * 8.0))
	cab.rotation.z = lerpf(cab.rotation.z, lv.z, minf(1.0, dt * 8.0))
	Cars.sway(cab, 0.0, cv * cs * 0.8, dt)
	Cars.roll(cab, spin, -cs / 0.62, cv, true)


# مكان خط السير البديل: يمين أو يسار السيارة الواگفة، بشرط الخط الثاني فارغ وضمن الشارع
func _plan_dodge(at: Vector2, dir: Vector2, rt: Vector2) -> void:
	var cars_l: Array = _cars_near()
	var hit: Dictionary = {}
	for q in cars_l:
		var d := Vector2(float(q[0]) - at.x, float(q[1]) - at.y)
		var f: float = d.dot(dir)
		var s: float = d.dot(rt)
		var ln: float = float(q[2])
		if f < -(ln + 4.0) or f > 26.0 or absf(s) > 2.3 or float(q[3]) > 0.8:
			continue
		if hit.is_empty() or f < hit["f"]:
			hit = {"f": f, "s": s}
	if hit.is_empty():
		dodge_to = 0.0
		return
	var opt: Array = [float(hit["s"]) + 2.9, float(hit["s"]) - 2.9]
	opt.sort_custom(func(x: float, y: float) -> bool: return absf(x - dodge) < absf(y - dodge))
	for o in opt:
		var w: Vector2 = at + rt * o
		if game.city.road_d(w.x, w.y) > -0.8:
			continue
		var free: bool = true
		for q in cars_l:
			var d := Vector2(float(q[0]) - at.x, float(q[1]) - at.y)
			var f: float = d.dot(dir)
			if f > -4.0 and f < (26.0 if float(q[3]) <= 0.8 else 48.0) and absf(d.dot(rt) - o) < 2.1:
				free = false
		if free:
			dodge_to = o
			return
	dodge_to = dodge


# السيارات القريبة: المكان، نص الطول، والسرعة
func _cars_near() -> Array:
	var l: Array = []
	for t in game.traffic:
		if t["id"] >= 0:
			l.append([t["x"], t["z"], Cars.DATA[t["k"]]["l"], absf(float(t["s"]))])
	for id in game.net.players:
		var q: Dictionary = game.net.players[id]
		if q["car"] != null and q["car"].visible:
			l.append([q["car"].position.x, q["car"].position.z, Cars.DATA[q["kind"]]["l"], absf(float(q["s"][4])) if q["s"].size() > 4 else 0.0])
		if is_instance_valid(q.get("ghost")):
			l.append([q["ghost"].position.x, q["ghost"].position.z, Cars.DATA[q["gk"]]["l"], 0.0])
	l.append([game.car_x, game.car_z, Cars.DATA[game.my_car()["k"]]["l"], absf(game.v)])
	return l


func _blocked(p: Vector2, fw: Vector2) -> bool:
	var sd := Vector2(fw.y, -fw.x)
	var l: Array = _cars_near()
	if game.buddy.drv != -1:
		l.append([game.me_x, game.me_z, 0.4])
	for q in l:
		var d := Vector2(float(q[0]) - p.x, float(q[1]) - p.y)
		var f: float = d.dot(fw)
		if f > 0.0 and f < 3.6 + float(q[2]) + cv * 0.75 and absf(d.dot(sd)) < 1.7 + (0.4 if float(q[2]) > 1.0 else -0.5):
			return true
	return false


# حالة التكسي للشبكة: السرعة، السكان، المكان، الاتجاه
func cab_state() -> Array:
	return [cv, clampf(-cs / 0.62, -1.0, 1.0), cab.position.x, cab.position.z, cab.rotation.y]


func shown() -> bool:
	return cab != null and cst != "off"
