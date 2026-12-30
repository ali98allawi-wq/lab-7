extends Node
# زحمة وناس وحدة لكل اللاعبين: كل سيارة أو شخص له صاحب واحد يمشيه ويخبر الباقين، والي يبعد يسلمه للي يبقى

const GAP := 0.33
const LATE := 0.15
const FAR := 230.0
const Data = preload("res://goods.gd")
var game: Node = null
var send_t: float = 0.0
var n_id: int = 0
var pre: int = 0
# انحذفت (تختفي عند الكل) أو انتركت (الي قريب منها ياخذها)
var dead: Dictionary = {}
var given: Dictionary = {}
# مخفية عندي وحدي لحد وقت معين: مشهد أو درس
var mute: Dictionary = {}
var made_t: float = -9.0
var rab_t: float = -9.0


func clock() -> float:
	return game.net.clock


func new_id() -> int:
	if pre == 0:
		pre = 1 + absi(str(game.net.id).hash()) % 90000
	n_id = (n_id + 1) % 1000
	return pre * 1000 + n_id


# وحدي أو بمشهد: كلشي محلي
func off() -> bool:
	return game.mode in ["menu", "room"] or game.tale.film_on() or game.tale.on == "lesson"


# أماكن باقي اللاعبين
func pals() -> Array:
	var o: Array = []
	for i in game.net.others:
		var q: Dictionary = game.net.others[i]
		if not q["no"] and int(q["m"]) >= 0 and int(q["m"]) != 3:
			o.append(q)
	return o


func near_pal(p: Vector3, r: float) -> bool:
	for q in pals():
		if (q["at"] as Vector3).distance_to(p) < r:
			return true
	return false


# أنا المسؤول عنه من هسه
func claim(q: Dictionary) -> void:
	if q.has("rem"):
		q["g"] = int(q["g"]) + 1
		q.erase("rem")
		q.erase("b")
		send_t = 0.0


func gone(q: Dictionary, all: bool) -> void:
	var id: int = int(q["id"])
	if q.has("rem"):
		mute[id] = clock() + 25.0
	elif all:
		dead[id] = clock() + 1.5
	else:
		given[id] = clock() + 1.2


# مشهد أو درس يفرّغ المكان عندي: عند الباقين تبقى وياخذوها
func hide(q: Dictionary) -> void:
	if not q.has("rem"):
		given[int(q["id"])] = clock() + 1.2
	mute[int(q["id"])] = clock() + 25.0


func due(dt: float) -> bool:
	send_t -= dt
	return send_t <= 0.0 and not off() and near_pal(game.here(), 330.0)


static func _s(v: float, k: float) -> float:
	return snappedf(v, k)


func pack() -> Dictionary:
	send_t = GAP
	var now: float = clock()
	for z in [dead, given, mute]:
		for i in z.keys():
			if float(z[i]) < now:
				z.erase(i)
	var c: Array = []
	for q in game.life.tr:
		if q.has("rem") or not near_pal(q["n"].global_position, FAR):
			continue
		var n: RigidBody3D = q["n"]
		var p: Vector3 = n.global_position
		var r: Vector3 = n.global_rotation
		var lo: bool = float(q["loose"]) > 0.0
		c.append([q["id"], q["g"], q["kid"], q["e"], int(q["f"]) + 2 * int(q["slow"]) + 4 * int(lo), _s(p.x, 0.01), _s(p.y, 0.01), _s(p.z, 0.01), _s(r.x, 0.001), _s(r.y, 0.001), _s(r.z, 0.001), _s(n.linear_velocity.length() if lo else float(q["v"]), 0.1)])
	var f: Array = []
	for q in game.life.folk:
		if q.has("rem") or not near_pal(q["n"].global_position, 120.0):
			continue
		var m: Node3D = q["n"]
		var a: Array = [q["id"], q["g"], q["lk"], q["l"], q["i"], q["d"], _s(m.global_position.x, 0.01), _s(m.global_position.z, 0.01), _s(wrapf(m.yaw, -PI, PI), 0.01), _s(m.vel, 0.1), int(m.mode != "walk")]
		if m.act_on != "":
			a.append(m.act_on)
		f.append(a)
	var o: Dictionary = {"c": c, "f": f}
	if not dead.is_empty():
		o["x"] = dead.keys()
	if not given.is_empty():
		o["z"] = given.keys()
	if near_pal(game.zoo.PARK, 90.0) and _rab_mine():
		o["r"] = game.zoo.rab_pack()
	return o


# الأرانب: صاحبها أصغر رقم من الي يمها
func _rab_mine() -> bool:
	if game.here().distance_to(game.zoo.PARK) > 90.0:
		return false
	for i in game.net.others:
		var q: Dictionary = game.net.others[i]
		if not q["no"] and int(q["m"]) in [0, 1, 4, 5] and (q["at"] as Vector3).distance_to(game.zoo.PARK) < 90.0 and str(i) < str(game.net.id):
			return false
	return true


func _find(l: Array, id: int) -> Dictionary:
	for q in l:
		if int(q["id"]) == id:
			return q
	return {}


