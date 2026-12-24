extends Node
# الشغل: تكسي وتوصيل طلبات

const Talk = preload("res://talk.gd")
const People = preload("res://people.gd")
const Cars = preload("res://cars.gd")
const City = preload("res://city.gd")
const C := 140.0

var game: Variant = null
var kind: String = ""
# تكسي: call ينتظر، board يصعد، ride وياك، out نزل، rest. توصيل: go للمطعم، carry للزبون، rest
var st: String = ""
var npc: Dictionary = {}
var old: Array = []
var spot: Vector2 = Vector2.ZERO
var goal: Vector2 = Vector2.ZERO
var goal_n: String = ""
var from_n: String = ""
var far: float = 0.0
var stars: float = 5.0
var clock: float = 0.0
var wait: float = 0.0
var chat_t: float = 0.0
var shut_t: float = 0.0
# رقم البضاعة الي بالصندوق، 0 فارغ
var crate: int = 0
# فتح الصندوق وتحميله أو تنزيله: {t, k عدد الصناديق، n كم وحدة تحركت، out}
var pack: Dictionary = {}
var ground: Array = []
# الدائرة الي نوگف بيها هسه، وشگد صار لي واگف
var mark: Node3D
var mark_mat: ShaderMaterial
var ring: Vector2 = Vector2.INF
var stay: float = 0.0
# الراكب يصعد أو ينزل: {n, k, dir, at, h}
var hop: Dictionary = {}
const RING := 3.8
const MARK_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color = vec3(1.0, 0.75, 0.1);
uniform float beam = 0.0;
void fragment() {
	float a;
	if (beam > 0.5) {
		// عمود ضوء يخف لفوگ
		a = pow(clamp(UV.y * 2.0, 0.0, 1.0), 2.2) * 0.55;
		a *= 0.85 + 0.15 * sin(TIME * 3.0);
	} else {
		float r = length(UV - 0.5) * 2.0;
		float p = fract(TIME * 0.45);
		a = smoothstep(0.86, 0.90, r) * (1.0 - smoothstep(0.97, 1.0, r)) * 0.95;
		a += (1.0 - smoothstep(0.0, 0.10, abs(r - p * 0.9))) * (1.0 - p) * 0.45;
		a += (1.0 - step(0.9, r)) * 0.16;
	}
	ALBEDO = tone;
	ALPHA = clamp(a, 0.0, 1.0);
}
"
var stat: Dictionary = {"taxi": 0, "food": 0, "sum": 0}


# الناس الي ينتظروني، يشوفوهم كل اللاعبين
func people() -> Array:
	var l: Array = old.duplicate()
	if not npc.is_empty():
		l.append(npc)
	return l


func active() -> bool:
	return kind != ""


# علامة تكسي فوق السيارة أو صندوق الطلبات
func sign_of() -> String:
	if kind == "taxi":
		return "taxi"
	return "box" if kind == "food" else ""


func rider() -> Dictionary:
	return npc["look"] if kind == "taxi" and st == "ride" and not npc.is_empty() else {}


func near() -> Dictionary:
	return {}


func text() -> String:
	match kind + st:
		"taxicall":
			return "%s بانتظارك، وگّف بالدائرة الصفرة" % npc["n"]
		"taxiboard":
			return "%s يصعد" % npc["n"] if not _fem() else "%s تصعد" % npc["n"]
		"taxiride":
			return "%s إلى %s   التقييم %.1f" % [npc["n"], goal_n, stars]
		"foodgo":
			return "استلم الطلب من %s، وگّف بالدائرة" % from_n if pack.is_empty() else "نحمّل الصناديق"
		"foodcarry":
			if not pack.is_empty():
				return "ننزّل الصناديق"
			return "وصّل الطلب إلى %s   %s" % [npc["n"], "%d ثانية" % int(clock) if clock > 0.0 else "تأخرت"]
	return "ندوّر على شغل..." if active() else ""


# مكان راكب التكسي محجوز، وصندوق الطلبات ياخذ مكان الراكب بالماطور
func uses_back() -> bool:
	return kind == "taxi" or (kind == "food" and Cars.TWO.has(game.my_car()["k"]))


