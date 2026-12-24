extends Node
# عالم واحد عند الكل: زحمة السيارات والناس بالشارع يديرها صاحب العالم،
# وناس كل محل يديرهم أقدم لاعب يم المحل، والباقين يشوفون نفس الشي بالضبط

const City = preload("res://city.gd")
const Cars = preload("res://cars.gd")
const People = preload("res://people.gd")
const CARS := 14
const PEDS := 10
const PLAY := ["idle", "sit", "eat", "talk", "work", "raise", "wave", "clap", "hold"]

var game: Variant = null
# المحاكاة الكاملة عند صاحب العالم
var cars: Array = []
var peds: Array = []
var next_car: Array = []
var next_ped: Array = []
# الي وصل من صاحب العالم
var r_cars: Dictionary = {}
var r_peds: Dictionary = {}
var send_t: float = 0.0
# من شوكت آخر خبر من صاحب العالم. إذا النت تقطع السيارات توگف مكانها وما تكمل على العمية
var age: float = 0.0
var fill_t: float = 0.0
var bind_t: float = 0.0
# ناس المحلات والشغل
var uid: int = 1
var cast_t: float = 0.0
var play_t: float = 0.0
var sent: Dictionary = {}
var guests: Dictionary = {}


func setup() -> void:
	for i in CARS:
		next_car.append(i)
	for i in PEDS:
		next_ped.append(i)


func ruler() -> bool:
	return game.net.state != "client"


func reset() -> void:
	cars = []
	peds = []
	r_cars = {}
	r_peds = {}
	fill_t = 0.0
	bind_t = 0.0
	for id in guests.keys():
		_drop_guest(id)
	for t in game.traffic:
		_unbind(t)
	for q in game.peds:
		_unbind_ped(q)


func _unbind(t: Dictionary) -> void:
	t["id"] = -1
	t["x"] = -9999.0
	t["z"] = -9999.0
	t["m"].visible = false
	if t.has("full"):
		t["full"].visible = false


func _unbind_ped(q: Dictionary) -> void:
	q["id"] = -1
	q["x"] = -9999.0
	q["z"] = -9999.0
	q["m"].visible = false


# أماكن كل اللاعبين
func anchors() -> Array:
	var out: Array = [game.map_pos(game.pos2())]
	for id in game.net.players:
		var p: Vector2 = game.map_pos(game.net.where(id))
		if p.x > -900.0:
			out.append(p)
	return out


func _near(p: Vector2, x: float, z: float, r: float) -> bool:
	return absf(p.x - x) < r and absf(p.y - z) < r


func _fill() -> void:
	var an: Array = anchors()
	for t in cars.duplicate():
		var keep: bool = false
		for p in an:
			keep = keep or _near(p, t["x"], t["z"], 340.0)
		if not keep:
			cars.erase(t)
	for q in peds.duplicate():
		var keep: bool = false
		for p in an:
			keep = keep or _near(p, q["x"], q["z"], 190.0)
		if not keep:
			peds.erase(q)
	# نفس الرقم مرتين بنفس المنطقة (لاعبين اجتمعوا): نشيل البعيد حتى الكل يشوفون نفس السيارات
	for l in [cars, peds]:
		var m: int = CARS if l == cars else PEDS
		for t in l.duplicate():
			var far: float = 9999.0
			for p in an:
				far = minf(far, p.distance_to(Vector2(t["x"], t["z"])))
			if far < 110.0:
				continue
			for o in l:
				if int(o["id"]) != int(t["id"]) and int(o["id"]) % m == int(t["id"]) % m and Vector2(o["x"] - t["x"], o["z"] - t["z"]).length() < 640.0:
					l.erase(t)
					break
	for p in an:
		if p.x < -50.0:
			continue
		var have: Array = []
		for t in cars:
			if _near(p, t["x"], t["z"], 300.0):
				have.append(int(t["id"]) % CARS)
		var fresh: bool = have.size() < 5
		# مكان بلا شوارع (بحر أو جبل): ما ندوّر كل لحظة، نرتاح ثانيتين بين محاولة ومحاولة
		var now: int = Time.get_ticks_msec()
		var ar := Vector2i(p / 60.0)
		if dry_c.size() + dry_p.size() > 60:
			dry_c.clear()
			dry_p.clear()
		for i in CARS:
			if not have.has(i) and now >= int(dry_c.get(ar, 0)):
				_add_car(i, p, an, 45.0 if fresh else 150.0)
		have = []
		for q in peds:
			if _near(p, q["x"], q["z"], 170.0):
				have.append(int(q["id"]) % PEDS)
		for i in PEDS:
			if not have.has(i) and now >= int(dry_p.get(ar, 0)):
				_add_ped(i, p, an, 20.0 if have.size() < 3 else 70.0)