# آخذ حالته منه؟
func _take(q: Dictionary, i: String, g: int) -> bool:
	var mine: int = int(q["g"])
	var own: String = str(q["rem"]) if q.has("rem") else str(game.net.id)
	return own == i or g > mine or g == mine and i < own


func hear(i: String, d: Variant, t: float) -> void:
	if not (d is Dictionary) or off() or not game.net.others.has(i) or game.net.others[i]["no"]:
		return
	var now: float = clock()
	var N: Object = game.net
	var me: Vector3 = game.here()
	var off_t: float = float(game.net.others[i]["off"])
	var life: Variant = game.life
	for a in (d["c"] if d.get("c") is Array else []).slice(0, 40):
		if not (a is Array) or a.size() != 12:
			continue
		var id: int = int(N.num(a[0], 0, 1e9))
		var g: int = int(N.num(a[1], 0, 1e6))
		var p := Vector3(N.num(a[5], -1500, 1500), N.num(a[6], -60, 400), N.num(a[7], -1500, 1500))
		var bs := Basis.from_euler(Vector3(N.num(a[8], -7, 7), N.num(a[9], -7, 7), N.num(a[10], -7, 7)))
		var fl: int = int(N.num(a[4], 0, 7))
		var q: Dictionary = _find(life.tr, id)
		if q.is_empty():
			if mute.has(id) or dead.has(id) or p.distance_to(me) > 200.0 or now - made_t < 0.05 or life.tr.size() > 34:
				continue
			var e: int = int(N.num(a[3], 0, game.nav.edges.size() - 1))
			q = life.car_new(int(N.num(a[2], 0, 200)), Transform3D(bs, p), e, fl & 1 > 0, fl & 2 > 0)
			q["id"] = id
			q["rem"] = i
			made_t = now
		elif not _take(q, i, g):
			continue
		if not q.has("rem") or str(q["rem"]) != i:
			q["b"] = []
			q["n"].freeze = true
			q["loose"] = 0.0
		q["rem"] = i
		q["g"] = g
		q["e"] = int(N.num(a[3], 0, game.nav.edges.size() - 1))
		q["f"] = fl & 1 > 0
		q["slow"] = fl & 2 > 0
		q["lo"] = fl & 4 > 0
		_push(q, {"t": t, "p": p, "q": bs.get_rotation_quaternion(), "v": N.num(a[11], 0, 40)}, now, off_t)
	for a in (d["f"] if d.get("f") is Array else []).slice(0, 24):
		if not (a is Array) or a.size() < 11:
			continue
		var id: int = int(N.num(a[0], 0, 1e9))
		var g: int = int(N.num(a[1], 0, 1e6))
		var p := Vector3(N.num(a[6], -1500, 1500), 0.15, N.num(a[7], -1500, 1500))
		var q: Dictionary = _find(life.folk, id)
		var l: int = int(N.num(a[3], 0, game.world.J["peds"].size() - 1))
		var k: int = int(N.num(a[4], 0, game.world.J["peds"][l].size() - 1))
		if q.is_empty():
			if mute.has(id) or dead.has(id) or p.distance_to(me) > 88.0 or now - made_t < 0.05 or life.folk.size() > 16:
				continue
			q = life.man_new(int(N.num(a[2], 0, 39)), p, l, k)
			q["id"] = id
			q["rem"] = i
			made_t = now
		elif not _take(q, i, g):
			continue
		if not q.has("rem") or str(q["rem"]) != i:
			q["b"] = []
		q["rem"] = i
		q["g"] = g
		q["l"] = l
		q["i"] = k
		q["d"] = 1 if N.num(a[5], -1, 1) >= 0.0 else -1
		q["act"] = str(a[11]).substr(0, 16) if a.size() > 11 else ""
		_push(q, {"t": t, "p": p, "y": N.num(a[8], -4, 4), "v": N.num(a[9], 0, 8), "dn": int(N.num(a[10], 0, 1)) == 1}, now, off_t)
	for id in (d["x"] if d.get("x") is Array else []).slice(0, 40):
		for l in [life.tr, life.folk]:
			var q: Dictionary = _find(l, int(N.num(id, 0, 1e9)))
			if not q.is_empty() and str(q.get("rem", "")) == i:
				_kill(l, q)
	for id in (d["z"] if d.get("z") is Array else []).slice(0, 40):
		for l in [life.tr, life.folk]:
			var q: Dictionary = _find(l, int(N.num(id, 0, 1e9)))
			if not q.is_empty() and str(q.get("rem", "")) == i:
				_adopt(l, q)
	if d.get("r") is Array and i < str(game.net.id):
		rab_t = now
		game.zoo.rab_take(d["r"], N)


func _push(q: Dictionary, s: Dictionary, now: float, off_t: float) -> void:
	q["rt"] = now
	q["off"] = off_t
	if not (q.get("b") is Array):
		q["b"] = []
	var b: Array = q["b"]
	if not b.is_empty() and float(b[-1]["t"]) >= float(s["t"]):
		return
	b.append(s)
	if b.size() > 6:
		b.pop_front()


