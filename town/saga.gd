extends Node3D
# فصول القصة بعد البداية. كل فصل تسلسل خطوات: روح لمكان، مشهد، ملاحقة، اشتباك. إذا مات أو فشل يرجع لبداية الخطوة

const Man = preload("res://man.gd")
const CH := [
	["الظرف", 4, "وصّل ظرف للمينا، والظاهر أكو ناس ما يعجبهم", "15K"],
	["الدين", 8, "رجل الظل إله دين عند فيتر قديم", "20K وتصليح بنص السعر"],
	["الشاهد", 12, "أبو رعد يسألك سؤال واحد، وجوابك يغير كل شي", "لقب أو 25K"],
	["المينا", 16, "بضاعة أبو رعد لازم ما توصل", "40K"],
	["الشك", 17, "شفت شي ما چان لازم تشوفه", "10K"],
	["المراقبة", 18, "الجواب بمكان تعرفه من زمان", "15K"],
	["الوجه", 20, "منو رجل الظل؟", "سيارة رجل الظل"],
]
const YARD := 12
const YARD2 := 10
var game: Node = null
var live: bool = false
var ch: int = -1
var dead: bool = false
var stop: bool = false
var L: Array = []
var alarm: bool = false
var cars_l: Array = []
var trail: PackedVector3Array = []
var tr_v: Array = []
var lead: Node3D = null
var lead_p: PackedVector3Array = []
var lead_s: float = 0.0
var lead_v: float = 0.0
var props: Array = []
var loan: Dictionary = {}
var said: int = -1
var told_k: String = ""
var F: Node3D = null
var spin: float = 0.0
var tip_t: float = 0.0
var mash: float = 0.0


# ============ الحالة ============

func st() -> Dictionary:
	if not (game.S.get("saga") is Dictionary):
		game.S["saga"] = {}
	var q: Dictionary = game.S["saga"]
	q["c"] = clampi(int(q.get("c", 0)), 0, CH.size())
	q["s"] = maxi(0, int(q.get("s", 0)))
	return q


func T() -> Node3D:
	return game.tale


# يگدر يبدي هسه؟
func open_now() -> bool:
	var q: Dictionary = st()
	return not T().girl() and int(game.S["tale"]) == -1 and q["c"] < CH.size() and int(game.S["lvl"]) >= int(CH[q["c"]][1]) and not rest()


# بعد كل فصل رجل الظل يختفي لثاني يوم، حتى القصة ما تخلص بيوم واحد
func rest() -> bool:
	return int(st().get("d", 0)) >= game.quest.day()


func step(dt: float) -> void:
	_foes(dt)
	_chasers(dt)
	_lead_step(dt)
	if live or T().on != "" or not game.ready_ok:
		return
	tip_t -= dt
	# إشعار بسيط من ينفتح فصل
	if tip_t <= 0.0:
		tip_t = 3.0
		if open_now() and said != int(st()["c"]) and not game.ui.busy() and not game.jobs.busy():
			said = int(st()["c"])
			game.ui.big("رجل الظل يريدك", "فصل «%s» من القصة. المهمات ← القصة" % CH[said][0])
			game.snd.hit("level", 0.9)


func start() -> void:
	if live or not open_now():
		return
	if game.jobs.busy():
		game.jobs.cancel("")
	if game.mode in ["room", "pass", "boat"]:
		game.ui.toast("ارجع للشارع أول", true)
		return
	live = true
	stop = false
	dead = false
	ch = int(st()["c"])
	var ok: bool = await call(["_c0", "_c1", "_c2", "_c3", "_c4", "_c5", "_c6"][ch])
	_wipe()
	if ok:
		st()["c"] = ch + 1
		st()["s"] = 0
		st()["d"] = game.quest.day()
	live = false
	game.save()


func quit() -> void:
	stop = true


func on_die() -> bool:
	if live:
		dead = true
	return false


func _bad() -> bool:
	return dead or stop or not is_inside_tree()


# ينتهي الفصل بدون ما يكمل
func _fail(why: String) -> bool:
	_wipe()
	if not stop:
		game.ui.big("المهمة ما كملت", why if why != "" else "ارجع عيدها من المهمات ← القصة")
	return false


func _wipe() -> void:
	T()._hush()
	T().note_k = ""
	game.nav.stop()
	for q in L:
		if is_instance_valid(q["n"]):
			q["n"].queue_free()
	L.clear()
	for q in cars_l:
		if is_instance_valid(q["n"]):
			q["n"].queue_free()
	cars_l.clear()
	for n in props:
		if is_instance_valid(n):
			n.queue_free()
	props.clear()
	if lead != null and is_instance_valid(lead):
		lead.queue_free()
	lead = null
	alarm = false
	_unloan()
	# سيارة المهمة ما تبقى بالگراج
	for q in game.S["cars"].duplicate():
		if q.get("quest", false):
			var c: Node3D = game.ride.own()
			if c != null and c.get_meta("card") == q:
				if game.car == c:
					game.car = null
					game.mode = "walk"
					game.pad.driving = false
					game.put_me(c.global_transform * Vector3(2.2, 0.3, 0), game.me.yaw)
				game.fleet.erase(c)
				c.queue_free()
			game.S["cars"].erase(q)
	game.S["cur"] = clampi(int(game.S["cur"]), 0, maxi(0, game.S["cars"].size() - 1))


# ============ أدوات الخطوات ============

func tell(a: String, b: String) -> void:
	if told_k == a + b:
		return
	told_k = a + b
	T()._say(a, b, "إلغاء المهمة", quit)


func frame() -> float:
	await get_tree().process_frame
	return get_process_delta_time()


func fade() -> void:
	var d: Array = [false]
	game.ui.dark("", func() -> void: d[0] = true)
	while not d[0]:
		await frame()


# يمشي أو يسوق لمكان. every: ينشاف كل فريم، وإذا رجع false تفشل
func reach(p: Vector3, a: String, b: String, ic: String = "flag", r: float = 6.0, till: float = 0.0, every: Callable = Callable()) -> bool:
	tell(a, b)
	game.nav.go(p, a, ic)
	game.nav.goal["keep"] = true
	var t: float = 0.0
	var show: int = -1
	while true:
		var dt: float = await frame()
		if _bad():
			return false
		if T().note != null:
			T().note.visible = not game.ui.busy()
		if game.nav.goal.is_empty():
			game.nav.go(p, a, ic)
			game.nav.goal["keep"] = true
		if till > 0.0:
			t += dt
			var s: int = int(ceilf(till - t))
			if s != show and s >= 0:
				show = s
				game.pad.timer = "%d:%02d" % [s / 60, s % 60]
				game.pad.queue_redraw()
			if t > till:
				game.pad.timer = ""
				return false
		if every.is_valid() and not every.call(dt):
			game.pad.timer = ""
			return false
		var h: Vector3 = game.here()
		var slow: bool = game.mode == "walk" or game.mode == "drive" and absf(game.car.v) < 3.0 or game.mode == "boat"
		if Vector2(h.x - p.x, h.z - p.z).length() < r and slow and not game.ui.busy():
			game.nav.stop()
			game.pad.timer = ""
			return true
	return false


# ينزل من السيارة ويوگف بمكان بالضبط (بالظلام)
func stand(p: Vector3, yw: float) -> void:
	if game.mode == "drive" and game.car != null:
		var c: Node3D = game.car
		c.on = false
		c.hand = true
		c.linear_velocity = Vector3.ZERO
		game.pad.driving = false
		game.car = null
		game.mode = "walk"
	game.put_me(p, yw)
	game.cy = yw


# مكان تصوير: نقطة واتجاه، ووقت، وشارع فاضي
func stage(p: Vector3, yw: float, hour: float) -> void:
	T().c0 = Vector3(p.x, 0.15, p.z)
	T().cyaw = yw
	game.world.stream(p, true)
	game.life.clear(p, 70.0)
	game.life.calm(p, 50.0)
	if hour >= 0.0:
		game.world.hour = hour


func film(cast: Dictionary, steps: Array, nm: Dictionary = {}) -> void:
	T()._hush()
	T().on = "saga"
	T().cam_on = true
	game.me.visible = false
	var was: String = game.held_k
	if game.Gun.G.has(was):
		game.guns.take("")
	F = T()._film()
	var d: Array = [false]
	F.play(cast, steps, func() -> void: d[0] = true, nm)
	while not d[0]:
		await frame()
	for k in cast:
		if cast[k] != null and is_instance_valid(cast[k]) and cast[k] is Man and cast[k].get_parent() == T():
			cast[k].queue_free()
	T().cam_on = false
	T().on = ""
	told_k = ""
	game.me.visible = true
	game.snd.level("engine", 0.0)
	game.sky_now()
	if game.ui.win != null:
		game.ui.win.queue_free()
		game.ui.win = null
	game.ui.kind = ""
	game.pad.visible = true
	game.pad.driving = game.mode == "drive"


func man(l: Dictionary, x: float, z: float, tx: float, tz: float) -> Man:
	var m: Man = T()._actor(l)
	T()._put(m, x, z, T()._w(tx, tz))
	m.state("stop")
	return m


func cam_at(a: Vector3, b: Vector3, f: float = 40.0) -> void:
	game.cam.fov = f
	game.cam.look_at_from_position(a, b)