# آخر مكان ما لگينا بيه شارع: لكل منطقة وقتها
var dry_c: Dictionary = {}
var dry_p: Dictionary = {}


func _add_car(i: int, p: Vector2, an: Array, far: float) -> void:
	var ct: Variant = game.city
	var road: bool = false
	for n in 14:
		var a: float = randf() * TAU
		var q0: Vector2 = p + Vector2(sin(a), cos(a)) * randf_range(40.0, 280.0)
		var q: Dictionary = ct.near_edge(q0, true, 120.0)
		if q.is_empty():
			continue
		road = true
		var e: Dictionary = ct.edges[q["e"]]
		if float(e["l"]) < 40.0:
			continue
		var dr: int = 1 if randf() < 0.5 else -1
		var t: float = clampf(q["s"], 10.0, float(e["l"]) - 10.0)
		if dr < 0:
			t = float(e["l"]) - t
		var o: Array = _on(q["e"], dr, t)
		var x: float = o[0].x
		var z: float = o[0].y
		var bad: bool = false
		for v in an:
			bad = bad or v.distance_to(Vector2(x, z)) < far
		for v in cars:
			bad = bad or _near(Vector2(x, z), v["x"], v["z"], 14.0)
		if bad:
			continue
		var kind: String = Cars.TRAFFIC[i][0]
		var mx: float = 8.5 if kind == "tipper" or kind == "semi" else 10.0 + float((i * 5) % 7) * 0.7
		cars.append({"id": next_car[i], "k": kind, "l": Cars.DATA[kind]["l"], "e": q["e"], "dr": dr, "t": t, "x": x, "z": z, "y": o[2], "h": atan2(o[1].x, o[1].y), "s": mx, "mx": mx, "hold": 0.0})
		next_car[i] += CARS
		return
	dry_c[Vector2i(p / 60.0)] = Time.get_ticks_msec() + (250 if road else 2200)


# مكان واتجاه وارتفاع على مسار اليمين
func _on(e: int, dr: int, t: float) -> Array:
	var ct: Variant = game.city
	var l: float = ct.edges[e]["l"]
	var o: Array = ct.on_edge(e, t if dr > 0 else l - t)
	var f: Vector2 = o[1] * dr
	return [o[0] + Vector2(-f.y, f.x) * ct.lane(e), f, o[2]]


# الشارع الجاي عند التقاطع: أي واحد مبلط غير الي جينا منه
func _turn(t: Dictionary) -> void:
	var ct: Variant = game.city
	var e: Dictionary = ct.edges[t["e"]]
	var n: int = e["b"] if t["dr"] > 0 else e["a"]
	var opts: Array = []
	for q in ct.adj[n]:
		if (q[0] != t["e"] or q[1] == t["dr"]) and ct.edges[q[0]]["c"] > 0:
			opts.append(q)
	if opts.is_empty():
		t["dr"] = -int(t["dr"])
	else:
		var q: Array = opts.pick_random()
		t["e"] = q[0]
		t["dr"] = q[1]
	t["t"] = 4.0


