extends SceneTree
# لاعبين حقيقيين (لعبتين كاملات) يلعبون سوا: كل واحد يسجل نفسه وشنو يشوف من الثاني
# -- <اسم> <وقت البداية> <تعب النت 0..2>
var g: Node
var me_n: String
var t0: float
var bad: int = 0
var log_f: FileAccess
var q: Array = []
var last: float = -1.0
var off_net: bool = false


func T() -> float:
	return Time.get_unix_time_from_system() - t0


func _init() -> void:
	go()


func note(s: String) -> void:
	print("NOTE ", me_n, " ", snappedf(T(), 0.1), " ", s)


func at(t: float) -> void:
	while T() < t:
		await tick()


func pal() -> String:
	return g.net.others.keys()[0] if not g.net.others.is_empty() else ""


func tick() -> void:
	await process_frame
	var t: float = T()
	if bad > 0:
		for z in q.duplicate():
			if z[0] <= t:
				q.erase(z)
				g.net._hear(z[1], z[2])
	if t - last < 0.05:
		return
	last = t
	var o: Dictionary = g.net.others.get(pal(), {})
	var d: Dictionary = {"t": t, "mode": g.mode, "s": g.net._state(), "hp": g.S["hp"], "gun": g.held_k if g.guns.on() else "", "aim": g.me.gun_aim, "fps": Engine.get_frames_per_second()}
	if not o.is_empty() and o["man"] != null:
		var h: Node3D = o["man"]
		d["o"] = {"n": o["n"], "m": o["m"], "p": [o["at"].x, o["at"].y, o["at"].z], "vis": h.visible, "act": h.act_on, "gun": h.gun_k, "aim": h.gun_aim, "ttl": o.get("ttl", ""), "car": o["car"] != null and o["car"].visible, "td": float(o.get("td", 0.0)) - float(o["off"]), "g": o["q"][-1]["g"] if not o["q"].is_empty() else 0, "gk": o.get("gk", "-"), "qn": o["q"].size(), "far": [o["at"].distance_to(g.here()), o["no"], g.tale.film_on(), g.here().x, g.here().y], "hold": h.gun_n != null, "yaw": h.yaw, "wh": h.wait_hand}
		d["gap"] = Vector2(h.global_position.x - g.me.global_position.x, h.global_position.z - g.me.global_position.z).length() if h.visible and o["m"] in [0, 5] and g.mode in ["walk", "pass"] else 9.0
	log_f.store_line(JSON.stringify(d))