func box(sz: Vector3, c: String, met: float = 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	var t := StandardMaterial3D.new()
	t.albedo_color = Color(c)
	t.metallic = met
	t.roughness = 0.7 if met < 0.1 else 0.35
	b.material = t
	m.mesh = b
	return m


func prop(n: Node3D) -> Node3D:
	add_child(n)
	props.append(n)
	return n


func hand(n: Node3D, m: Man, right: bool, off: Vector3, tilt: Vector3 = Vector3.ZERO) -> void:
	var b: int = Man.ARM_R + 2 if right else Man.ARM_L + 2
	var t: Transform3D = m.sk.global_transform * m.sk.get_bone_global_pose(b)
	n.global_transform = Transform3D(Basis(Vector3.UP, m.yaw) * Basis.from_euler(tilt), t.origin + t.basis.x.normalized() * (-0.10 if right else 0.10) + Basis(Vector3.UP, m.yaw) * off)


# ============ الشخصيات ============

func look(d: Dictionary) -> Dictionary:
	var l: Dictionary = game.look()
	l["mh"] = d
	l["g"] = "f" if str(d["b"]).begins_with("f") else "m"
	return l


func l_shadow() -> Dictionary:
	return T().abu_look()


# بدون كمامة ونظارة
func l_sarmad() -> Dictionary:
	var l: Dictionary = T().abu_look()
	l["mh"].erase("glass")
	l["mh"].erase("mask")
	l["mh"]["beard"] = "stub"
	return l


func l_raad() -> Dictionary:
	return look({"b": "m3", "skin": "m2o", "hair": "short02", "hc": "1a1614", "brow": "eyebrow003", "eye": "brown", "beard": "full", "face": {"old": 0.6, "headWidth": 0.5, "noseSize": 0.4}, "top": "male_elegantsuit01_top", "topc": "4a1e22", "bot": "male_elegantsuit01_bot", "botc": "1b1b1f", "shoes": "shoes04", "glass": "gl_gold"})


func l_sinan() -> Dictionary:
	return look({"b": "m2", "skin": "m1o", "hair": "short02", "hc": "b9b4ac", "brow": "eyebrow002", "eye": "brown", "beard": "full", "face": {"old": 0.95}, "top": "male_worksuit01", "topc": "", "bot": "", "botc": "", "shoes": "shoes01"})


func l_gang(i: int) -> Dictionary:
	return look({"b": ["m2", "m0", "m3"][i % 3], "skin": ["m2", "m1", "m3"][i % 3], "hair": ["short01", "short02", "short03"][i % 3], "hc": "17120f", "brow": "eyebrow003", "eye": "brown", "beard": ["", "full", "stub"][i % 3], "face": {}, "top": ["male_casualsuit04_top", "male_casualsuit05_top", "male_casualsuit06_top"][i % 3], "topc": ["1d1f23", "3a1f22", "2a2d33"][i % 3], "bot": "male_casualsuit04_bot", "botc": "23262b", "shoes": "shoes01", "mask": "111418" if i % 2 == 0 else ""})


# ============ رجال العصابة ============

func foe(p: Vector3, yw: float, i: int, gun: String, walk: float = 0.0) -> Dictionary:
	var m: Man = T()._actor(l_gang(i))
	remove_child(m) if m.get_parent() == self else null
	m.global_position = Vector3(p.x, game._gy(p + Vector3(0, 0.8, 0)) if p.y < 2.0 else p.y, p.z)
	m.yaw = yw
	m.rotation.y = yw
	m.state("stop")
	if gun != "":
		m.gun_hold(gun, game.Gun.build(gun, {"c": 0}), game.Gun.G[gun]["two"])
	var q: Dictionary = {"n": m, "hp": 60.0, "gun": gun, "p0": m.global_position, "y0": yw, "walk": walk, "wt": randf_range(0.0, 3.0), "on": "idle", "t": randf_range(0.6, 1.6), "b": 0, "bt": 0.0, "dead": 0.0, "side": 1.0 if randf() < 0.5 else -1.0, "see": 0.0, "y": m.global_position.y}
	L.append(q)
	return q


func alive() -> int:
	return L.filter(func(q: Dictionary) -> bool: return q["on"] != "dead").size()


func men() -> Array:
	var o: Array = []
	for q in L:
		if q["on"] != "dead" and is_instance_valid(q["n"]):
			o.append(q["n"])
	return o


func hit(n: Node3D, k: float, f: Vector3) -> void:
	alarm = true
	for q in L:
		if q["n"] != n or q["on"] == "dead":
			continue
		q["hp"] -= k
		n.ouch_t = 0.0
		n.ouch_d = f * 0.6
		if q["hp"] <= 0.0:
			q["on"] = "dead"
			q["dead"] = 14.0
			n.gun_aim = false
			n.strafe = false
			var fr: bool = n.fwd().dot(f) < 0.0
			n.yaw = atan2(-f.x, -f.z) if fr else atan2(f.x, f.z)
			n.rotation.y = n.yaw
			n.act("die1" if not fr else "die2")


func _foes(dt: float) -> void:
	if L.is_empty():
		return
	var me: Vector3 = game.here()
	for q in L:
		var m: Man = q["n"]
		if not is_instance_valid(m):
			continue
		if q["on"] == "dead":
			m.act_step(false)
			q["dead"] -= dt
			if q["dead"] <= 0.0:
				m.visible = false
			continue
		var at: Vector3 = m.global_position
		var d: Vector3 = (me - at) * Vector3(1, 0, 1)
		var l: float = d.length()
		if l > 160.0:
			continue
		var eye: Vector3 = at + Vector3(0, 1.5, 0)
		var clear: bool = l < 60.0 and absf(me.y - at.y) < 12.0 and _free(eye, me + Vector3(0, 1.2, 0))
		if q["on"] == "idle":
			# يفتر بمكانه، ويشوفك إذا گدامه
			if float(q["walk"]) > 0.0:
				q["wt"] += dt
				var k: float = fposmod(q["wt"], 14.0)
				var to: Vector3 = q["p0"] + Vector3(sin(q["y0"]), 0, cos(q["y0"])) * (float(q["walk"]) if k < 7.0 else 0.0)
				if at.distance_to(to) > 0.4:
					T()._step(m, to, 1.25, dt)
				else:
					m.vel = 0.0
					m.state("stop")
				m.global_position.y = q["y"]
			var f: float = m.fwd().dot(d.normalized()) if l > 0.1 else 1.0
			var v: float = 0.0
			if clear and (l < 5.0 or l < 26.0 and f > 0.55):
				v = 1.5 if l < 9.0 else 0.7
			q["see"] = clampf(float(q["see"]) + (v * dt if v > 0.0 else -0.4 * dt), 0.0, 1.0)
			if q["see"] >= 1.0:
				alarm = true
			if alarm:
				q["on"] = "fight"
				q["t"] = randf_range(0.5, 1.4)
			continue
		# اشتباك
		var yw: float = atan2(d.x, d.z)
		m.aim_y = yw
		m.aim_p = clampf(atan2(me.y + 1.1 - eye.y, maxf(l, 0.5)), -0.9, 0.9)
		if game.guns.down or game.mode == "faint" or T().film_on():
			m.gun_aim = false
			m.state("stop")
			continue
		var go: bool = not clear or l > 26.0
		m.gun_aim = not go and q["gun"] != ""
		m.strafe = m.gun_aim
		q["bt"] -= dt
		var mv := Vector3.ZERO
		if go:
			mv = d.normalized() * 4.3
		else:
			q["t"] -= dt
			if fposmod(q["t"], 5.0) < 1.4 and q["b"] == 0:
				mv = d.normalized().cross(Vector3.UP) * 1.5 * float(q["side"])
			if q["gun"] == "" and l > 1.3:
				mv = d.normalized() * 4.6
		if mv.length() > 0.1:
			var np: Vector3 = m._slide(at + mv * dt)
			if q["n"].global_position.y > 2.0 and not _floor(np):
				np = at
				q["side"] = -float(q["side"])
			if np.distance_to(at) < mv.length() * dt * 0.2:
				q["side"] = -float(q["side"])
				if go:
					np = m._slide(at + mv.cross(Vector3.UP) * dt * float(q["side"]))
			m.global_position = Vector3(np.x, q["y"], np.z)
			m.vel = mv.length()
			m.gait = 1 if m.vel > 2.2 else 0
			m.state("walk")
		else:
			m.vel = 0.0
			m.state("stop")
		var ty: float = atan2(mv.x, mv.z) if go else yw - (0.35 if m.gun_two else 0.0)
		m.yaw = lerp_angle(m.yaw, ty, 1.0 - exp(-dt * 8.0))
		m.rotation.y = m.yaw
		if go or not clear:
			continue
		if q["gun"] == "":
			# بوكس
			if l < 1.6 and q["t"] <= 0.0:
				q["t"] = randf_range(1.1, 1.9)
				m.act("box_c")
				game.got_hit(6.0, d.normalized())
			continue
		if q["t"] <= 0.0 and q["b"] == 0:
			q["b"] = randi_range(2, 4) if m.gun_two else randi_range(1, 2)
			q["bt"] = 0.0
		if q["b"] > 0 and q["bt"] <= 0.0 and m.aim_w > 0.9:
			q["bt"] = 0.13 if m.gun_two else 0.26
			q["b"] -= 1
			if q["b"] == 0:
				q["t"] = randf_range(1.3, 2.6)
			_fire(m.muzzle(), l, m, q["gun"])


func _free(a: Vector3, b: Vector3) -> bool:
	var h: Dictionary = game.me._ray(a, b, 1)
	return h.is_empty()


func _floor(p: Vector3) -> bool:
	var h: Dictionary = game.me._ray(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.8, 0), 1)
	return not h.is_empty()


# طلقة من عدو: تصيب أو تمر يمه، وأثرها ينشاف
func _fire(from: Vector3, l: float, m: Man, k: String) -> void:
	var me: Vector3 = game.here() + Vector3(0, 1.1 if game.mode != "drive" else 0.8, 0)
	var v: float = game.me.vel if game.mode == "walk" else (absf(game.car.v) if game.mode == "drive" else 4.0)
	var p: float = clampf(0.50 - l * 0.010 - v * 0.045, 0.06, 0.46) if game.mode == "walk" else clampf(0.46 - l * 0.008 - v * 0.010, 0.08, 0.40)
	var ok: bool = randf() < p
	var to: Vector3 = me
	if not ok:
		var s: Vector3 = (me - from).normalized().cross(Vector3.UP)
		to = me + s * randf_range(0.6, 2.0) * (1.0 if randf() < 0.5 else -1.0) + Vector3(0, randf_range(-0.9, 0.8), 0)
		to = from + (to - from) * 1.9
	var h: Dictionary = game.guns._ray(from + (to - from).normalized() * 0.6, to)
	var s2: int = -1
	var n: Vector3 = (from - to).normalized()
	if ok and (h.is_empty() or (h["position"] as Vector3).distance_to(me) < 2.4):
		s2 = 4 if game.mode == "drive" else 6
		if game.mode == "drive":
			var c: Dictionary = game.card()
			if not c.is_empty():
				c["e"] = maxf(0.0, float(c["e"]) - 0.016)
			if randf() < 0.15:
				game.guns.hurt(3.0, -n, "")
		else:
			game.guns.hurt(4.5, -n, "")
	elif not h.is_empty():
		to = h["position"]
		n = h["normal"]
		s2 = game.guns.surf(h)
	if m != null:
		m.kick = 1.0
		game.guns._show(k, m, to, s2, n, false)
	else:
		game.guns.show_from(k, from, to, s2, n)
	if s2 < 0:
		var c2: Vector3 = Geometry3D.get_closest_point_to_segment(me, from, to)
		if c2.distance_to(me) < 1.6:
			game.guns.hear("whiz", c2, 0.7)


# ============ سيارات تلحگ ============