func _kill(l: Array, q: Dictionary) -> void:
	l.erase(q)
	q["n"].queue_free()


# صاحبه راح: آخذه وأكمل بيه
func _adopt(l: Array, q: Dictionary) -> void:
	var car: bool = q.has("kid")
	if q["n"].global_position.distance_to(game.here()) > (200.0 if car else 90.0):
		_kill(l, q)
		return
	var lo: bool = bool(q.get("lo", false))
	claim(q)
	if car:
		if lo:
			q["n"].freeze = false
			q["loose"] = 4.0
			q["calm"] = 0.0
			q["p"] = game.life.lane_of(q)
			q["i"] = 0
		elif not game.life.rejoin(q):
			gone(q, true)
			_kill(l, q)


# الوقت الي نرسم عليه، والحالة بيه
func _now(q: Dictionary) -> Array:
	var b: Array = q["b"]
	var o: Dictionary = game.net.others.get(str(q["rem"]), {})
	if not o.is_empty() and float(o["off"]) != INF:
		q["off"] = o["off"]
	var t: float = clock() - float(q["off"]) - LATE - minf(0.3, float(o.get("jit", 0.0)))
	while b.size() > 2 and float(b[1]["t"]) <= t:
		b.pop_front()
	if b.size() == 1 or t <= float(b[0]["t"]):
		return [b[0], b[0], 0.0, 0.0]
	var d: float = float(b[1]["t"]) - float(b[0]["t"])
	return [b[0], b[1], clampf((t - float(b[0]["t"])) / maxf(d, 0.01), 0.0, 1.0), clampf(t - float(b[1]["t"]), 0.0, 0.6)]


# false = انحذف أو صار مالي
func _alive(l: Array, q: Dictionary) -> bool:
	if q["n"].global_position.distance_to(game.here()) > (212.0 if q.has("kid") else 97.0):
		_kill(l, q)
		return false
	if clock() - float(q["rt"]) > 1.7 or not game.net.others.has(str(q["rem"])):
		_adopt(l, q)
		return false
	return true


func car(q: Dictionary, dt: float) -> void:
	if not _alive(game.life.tr, q):
		return
	var s: Array = _now(q)
	var n: RigidBody3D = q["n"]
	var r: Quaternion = (s[0]["q"] as Quaternion).slerp(s[1]["q"], s[2])
	var v: float = lerpf(s[0]["v"], s[1]["v"], s[2])
	var p: Vector3 = (s[0]["p"] as Vector3).lerp(s[1]["p"], s[2])
	if float(s[3]) > 0.0 and not q.get("lo", false):
		p += Basis(r).z * v * float(s[3])
	var k: float = 1.0 - exp(-dt * 12.0)
	if n.global_position.distance_to(p) > 9.0:
		n.global_transform = Transform3D(Basis(r), p)
		n.reset_physics_interpolation()
	else:
		n.global_transform = Transform3D(Basis(n.global_basis.get_rotation_quaternion().slerp(r, k)), n.global_position.lerp(p, k))
	q["v"] = v


func man(q: Dictionary, dt: float) -> void:
	if not _alive(game.life.folk, q):
		return
	var m: Node3D = q["n"]
	var s: Array = _now(q)
	if s[1]["dn"] and not q.get("was_dn", false):
		m.lite = false
		m.knock(Vector3(sin(m.yaw), 0, cos(m.yaw)) * -3.0)
	q["was_dn"] = s[1]["dn"]
	if m.mode != "walk":
		m.move(Vector3.ZERO, false, dt)
		return
	var act: String = str(q.get("act", ""))
	if act != str(q.get("acted", "")):
		q["acted"] = act
		if act != "" and (act in Data.ACT_NET or Data.ACTS.any(func(z: Array) -> bool: return z[0] == act)):
			m.act(act)
		elif m.act_on != "":
			m.act_stop()
	var p: Vector3 = (s[0]["p"] as Vector3).lerp(s[1]["p"], s[2])
	var y: float = lerp_angle(s[0]["y"], s[1]["y"], s[2])
	var v: float = lerpf(s[0]["v"], s[1]["v"], s[2])
	p += Vector3(sin(y), 0, cos(y)) * v * float(s[3])
	m.yaw = lerp_angle(m.yaw, y, 1.0 - exp(-dt * 10.0))
	m.rotation.y = m.yaw
	m.global_position = p if m.global_position.distance_to(p) > 5.0 else m.global_position.lerp(p, 1.0 - exp(-dt * 12.0))
	m.vel = v
	m.state("walk" if v > 0.12 else "stop")


# هواي سيارات تجمعت من تلاگينا: وحدة بعيدة وما أحد يشوفها تروح
func trim(cap: int) -> void:
	if game.life.tr.size() <= cap + 3:
		return
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	for q in game.life.tr:
		var p: Vector3 = q["n"].global_position
		if not q.has("rem") and p.distance_to(game.here()) > 90.0 and not near_pal(p, 90.0) and (cam == null or not cam.is_position_in_frustum(p)):
			gone(q, true)
			_kill(game.life.tr, q)
			return