func go() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	me_n = a[0]
	t0 = float(a[1])
	bad = int(a[2])
	log_f = FileAccess.open("/tmp/duo_%s.jsonl" % me_n, FileAccess.WRITE)
	g = load("res://game.gd").new()
	g.dry = true
	root.add_child(g)
	while not g.ready_ok:
		await process_frame
	var A: bool = me_n == "a"
	g.S["made"] = true
	g.S["tale"] = -1
	g.S["name"] = "علي" if A else "سيف"
	g.S["lvl"] = 20
	g.S["lic"] = {"car": 1}
	g.S["title"] = "الوفي" if A else ""
	g.S["guns"] = {}
	g.S["hp"] = 100.0
	var L: RefCounted = g.net.lan
	L.bind_ip = "127.0.0.2" if A else "127.0.0.3"
	if bad == 9:
		# السيرفر الحقيقي، بغرفة فحص وحدها
		bad = 0
		L.open_t = 1.0e9
		g.net.room_n = "duotest"
	if bad > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		L.hear = func(ev: String, d: Dictionary) -> void:
			if ev == "up" or off_net or not ev in L.SURE and rng.randf() < [0.0, 0.08, 0.2][bad]:
				return
			q.append([T() + rng.randf_range(0.05, [0.0, 0.25, 0.5][bad]), ev, d])
	g.net.on = true
	g.ui.play()
	g.ui.close()
	g.life.add_t = 9999.0
	note("ready %s" % g.mode)
	(func() -> void:
		while true:
			if L.udp != null and not off_net:
				L._put("127.0.0.3" if A else "127.0.0.2", L._hi())
			await create_timer(0.5).timeout).call()
	var c0: Vector3 = g.nav.curb(g.home())[0]
	var best: PackedVector3Array = []
	for e in g.nav.edges:
		if e["k"] != "hill" and (best.is_empty() or e["p"][0].distance_to(e["p"][-1]) > best[0].distance_to(best[-1])) and absf(e["p"][0].distance_to(e["p"][-1]) - 0.0) < 260.0:
			best = e["p"]
	var dv: Vector3 = (best[-1] - best[0]).normalized()
	var la: Vector3 = best[0] + dv * 18.0 + dv.cross(Vector3.UP) * 2.2
	var yw: float = atan2(dv.x, dv.z)
	var pk: Vector3 = Vector3(-49.1, 0.3, 86.2) + Vector3(12.0, 0, 0)
	await at(0.0)
	# 1: مشي وركض
	g.put_me(pk + Vector3(0 if A else 3, 0, 0), 0.0)
	await at(2.0)
	g.bot = {}
	while T() < 9.0:
		var k: float = T() * 0.8 + (0.0 if A else PI)
		g.cy = 0.0
		g.pad.stick = Vector2(cos(k), sin(k)) * (1.0 if T() > 5.5 else 0.6)
		await tick()
	g.pad.stick = Vector2.ZERO
	# 2: نفس المكان بالضبط: لازم ينزاحون
	await at(10.0)
	g.put_me(pk, 0.0)
	await at(12.5)
	# 3: سلام
	if A:
		g.me.offer()
	else:
		await at(14.5)
		note("hand %s" % (g.net.others[pal()]["man"].wait_hand if pal() != "" else null))
		g.net.greet(pal())
	await at(20.0)
	g.me.act_stop()
	# 4: رقص
	if A:
		g.me.act("dn_hip" if g.me.moves.has("dn_hip") else g.me.moves.keys().filter(func(z: String) -> bool: return z.begins_with("dn_"))[0])
	else:
		await at(21.5)
		note("before %s %s" % [g.me.mode, g.net.others[pal()]["man"].act_on])
		g.net.join_dance(pal())
		note("just %s" % g.me.act_on)
		await at(22.0)
		note("dance %s | %s %s %s" % [g.me.act_on, g.me.mode, g.net.others[pal()]["man"].act_on, g.mode])
	await at(27.5)
	note("quest dance %s shake %s" % [g.S["q"].get("p", {}), g.S["q"]])
	g.me.act_stop()
	# 5: سيارة وراكب
	if A:
		var cb: Array = g.free_curb(c0)
		g.S["cars"] = [{"k": "sedan", "c": "a51d2a", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}]
		g.S["cur"] = 0
		var car: Node3D = g.spawn_car(g.S["cars"][0], la + Vector3(0, 0.15, 0), yw)
		g.world.stream(la, true)
		g.life.clear(la, 200.0)
		g.car = car
		g._drive_on()
		car.on = true
	else:
		var cb: Array = g.nav.curb(c0)
		await at(30.0)
		var o: Dictionary = g.net.others.get(pal(), {})
		g.put_me(o["at"] + Vector3(2.4, 0.3, 0), 0.0)
		await at(31.0)
		g.ride.hop_in(pal())
		note("pass %s %s" % [g.mode, g.ride.pas_s])
	await at(32.0)
	if A:
		while T() < 44.0:
			g.bot = {"gas": 0.8, "steer": 0.0}
			var p: Vector3 = g.car.global_position - la
			var tg: Vector3 = la + dv * (p.dot(dv) + 12.0) - g.car.global_position
			g.bot["steer"] = clampf(-angle_difference(g.car.global_rotation.y, atan2(tg.x, tg.z)) * 2.0, -1.0, 1.0)
			g.bot["gas"] = 0.8 if g.car.v < 14.0 else 0.0
			await tick()
		while absf(g.car.v) > 0.4 and T() < 48.0:
			g.bot = {"hand": 1.0, "gas": -1.0 if g.car.v > 1.0 else 0.0}
			await tick()
		g.bot = {}
	await at(48.5)
	if not A:
		g.ride.hop_out()
		note("out %s" % g.mode)
	else:
		g.bot = {}
		await at(49.0)
		g._tap("exit")
		await at(50.8)
		note("a out %s v %s" % [g.mode, g.car.v if g.car != null else 0])
	await at(52.6)
	# 6: سلاح: صراع بمكان مفتوح
	var w: Vector3 = Vector3(-49.1, 0.3, 86.2)
	g.guns.calm_t = 0.0
	g.put_me(w + Vector3(11.0 if A else 18.0, 0, 9.0), PI / 2.0 if A else -PI / 2.0)
	g.guns.give("ak47", 90)
	g.guns.take("ak47")
	await at(53.6)
	g.cy = g.me.yaw
	g.cp = -0.05
	g.guns.aim_on = true
	await at(55.6)
	note("safe %s hp %s" % [g.guns.safe(), g.S["hp"]])
	if A:
		var o: Dictionary = g.net.others.get(pal(), {})
		for i in 60:
			if T() > 60.0:
				break
			var d: Vector3 = o["at"] + Vector3(0, 1.1, 0) - g.cam.global_position
			g.cy = atan2(d.x, d.z)
			g.cp = asin(clampf(d.normalized().y, -0.9, 0.9))
			g.pad.held["hit"] = true
			for z in 6:
				await tick()
		g.pad.held.erase("hit")
	await at(61.0)
	note("after hp %s mode %s down %s" % [g.S["hp"], g.mode, g.guns.down])
	await at(67.0)
	g.guns.aim_on = false
	note("clinic hp %s mode %s" % [g.S["hp"], g.mode])
	# 7: بلم
	if A:
		g.guns.take("")
		g.put_me(g.boats[0].global_position + Vector3(1.5, 0.5, 0), 0.0)
		await at(68.0)
		g._tap("ride")
		await at(69.0)
		g.bot = {"gas": 1.0}
		g.boat_h = 0.4
	else:
		g.guns.take("")
		g.put_me(g.boats[0].global_position + Vector3(0, 0.5, -14.0), 0.0)
	await at(75.0)
	note("boat %s" % g.mode)
	g.bot = {}
	# 8: النت يقطع 4 ثواني ويرجع
	if A:
		off_net = true
		if L.udp != null:
			L.peers.clear()
			var u = L.udp
			L.udp = null
			L.open_t = 4.0
			u.close()
		else:
			g.net.ws.close()
		await at(79.0)
		off_net = false
	await at(84.0)
	note("back others %d" % g.net.others.size())
	# 9: يطلع من اللعبة
	if A:
		g.S["set"]["net"] = false
		await at(86.5)
	else:
		await at(87.0)
		note("gone others %d" % g.net.others.size())
	log_f.flush()
	quit()