func chaser(back: float, k: String, c: String, shoot: bool) -> void:
	var n: Node3D = game.cars.make_player({"k": k, "c": c, "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 3, "s": 0, "n": 0}}, l_gang(cars_l.size()), 1)
	add_child(n)
	game.cars.lights(n, 1.0, 0.0)
	n.visible = false
	cars_l.append({"n": n, "s": -back, "v": maxf(16.0, (absf(game.car.v) if game.mode == "drive" else 0.0) + 3.0), "shoot": shoot, "t": 2.0 + cars_l.size(), "b": 0, "bt": 0.0, "x": 0.9 if cars_l.size() % 2 == 0 else -0.9, "spin": 0.0, "gone": false, "esc": 0.0, "see": 0.0, "los": true, "oops": 0.0, "slip": 14.0 + 5.0 * cars_l.size()})
	if cars_l.size() == 1:
		hunt = 0.0


func _trail_len() -> float:
	return (trail.size() - 1) * 3.0 if not trail.is_empty() else 0.0


var hunt: float = 0.0
# أقصى سرعة للفة الي گدامه، ومرات يغلط بيها
func _bend(s: float, v: float) -> float:
	var o: float = 99.0
	var q: Dictionary = {}
	for z in cars_l:
		if z["s"] == s:
			q = z
	for k in range(0, 9):
		var i: int = int((s + 60.0) / 3.0) + k
		if i < 2 or i > trail.size() - 3:
			continue
		var a: Vector3 = (trail[i] - trail[i - 2]) * Vector3(1, 0, 1)
		var b: Vector3 = (trail[i + 2] - trail[i]) * Vector3(1, 0, 1)
		var g: float = a.angle_to(b) if a.length() > 0.5 and b.length() > 0.5 else 0.0
		if g < 0.12:
			continue
		var c: float = clampf(sqrt(7.2 * 6.0 / g), 7.0, 40.0)
		o = minf(o, sqrt(c * c + 14.0 * 3.0 * k))
		if k < 2 and g > 0.35 and hunt > float(q.get("slip", 99.0)):
			q["slip"] = hunt + randf_range(16.0, 25.0)
			q["oops"] = 2.6
			game.snd.hit("skid1", 1.0, clampf(1.0 - q["n"].global_position.distance_to(game.here()) / 60.0, 0.0, 0.8))
	return o


func _chasers(dt: float) -> void:
	if cars_l.is_empty():
		if not trail.is_empty():
			trail.clear()
			game.pad.timer = ""
			game.pad.queue_redraw()
		return
	var p: Vector3 = game.here()
	if game.mode == "drive":
		p = game.car.global_position
	if trail.is_empty():
		# أثر وهمي ورا اللاعب حتى يطلعون من الشارع نفسه
		var path: PackedVector3Array = game.nav.find(p, game.nav.goal["p"]) if not game.nav.goal.is_empty() else PackedVector3Array()
		var f: Vector3 = -game.car.global_basis.z if game.mode == "drive" else -game.me.fwd()
		for i in range(20, 0, -1):
			trail.append(p + f * 3.0 * i)
		trail.append(p)
	while trail[-1].distance_to(p) >= 3.0:
		trail.append(trail[-1] + (p - trail[-1]).normalized() * 3.0)
	var end: float = _trail_len() + trail[-1].distance_to(p)
	var drv: bool = game.mode == "drive"
	var mv: float = absf(game.car.v) if drv else game.me.vel
	hunt += dt
	var flee: float = 0.0
	for i in cars_l.size():
		var q: Dictionary = cars_l[i]
		if q["gone"]:
			q["v"] = maxf(0.0, q["v"] - 9.0 * dt)
		else:
			# سرعتهم إلها حد وعجلتهم مثل السيارات، يخففون باللفات ويغلطون أحياناً، وكل ما طالت يتعبون
			var gap: float = end - q["s"] - 60.0 - 5.0
			var top: float = maxf(10.0, minf(24.0 - 2.0 * i, game.car.vmax * 0.85 if drv else 24.0) - maxf(0.0, hunt - 30.0) * 0.15)
			var w: float = clampf(mv + (gap - 5.0 - 11.0 * i) * 0.40, 0.0, minf(top, _bend(q["s"], q["v"])))
			if q["oops"] > 0.0:
				q["oops"] -= dt
				w = minf(w, 3.5)
			q["v"] = move_toward(q["v"], w, (5.6 * (1.0 - 0.5 * q["v"] / 24.0) if w > q["v"] else 11.0) * dt)
			# يضيع: ابتعدت هواي، أو لفيت وما يشوفك
			q["see"] -= dt
			if q["see"] <= 0.0:
				q["see"] = 0.25
				q["los"] = not q["n"].visible or game.me._ray(q["n"].global_position + Vector3(0, 1.4, 0), p + Vector3(0, 1.2, 0), 1).is_empty()
			var away: bool = gap > 75.0 or not q["los"] and gap > 26.0
			q["esc"] = maxf(0.0, q["esc"] + (dt if away else -0.8 * dt))
			flee = maxf(flee, q["esc"]) if away else flee
			if q["esc"] > 4.0:
				q["gone"] = true
				if cars_l.all(func(z: Dictionary) -> bool: return z["gone"]):
					game.ui.big("ضيّعتهم!", "كمل طريقك على راحتك")
					game.snd.hit("level", 1.0)
				else:
					game.ui.toast("ضيّعت واحد منهم، بقى الثاني")
	var tx: String = "" if cars_l.all(func(z: Dictionary) -> bool: return z["gone"]) else ("راح تضيعهم..." if flee > 0.6 else "يلحگوك! اسرع ولف بالشوارع")
	if game.pad.timer != tx:
		game.pad.timer = tx
		game.pad.queue_redraw()
	for i in cars_l.size():
		var q: Dictionary = cars_l[i]
		q["s"] += q["v"] * dt
		var s: float = clampf((q["s"] + 60.0) / 3.0, 0.0, trail.size() - 1.001)
		var a: Vector3 = trail[int(s)]
		var b: Vector3 = trail[mini(int(s) + 1, trail.size() - 1)]
		var d: Vector3 = trail[mini(int(s) + 3, trail.size() - 1)] - trail[maxi(int(s) - 1, 0)]
		var n: Node3D = q["n"]
		if d.length() > 0.1:
			var yw: float = atan2(d.x, d.z)
			n.rotation.y = lerp_angle(n.rotation.y, yw, 1.0 - exp(-dt * 7.0)) if n.visible else yw
		var x: Vector3 = Vector3(cos(n.rotation.y), 0, -sin(n.rotation.y)) * float(q["x"])
		n.global_position = a.lerp(b, s - int(s)) * Vector3(1, 0, 1) + x + Vector3(0, a.lerp(b, s - int(s)).y - 0.05, 0)
		var g: float = game._gy(n.global_position + Vector3(0, 0.6, 0))
		if absf(g - n.global_position.y) < 1.2:
			n.global_position.y = g
		n.visible = not q["gone"] or n.global_position.distance_to(p) < 70.0
		q["spin"] = fposmod(q["spin"] + q["v"] * dt / 0.36, TAU)
		game.cars.roll(n, q["spin"], 0.0, q["v"], true)
		var l: float = n.global_position.distance_to(p)
		if not q["shoot"] or q["gone"] or game.guns.down or not q["los"] or hunt < 5.0 or l > 42.0 or l < 3.0:
			continue
		q["t"] -= dt
		q["bt"] -= dt
		# كل ما خففت أكثر، يرمون أكثر
		if q["t"] <= 0.0 and q["b"] == 0:
			q["b"] = 3
			q["t"] = lerpf(1.5, 3.2, clampf(mv / 20.0, 0.0, 1.0))
		if q["b"] > 0 and q["bt"] <= 0.0:
			q["bt"] = 0.13
			q["b"] -= 1
			_fire(n.global_transform * Vector3(-1.05, 1.12, 0.9), l, null, "ak74")


# ============ سيارة أو شخص نلحگه ============

func lead_go(n: Node3D, a: Vector3, b: Vector3, v: float, foot: bool) -> void:
	lead = n
	lead_p = game.nav.find(a, b)
	if foot:
		lead_p = PackedVector3Array([a, b])
	lead_s = 0.0
	lead_v = v
	spin = 0.0


func _lead_len() -> float:
	var l: float = 0.0
	for i in range(1, lead_p.size()):
		l += lead_p[i].distance_to(lead_p[i - 1])
	return l


func _lead_step(dt: float) -> void:
	if lead == null or lead_p.size() < 2 or lead_v <= 0.0:
		return
	lead_s += lead_v * dt
	var s: float = lead_s
	var i: int = 1
	while i < lead_p.size() - 1 and s > lead_p[i].distance_to(lead_p[i - 1]):
		s -= lead_p[i].distance_to(lead_p[i - 1])
		i += 1
	var a: Vector3 = lead_p[i - 1]
	var b: Vector3 = lead_p[i]
	var l: float = maxf(a.distance_to(b), 0.01)
	var p: Vector3 = a.lerp(b, minf(1.0, s / l))
	if s >= l and i == lead_p.size() - 1:
		lead_v = 0.0
	if lead is Man:
		T()._step(lead, p + (b - a).normalized() * 0.6, lead_v, dt)
		lead.global_position = Vector3(p.x, game._gy(p + Vector3(0, 0.8, 0)), p.z)
		return
	var d: Vector3 = b - a
	if i < lead_p.size() - 1 and l - s < 7.0:
		d = d.normalized().lerp((lead_p[i + 1] - b).normalized(), (7.0 - l + s) / 14.0)
	lead.rotation.y = lerp_angle(lead.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 6.0))
	var r := Vector3(-cos(lead.rotation.y), 0, sin(lead.rotation.y))
	p += r * 1.9
	lead.global_position = Vector3(p.x, game._gy(Vector3(p.x, p.y + 0.6, p.z)), p.z)
	spin = fposmod(spin + lead_v * dt / 0.36, TAU)
	game.cars.roll(lead, spin, 0.0, lead_v, true)


# يلحگه لحد ما يوصل: لا يقرب ولا يضيعه
func follow(a: String, b: String, lo: float, hi: float) -> bool:
	tell(a, b)
	var near: float = 0.0
	var lost: float = 0.0
	var L0: float = _lead_len()
	while true:
		var dt: float = await frame()
		if _bad():
			return false
		if T().note != null:
			T().note.visible = not game.ui.busy()
		var l: float = lead.global_position.distance_to(game.here())
		game.nav.go(lead.global_position, "", "eye")
		game.nav.goal["keep"] = true
		near = near + dt if l < lo else maxf(0.0, near - dt)
		lost = lost + dt if l > hi else maxf(0.0, lost - dt)
		game.pad.timer = "قريب هواي!" if near > 0.3 else ("راح يضيع منك!" if lost > 0.3 else "")
		if near > 3.0 or lost > 9.0:
			game.pad.timer = ""
			game.nav.stop()
			return false
		if lead_v <= 0.0 or lead_s > L0 - 1.0:
			if l < hi:
				game.pad.timer = ""
				game.nav.stop()
				return true
	return false


# ============ سلاح للمهمة ============

func lend_gun(who: String) -> void:
	for k in game.Gun.ORDER:
		if not game.guns.mine(k).is_empty() and int(game.guns.mine(k)["n"]) + int(game.S["ammo"].get(k, 0)) >= 20:
			game.guns.take(k)
			return
	if game.guns.mine("g17").is_empty():
		game.S["guns"]["g17"] = {"n": 15, "c": 0, "own": [], "loan": true}
		loan = {"g": true}
	loan["am"] = int(game.S["ammo"].get("g17", 0))
	game.S["ammo"]["g17"] = maxi(60, int(game.S["ammo"].get("g17", 0)))
	game.ui.toast("%s انطاك مسدس وعتاد لهالمهمة" % who)
	game.guns.take("g17")


func _unloan() -> void:
	if loan.is_empty():
		return
	if loan.get("g", false):
		if game.held_k == "g17":
			game.guns.take("")
		game.S["guns"].erase("g17")
	game.S["ammo"]["g17"] = mini(int(game.S["ammo"].get("g17", 0)), int(loan["am"]))
	loan = {}


# سيارة المهمة: يركبها اللاعب ويسوقها
func quest_car(k: String, c: String, p: Vector3, yw: float) -> Dictionary:
	var q: Dictionary = {"k": k, "c": c, "p": 1.0, "d": 0.6, "e": 1.0, "b": 1.0, "f": 0.8, "lent": true, "quest": true, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	game.S["cars"].append(q)
	game.S["cur"] = game.S["cars"].size() - 1
	game.spawn_car(q, p + Vector3(0, 0.12, 0), yw)
	return q


func _curb(p: Vector3) -> Array:
	return game.free_curb(p)


func _lot(i: int, x: float, z: float) -> Vector3:
	return game.parks._lt(i) * Vector3(x, 0.05, z)


func gift(k: int, xp: int, why: String) -> void:
	game.earn(k, xp, why)
	game.save()


# مكان اللقاء: تحت نهاية الجسر يم النهر
func meet() -> Vector3:
	for e in game.nav.edges:
		if e["k"] == "bridge":
			var p: PackedVector3Array = e["p"]
			var d: Vector3 = (p[1] - p[0]).normalized()
			var q: Vector3 = p[0] - d * 16.0
			return game.nav.curb(q)[0]
	return game.nav.curb(game.home())[0]


# رصيف المينا
func port() -> Vector3:
	return game.nav.curb(Vector3(36.0, 0.15, 440.0))[0]


func curb_yaw(p: Vector3) -> float:
	return game.nav.curb(p)[1]


func _fix_at() -> Dictionary:
	return game.world.J["spot"][35]


# وگفة اثنين على الرصيف: رجل الظل واللاعب
func two(p: Vector3, l2: Dictionary, hour: float) -> Array:
	var c: Array = game.nav.curb(p)
	stage(c[0], c[1], hour)
	T()._clear_spot()
	var me: Man = man(game.look(), 3.1, 1.6, 2.2, 0.2)
	var o: Man = man(l2, 2.2, 0.2, 3.1, 1.6)
	return [me, o]


# اللاعب يرجع واگف بمكان المشهد
func after(x: float = 3.1, z: float = 1.6) -> void:
	var p: Vector3 = T()._w(x, z)
	stand(Vector3(p.x, 0.3, p.z), T().cyaw)


# سيارتي تصير يمي ببلاش
func my_car() -> void:
	var c: Array = game.S["cars"].filter(func(q: Dictionary) -> bool: return not q.get("quest", false))
	if c.is_empty() or game.mode == "drive":
		return
	var i: int = clampi(int(game.S["cur"]), 0, game.S["cars"].size() - 1)
	var q: Dictionary = game.S["cars"][i]
	var z: Array = game.free_curb(game.me.global_position)
	q.erase("pk")
	game.spawn_car(q, z[0] + Vector3(0, 0.12, 0), z[1])


# ============ 1: الظرف ============

func _c0() -> bool:
	var q: Dictionary = st()
	var m: Vector3 = meet()
	var pier: Vector3 = port()
	if q["s"] == 0:
		if not await reach(m, "رجل الظل يريدك", "روح للجسر. گال تعال وحدك.", "user", 9.0):
			return _fail("")
		await fade()
		stand(m, 0.0)
		var a: Array = two(m, l_shadow(), 23.0)
		var env: Node3D = prop(box(Vector3(0.24, 0.16, 0.012), "d9c48e"))
		var sh: Man = a[1]
		var me: Man = a[0]
		await film({"me": me, "shadow": sh}, [
			{"say": "fa00", "tick": func(_u: float, _d: float) -> void: env.visible = false},
			{"say": "fa01"},
			{"say": "fa02", "do": func() -> void:
				env.visible = true, "tick": func(_u: float, _d: float) -> void: hand(env, sh, true, Vector3(0, 0.05, 0.05), Vector3(-0.6, 0, 0))},
			{"say": "fa03", "tick": func(_u: float, _d: float) -> void: hand(env, sh, true, Vector3(0, 0.05, 0.05), Vector3(-0.6, 0, 0))},
			{"len": 2.9, "do": func() -> void:
				sh.act("give")
				me.act("give"), "tick": func(u: float, _d: float) -> void:
				hand(env, sh if u < 1.3 else me, true, Vector3(0, 0.04, 0.05), Vector3(-0.5, 0, 0))
				var c: Vector3 = (sh.global_position + me.global_position) * 0.5
				var s: Vector3 = (me.global_position - sh.global_position).normalized().cross(Vector3.UP)
				cam_at(c + s * (1.9 - 0.1 * u) + Vector3(0, 1.35, 0), c + Vector3(0, 1.08, 0), 38.0)},
			{"say": "fa04", "tick": func(_u: float, _d: float) -> void: hand(env, me, true, Vector3(0, 0.05, 0.05), Vector3(-0.6, 0, 0))},
			{"say": "fa05", "tick": func(_u: float, _d: float) -> void: hand(env, me, true, Vector3(0, 0.05, 0.05), Vector3(-0.6, 0, 0))},
			{"say": "fa06", "tick": func(_u: float, _d: float) -> void: hand(env, me, true, Vector3(0, 0.05, 0.05), Vector3(-0.6, 0, 0))},
		])
		env.visible = false
		after()
		my_car()
		q["s"] = 1
		game.save()
	# الملاحقة
	var on_f := func(_dt: float) -> bool:
		if cars_l.is_empty() and game.mode == "drive" and game.car.global_position.distance_to(m) > 90.0:
			chaser(38.0, "suv", "0c0d0f", true)
			chaser(62.0, "sedan", "23262b", true)
			game.ui.big("يلحگوك!", "اسرع ولف بالشوارع حتى تضيعهم")
			game.snd.hit("skid1", 1.0)
		var c: Dictionary = game.card()
		return not (game.mode == "drive" and not c.is_empty() and float(c["e"]) <= 0.0)
	if not await reach(pier, "وصّل الظرف", "ودّيه للمينا، وسلّمه لواحد لابس أصفر.", "flag", 16.0, 0.0, on_f):
		return _fail("لازم تكون أسرع. عيدها من المهمات ← القصة")
	await fade()
	for z in cars_l:
		z["n"].visible = false
	cars_l.clear()
	stand(pier, 0.0)
	stage(pier, curb_yaw(pier), 23.0)
	T()._clear_spot()
	var me2: Man = man(game.look(), 3.2, 0.0, 2.2, 1.4)
	var yl: Man = man(look({"b": "m0", "skin": "m2", "hair": "short01", "hc": "17120f", "brow": "eyebrow002", "eye": "brown", "beard": "full", "face": {}, "top": "male_casualsuit05_top", "topc": "e0b010", "bot": "male_casualsuit04_bot", "botc": "2b2d33", "shoes": "shoes01"}), 2.2, 1.4, 3.2, 0.0)
	var sh2: Man = man(l_shadow(), 3.6, -6.0, 3.2, 0.0)
	sh2.visible = false
	var en: Node3D = prop(box(Vector3(0.24, 0.16, 0.012), "d9c48e"))
	await film({"me": me2, "yel": yl, "shadow": sh2}, [
		{"len": 3.2, "do": func() -> void:
			me2.act("give")
			yl.act("give"), "tick": func(u: float, _d: float) -> void:
			hand(en, me2 if u < 1.4 else yl, true, Vector3(0, 0.04, 0.05), Vector3(-0.5, 0, 0))
			cam_at(T()._w(0.6 + 0.1 * u, -1.0) + Vector3(0, 1.55, 0), T()._w(2.7, 0.7) + Vector3(0, 1.15, 0), 42.0)},
		{"len": 3.0, "do": func() -> void:
			sh2.visible = true, "tick": func(u: float, dt: float) -> void:
			en.visible = false
			T()._step(yl, T()._w(2.4, 40.0), 1.5, dt)
			T()._step(sh2, T()._w(3.0, -1.5), 1.6 if u < 2.7 else 0.0, dt)
			if u > 1.2:
				T()._face(me2, sh2.global_position, 1.0 - exp(-dt * 6.0))
			cam_at(T()._w(1.4, 2.6) + Vector3(0, 1.55, 0), T()._w(3.2, -2.0) + Vector3(0, 1.2, 0), 42.0)},
		{"say": "fb00", "do": func() -> void:
			yl.visible = false
			T()._put(sh2, 3.0, -1.5, me2.global_position)
			T()._face(me2, sh2.global_position)
			sh2.state("stop")}, {"say": "fb01"}, {"say": "fb02"}, {"say": "fb03"},
	])
	after(3.2, 0.0)
	gift(15, 140, "حصتك من رجل الظل")
	return true


# ============ 2: الدين ============

func _c1() -> bool:
	var q: Dictionary = st()
	var m: Vector3 = meet()
	var fx: Dictionary = _fix_at()
	var shop := Vector3(fx["p"][0], 0.15, fx["p"][1])
	if q["s"] == 0:
		if not await reach(m, "رجل الظل يريدك", "عنده شغلة قديمة ما يگدر يسويها هو.", "user", 9.0):
			return _fail("")
		await fade()
		stand(m, 0.0)
		var a: Array = two(m, l_shadow(), 20.5)
		await film({"me": a[0], "shadow": a[1]}, [{"say": "ga00"}, {"say": "ga01"}, {"say": "ga02"}])
		after()
		my_car()
		q["s"] = 1
		game.save()
	if q["s"] == 1:
		if not await reach(shop, "روح لسنان", "ورشته على الخريطة. گله رجل الظل دزني.", "fix", 8.0):
			return _fail("")
		await fade()
		stand(shop, float(fx["yaw"]))
		stage(shop, float(fx["yaw"]), 17.0)
		var me: Man = man(game.look(), 0.9, 0.6, -0.4, -0.5)
		var sn: Man = man(l_sinan(), -0.4, -0.5, 0.9, 0.6)
		await film({"me": me, "sinan": sn}, [{"say": "gb00"}, {"say": "gb01"}, {"say": "gb02"}, {"say": "gb03"}, {"say": "gb04"}, {"say": "gb05"}, {"say": "gb06"}])
		after(0.9, 0.6)
		my_car()
		q["s"] = 2
		game.save()
	# ساحة العصابة
	var y: Vector3 = _lot(YARD, 0, 6.0)
	if not await reach(y, "رجّع سيارة سنان", "البيكب الأحمر بساحة أبو رعد. تعال من بعيد حتى ما يشوفوك.", "car", 55.0):
		return _fail("")
	lend_gun("سنان")
	game.world.stream(y, true)
	foe(_lot(YARD, -5.0, 2.0), game.parks.LOTS[YARD][3], 0, "g17", 6.0)
	foe(_lot(YARD, 5.5, 3.0), game.parks.LOTS[YARD][3] - 0.6, 1, "ak47", 0.0)
	foe(_lot(YARD, 1.5, -3.5), game.parks.LOTS[YARD][3] + 0.4, 2, "g17", 0.0)
	var sl: Transform3D = game.parks.slot(YARD, 0)
	var c: Dictionary = quest_car("pickup", "8e1f1f", sl.origin, sl.basis.get_euler().y)
	tell("رجّع سيارة سنان", "خلص الحراس أو اسحب السيارة بسرعة. اصعد بالبيكب الأحمر.")
	game.nav.go(sl.origin, "سيارة سنان", "car")
	game.nav.goal["keep"] = true
	while not (game.mode == "drive" and game.card() == c):
		await frame()
		if _bad():
			return _fail("")
	alarm = true
	var out := func(_dt: float) -> bool:
		if cars_l.is_empty() and game.mode == "drive" and game.car.global_position.distance_to(y) > 60.0:
			for z in L:
				z["n"].visible = false
			L.clear()
			chaser(30.0, "suv", "0c0d0f", true)
			game.ui.big("يلحگوك!", "ضيّعهم وودّي السيارة لسنان")
		return float(c["e"]) > 0.0 and not (game.mode == "drive" and game.card() != c)
	if not await reach(shop, "ودّيها لسنان", "السيارة لازم توصل سالمة.", "fix", 11.0, 0.0, out):
		return _fail("سيارة سنان ما وصلت. عيدها من المهمات ← القصة")
	await fade()
	cars_l.map(func(z: Dictionary) -> void: z["n"].queue_free())
	cars_l.clear()
	stand(shop, float(fx["yaw"]))
	stage(shop, float(fx["yaw"]), 18.0)
	var me2: Man = man(game.look(), 0.9, 0.6, -0.4, -0.5)
	var sn2: Man = man(l_sinan(), -0.4, -0.5, 0.9, 0.6)
	await film({"me": me2, "sinan": sn2}, [{"say": "gc00"}, {"len": 2.6, "do": func() -> void:
			shake_at(sn2, me2)
			sn2.act("shake1")
			me2.act("shake2"), "tick": func(u: float, _d: float) -> void:
			cam_at(T()._w(-1.5, 1.6 - 0.1 * u) + Vector3(0, 1.45, 0), T()._w(0.05, -0.1) + Vector3(0, 1.15, 0), 40.0)},
		{"say": "gc01"}, {"say": "gc02"}])
	after(0.9, 0.6)
	q["half"] = true
	gift(20, 220, "من سنان")
	game.ui.big("تصليحك بنص السعر", "سنان ما ينسى المعروف")
	return true


# ============ 3: الشاهد ============

func choose(a: String, b: String, x: String, y: String) -> int:
	var r: Array = [-1]
	var ui: Control = game.ui
	ui.ask(a, b, x, func() -> void: r[0] = 0, func() -> void: r[0] = 1)
	var n: Node = ui.win.find_child("no", true, false)
	if n != null:
		n.text = y
	while r[0] < 0:
		await frame()
		if _bad():
			return -1
	return r[0]


func _c2() -> bool:
	var q: Dictionary = st()
	var gy: Vector3 = _lot(YARD2, 0, 3.0)
	if q["s"] == 0:
		if not await reach(gy, "أبو رعد يريد يشوفك", "رجّال وگفك بالشارع وگال: أبو رعد ينتظرك.", "user", 9.0):
			return _fail("")
		await fade()
		stand(gy, 0.0)
		stage(gy, game.parks.LOTS[YARD2][3] + PI, 22.0)
		var me: Man = man(game.look(), 0.6, 1.0, -0.4, -0.7)
		var ab: Man = man(l_raad(), -0.4, -0.7, 0.6, 1.0)
		var g1: Man = man(l_gang(0), -1.9, -1.5, 0.6, 1.0)
		var g2: Man = man(l_gang(1), 1.0, -1.9, 0.6, 1.0)
		await film({"me": me, "abu_raad": ab, "g1": g1, "g2": g2}, [{"say": "ha00", "cam": "low"}, {"say": "ha01"}, {"say": "ha02"}, {"say": "ha03"}, {"say": "ha04"}])
		after(0.6, 1.0)
		var r: int = await choose("أبو رعد", "خمسة وعشرين ألف مقابل اسم رجل الظل ومكانه", "آخذ الفلوس", "ما أبيع أحد")
		if r < 0:
			return _fail("")
		q["how"] = "took" if r == 0 else "loyal"
		await fade()
		stage(gy, game.parks.LOTS[YARD2][3] + PI, 22.0)
		me = man(game.look(), 0.6, 1.0, -0.4, -0.7)
		ab = man(l_raad(), -0.4, -0.7, 0.6, 1.0)
		if r == 0:
			await film({"me": me, "abu_raad": ab}, [{"say": "hb00"}, {"say": "hb01"}])
			after(0.6, 1.0)
			gift(25, 40, "من أبو رعد")
			q["s"] = 1
		else:
			g1 = man(l_gang(0), 1.8, 2.0, 0.6, 1.0)
			g2 = man(l_gang(1), -0.2, 2.4, 0.6, 1.0)
			await film({"me": me, "abu_raad": ab, "g1": g1, "g2": g2}, [{"say": "he00"}, {"say": "he01", "cam": "low"}, {"len": 1.8, "tick": func(u: float, dt: float) -> void:
				T()._step(g1, me.global_position + (g1.global_position - me.global_position).normalized() * 0.7, 2.4, dt)
				T()._step(g2, me.global_position + (g2.global_position - me.global_position).normalized() * 0.7, 2.4, dt)
				cam_at(T()._w(-1.8, 0.2) + Vector3(0, 1.6, 0), T()._w(0.8, 1.4) + Vector3(0, 1.2, 0), 44.0)}])
			after(0.6, 1.0)
			q["s"] = 11
		game.save()
	if str(q.get("how", "")) == "loyal":
		return await _loyal(q)
	return await _took(q)


func _took(q: Dictionary) -> bool:
	if q["s"] == 1:
		await fade()
		var m: Vector3 = meet()
		var a: Array = two(m, l_shadow(), 23.5)
		await film({"me": a[0], "shadow": a[1]}, [{"say": "hb02"}, {"say": "hb03"}, {"say": "hb04", "cam": "low"}])
		stand(T()._w(3.1, 1.6), T().cyaw)
		my_car()
		q["s"] = 2
		game.save()
	if q["s"] == 2:
		# الجباية: ثلاث محلات
		var n: int = 0
		for i in [14, 2, 26]:
			var s: Dictionary = game.world.J["spot"][i]
			var c: Array = game.nav.curb(Vector3(s["p"][0], 0.15, s["p"][1]))
			if not await reach(c[0], "شغل أبو رعد 1 من 3", "اجمع الفلوس من المحلات: %d من 3." % n, "cash", 9.0):
				return _fail("")
			n += 1
			game.snd.hit("cash", 1.0)
			game.ui.toast("أخذت حصة أبو رعد: %d من 3" % n)
		gift(5, 60, "شغل أبو رعد")
		q["s"] = 3
		game.save()
	if q["s"] == 3:
		var p: Vector3 = _lot(YARD, 0, 7.0)
		if not await reach(p, "شغل أبو رعد 2 من 3", "استلم السيارة من الساحة.", "car", 14.0):
			return _fail("")
		var sl: Transform3D = game.parks.slot(YARD, 0)
		var c: Dictionary = quest_car("suv", "101114", sl.origin, sl.basis.get_euler().y)
		game.nav.go(sl.origin, "السيارة", "car")
		game.nav.goal["keep"] = true
		tell("شغل أبو رعد 2 من 3", "اصعد بالجيب الأسود.")
		while not (game.mode == "drive" and game.card() == c):
			await frame()
			if _bad():
				return _fail("")
		if not await reach(port(), "شغل أبو رعد 2 من 3", "ودّيها للمينا قبل ما يخلص الوقت.", "flag", 16.0, 170.0):
			return _fail("الوقت خلص. عيدها من المهمات ← القصة")
		await fade()
		_wipe()
		stand(port() + Vector3(0, 0.2, 0), 0.0)
		my_car()
		gift(5, 60, "شغل أبو رعد")
		q["s"] = 4
		game.save()
	if q["s"] == 4:
		var y: Vector3 = _lot(3, 0, 5.0)
		if not await reach(y, "شغل أبو رعد 3 من 3", "أكو ناس ما يريدون يدفعون. خوّفهم.", "aim", 40.0):
			return _fail("")
		lend_gun("أبو رعد")
		for i in 3:
			foe(_lot(3, -5.0 + 5.0 * i, -1.0 + 2.0 * (i % 2)), game.parks.LOTS[3][3], i, ["g17", "", "g17"][i], 0.0)
		tell("شغل أبو رعد 3 من 3", "خلص الثلاثة.")
		game.nav.go(y, "الساحة", "aim")
		game.nav.goal["keep"] = true
		while alive() > 0:
			await frame()
			if _bad():
				return _fail("")
		gift(5, 80, "شغل أبو رعد")
		q["s"] = 5
		game.save()
	if q["s"] == 5:
		var gy: Vector3 = _lot(YARD2, 0, 3.0)
		if not await reach(gy, "أبو رعد يريدك", "روح لساحته.", "user", 9.0):
			return _fail("")
		await fade()
		stand(gy, 0.0)
		stage(gy, game.parks.LOTS[YARD2][3] + PI, 23.0)
		var ab: Man = man(l_raad(), 0.0, -4.4, 0.8, -5.6)
		var g1: Man = man(l_gang(1), 0.8, -5.6, 0.0, -4.4)
		var me: Man = man(game.look(), 2.6, 3.4, 0.0, -4.4)
		await film({"me": me, "abu_raad": ab, "g1": g1}, [{"say": "hc00", "cam": func(u: float, _d: float) -> void: cam_at(T()._w(2.4 - 0.1 * u, 1.6) + Vector3(0, 1.5, 0), T()._w(0.2, -4.4) + Vector3(0, 1.35, 0), 30.0)}, {"say": "hc01", "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(0.5, 1.55, 1.5 - 0.05 * u), me.global_position + Vector3(0, 1.45, 0), 36.0)}])
		after(2.6, 3.4)
		my_car()
		q["s"] = 6
		game.save()
	# الإنقاذ
	var m2: Vector3 = meet()
	if not await reach(m2, "الحگ رجل الظل", "وصّله قبلهم!", "user", 45.0, 150.0):
		return _fail("وصلوا قبلك. عيدها من المهمات ← القصة")
	lend_gun("رجل الظل")
	var cy: float = curb_yaw(m2)
	stage(m2, cy, -1.0)
	var sd: Man = man(l_shadow(), 4.6, 0.0, 0.0, 0.0)
	sd.set_meta("p", true)
	for i in 4:
		foe(T()._w([-2.0, 0.5, 3.0, 1.5][i], [-12.0, 10.0, 13.0, -15.0][i]), cy, i, ["ak47", "g17", "g17", "ak47"][i], 0.0)
	alarm = true
	tell("احمي رجل الظل", "خلص رجال أبو رعد كلهم.")
	game.nav.go(m2, "رجل الظل", "user")
	game.nav.goal["keep"] = true
	while alive() > 0:
		await frame()
		if _bad():
			sd.queue_free()
			return _fail("")
	await fade()
	sd.queue_free()
	stand(m2, 0.0)
	var a2: Array = two(m2, l_shadow(), 0.5)
	await film({"me": a2[0], "shadow": a2[1]}, [{"say": "hd00"}, {"say": "hd01"}, {"say": "hd02"}])
	after()
	gift(10, 300, "من رجل الظل")
	return true


func _chair() -> Node3D:
	var n := Node3D.new()
	for q in [[Vector3(0.50, 0.04, 0.50), Vector3(0, 0.45, -0.01)], [Vector3(0.50, 0.19, 0.03), Vector3(0, 1.035, -0.245)], [Vector3(0.04, 0.45, 0.04), Vector3(0.19, 0.22, 0.06)], [Vector3(0.04, 0.45, 0.04), Vector3(-0.19, 0.22, 0.06)], [Vector3(0.035, 1.12, 0.035), Vector3(0.238, 0.56, -0.245)], [Vector3(0.035, 1.12, 0.035), Vector3(-0.238, 0.56, -0.245)]]:
		var m: MeshInstance3D = box(q[0], "6b4a2f")
		m.position = q[1]
		n.add_child(m)
	return n


# حبل يلف على صدره وإيديه وظهر الكرسي سوا، لازگ عليهم من برّه مهما تحرك: كل لفة تنحسب من جسمه نفسه
class Rope extends MeshInstance3D:
	const R := 0.0095
	const Y0 := 0.895
	const N := 4
	const GAP := 0.052
	var m: Man = null
	var sel: Array = []
	var bind: Array = []
	var tick: int = 0
	var slack: float = 0.0

	func setup(man: Man) -> void:
		m = man
		process_priority = 90
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("a8905f")
		mt.roughness = 1.0
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = mt
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.sk.get_bone_count():
			bind.append(m.mi.skin.get_bind_pose(i))

	func _xf() -> Array:
		var o: Array = []
		var g: Transform3D = m.global_transform.affine_inverse() * m.sk.global_transform
		for i in bind.size():
			o.append(g * m.sk.get_bone_global_pose(i) * bind[i])
		return o

	# أبعد نقطة بكل اتجاه حوالين كل لفة: هاي بس الي نتابعها
	func pick() -> void:
		var xf: Array = _xf()
		var far: Array = []
		sel = []
		for r in N:
			var f := PackedFloat32Array()
			f.resize(72)
			far.append(f)
			var e: Array = []
			e.resize(72)
			sel.append(e)
		for s in m.mi.mesh.get_surface_count():
			var a: Array = m.mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_BONES] == null:
				continue
			var bi: Variant = a[Mesh.ARRAY_BONES]
			var bw: Variant = a[Mesh.ARRAY_WEIGHTS]
			var k: int = bi.size() / v.size()
			for i in v.size():
				var p := Vector3.ZERO
				for j in k:
					var w: float = bw[i * k + j]
					if w > 0.0:
						p += (xf[bi[i * k + j]] as Transform3D) * v[i] * w
				var r: int = roundi((p.y - Y0) / GAP)
				if r < 0 or r >= N or absf(p.y - Y0 - r * GAP) > 0.026 or p.z > -0.05:
					continue
				var c := Vector2(p.x, p.z + 0.47)
				var b: int = int(fposmod(c.angle(), TAU) / TAU * 71.99)
				if c.length() > far[r][b]:
					far[r][b] = c.length()
					var l: Array = []
					for j in k:
						if bw[i * k + j] > 0.0:
							l.append([bi[i * k + j], bw[i * k + j]])
					sel[r][b] = [v[i], l]
		_make()

	func _process(_dt: float) -> void:
		tick += 1
		if tick == 3:
			pick()
		elif tick > 3 and tick % 2 == 0:
			_make()

	func _make() -> void:
		var xf: Array = _xf()
		var V := PackedVector3Array()
		var I := PackedInt32Array()
		var NN := PackedVector3Array()
		for r in N:
			var y: float = Y0 + r * GAP
			var pt := PackedVector2Array()
			for q in sel[r]:
				if q == null:
					continue
				var p := Vector3.ZERO
				for w in q[1]:
					p += (xf[w[0]] as Transform3D) * (q[0] as Vector3) * w[1]
				pt.append(Vector2(p.x, p.z))
			# ظهر الكرسي
			for x in [-0.2555, 0.2555]:
				for z in [-0.6925, -0.6575]:
					pt.append(Vector2(x, z))
			var h: PackedVector2Array = Geometry2D.convex_hull(pt)
			if h.size() < 4:
				continue
			var big: Array = Geometry2D.offset_polygon(h, R + 0.003 + slack, Geometry2D.JOIN_ROUND)
			if big.is_empty():
				continue
			h = big[0]
			var n: int = h.size()
			var b0: int = V.size()
			for i in n:
				var t: Vector2 = (h[(i + 1) % n] - h[(i + n - 1) % n]).normalized()
				var u := Vector3(t.y, 0, -t.x)
				var c := Vector3(h[i].x, y + 0.005 * sin(TAU * i / n * 2.0 + r * 1.7), h[i].y)
				for j in 6:
					var a: float = TAU * j / 6.0
					var d: Vector3 = u * cos(a) + Vector3.UP * sin(a)
					V.append(c + d * R)
					NN.append(d)
			for i in n:
				for j in 6:
					var p0: int = b0 + i * 6 + j
					var p1: int = b0 + i * 6 + (j + 1) % 6
					var p2: int = b0 + (i + 1) % n * 6 + j
					var p3: int = b0 + (i + 1) % n * 6 + (j + 1) % 6
					I.append_array([p0, p2, p1, p1, p2, p3])
		if V.is_empty():
			return
		var A: Array = []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = V
		A[Mesh.ARRAY_NORMAL] = NN
		A[Mesh.ARRAY_INDEX] = I
		var ms := ArrayMesh.new()
		ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
		mesh = ms


func _rope(m: Man) -> Node3D:
	var n := Rope.new()
	n.setup(m)
	m.add_child(n)
	return n


# گاعد على الكرسي بالضبط
func _sit(m: Man, at: Vector3) -> void:
	# الحركة تگعده ورا جذره بـ 43 سم
	m.global_position = at + Vector3(0, 0, 0.43)
	m.yaw = 0.0
	m.rotation.y = 0.0
	m.act("sit_m")
	m.ap.seek(float(m.moves["sit_m"]["len"]) - 0.03, true)
	m.tied = 1.0
	m.bench_on = true
	m.bench_h = 0.530
	m.bench_to = m.global_position
	m.bench_y = 0.0


func _loyal(q: Dictionary) -> bool:
	# غرفة مخزن: صندوق مغلق فوگ الساحة، بعيد عن الناس
	var at := Vector3(0, -300, 900)
	await fade()
	var room := Node3D.new()
	prop(room)
	room.global_position = at
	for z in [[Vector3(9, 0.2, 9), Vector3(0, -0.1, 0), "4b4e52"], [Vector3(9, 0.2, 9), Vector3(0, 3.3, 0), "3a3c40"], [Vector3(0.2, 3.4, 9), Vector3(4.5, 1.6, 0), "6a6258"], [Vector3(0.2, 3.4, 9), Vector3(-4.5, 1.6, 0), "6a6258"], [Vector3(9, 3.4, 0.2), Vector3(0, 1.6, -4.5), "5f584f"], [Vector3(9, 3.4, 0.2), Vector3(0, 1.6, 4.5), "5f584f"], [Vector3(1.0, 1.0, 1.0), Vector3(-3.4, 0.5, -3.4), "7a5a36"], [Vector3(1.0, 1.0, 1.0), Vector3(-2.3, 0.5, -3.6), "71522f"], [Vector3(0.9, 0.9, 0.9), Vector3(-3.0, 1.45, -3.5), "86643e"], [Vector3(1.1, 2.1, 0.1), Vector3(2.6, 1.05, -4.38), "2c3036"]]:
		var b: MeshInstance3D = box(z[0], z[2])
		b.position = z[1]
		room.add_child(b)
	var li := SpotLight3D.new()
	li.position = Vector3(0, 3.1, 0.4)
	li.rotation.x = -PI / 2.0
	li.light_color = Color("ffe0b0")
	li.light_energy = 7.0
	li.spot_range = 7.0
	li.spot_angle = 48.0
	li.shadow_enabled = false
	room.add_child(li)
	var li2 := OmniLight3D.new()
	li2.position = Vector3(1.5, 2.2, 2.5)
	li2.light_color = Color("9fb4d8")
	li2.light_energy = 0.7
	li2.omni_range = 8.0
	room.add_child(li2)
	T().c0 = at
	T().cyaw = 0.0
	var ch_n: Node3D = _chair()
	room.add_child(ch_n)
	var me: Man = T()._actor(game.look())
	_sit(me, at)
	if T().girl():
		ch_n.position.y = -0.021
	_rope(me)
	var ab: Man = T()._actor(l_raad())
	ab.global_position = at + Vector3(0.3, 0, 1.55)
	T()._face(ab, me.global_position)
	var gd: Man = T()._actor(l_gang(0))
	gd.global_position = at + Vector3(-1.6, 0, 1.0)
	T()._face(gd, me.global_position)
	var sit := func(_u: float, _d: float) -> void:
		me.global_position = at + Vector3(0, 0, 0.43)
	await film({"me": me, "abu_raad": ab, "gd": gd}, [
		{"len": 3.4, "tick": func(u: float, _d: float) -> void:
			var h: Vector3 = at + Vector3(0, 1.0, 0)
			cam_at(at + Vector3(2.4 - 0.25 * u, 1.9, 3.4 - 0.3 * u), h, 46.0)},
		{"say": "hf00", "act": "say1", "tick": sit}, {"say": "hf01", "act": "", "tick": sit}, {"say": "hf02", "act": "say3", "tick": sit}, {"say": "hf03", "act": "", "tick": sit}, {"say": "hf04", "act": "say1", "tick": sit},
		{"len": 3.0, "tick": func(u: float, dt: float) -> void:
			T()._step(ab, at + Vector3(2.6, 0, -4.1), 1.7, dt)
			T()._step(gd, at + Vector3(2.6, 0, -4.1), 1.6, dt)
			ab.visible = u < 2.6
			gd.visible = u < 2.8
			cam_at(at + Vector3(-1.6, 1.5, 3.2), at + Vector3(0.9, 1.0, -1.2), 48.0)},
	])
	# فك الحبل: ضغط متكرر
	me = T()._actor(game.look())
	_sit(me, at)
	var rp: Node3D = _rope(me)
	T().on = "saga"
	T().cam_on = true
	game.me.visible = false
	game.pad.visible = false
	mash = 0.0
	var win: Control = game.ui.gate._win("cut")
	var b2: Button = game.ui.btn(win, "فك الحبل", func() -> void:
		mash = minf(1.0, mash + 0.075)
		game.snd.hit("click", 0.8), Color("ffc233"), Color("0e1217"), "", 84.0, 28)
	b2.name = "mash"
	game.ui.gate._at(b2, 0.5, 1, Rect2(-150, -150, 300, 84))
	var lb: Label = game.ui.lab(win, "اضغط بسرعة قبل ما يرجعون", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	game.ui.gate._at(lb, 0.5, 1, Rect2(-300, -200, 600, 40))
	var bar := ColorRect.new()
	bar.color = Color("2fbf71")
	win.add_child(bar)
	var t0: float = 0.0
	while mash < 1.0:
		var dt: float = await frame()
		if _bad():
			break
		t0 += dt
		if mash >= 1.0:
			break
		mash = maxf(0.0, mash - dt * 0.09)
		game.ui.gate._at(bar, 0.5, 1, Rect2(-150, -56, 300 * mash, 12))
		me.global_position = at + Vector3(0, 0, 0.43)
		me.tied = 1.0 - mash * 0.4
		rp.slack = mash * 0.05
		cam_at(at + Vector3(1.1, 1.35, 2.0), at + Vector3(0, 0.95, 0), 42.0)
	await fade()
	win.queue_free()
	game.ui.win = null
	game.ui.kind = ""
	me.queue_free()
	T().cam_on = false
	T().on = ""
	game.me.visible = true
	game.pad.visible = true
	game.sky_now()
	for n in props:
		if is_instance_valid(n):
			n.queue_free()
	props.clear()
	if _bad():
		return _fail("")
	# الهروب من الساحة: بدون سلاح، بحذر
	var y0: Vector3 = _lot(YARD, 6.5, -4.2)
	stand(Vector3(y0.x, 0.3, y0.z), game.parks.LOTS[YARD][3])
	foe(_lot(YARD, -4.0, 1.0), game.parks.LOTS[YARD][3] + 1.6, 0, "g17", 6.0)
	foe(_lot(YARD, 1.0, 5.5), game.parks.LOTS[YARD][3] + 0.2, 1, "g17", 0.0)
	var c: Array = game.nav.curb(_lot(YARD, 0, 80.0))
	var car: Node3D = game.cars.make_player({"k": "sedan", "c": "15181b", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": T().CAR["m"]}, l_shadow(), 1)
	prop(car)
	car.global_transform = Transform3D(Basis(Vector3.UP, c[1]), c[0])
	game.cars.lights(car, 1.5, 0.0)
	if not await reach(c[0], "اهرب", "امشي ورا الحراس، وسيارة رجل الظل تنتظرك.", "car", 6.0):
		return _fail("لزموك. عيدها من المهمات ← القصة")
	await fade()
	L.map(func(z: Dictionary) -> void: z["n"].queue_free())
	L.clear()
	var m: Vector3 = meet()
	stand(m, 0.0)
	var a: Array = two(m, l_shadow(), 1.0)
	await film({"me": a[0], "shadow": a[1]}, [{"say": "hg00"}, {"say": "hg01"}, {"say": "hg02"}, {"say": "hg03"}, {"say": "hg04"}])
	after()
	game.S["title"] = "الوفي"
	game.gems(3, "من رجل الظل")
	gift(10, 320, "من رجل الظل")
	game.ui.big("لقبك: الوفي", "يطلع يم اسمك عند كل اللاعبين")
	return true


# ============ 4: المينا ============

func _c3() -> bool:
	var q: Dictionary = st()
	var pier: Vector3 = port()
	if q["s"] == 0:
		if not await reach(pier, "رجل الظل يريدك", "الليلة بالمينا. وإذا عندك صديق، جيبه وياك.", "boat", 14.0):
			return _fail("")
		await fade()
		stand(pier, 0.0)
		stage(pier, curb_yaw(pier), 23.5)
		var me: Man = man(game.look(), 3.3, 0.6, 2.4, -0.6)
		var sh: Man = man(l_shadow(), 2.4, -0.6, 3.3, 0.6)
		await film({"me": me, "shadow": sh}, [{"say": "ia00"}, {"say": "ia01"}, {"say": "ia02"}, {"say": "ia03"}, {"say": "ia04"}])
		after(3.3, 0.6)
		q["s"] = 1
		game.save()
	var S: Transform3D = game.ships[0]
	var D: float = game.DECK
	lend_gun("رجل الظل")
	var crates: Array = []
	for i in 4:
		var b: MeshInstance3D = box(Vector3(0.9, 0.8, 0.9), ["7a5a36", "6d4f2d", "86643e", "755433"][i])
		prop(b)
		b.global_transform = Transform3D(S.basis, S * Vector3([1.5, -1.5, 1.4, -1.4][i], D + 0.40, [-10.0, -8.0, -5.0, -3.0][i]))
		crates.append(b)
	var bt: Vector3 = game.boats[0].global_position
	if not await reach(bt, "خذ البلم", "البلم يم الرصيف. اصعد بيه وروح للسفينة.", "boat", 7.0, 0.0, func(_d: float) -> bool: return true):
		return _fail("")
	var sp: Vector3 = S * Vector3(game.LAD_X + 1.5, 0, game.LAD_Z)
	if not await reach(sp, "اصعد السفينة", "انزل بالماي يم الدرج واصعد. الحراس فوگ.", "boat", 13.0):
		return _fail("")
	for i in 3:
		var fp: Vector3 = S * Vector3([0.0, 1.2, -1.2][i], D, [2.0, -1.0, 5.0][i])
		var f: Dictionary = foe(fp, S.basis.get_euler().y + PI * (i % 2), i, ["ak47", "g17", "ak47"][i], 0.0)
		f["n"].global_position = fp
		f["y"] = fp.y
	tell("ذب البضاعة بالماي", "اصعد من الدرج. أوگف يم كل صندوق لحد ما يوگع. 0 من 4")
	var done: int = 0
	var hold: float = 0.0
	while done < 4:
		var dt: float = await frame()
		if _bad():
			return _fail("")
		if T().note != null:
			T().note.visible = not game.ui.busy()
		var near: MeshInstance3D = null
		for b in crates:
			if b != null and b.global_position.distance_to(game.me.global_position + Vector3(0, 0.4, 0)) < 1.5 and game.mode == "walk" and not game.swim_on:
				near = b
		if near == null:
			hold = 0.0
			game.pad.timer = ""
			continue
		# الصديق يعجل الشغل
		var mate: bool = false
		for o in game.net.others.values():
			if (o["at"] as Vector3).distance_to(game.me.global_position) < 14.0:
				mate = true
		hold += dt * (2.0 if mate else 1.0)
		game.pad.timer = "%d%%" % int(minf(1.0, hold / 2.4) * 100.0)
		game.pad.queue_redraw()
		if hold >= 2.4:
			hold = 0.0
			done += 1
			crates[crates.find(near)] = null
			var l: Vector3 = S.affine_inverse() * near.global_position
			var to: Vector3 = S * Vector3(6.5 * signf(l.x), 0.5, l.z)
			var from: Vector3 = near.global_position
			var tw := create_tween()
			tw.tween_method(func(k: float) -> void: near.global_position = from.lerp(to, k) + Vector3(0, 1.6 * sin(k * PI) - 3.0 * k * k, 0), 0.0, 1.0, 0.9)
			tw.tween_callback(func() -> void:
				game.guns.hear("im_water", to, 1.0)
				near.visible = false)
			game.ui.toast("%d من 4" % done)
			told_k = ""
			tell("ذب البضاعة بالماي", "أوگف يم كل صندوق لحد ما يوگع. %d من 4" % done)
	game.pad.timer = ""
	if not await reach(pier, "ارجع للمينا", "طفر بالماي وارجع قبل ما يلحگوك.", "flag", 22.0):
		return _fail("")
	await fade()
	stand(pier, 0.0)
	stage(pier, curb_yaw(pier), 4.0)
	var me2: Man = man(game.look(), 3.3, 0.6, 2.4, -0.6)
	var sh2: Man = man(l_shadow(), 2.4, -0.6, 3.3, 0.6)
	await film({"me": me2, "shadow": sh2}, [{"say": "ib00"}, {"say": "ib01"}, {"say": "ib02"}, {"say": "ib03"}])
	after(3.3, 0.6)
	gift(40, 420, "من رجل الظل")
	return true


# ============ 5: الشك ============

func _sh_car() -> Node3D:
	var n: Node3D = game.cars.make_player({"k": "sedan", "c": "15181b", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": T().CAR["m"]}, l_shadow(), 1)
	add_child(n)
	return n


func _c4() -> bool:
	var q: Dictionary = st()
	var a: Vector3 = game.nav.curb(game.home())[0]
	var b: Vector3 = game.nav.curb(_lot(YARD2, 0, 12.0))[0]
	if q["s"] == 0:
		if not await reach(a, "رجل الظل طلع وحده", "سيارته يم مكان لقائكم الأول. روح شوف.", "eye", 45.0):
			return _fail("")
		if game.mode != "drive":
			my_car()
			tell("اصعد بسيارتك", "راح يمشي بأي لحظة.")
			while game.mode != "drive":
				await frame()
				if _bad():
					return _fail("")
		var c: Node3D = _sh_car()
		lead_go(c, a, b, 11.5, false)
		_lead_step(0.01)
		if not await follow("الحگه من بعيد", "لا تقرب هواي ولا تضيعه.", 12.0, 120.0):
			return _fail("حس بيك أو ضاع منك. عيدها من المهمات ← القصة")
		await fade()
		var y: Vector3 = _lot(YARD2, 0, 0)
		stand(game.nav.curb(_lot(YARD2, 0, 30.0))[0] + Vector3(0, 0.2, 0), 0.0)
		stage(y, game.parks.LOTS[YARD2][3] + PI, 23.0)
		if lead != null:
			lead.global_transform = Transform3D(Basis(Vector3.UP, T().cyaw + 1.2), T()._w(-3.4, -1.5))
			lead.get_meta("driver").visible = false
		var sh: Man = man(l_shadow(), 0.0, 0.0, 1.1, -0.9)
		var g: Man = man(l_gang(1), 1.1, -0.9, 0.0, 0.0)
		var me: Man = man(game.look(), 4.6, -13.0, 0.0, 0.0)
		sh.act("say1")
		g.act("say2")
		await film({"me": me, "s2": sh, "g": g}, [
			{"len": 4.0, "tick": func(u: float, _d: float) -> void: cam_at(me.global_position + Vector3(0.55, 1.62, -1.1), sh.global_position + Vector3(0, 1.0, 0), 44.0 - 5.0 * u)},
			{"len": 3.0, "tick": func(u: float, _d: float) -> void: cam_at(T()._w(3.0 - 0.1 * u, -4.6) + Vector3(0, 1.6, 0), T()._w(0.5, -0.4) + Vector3(0, 1.25, 0), 32.0)},
			{"say": "ja00", "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(0.45, 1.55, 1.5 - 0.04 * u), me.global_position + Vector3(0, 1.47, 0), 34.0)},
		])
		after(4.6, -13.0)
		my_car()
		q["s"] = 1
		game.save()
	var m: Vector3 = meet()
	if not await reach(m, "شوف رجل الظل", "اسأله وين چان البارحة.", "user", 9.0):
		return _fail("")
	await fade()
	stand(m, 0.0)
	var z: Array = two(m, l_shadow(), 17.5)
	await film({"me": z[0], "shadow": z[1]}, [{"say": "jb00"}, {"say": "jb01"}, {"say": "jb02"}, {"say": "jb03"}, {"say": "jb04"}])
	after()
	gift(10, 200, "القصة")
	return true


# ============ 6: المراقبة ============

# بيت الحي القديم: وسطه، والدرج على ظهره
const HOUSE := Vector3(-368.0, 0.0, 127.7)
const HOUSE_Y := 1.579
const ROOF := 7.90


func _hw(x: float, z: float) -> Vector3:
	return HOUSE + Basis(Vector3.UP, HOUSE_Y) * Vector3(x, 0, z)


func _c5() -> bool:
	var front: Vector3 = game.nav.curb(HOUSE)[0]
	var cy: float = curb_yaw(HOUSE)
	var f := Vector3(sin(cy), 0, cos(cy))
	var a: Vector3 = front - f * 95.0
	if not await reach(a, "راقب رجل الظل", "شافوه بهالحي أكثر من مرة. انزل من سيارتك قبل ما يشوفك.", "eye", 26.0):
		return _fail("")
	while game.mode != "walk":
		tell("انزل من السيارة", "الحگه مشي.")
		await frame()
		if _bad():
			return _fail("")
	var m: Man = T()._actor(l_shadow())
	var side: Vector3 = f.cross(Vector3.UP) * 2.9
	lead_go(m, front + side - f * 62.0, front + side, 1.75, true)
	if not await follow("الحگه مشي", "ابقى ورا، وإذا التفت لا تقرب.", 7.0, 55.0):
		return _fail("حس بيك أو ضاع منك. عيدها من المهمات ← القصة")
	await fade()
	stage(front, cy, 18.2)
	var hold_p: Vector3 = front + side
	stand(hold_p - f * 9.0 + Vector3(0, 0.3, 0), cy)
	lead.queue_free()
	lead = null
	var me: Man = man(game.look(), 3.6, -9.0, 3.6, 0.0)
	var sh: Man = man(l_shadow(), 3.6, 6.0, 3.6, 9.0)
	var g: Man = man(l_gang(2), 3.6, 7.6, 3.6, 6.0)
	var ph: Node3D = prop(box(Vector3(0.09, 0.13, 0.004), "d8c9a4"))
	var ph2: MeshInstance3D = box(Vector3(0.07, 0.085, 0.005), "7a6a4c")
	ph2.position.y = 0.012
	ph.add_child(ph2)
	ph.visible = false
	g.visible = false
	sh.visible = false
	await film({"me": me, "shadow": sh, "g": g}, [
		{"len": 3.0, "tick": func(u: float, _d: float) -> void: cam_at(T()._w(6.5, -14.0 + u) + Vector3(0, 3.2, 0), T()._w(3.6, 6.0) + Vector3(0, 1.6, 0), 48.0)},
		{"say": "ka00", "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(-0.5, 1.5, 1.7 - 0.05 * u), me.global_position + Vector3(0, 1.42, 0), 36.0)},
		{"len": 2.6, "do": func() -> void:
			me.act("give")
			ph.visible = true, "tick": func(u: float, _d: float) -> void:
			hand(ph, me, true, Vector3(0, 0.09, 0.03), Vector3(-0.5, PI, 0))
			cam_at(me.global_transform * Vector3(-0.35, 1.62, 0.02), ph.global_position, 34.0)},
		{"say": "ka01", "tick": func(_u: float, _d: float) -> void: hand(ph, me, true, Vector3(0, 0.05, 0.04), Vector3(-0.5, PI, 0)), "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(0.5, 1.52, 1.45 - 0.04 * u), me.global_position + Vector3(0, 1.42, 0), 36.0)},
		{"say": "ka02", "do": func() -> void:
			g.visible = true
			sh.visible = true
			T()._face(sh, g.global_position), "cam": func(u: float, _d: float) -> void: cam_at(T()._w(4.9, 3.0 + 0.05 * u) + Vector3(0, 1.55, 0), T()._w(3.6, 6.6) + Vector3(0, 1.35, 0), 34.0)},
		{"say": "ka03", "cam": func(u: float, _d: float) -> void: cam_at(T()._w(4.6, 8.4 - 0.05 * u) + Vector3(0, 1.5, 0), sh.global_position + Vector3(0, 1.45, 0), 32.0)},
		{"say": "ka04", "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(-0.45, 1.55, 1.35 - 0.04 * u), me.global_position + Vector3(0, 1.47, 0), 32.0)},
	])
	ph.visible = false
	after(3.6, -9.0)
	my_car()
	gift(15, 320, "القصة")
	game.ui.toast("نص الصورة صار وياك")
	return true


# ============ 7: الوجه ============

func _ladder(h: float) -> Node3D:
	var n := Node3D.new()
	for x in [-0.21, 0.21]:
		var r: MeshInstance3D = box(Vector3(0.035, h, 0.035), "a98f63")
		r.position = Vector3(x, h / 2.0, 0)
		n.add_child(r)
	for i in int(h / 0.32):
		var r: MeshInstance3D = box(Vector3(0.46, 0.035, 0.04), "7a5a36")
		r.position = Vector3(0, 0.25 + 0.32 * i, 0)
		n.add_child(r)
	return n


func _ball() -> Node3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	var t := ShaderMaterial.new()
	var h := Shader.new()
	h.code = "shader_type spatial; varying vec3 p; void vertex(){ p = normalize(VERTEX); } void fragment(){ float d = 1.0; vec3 k[12] = {vec3(0,1,1.618),vec3(0,-1,1.618),vec3(0,1,-1.618),vec3(0,-1,-1.618),vec3(1,1.618,0),vec3(-1,1.618,0),vec3(1,-1.618,0),vec3(-1,-1.618,0),vec3(1.618,0,1),vec3(-1.618,0,1),vec3(1.618,0,-1),vec3(-1.618,0,-1)}; for (int i = 0; i < 12; i++) { d = min(d, 1.0 - dot(p, normalize(k[i]))); } ALBEDO = mix(vec3(0.05), vec3(0.9), smoothstep(0.055, 0.065, d)); ROUGHNESS = 0.6; }"
	t.shader = h
	s.material = t
	m.mesh = s
	return m


func _c6() -> bool:
	var q: Dictionary = st()
	var m: Vector3 = meet()
	if q["s"] == 0:
		if not await reach(m, "واجه رجل الظل", "الصورة بجيبك. اسأله.", "user", 9.0):
			return _fail("")
		await fade()
		stand(m, 0.0)
		var a: Array = two(m, l_shadow(), 18.6)
		var sh: Man = a[1]
		var me: Man = a[0]
		var ph: Node3D = prop(box(Vector3(0.09, 0.13, 0.004), "d8c9a4"))
		await film({"me": me, "shadow": sh}, [
			{"say": "la00", "tick": func(_u: float, _d: float) -> void: hand(ph, me, true, Vector3(0, 0.05, 0.05), Vector3(-0.4, 0, 0))},
			{"say": "la01", "tick": func(_u: float, _d: float) -> void: hand(ph, me, true, Vector3(0, 0.05, 0.05), Vector3(-0.4, 0, 0))},
			{"say": "la02", "cam": "low"}, {"say": "la03"},
			{"len": 2.2, "tick": func(_u: float, dt: float) -> void:
				T()._step(sh, T()._w(2.2, -30.0), 5.6, dt)
				cam_at(T()._w(5.0, 4.0) + Vector3(0, 1.7, 0), sh.global_position + Vector3(0, 1.1, 0), 44.0)},
		])
		ph.visible = false
		after()
		my_car()
		q["s"] = 1
		game.save()
	var end: Vector3 = game.nav.curb(HOUSE)[0]
	if not game.mode == "drive":
		if game.here().distance_to(m) > 60.0:
			if not await reach(m, "الحگه", "رجع لمكانكم. روح قبل ما يهرب.", "eye", 30.0):
				return _fail("")
			my_car()
		tell("اصعد بسيارتك", "راح يهرب بسيارته!")
		while game.mode != "drive":
			await frame()
			if _bad():
				return _fail("")
	var c: Node3D = _sh_car()
	lead_go(c, m, end, 17.5, false)
	lead_s = 30.0
	_lead_step(0.01)
	game.ui.big("الحگه!", "لا تخليه يغيب عن عينك")
	if not await follow("الحگ رجل الظل", "لا تخليه يغيب عن عينك.", -1.0, 150.0):
		return _fail("ضاع منك. عيدها من المهمات ← القصة")
	# ينزل ويركض للسطح
	var lad: Node3D = _ladder(ROOF + 0.9)
	prop(lad)
	var foot: Vector3 = _hw(0.0, -5.62)
	lad.global_transform = Transform3D(Basis(Vector3.UP, HOUSE_Y + PI), foot + Vector3(0, 0.05, 0))
	lead.get_meta("driver").visible = false
	var cp: Vector3 = lead.global_position
	props.append(lead)
	lead = T()._actor(l_shadow())
	var corner: Vector3 = _hw(-9.5, -6.8)
	lead_p = PackedVector3Array([cp + Vector3(1.6, 0, 0), _hw(-10.5, 9.0), corner, foot + Basis(Vector3.UP, HOUSE_Y) * Vector3(0, 0, -0.7)])
	lead_s = 0.0
	lead_v = 5.6
	if not await reach(foot, "الحگه مشي!", "صعد السطح من الدرج ورا البيت.", "climb", 3.4, 0.0, func(_d: float) -> bool:
			if lead_v <= 0.0 and lead.visible:
				lead.visible = false
			return true):
		return _fail("ضاع منك. عيدها من المهمات ← القصة")
	await fade()
	if game.mode != "walk":
		stand(foot, 0.0)
	lead.queue_free()
	lead = null
	await _roof(foot)
	# مفتاح سيارته: تصير إله
	for z in props:
		if is_instance_valid(z):
			z.queue_free()
	props.clear()
	var key: Dictionary = {"k": "royal", "c": "101114", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "gift": true, "m": {"h": 1, "r": 3, "t": 3, "s": 0, "n": 0}}
	stand(end + Vector3(0, 0.3, 0), curb_yaw(HOUSE))
	game.S["cars"].append(key)
	game.S["cur"] = game.S["cars"].size() - 1
	var z2: Array = game.free_curb(end)
	game.spawn_car(key, z2[0] + Vector3(0, 0.12, 0), z2[1])
	game.S["title"] = "صديق الظل"
	gift(0, 600, "القصة")
	game.ui.big("سيارة رجل الظل صارت إلك", "النهاية... لحد هسه")
	return true


# يقرّبون من بعض، يلفون إيديهم، يبقون، ويفترقون. المسافة حسب جسم كل واحد
var hc: Array = []


# المصافحة: المسافة والإزاحة الي تخلي الكفين يتلامسون بس. a يمد إيده أول
func shake_at(a: Man, b: Man) -> void:
	var d: Vector3 = ((b.global_position - a.global_position) * Vector3(1, 0, 1)).normalized()
	var p: Vector3 = a.global_position + d * 1.26 + Vector3(d.z, 0, -d.x) * 0.03
	b.global_position = Vector3(p.x, b.global_position.y, p.z)
	b.yaw = atan2(-d.x, -d.z)
	b.rotation.y = b.yaw
	a.yaw = atan2(d.x, d.z)
	a.rotation.y = a.yaw
	a.pal = b
	b.pal = a


func hug_gap(a: Man, b: Man) -> float:
	a._girth()
	b._girth()
	return clampf(a.HUG[0] + a._front() + b._front(), 0.27, 0.42)


func hug_step(a: Man, b: Man, u: float) -> void:
	var g: float = hug_gap(a, b)
	var k: float = smoothstep(0.0, 1.1, u) * (1.0 - smoothstep(4.3, 5.1, u))
	var d: float = lerpf(1.0, g, k)
	for q in [[a, 1.0], [b, -1.0]]:
		var m: Man = q[0]
		m.global_position = hc[0] + (hc[1] as Vector3) * d * 0.5 * float(q[1])
		T_face(m, hc[0])
		# كل واحد شوية على يمينه، حتى الراسين يصيرون يم بعض
		m.global_position -= m.global_basis.x * float(m.HUG[1]) * 0.5 * k * (0.35 if absf(a.sk.get_bone_global_pose(m.ARM_L).origin.y - b.sk.get_bone_global_pose(m.ARM_L).origin.y) > 0.035 else 1.0)
		m.state("stop")
		m.hug_d = d
		m.hug_m = b if m == a else a
		m.hug_on = u > 0.12 and u < 4.15


func T_face(m: Man, to: Vector3) -> void:
	var d: Vector3 = to - m.global_position
	m.yaw = atan2(d.x, d.z)
	m.rotation.y = m.yaw


func _roof(foot: Vector3) -> void:
	game.world.stream(HOUSE, true)
	game.life.clear(HOUSE, 60.0)
	game.world.hour = 18.9
	var up := Vector3.UP
	var B := Basis(Vector3.UP, HOUSE_Y)
	var rf := func(x: float, z: float) -> Vector3: return HOUSE + B * Vector3(x, 0, z) + Vector3(0, ROOF, 0)
	var me: Man = T()._actor(game.look())
	var sh: Man = T()._actor(l_shadow())
	var sr: Man = T()._actor(l_sarmad())
	sr.visible = false
	var put := func(a: Man, p: Vector3, to: Vector3) -> void:
		a.global_position = p
		T()._face(a, to)
		a.state("stop")
	put.call(sh, rf.call(0.4, 1.9), rf.call(0.4, 6.0))
	me.global_position = foot
	me.yaw = HOUSE_Y
	me.rotation.y = HOUSE_Y
	me.act("ladder")
	# الفلاش باك: ساحة ترابية، طفلين وطوبة
	var fb: Vector3 = _lot(11, 0, 0)
	var ks: Man = T()._actor(look({"b": "m0", "skin": "m2", "hair": "short02", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": "male_casualsuit06_top", "topc": "b8402e", "bot": "male_casualsuit04_bot", "botc": "4a5a72", "shoes": "shoes01"}))
	var kp: Man = T()._actor(look({"b": "m0", "skin": str(game.look()["mh"]["skin"]).substr(0, 2), "hair": "short01", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": "male_casualsuit04_top", "topc": "2f6fb0", "bot": "male_casualsuit04_bot", "botc": "6b5a42", "shoes": "shoes01"}))
	ks.scale = Vector3.ONE * 0.74
	kp.scale = Vector3.ONE * 0.72
	ks.visible = false
	kp.visible = false
	var ball: Node3D = prop(_ball())
	ball.visible = false
	var key_n: Node3D = prop(box(Vector3(0.035, 0.07, 0.012), "1b1d21"))
	key_n.visible = false
	var kick0: Array = [Vector3.ZERO, Vector3.ZERO, 0.0]
	var tf := func(x: float, z: float) -> Vector3: return game.parks._lt(11) * Vector3(x, 0.03, z)
	T().c0 = HOUSE + Vector3(0, ROOF, 0)
	await film({"me": me, "shadow": sh, "kid_s": ks, "kid_p": kp, "sr": sr}, [
		{"len": 4.6, "tick": func(u: float, _d: float) -> void:
			me.global_position = foot + B * Vector3(0, 0, -0.42) + Vector3(0, 0.4 + 1.25 * u, 0)
			me.act_step(false)
			cam_at(foot + B * Vector3(3.0 - 0.2 * u, 0, -3.9) + up * (1.9 + 1.35 * u), me.global_position + up * 1.45, 48.0)},
		{"len": 3.0, "do": func() -> void:
			me.act_stop()
			put.call(me, rf.call(0.0, -4.4), sh.global_position), "tick": func(u: float, dt: float) -> void:
			if u < 1.6:
				T()._step(me, rf.call(0.2, -0.6), 2.4, dt)
			else:
				me.vel = 0.0
				me.state("stop")
			cam_at(rf.call(3.4 - 0.2 * u, -4.2) + up * 2.0, rf.call(0.3, 0.8) + up * 1.1, 46.0)},
		{"say": "lb00", "do": func() -> void: put.call(me, rf.call(0.25, 0.1), sh.global_position), "cam": func(u: float, _d: float) -> void: cam_at(sh.global_transform * Vector3(0.7, 1.55, 1.9 - 0.05 * u), sh.global_position + up * 1.42, 34.0)},
		{"say": "lb01"},
		{"len": 2.0, "tick": func(u: float, dt: float) -> void:
			T()._face(sh, me.global_position, 1.0 - exp(-dt * 3.0))
			cam_at(rf.call(2.6 - 0.1 * u, 1.0) + up * 1.5, rf.call(0.3, 1.0) + up * 1.35, 38.0)},
		{"len": 2.6, "do": func() -> void:
			sh.act("unmask"), "tick": func(u: float, _d: float) -> void:
			if u > 0.95 and sh.visible:
				sr.global_transform = sh.global_transform
				sr.yaw = sh.yaw
				sr.act("unmask")
				sr.ap.seek(sh.ap.current_animation_position, true)
				sh.visible = false
				sr.visible = true
			cam_at(sr.global_position + sr.fwd() * (1.5 - 0.08 * u) + sr.fwd().cross(up) * 0.35 + up * 1.52, sr.global_position + up * 1.50, 30.0) if u > 0.95 else cam_at(sh.global_position + sh.fwd() * (1.5 - 0.08 * u) + sh.fwd().cross(up) * 0.35 + up * 1.52, sh.global_position + up * 1.50, 30.0)},
		{"say": "lb02", "do": func() -> void:
			F.cast["shadow"] = sr
			F.names["shadow"] = "سرمد"
			sh.visible = false
			sr.visible = true
			T()._face(sr, me.global_position)},
		{"say": "lb03"},
		{"len": 5.2, "do": func() -> void:
			var c: Vector3 = (sr.global_position + me.global_position) * 0.5
			var d: Vector3 = (me.global_position - sr.global_position).normalized()
			hc = [c, d]
			hug_step(me, sr, 0.0), "tick": func(u: float, _d: float) -> void:
			hug_step(me, sr, u)
			var c: Vector3 = (sr.global_position + me.global_position) * 0.5
			var s: Vector3 = (me.global_position - sr.global_position).normalized().cross(up)
			var w: Vector3 = s.rotated(up, 0.5 - 0.16 * u)
			cam_at(c + w * (2.0 - 0.08 * u) + up * 1.5, c + up * 1.28, 36.0)},
		{"say": "lb04", "do": func() -> void:
			var c: Vector3 = (sr.global_position + me.global_position) * 0.5
			var d: Vector3 = (me.global_position - sr.global_position).normalized()
			put.call(me, c + d * 0.62, c)
			put.call(sr, c - d * 0.62, c)}, {"say": "lb05"},
		{"len": 2.8, "do": func() -> void:
			game.world.stream(fb, true)
			game.world.hour = 16.5
			ks.visible = true
			kp.visible = true
			ball.visible = true
			put.call(ks, tf.call(-1.0, 0.5), tf.call(3.0, 0.8))
			put.call(kp, tf.call(3.0, 0.8), tf.call(-1.0, 0.5))
			F.warm(true), "tick": func(u: float, _d: float) -> void:
			var k: float = clampf((u - 0.5) / 1.1, 0.0, 1.0)
			ball.global_position = (tf.call(-0.6, 0.55) as Vector3).lerp(tf.call(2.6, 0.78), k) + up * (0.12 + 0.35 * sin(k * PI))
			ball.rotation.z = -k * 14.0
			cam_at(tf.call(1.0, 5.2 - 0.2 * u) + up * 1.3, tf.call(1.0, 0.6) + up * 0.7, 44.0)},
		{"say": "lc00", "cam": func(u: float, _d: float) -> void: cam_at(ks.global_position + ks.fwd() * (1.5 - 0.05 * u) + ks.fwd().cross(up) * 0.5 + up * 1.15, ks.global_position + up * 1.06, 34.0)},
		{"say": "lc01", "cam": func(u: float, _d: float) -> void: cam_at(kp.global_position + kp.fwd() * (1.5 - 0.05 * u) - kp.fwd().cross(up) * 0.5 + up * 1.12, kp.global_position + up * 1.03, 34.0)},
		{"say": "lc02", "cam": func(u: float, _d: float) -> void: cam_at(tf.call(1.0 - 0.1 * u, 4.2) + up * 1.2, tf.call(0.9, 0.6) + up * 0.75, 38.0)},
		{"say": "ld00", "do": func() -> void:
			F.warm(false)
			ks.visible = false
			kp.visible = false
			ball.visible = false
			game.world.hour = 18.9},
		{"say": "ld01"}, {"say": "ld02"}, {"say": "ld03"}, {"say": "ld04", "cam": "low"},
		{"len": 2.9, "do": func() -> void:
			sr.act("give")
			me.act("give")
			key_n.visible = true, "tick": func(u: float, _d: float) -> void:
			hand(key_n, sr if u < 1.3 else me, true, Vector3(0, 0.03, 0.05), Vector3(-1.2, 0, 0))
			var c: Vector3 = (sr.global_position + me.global_position) * 0.5
			var s: Vector3 = (me.global_position - sr.global_position).normalized().cross(up)
			cam_at(c + s * (1.7 - 0.1 * u) + up * 1.4, c + up * 1.12, 36.0)},
		{"say": "ld05", "do": func() -> void: key_n.visible = false}, {"say": "ld06"}, {"say": "ld07"},
		{"len": 3.0, "tick": func(u: float, dt: float) -> void:
			T()._step(sr, rf.call(0.4, 4.6), 1.6, dt)
			cam_at(me.global_transform * Vector3(-0.7, 1.7, -1.6), rf.call(0.4, 4.0) + up * 1.1, 44.0)},
		{"say": "ld08", "do": func() -> void: sr.visible = false, "cam": func(u: float, _d: float) -> void: cam_at(me.global_transform * Vector3(0.4, 1.45, 1.45 - 0.06 * u), me.global_position + up * 1.46, 32.0)},
	], {"kid_s": "سرمد الزغير", "kid_p": "أنت وأنت زغير"})


# ============ صفحة القصة ============

func page(v: Node, back: Callable) -> void:
	var ui: Control = game.ui
	var q: Dictionary = st()
	var s: VBoxContainer = ui.scroll(v, 9)
	if T().girl():
		ui.lab(s, "قصة نور", 26, ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		ui.lab(s, "قريباً تفتح", 30, ui.TXT, HORIZONTAL_ALIGNMENT_CENTER)
		ui.lab(s, "كل باقي اللعبة مفتوح إلچ: الشغل، السيارات، الأسلحة، والمهمات", 18, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for i in CH.size():
		var c: Array = CH[i]
		var done: bool = i < q["c"]
		var now: bool = i == q["c"]
		var can: bool = now and open_now()
		var bx := PanelContainer.new()
		bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX, 16, ui.GOLD if can else Color.TRANSPARENT, 11))
		bx.mouse_filter = Control.MOUSE_FILTER_PASS
		s.add_child(bx)
		var r: HBoxContainer = ui.row(bx, 12)
		r.mouse_filter = Control.MOUSE_FILTER_PASS
		r.add_child(ui.pic("check" if done else ("star" if can else "lock"), 38, ui.GREEN if done else (ui.GOLD if can else ui.SUB)))
		var w: VBoxContainer = ui.col(r, 0)
		w.mouse_filter = Control.MOUSE_FILTER_PASS
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.lab(w, "%d. %s" % [i + 1, c[0] if done or now else "؟؟؟"], 22, ui.TXT if done or now else ui.SUB)
		var t: Label = ui.lab(w, str(c[2]) if done or now else "ينفتح بالمستوى %d" % int(c[1]), 16, ui.SUB)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 120
		if now:
			var why: String = "ابدي"
			if int(game.S["tale"]) != -1:
				why = "كمل البداية"
			elif int(game.S["lvl"]) < int(c[1]):
				why = "مستوى %d" % int(c[1])
			elif live:
				why = "إلغاء"
			elif rest():
				why = "باچر"
			elif q["s"] > 0:
				why = "كمّل"
			var b: Button = ui.btn(r, why, func() -> void:
				ui.close()
				if live:
					quit()
				else:
					start(), ui.RED if live else ui.GREEN, Color.WHITE, "", 48.0, 19)
			b.name = "saga"
			b.disabled = not can and not live
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size = Vector2(116, 48)
	if q["c"] >= CH.size():
		ui.lab(s, "خلصت القصة لحد هسه. فصل الانتقام من أبو رعد يجي بتحديث جاي", 18, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