func _make_mark() -> void:
	mark = Node3D.new()
	var s := Shader.new()
	s.code = MARK_SHADER
	mark_mat = ShaderMaterial.new()
	mark_mat.shader = s
	var bm := ShaderMaterial.new()
	bm.shader = s
	bm.set_shader_parameter("beam", 1.0)
	mark.set_meta("beam", bm)
	var pm := PlaneMesh.new()
	pm.size = Vector2(RING, RING) * 2.0
	pm.material = mark_mat
	var a := MeshInstance3D.new()
	a.mesh = pm
	a.position.y = 0.05
	mark.add_child(a)
	var cm := CylinderMesh.new()
	cm.top_radius = RING * 0.96
	cm.bottom_radius = RING * 0.96
	cm.height = 3.2
	cm.radial_segments = 28
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	cm.material = bm
	var b := MeshInstance3D.new()
	b.mesh = cm
	b.position.y = 1.65
	mark.add_child(b)
	mark.visible = false
	game.add_child(mark)


# صفرة للاستلام، خضرة للوصول. INF تخفيها
func _set_ring(q: Vector2, get_in: bool) -> void:
	if mark == null:
		_make_mark()
	ring = q
	stay = 0.0
	mark.visible = q != Vector2.INF
	if mark.visible:
		mark.position = Vector3(q.x, game.ground_y(q), q.y)
		var c := Color("ffc020") if get_in else Color("2fd07a")
		mark_mat.set_shader_parameter("tone", c)
		mark.get_meta("beam").set_shader_parameter("tone", c)


# نقطة على الشارع يم الرصيف الي عليه الزبون
func _curb(q: Vector2) -> Vector2:
	var n: Dictionary = game.nav.snap_road(q.x, q.y)
	var o: Vector2 = q - Vector2(n["p"])
	return Vector2(n["p"]) + o.normalized() * maxf(1.4, float(game.city.edges[n["e"]]["w"]) * 0.5 - 1.7)


# واگف جوّه الدائرة؟
func _parked(dt: float) -> bool:
	if ring == Vector2.INF or game.dialog != null or game.buddy.st != "" or not game.ent.is_empty():
		stay = 0.0
		return false
	var ok: bool = game.pos2().distance_to(ring) < RING + 0.4 and (absf(game.v) < 1.2 or not game.in_car)
	stay = stay + dt if ok else 0.0
	return stay > 0.35


func _fem() -> bool:
	return npc["look"]["g"] == "f"


# مكان عشوائي على الرصيف
func _street(lo: float, hi: float) -> Vector2:
	var p: Vector2 = game.pos2()
	for k in 5:
		var q: Dictionary = game.city.walk_spot(p, lo, hi + k * 120.0)
		if not q.is_empty():
			return q["p"]
	return Vector2(game.nav.snap_road(p.x, p.y)["p"])


func _lane(q: Vector2) -> Vector2:
	return game.nav.snap_road(q.x, q.y)["p"]


func _drive_to(q: Vector2, nm: String) -> void:
	var r: Vector2 = _lane(q)
	game.nav.set_point(r.x, r.y)
	game.nav.target["n"] = nm
	game.nav.target["job"] = true
	game.nav.update(game.pos2())


func _person(q: Vector2) -> Dictionary:
	var fem: bool = randf() < 0.45
	var n: Dictionary = game.shops.make_npc(People.random_look("f" if fem else "m"), (game.WOMEN if fem else game.MEN).pick_random(), q.x, q.y, atan2(_lane(q).x - q.x, _lane(q).y - q.y), "raise")
	n["g"].position.y = game.ground_y(q)
	n["met"] = true
	n["role"] = "job"
	return n


func say(n: Dictionary, list: Array, act: String = "talk") -> void:
	game.shops.say(n, Talk.one(list, n["look"]["g"] == "f", game.gender == "f", game.pname), act)