func _add_ped(i: int, p: Vector2, an: Array, far: float) -> void:
	for n in 5:
		var w: Dictionary = game.city.walk_spot(p, 0.0, 160.0)
		if w.is_empty():
			dry_p[Vector2i(p / 60.0)] = Time.get_ticks_msec() + 2200
			return
		var bad: bool = false
		for q in an:
			bad = bad or q.distance_to(w["p"]) < far
		if bad:
			continue
		var d: float = 1.0 if randf() < 0.5 else -1.0
		peds.append({"id": next_ped[i], "e": w["e"], "sd": w["sd"], "t": w["s"], "x": w["p"].x, "z": w["p"].y, "of": 0.0, "d": d, "s": 1.05 + (i % 5) * 0.12, "h": 0.0, "hold": 0.0})
		_put_ped(peds[-1])
		next_ped[i] += PEDS
		return


# مكان الماشي على الرصيف من شارعه ومسافته
func _put_ped(q: Dictionary) -> void:
	var o: Array = game.city.on_edge(q["e"], q["t"])
	var f: Vector2 = o[1]
	var w: Vector2 = o[0] + Vector2(-f.y, f.x) * float(q["sd"]) * (float(game.city.edges[q["e"]]["w"]) * 0.5 + 1.7 + float(q["of"]))
	q["x"] = w.x
	q["z"] = w.y
	q["fx"] = f.x * float(q["d"])
	q["fz"] = f.y * float(q["d"])


# كل الأشياء الي لازم توگف إلها السيارات: لاعبين وسياراتهم
func _things() -> Array:
	var out: Array = [Vector2(game.car_x, game.car_z), game.pos2()]
	for id in game.net.players:
		out.append(game.net.where(id))
		var cn: Node3D = game.net.players[id]["car"]
		if cn.visible:
			out.append(Vector2(cn.position.x, cn.position.z))
	return out


# اللاعبين الماشين
func _walkers() -> Array:
	var out: Array = []
	if not game.in_car and game.mode == "play":
		out.append(Vector2(game.me_x, game.me_z))
		if game.me_node.rag != null:
			# نايم بالشارع: يلفون حول راسه ورجليه هم
			var rg: RefCounted = game.me_node.rag
			for i in [2, 11, 14]:
				out.append(Vector2(rg.p[i].x + rg.base.x, rg.p[i].z + rg.base.z))
	for id in game.net.players:
		var s: PackedFloat32Array = game.net.players[id]["s"]
		if s.size() >= 20 and s[3] < 0.5 and s[19] < 1.0:
			out.append(Vector2(s[0], s[1]))
	return out


func _blocked(t: Dictionary, f: Vector2, x: float, z: float, l: float) -> bool:
	var dx: float = x - t["x"]
	var dz: float = z - t["z"]
	var a: float = dx * f.x + dz * f.y
	return a > 0.0 and a < 5.5 + float(t["l"]) + l and absf(dx * f.y - dz * f.x) < 2.2


func _dir(t: Dictionary) -> Vector2:
	return Vector2(sin(t["h"]), cos(t["h"]))