func start(k: String) -> void:
	stop()
	if k == "taxi" and Cars.TWO.has(game.my_car()["k"]):
		game.toast("التكسي يحتاج سيارة، مو ماطور أو بايسكل")
		return
	kind = k
	_next()
	game._make_car()
	game.close_now()
	game.toast("بلش شغل التكسي! الأسهم توديك للراكب" if k == "taxi" else "بلش التوصيل! روح استلم الطلب")


func stop() -> void:
	if kind == "":
		return
	game.pas_door = 0.0
	pack = {}
	crate = 0
	kind = ""
	st = ""
	hop = {}
	_set_ring(Vector2.INF, true)
	_free()
	for n in old:
		if is_instance_valid(n["g"]):
			n["g"].queue_free()
	old = []
	if game.nav.target.get("job", false):
		game.nav.clear()
	game._make_car()


func _free() -> void:
	if not npc.is_empty() and is_instance_valid(npc["g"]):
		npc["g"].queue_free()
	npc = {}


func _next() -> void:
	stars = 5.0
	if kind == "taxi":
		st = "call"
		spot = _street(70.0, 330.0)
		npc = _person(spot)
		_drive_to(spot, "الراكب " + npc["n"])
		_set_ring(_curb(spot), true)
	else:
		st = "go"
		var l: Array = []
		for p in game.city.places:
			if p["ty"] == "food" or p["ty"] == "market":
				l.append(p)
		l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return game.pos2().distance_to(Vector2(a["x"], a["z"])) < game.pos2().distance_to(Vector2(b["x"], b["z"])))
		var t: Dictionary = l[0 if randf() < 0.6 else 1]
		from_n = t["n"]
		spot = Vector2(t["x"], float(t["door"]["z"]) + 6.0)
		game.nav.set_place(t)
		game.nav.target["job"] = true
		_set_ring(spot, true)


func act(a: String) -> void:
	if a == "job_taxi" or a == "job_food":
		start(a.substr(4))
		return
	if a == "job_take" and pack.is_empty():
		crate = randi_range(1, 9999)
		_set_ring(Vector2.INF, true)
		if game.nav.target.get("job", false):
			game.nav.clear()
		game._make_car()
		for q in game.car_node.get_meta("cargo", []):
			q.visible = false
		pack = {"t": 0.0, "n": 0, "out": false}
		game.sounds.hit("click")
	elif a == "job_give" and pack.is_empty():
		_set_ring(Vector2.INF, true)
		pack = {"t": 0.0, "n": 0, "out": true}


# الصندوق ينفتح، الصناديق تنتقل وحدة وحدة، وينسد
func _pack(dt: float) -> void:
	for q in ground.duplicate():
		q[1] -= dt
		if q[1] <= 0.0:
			q[0].queue_free()
			ground.erase(q)
	if pack.is_empty():
		return
	var car: Node3D = game.car_node
	var l: Array = car.get_meta("cargo", [])
	var t0: float = pack["t"]
	pack["t"] += dt
	var t: float = pack["t"]
	var lid: bool = Cars.door_name(car, false) == "Trunk"
	if t0 == 0.0 and lid:
		game.sounds.hit("door", 1.15)
	if lid:
		game.pas_door = 1.0 if t < 0.8 + l.size() * 0.24 + 0.4 else 0.0
	game.v = move_toward(game.v, 0.0, dt * 9.0)
	var k: int = clampi(int((t - (0.75 if lid else 0.15)) / 0.24) + 1, 0, l.size()) if t > (0.75 if lid else 0.15) else 0
	while int(pack["n"]) < k:
		var b: MeshInstance3D = l[pack["n"]]
		if pack["out"]:
			b.visible = false
			_drop_box(b, pack["n"])
		else:
			b.visible = true
			b.scale = Vector3(0.2, 0.2, 0.2)
			b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.16)
		pack["n"] += 1
		game.sounds.hit("land", 1.7)
	if t > 0.8 + l.size() * 0.24 + (1.0 if lid else 0.25):
		game.pas_door = 0.0
		if lid:
			game.sounds.hit("door")
		var o: bool = pack["out"]
		pack = {}
		if l.is_empty() and o:
			_drop_box(null, 0)
		_give() if o else _take()