func _sim(dt: float) -> void:
	fill_t -= dt
	if fill_t <= 0.0:
		fill_t = 0.6
		_fill()
	var things: Array = _things()
	for t in cars:
		var f: Vector2 = _dir(t)
		t["hold"] = maxf(0.0, t["hold"] - dt)
		var stop: bool = t["hold"] > 0.0
		if not stop:
			for p in things:
				if _blocked(t, f, p.x, p.y, 1.5):
					stop = true
					break
		if not stop:
			for q in peds:
				if absf(q["of"]) > 0.6 and _blocked(t, f, q["x"], q["z"], 0.0):
					stop = true
					break
		if not stop:
			for o in cars:
				if o != t and _blocked(t, f, o["x"], o["z"], o["l"]):
					# وجه بوجه بالتقاطع: الأصغر رقم يمشي
					if o["s"] < 0.5 and int(t["id"]) < int(o["id"]) and _blocked(o, _dir(o), t["x"], t["z"], t["l"]):
						continue
					# الجاي بالمسار الثاني ما يوگفنا
					if f.dot(_dir(o)) < -0.8:
						continue
					stop = true
					break
		# يخفف قبل التقاطع وبالمنعطف الحاد
		var l: float = game.city.edges[t["e"]]["l"]
		var goal: float = t["mx"]
		if t["t"] > l - 22.0 or t["t"] < 12.0:
			goal *= 0.62
		else:
			var a: Array = _on(t["e"], t["dr"], minf(l - 1.0, float(t["t"]) + 14.0))
			goal *= lerpf(0.45, 1.0, clampf((f.dot(a[1]) - 0.6) / 0.35, 0.0, 1.0))
		t["s"] += ((0.0 if stop else goal) - t["s"]) * minf(1.0, dt * (5.0 if stop else 1.3))
		t["t"] += t["s"] * dt
		if t["t"] >= l - 4.0:
			_turn(t)
		var to: Array = _on(t["e"], t["dr"], t["t"])
		var m: float = minf(1.0, dt * 3.2 * t["s"] / t["mx"])
		var dx: float = (to[0].x - t["x"]) * m
		var dz: float = (to[0].y - t["z"]) * m
		t["x"] += dx
		t["z"] += dz
		t["y"] += (float(to[2]) - float(t["y"])) * m
		if absf(dx) + absf(dz) > 0.004:
			t["h"] = lerp_angle(t["h"], atan2(dx, dz), minf(1.0, dt * 6.0))
	var folk: Array = _walkers()
	for q in peds:
		q["hold"] = maxf(0.0, q["hold"] - dt)
		var me := Vector2(q["x"], q["z"])
		if q["hold"] > 0.0:
			var best: Vector2 = things[1]
			for p in things:
				if p.distance_to(me) < best.distance_to(me):
					best = p
			q["h"] = lerp_angle(q["h"], atan2(best.x - q["x"], best.y - q["z"]), minf(1.0, dt * 7.0))
			continue
		# گدامه لاعب أو شخص: يحوّل على جنب، وإذا لزگ بيه يوگف
		var f := Vector2(q["fx"], q["fz"])
		var r := Vector2(-f.y, f.x) * float(q["d"]) * float(q["sd"])
		var stop_p: bool = false
		var side: float = 0.0
		for w in folk:
			var ax: float = (w - me).dot(f)
			var az: float = (w - me).dot(r)
			if ax > -0.35 and ax < 2.6 and absf(az) < 0.85:
				side = 0.8 if az <= 0.0 else -0.8
				stop_p = stop_p or (ax > 0.0 and ax < 0.62 and absf(az) < 0.5)
		for o in peds:
			if o == q:
				continue
			var v := Vector2(float(o["x"]) - me.x, float(o["z"]) - me.y)
			var bx: float = v.dot(f)
			var bz: float = v.dot(r)
			if absf(bz) > 0.7 or bx < 0.0 or bx > 2.6:
				continue
			if f.dot(Vector2(o["fx"], o["fz"])) < 0.0:
				side = float(q["d"]) * float(q["sd"]) * 0.5
			elif bx < 0.9 and (bx > 0.01 or int(o["id"]) > int(q["id"])):
				stop_p = true
		if not stop_p:
			q["t"] += float(q["d"]) * float(q["s"]) * dt
		var ln: float = game.city.edges[q["e"]]["l"]
		if q["t"] < 14.0 or q["t"] > ln - 14.0:
			q["d"] = 1.0 if q["t"] < ln * 0.5 else -1.0
		# يبتعد عن السيارة القريبة
		if game.in_car and Vector2(q["x"] - game.car_x, q["z"] - game.car_z).length() < 4.6:
			side = 1.2
		q["of"] = lerpf(q["of"], side, minf(1.0, dt * 7.0))
		_put_ped(q)
		q["h"] = lerp_angle(q["h"], atan2(q["fx"], q["fz"]), minf(1.0, dt * 6.0))