# الصندوق ينزل عالگاع يم الزبون
func _drop_box(b: MeshInstance3D, i: int) -> void:
	if npc.is_empty():
		return
	var m: MeshInstance3D
	if b != null:
		m = MeshInstance3D.new()
		m.mesh = b.mesh
	else:
		m = game.cars.cargo_box([Vector3.ZERO, Vector3(0.34, 0.26, 0.34), "c98d4f"])
	var c := Vector2(npc["x"], npc["z"])
	var f: Vector2 = (_lane(c) - c).normalized()
	var s := Vector2(-f.y, f.x)
	var p: Vector2 = c + s * (0.75 + 0.52 * (i % 3)) + f * (0.25 - 0.55 * (i / 3))
	var y: float = game.ground_y(p, game.ground_y(c) + 0.3)
	game.add_child(m)
	m.position = Vector3(p.x, y + 0.7, p.y)
	m.rotation.y = i * 0.7
	m.visibility_range_end = 60.0
	m.create_tween().tween_property(m, "position:y", y, 0.2).set_ease(Tween.EASE_IN)
	ground.append([m, 17.0])


func _take() -> void:
	if kind != "food":
		return
	if true:
		st = "carry"
		goal = _street(150.0, 620.0)
		npc = _person(goal)
		far = maxf(150.0, game.pos2().distance_to(goal))
		clock = far / 7.5 + 40.0
		_drive_to(goal, "الزبون " + npc["n"])
		_set_ring(_curb(goal), false)
		game.sounds.hit("click")
		game.toast("استلمت الطلب، وصّله قبل ما يبرد")


func _give() -> void:
	if npc.is_empty() or kind != "food":
		return
	if true:
		crate = 0
		game.net.push_card()
		say(npc, Talk.GOT, "clap")
		_pay(18.0 + far / 1000.0 * 60.0, clampf(clock / 60.0, 0.0, 1.0) * 0.5, "food")
		npc["pose"] = "idle"
		_leave_after(3.0)


func _pay(base: float, tip: float, k: String) -> void:
	var a: int = roundi(base)
	var t: int = roundi(base * tip)
	game.cash += a + t
	stat[k] = int(stat[k]) + 1
	stat["sum"] = int(stat["sum"]) + a + t
	game.sounds.hit("cash")
	# الخبرة حسب طول المشوار، وزيادة إذا الزبون راضي
	var xp: int = clampi(roundi(4.0 + far / 85.0), 5, 18) + (2 if t > 0 else 0)
	game.add_xp(float(xp), true)
	game.tasks.did(k)
	game.toast("الأجرة %s%s، خبرة +%d" % [game.money(a), "، وإكرامية " + game.money(t) if t > 0 else "", xp])
	_set_ring(Vector2.INF, true)
	st = "rest"
	wait = 5.0
	if game.nav.target.get("job", false):
		game.nav.clear()


# الزبون يكمّل طريقه ويختفي بعيد
func _leave_after(sec: float) -> void:
	npc["wait"] = sec
	npc["life"] = 16.0
	old.append(npc)
	npc = {}


func bump(im: float) -> void:
	if kind == "taxi" and st == "ride" and im > 4.0:
		stars = maxf(1.0, stars - (1.0 if im > 12.0 else 0.5))
		_inside(Talk.SLOW)


# كلام الراكب من جوّه السيارة
func _inside(list: Array) -> void:
	var fem: bool = _fem()
	game.car_say(npc["n"], Talk.one(list, fem, game.gender == "f", game.pname), fem)
	chat_t = randf_range(13.0, 22.0)