# ============ العرض ============

func _show_cars(dt: float) -> void:
	var me: Vector2 = game.pos2()
	var mine: bool = ruler()
	bind_t -= dt
	if bind_t <= 0.0:
		bind_t = 0.3
		var src: Array = []
		if mine:
			for t in cars:
				src.append([me.distance_to(Vector2(t["x"], t["z"])), t["id"]])
			for q in game.traffic:
				q["want"] = -1
		else:
			for id in r_cars:
				src.append([me.distance_to(Vector2(r_cars[id]["x"], r_cars[id]["z"])), id])
			for q in game.traffic:
				q["want"] = -1
		src.sort()
		# باللعب الجماعي الكل يشوفون نفس العدد حتى لو جودتهم تختلف
		var all: bool = game.net.online()
		var left: int = CARS if all else game.show_cars
		for s in src:
			var slot: Dictionary = game.traffic[int(s[1]) % CARS]
			if left > 0 and s[0] < 330.0 and slot["want"] < 0:
				slot["want"] = s[1]
				left -= 1
		for q in game.traffic:
			if q["want"] != q["id"]:
				_unbind(q)
				q["id"] = q["want"]
				q["snap"] = true
		src = []
		if mine:
			for p in peds:
				src.append([me.distance_to(Vector2(p["x"], p["z"])), p["id"]])
		else:
			for id in r_peds:
				src.append([me.distance_to(Vector2(r_peds[id]["x"], r_peds[id]["z"])), id])
		src.sort()
		left = PEDS if all else game.show_peds
		for q in game.peds:
			q["want"] = -1
		for s in src:
			var slot: Dictionary = game.peds[int(s[1]) % PEDS]
			if left > 0 and slot["want"] < 0:
				slot["want"] = s[1]
				left -= 1
		for q in game.peds:
			if q["want"] != q["id"]:
				_unbind_ped(q)
				q["id"] = q["want"]
				q["snap"] = true
	var from: Dictionary = r_cars
	if mine:
		from = {}
		for t in cars:
			from[t["id"]] = t
	for q in game.traffic:
		if q["id"] < 0 or not from.has(q["id"]):
			if q["id"] >= 0:
				_unbind(q)
			continue
		var t: Dictionary = from[q["id"]]
		var x: float = t["x"]
		var z: float = t["z"]
		var h: float = t["h"]
		if not mine and age < 0.8:
			t["x"] += sin(h) * float(t["s"]) * dt
			t["z"] += cos(h) * float(t["s"]) * dt
		if q["snap"] or mine or Vector2(q["x"] - x, q["z"] - z).length() > 9.0:
			q["x"] = x
			q["z"] = z
			q["h"] = h
		else:
			var k: float = 1.0 - exp(-9.0 * dt)
			q["x"] = lerpf(q["x"], x, k)
			q["z"] = lerpf(q["z"], z, k)
			q["h"] = lerp_angle(q["h"], h, k)
		q["snap"] = false
		var brake: bool = float(t["s"]) < float(q["s"]) - 0.02 or float(t["s"]) < 0.6
		q["s"] = t["s"]
		var near: bool = q.has("full") and me.distance_to(Vector2(q["x"], q["z"])) < game.near_cars
		var n: Node3D = q["m"]
		n.visible = not near
		if q.has("full"):
			q["full"].visible = near
			if near:
				n = q["full"]
				q["spin"] = fmod(float(q["spin"]) + float(q["s"]) * dt / float(n.get_meta("r")), TAU * 100.0)
				var turn: float = clampf(-angle_difference(float(q.get("ph", q["h"])), q["h"]) / maxf(dt, 0.001) * 1.4, -1.0, 1.0)
				q["steer"] = lerpf(float(q.get("steer", 0.0)), turn, minf(1.0, dt * 5.0))
				Cars.roll(n, q["spin"], q["steer"], q["s"], true)
				Cars.lights(n, game.dark, 1.0 if brake else 0.0)
		q["ph"] = q["h"]
		q["y"] = game.city.floor_y(q["x"], q["z"], float(t["y"]) + 0.5) if absf(float(t["y"])) > 0.3 else 0.0
		n.position = Vector3(q["x"], float(q["y"]) + 0.02, q["z"])
		n.rotation = game.lean(q["x"], q["z"], q["y"], q["h"], Cars.DATA[q["k"]]["l"])
	var fp: Dictionary = r_peds
	if mine:
		fp = {}
		for p in peds:
			fp[p["id"]] = p
	for q in game.peds:
		if q["id"] < 0 or not fp.has(q["id"]):
			if q["id"] >= 0:
				_unbind_ped(q)
			continue
		var p: Dictionary = fp[q["id"]]
		if not mine and age < 0.8 and float(p["hold"]) <= 0.0:
			p["x"] += sin(p["h"]) * float(p["s"]) * dt
			p["z"] += cos(p["h"]) * float(p["s"]) * dt
		var pz: float = float(p["z"])
		if q["snap"] or mine or Vector2(q["x"] - p["x"], q["z"] - pz).length() > 6.0:
			q["x"] = p["x"]
			q["z"] = pz
			q["h"] = p["h"]
		else:
			var k2: float = 1.0 - exp(-8.0 * dt)
			q["x"] = lerpf(q["x"], p["x"], k2)
			q["z"] = lerpf(q["z"], pz, k2)
			q["h"] = lerp_angle(q["h"], p["h"], k2)
		q["snap"] = false
		q["hold"] = p["hold"]
		var m: Node3D = q["m"]
		m.visible = true
		m.position = Vector3(q["x"], game.city.floor_y(q["x"], q["z"]) + 0.01, q["z"])
		m.rotation.y = q["h"]