func update(dt: float) -> void:
	_pack(dt)
	if shut_t > 0.0:
		shut_t -= dt
		if shut_t <= 0.0:
			game.pas_door = 0.0
			game.sounds.hit("door")
	for n in old.duplicate():
		if hop.get("n", {}) == n:
			continue
		n["life"] -= dt
		n["wait"] -= dt
		if n["wait"] <= 0.0 and n["path"].is_empty():
			var dir: float = 1.0 if randf() < 0.5 else -1.0
			n["path"] = [[n["x"] + dir * 40.0, n["z"]]]
			n["wait"] = 99.0
		game.shops._npc(n, dt)
		if n["life"] <= 0.0:
			n["g"].queue_free()
			old.erase(n)
	_hop(dt)
	if not active():
		return
	if st == "rest":
		wait -= dt
		if wait <= 0.0:
			_next()
		return
	if st == "carry":
		clock -= dt
	if not pack.is_empty():
		return
	if kind == "food" and _parked(dt):
		act("job_take" if st == "go" else "job_give")
		return
	if npc.is_empty():
		return
	if st != "ride" and hop.is_empty():
		game.shops._npc(npc, dt)
	if kind != "taxi":
		return
	var car := Vector2(game.car_x, game.car_z)
	match st:
		"call":
			if Cars.TWO.has(game.my_car()["k"]):
				stop()
				game.toast("وقف شغل التكسي، تحتاج سيارة")
			elif game.in_car and _parked(dt):
				st = "board"
				_set_ring(Vector2.INF, true)
				say(npc, ["هلا {n}، <فاضي/فاضية>؟", "السلام عليكم، توصّلني بلا زحمة؟"], "wave")
				npc["act_t"] = 1.2
				# الباب الي ورا باليمين
				var dc: Dictionary = Cars.DATA[game.my_car()["k"]]
				var side: float = (Vector2(npc["x"], npc["z"]) - car).dot(Vector2(cos(game.car_h), -sin(game.car_h)))
				npc["path"] = []
				if side > 0.0:
					npc["path"].append(game.car_spot(float(dc["w"]) + 0.6, -float(dc["l"]) - 0.7))
					npc["path"].append(game.car_spot(-float(dc["w"]) - 0.6, -float(dc["l"]) - 0.7))
				npc["path"].append(game.car_spot(-float(dc["side"]), float(dc["back"][2]) + 0.1))
				npc["after"] = _hop_in
				npc["fast"] = 2.0
		"board":
			if car.distance_to(Vector2(npc["x"], npc["z"])) > 20.0:
				st = "call"
				game.pas_door = 0.0
				npc["path"] = []
				npc["g"].off_board()
				hop = {}
				spot = Vector2(npc["x"], npc["z"])
				_set_ring(_curb(spot), true)
		"ride":
			chat_t -= dt
			if chat_t <= 0.0:
				_inside(Talk.FAST if absf(game.v) > 27.0 else Talk.RIDE)
			if game.in_car and _parked(dt):
				_arrive()


# مقعد راكب التكسي بسيارتي
func _back_seat() -> Node3D:
	for q in game.car_node.get_meta("seats", []):
		if q.back:
			return q
	return null


func _hop_in() -> void:
	game.pas_door = 1.0
	game.sounds.hit("door", 1.25)
	hop = {"k": -0.4, "dir": 1.0, "n": npc}


# الراكب يدخل ويكعد أو ينزل، والسيارة واگفة تنتظره
func _hop(dt: float) -> void:
	if hop.is_empty():
		return
	var n: Dictionary = hop["n"]
	var q: Node3D = _back_seat()
	if q == null or not is_instance_valid(n["g"]):
		hop = {}
		return
	hop["k"] = float(hop["k"]) + dt / float(Cars.times(q)["d"]) * float(hop["dir"])
	var k: float = hop["k"]
	var h: float = atan2(game.car_x - float(n["x"]), game.car_z - float(n["z"]))
	var o := Vector3(n["x"], 0.02, n["z"])
	if k <= 0.0:
		n["g"].off_board()
		n["g"].position = o
		n["g"].rotation.y = lerp_angle(n["g"].rotation.y, h, minf(1.0, dt * 9.0))
		n["g"].state("idle")
	else:
		n["g"].board(q, minf(k, 1.0), o, h)
	if hop["dir"] > 0.0 and k >= 1.0:
		n["g"].off_board()
		hop = {}
		_aboard()
	elif hop["dir"] < 0.0 and k <= -0.15:
		n["g"].off_board()
		hop = {}


func busy() -> bool:
	return not hop.is_empty()


func _aboard() -> void:
	st = "ride"
	game.pas_door = 0.0
	npc["g"].visible = false
	game.sounds.hit("door")
	# نصهم لمحل معروف ونصهم لشارع
	var l: Array = []
	for p in game.city.places:
		var d: float = game.pos2().distance_to(Vector2(p["x"], p["z"]))
		if d > 260.0 and d < 1100.0:
			l.append(p)
	if randf() < 0.65 and not l.is_empty():
		var t: Dictionary = l.pick_random()
		goal_n = t["n"]
		_drive_to(Vector2(t["x"], t["rz"]), goal_n)
		goal = Vector2(t["x"], t["rz"])
		_set_ring(Vector2(t["x"], float(t["rz"]) - 4.4), false)
	else:
		goal = _street(300.0, 900.0)
		goal_n = "البيت"
		_drive_to(goal, "بيت " + npc["n"])
		_set_ring(_curb(goal), false)
		goal = _lane(goal)
	far = game.nav.length if game.nav.length > 50.0 else game.pos2().distance_to(goal)
	_inside(["وديني إلى %s الله <يخليك/يخليج>" % goal_n])
	game._make_car()


func _arrive() -> void:
	game.pas_t = 0.0
	game.pas_lbl.text = ""
	var dc: Dictionary = Cars.DATA[game.my_car()["k"]]
	var at: Array = game.car_spot(-float(dc["side"]), float(dc["back"][2]) + 0.1)
	npc["x"] = at[0]
	npc["z"] = at[1]
	game.pas_door = 1.0
	shut_t = 2.3
	npc["g"].position = Vector3(npc["x"], 0.02, npc["z"])
	npc["g"].visible = true
	npc["pose"] = "idle"
	game.sounds.hit("door")
	say(npc, Talk.PAID if stars >= 3.0 else ["الحمد لله على السلامة، <سوق/سوقي> على <كيفك/كيفج> مرة ثانية"], "wave")
	_pay(15.0 + far / 1000.0 * 55.0, maxf(0.0, (stars - 3.0) / 2.0) * 0.4, "taxi")
	var gone: Dictionary = npc
	_leave_after(4.2)
	game._make_car()
	game.car_node.get_meta("doors")[Cars.door_name(game.car_node, false)][2] = 0.3
	hop = {"k": 1.0, "dir": -1.0, "n": gone}
	_hop(0.0)


func open() -> void:
	var box: VBoxContainer = game._scroll(game._open("الشغل", true, game.close_now))
	for q in [["taxi", "تكسي", "توصّل الناس بسيارتك. الأجرة حسب المسافة، والإكرامية حسب سياقتك."], ["food", "توصيل طلبات", "تستلم من المطعم أو السوبرماركت وتوصّل للزبون. بالماطور أسرع، وكل ما تسرع تزيد الإكرامية."]]:
		var k: String = q[0]
		game._label(box, q[1], 28, game.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var l: Label = game._label(box, q[2], 21, game.SUB)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		game._button(box, "وقّف الشغل" if kind == k else "ابدي", game.RED if kind == k else game.TEAL, func() -> void:
			if kind == k:
				stop()
				open()
			else:
				start(k))
		game._line(box)
	# الراكب إحنا: تكسي ياخذنا وين ما نريد
	game._label(box, "تكسي إلك", 28, game.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tl: Label = game._label(box, "سيارتك بعيدة؟ يجيك تكسي ويوصلك، وتگدر تتخطى الطريق. الأجرة حسب المسافة.", 21, game.SUB)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var wt: bool = game.rides.cst == "come" or game.rides.cst == "here"
	game._button(box, "إلغاء التكسي" if wt else "اطلب تكسي", game.RED if wt else game.TEAL, func() -> void:
		if wt:
			game.rides.cancel()
			game.close_now()
		else:
			game.rides.open())
	game._line(box)
	game._label(box, "مشاوير %d   طلبات %d   مجموع ربحك %s" % [int(stat["taxi"]), int(stat["food"]), game.money(int(stat["sum"]))], 21, game.TXT)