func update(dt: float) -> void:
	age += dt
	if ruler():
		_sim(dt)
	_show_cars(dt)
	_share(dt)


# لاعب ضرب سيارة أو سولف ويه واحد بالشارع
func car_hit(id: int) -> void:
	if ruler():
		_car_hit(id)
	else:
		_car_hit.rpc_id(1, id)


@rpc("any_peer", "call_remote", "reliable")
func _car_hit(id: int) -> void:
	for t in cars:
		if t["id"] == id:
			t["s"] = 0.0
			t["hold"] = 1.6


func ped_talk(id: int, text: String) -> void:
	_hold_ped(id)
	if game.net.online():
		_ped_talk.rpc(id, text)


func _hold_ped(id: int) -> void:
	for q in peds:
		if q["id"] == id:
			q["hold"] = 3.4


@rpc("any_peer", "call_remote", "reliable")
func _ped_talk(id: int, text: String) -> void:
	_hold_ped(id)
	for q in game.peds:
		if q["id"] == id:
			game.ped_bubble(q, text.substr(0, 90))


@rpc("authority", "call_remote", "unreliable_ordered", 4)
func _crowd(a: PackedFloat32Array, b: PackedFloat32Array) -> void:
	if a.size() % 6 != 0 or b.size() % 8 != 0 or a.size() > 300 or b.size() > 400:
		return
	var seen: Dictionary = {}
	for i in range(0, a.size(), 6):
		if is_finite(a[i]) and is_finite(a[i + 1]) and is_finite(a[i + 2]) and is_finite(a[i + 3]) and is_finite(a[i + 4]) and is_finite(a[i + 5]) and a[i] >= 0.0:
			seen[int(a[i])] = {"x": a[i + 1], "z": a[i + 2], "h": a[i + 3], "s": a[i + 4], "y": a[i + 5]}
	r_cars = seen
	age = 0.0
	seen = {}
	for i in range(0, b.size(), 8):
		if is_finite(b[i]) and is_finite(b[i + 1]) and is_finite(b[i + 2]) and is_finite(b[i + 4]) and b[i] >= 0.0:
			seen[int(b[i])] = {"x": b[i + 1], "z": b[i + 2], "oz": b[i + 3], "h": b[i + 4], "d": signf(b[i + 5]), "s": absf(b[i + 6]), "hold": b[i + 7]}
	r_peds = seen


func _send_crowd() -> void:
	for id in game.net.players:
		var p: Vector2 = game.map_pos(game.net.where(id))
		var a := PackedFloat32Array()
		var b := PackedFloat32Array()
		var l: Array = []
		for t in cars:
			var d: float = p.distance_to(Vector2(t["x"], t["z"]))
			if d < 340.0:
				l.append([d, t["id"], t])
		l.sort()
		for i in mini(26, l.size()):
			var t: Dictionary = l[i][2]
			a.append_array(PackedFloat32Array([t["id"], t["x"], t["z"], t["h"], t["s"], t["y"]]))
		for q in peds:
			if p.distance_to(Vector2(q["x"], q["z"])) < 190.0 and b.size() < 160:
				b.append_array(PackedFloat32Array([q["id"], q["x"], q["z"], 0.0, q["h"], 1.0, q["s"], q["hold"]]))
		_crowd.rpc_id(id, a, b)


# ============ ناس المحلات والشغل ============

# مين يدير ناس هذا المحل: أصغر رقم من الي يمه
func boss_of(shop: String) -> int:
	if not game.net.online():
		return 0
	var best: int = multiplayer.get_unique_id()
	var k: int = game.city.place_no(shop)
	for id in game.net.players:
		if game.net.shop_of(id) == k:
			best = mini(best, id)
	return best


func i_rule(shop: String) -> bool:
	return not game.net.online() or boss_of(shop) == multiplayer.get_unique_id()


func _mine() -> Array:
	var out: Array = []
	if not game.shops.cur.is_empty() and not game.shops.mirror:
		for n in game.shops.cur["npcs"]:
			out.append(n)
	for n in game.jobs.people():
		out.append(n)
	return out


func _share(dt: float) -> void:
	if not game.net.online() or game.net.players.is_empty():
		sent = {}
		return
	send_t -= dt
	if send_t <= 0.0 and ruler():
		send_t = 0.1
		_send_crowd()
	cast_t -= dt
	if cast_t <= 0.0:
		cast_t = 0.4
		var l: Array = _mine()
		var key: String = ""
		for n in l:
			key += "%d," % int(n["uid"])
		var k: int = 0
		if not game.shops.cur.is_empty() and not game.shops.mirror:
			k = game.city.place_no(game.shops.cur["p"]["id"])
		key += "|%d|%s" % [k, str(game.net.players.keys())]
		if sent.get("key", "") != key:
			sent["key"] = key
			var d: Array = []
			for n in l:
				d.append([int(n["uid"]), n["look"], n["n"], n["x"], n["z"], n["h"], n.get("role", ""), 1 if n.has("sit") else 0])
			_cast.rpc(k, d)
	play_t -= dt
	if play_t <= 0.0:
		play_t = 0.14
		var a := PackedFloat32Array()
		for n in _mine():
			var ps: String = n["act"] if n["act_t"] > 0.0 else n["pose"]
			a.append_array(PackedFloat32Array([n["uid"], n["x"], n["z"], n["g"].rotation.y, float(maxi(0, PLAY.find(ps))), 1.0 if n.get("moving", false) else 0.0, 1.0 if n.has("sit") else 0.0, 1.0 if n["g"].visible else 0.0]))
		if a.size() > 0:
			_play.rpc(a)


@rpc("any_peer", "call_remote", "reliable")
func _cast(shop: int, l: Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if l.size() > 60:
		return
	var had: Dictionary = guests.get(id, {"shop": 0, "l": {}})
	var now: Dictionary = {}
	for q in l:
		if not (q is Array) or q.size() != 8 or not (q[1] is Dictionary):
			continue
		var u: int = int(q[0])
		if had["l"].has(u):
			now[u] = had["l"][u]
			had["l"].erase(u)
			continue
		var n: Dictionary = game.shops.make_npc(People.clean(q[1]), str(q[2]).substr(0, 18), float(q[3]), float(q[4]), float(q[5]), "idle")
		n["uid"] = u
		n["from"] = id
		n["role"] = str(q[6]).substr(0, 10)
		n["tx"] = n["x"]
		n["tz"] = n["z"]
		n["th"] = n["h"]
		now[u] = n
	for u in had["l"]:
		if is_instance_valid(had["l"][u]["g"]):
			had["l"][u]["g"].queue_free()
	guests[id] = {"shop": shop, "l": now}
	if game.shops.mirror:
		game.shops.adopt()


@rpc("any_peer", "call_remote", "unreliable_ordered", 5)
func _play(a: PackedFloat32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not guests.has(id) or a.size() % 8 != 0:
		return
	var l: Dictionary = guests[id]["l"]
	for i in range(0, a.size(), 8):
		var u: int = int(a[i])
		if not l.has(u) or not is_finite(a[i + 1]) or not is_finite(a[i + 2]) or not is_finite(a[i + 3]):
			continue
		var n: Dictionary = l[u]
		n["tx"] = a[i + 1]
		n["tz"] = a[i + 2]
		n["th"] = a[i + 3]
		n["pose"] = PLAY[clampi(int(a[i + 4]), 0, PLAY.size() - 1)]
		n["go"] = a[i + 5] > 0.5
		if a[i + 6] > 0.5:
			n["sit"] = true
		else:
			n.erase("sit")
		n["seen"] = a[i + 7] > 0.5


# نحرك ضيوفنا: الناس الي يديرهم لاعب ثاني
func move_guests(dt: float) -> void:
	for id in guests.keys():
		if not game.net.players.has(id):
			_drop_guest(id)
			continue
		var l: Dictionary = guests[id]["l"]
		var me: Vector2 = game.pos2()
		for u in l:
			var n: Dictionary = l[u]
			var g: Node3D = n["g"]
			if not is_instance_valid(g):
				continue
			g.visible = n.get("seen", true) and me.distance_to(Vector2(n["tx"], n["tz"])) < 120.0
			var k: float = 1.0 - exp(-8.0 * dt)
			if Vector2(n["x"] - n["tx"], n["z"] - n["tz"]).length() > 6.0:
				k = 1.0
			n["x"] = lerpf(n["x"], n["tx"], k)
			n["z"] = lerpf(n["z"], n["tz"], k)
			n["h"] = lerp_angle(n["h"], n["th"], k)
			g.position = Vector3(n["x"], game.sit_y(n["x"], n["z"]) if n.has("sit") else game.foot_y(Vector2(n["x"], n["z"]), ""), n["z"])
			g.rotation.y = n["h"]
			g.state("walk" if n.get("go", false) else n["pose"])
			if n["say"] > 0.0:
				n["say"] -= dt
				if n["say"] <= 0.0:
					n["lbl"].visible = false


func _drop_guest(id: int) -> void:
	for u in guests[id]["l"]:
		var g: Variant = guests[id]["l"][u]["g"]
		if is_instance_valid(g):
			g.queue_free()
	guests.erase(id)


# كلام أي شخص يوصل للكل
func npc_said(n: Dictionary, t: String, act: String) -> void:
	if not game.net.online() or not n.has("uid"):
		return
	_npc_said.rpc(int(n.get("from", multiplayer.get_unique_id())), int(n["uid"]), t, PLAY.find(act))


@rpc("any_peer", "call_remote", "reliable")
func _npc_said(owner_id: int, u: int, t: String, act: int) -> void:
	var n: Dictionary = {}
	if owner_id == multiplayer.get_unique_id():
		for q in _mine():
			if int(q["uid"]) == u:
				n = q
	elif guests.has(owner_id):
		n = guests[owner_id]["l"].get(u, {})
	if not n.is_empty():
		game.shops.say(n, t.substr(0, 110), PLAY[act] if act >= 0 and act < PLAY.size() else "", true)
