extends "res://duo.gd"
# لاعبين بنفس الشارع: نفس السيارات ونفس الناس بنفس الأماكن؟

var rec: Array = []


func snap(ev: String = "") -> void:
	var d: Dictionary = {"t": T(), "clk": g.now_s(), "me": [g.here().x, g.here().z], "c": {}, "f": {}, "r": [], "ev": ev, "wx": g.weather, "h": g.world.hour, "sent": g.net.sent}
	for q in g.life.tr:
		var p: Vector3 = q["n"].global_position
		d["c"][str(int(q["id"]))] = [p.x, p.y, p.z, str(q.get("rem", "")) == "", q["kid"], float(q["loose"]) > 0.0 or q.get("lo", false), q["v"]]
	for q in g.life.folk:
		var p: Vector3 = q["n"].global_position
		d["f"][str(int(q["id"]))] = [p.x, p.y, p.z, str(q.get("rem", "")) == "", q["lk"], q["n"].mode]
	for r in g.zoo.rabs:
		d["r"].append([r["p"].x, r["p"].z])
	log_f.store_line(JSON.stringify(d))


func hold_to(t: float) -> void:
	var l: float = 0.0
	while T() < t:
		await process_frame
		if bad > 0:
			for z in q.duplicate():
				if z[0] <= T():
					q.erase(z)
					g.net._hear(z[1], z[2])
		if T() - l > 0.2:
			l = T()
			snap()


func go() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	me_n = a[0]
	t0 = float(a[1])
	bad = int(a[2])
	log_f = FileAccess.open("/tmp/npc_%s.jsonl" % me_n, FileAccess.WRITE)
	g = load("res://game.gd").new()
	g.dry = true
	root.add_child(g)
	while not g.ready_ok:
		await process_frame
	var A: bool = me_n == "a"
	g.S["made"] = true
	g.S["tale"] = -1
	g.S["name"] = me_n
	g.S["lvl"] = 3
	g.S["lic"] = {"car": 1}
	var L: RefCounted = g.net.lan
	L.bind_ip = "127.0.0.2" if A else "127.0.0.3"
	if bad == 9:
		bad = 0
		L.open_t = 1.0e9
		g.net.room_n = "duotest"
	if bad > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		L.hear = func(ev: String, d: Dictionary) -> void:
			if ev == "up" or not ev in L.SURE and rng.randf() < [0.0, 0.08, 0.2][bad]:
				return
			q.append([T() + rng.randf_range(0.05, [0.0, 0.25, 0.5][bad]), ev, d])
	g.net.on = true
	g.ui.play()
	g.ui.close()
	(func() -> void:
		while true:
			if L.udp != null:
				L._put("127.0.0.3" if A else "127.0.0.2", L._hi())
			await create_timer(0.5).timeout).call()
	var h: Vector3 = g.nav.curb(g.home())[0]
	g.put_me(h + Vector3(0, 0.3, 0 if A else 4), 0.0)
	await hold_to(25.0)
	snap("together")
	# ب يروح يم الأرانب ويرجع، أ يضل
	var pk: Vector3 = g.zoo.PARK + Vector3(8 if A else -8, 0.3, 0)
	g.put_me(pk, 0.0)
	await hold_to(45.0)
	# ب يدعم سيارة زحمة بسيارته
	if not A:
		var best: Dictionary = {}
		for z in g.life.tr:
			if z.has("rem") and float(z["v"]) > 4.0 and z["n"].global_position.distance_to(pk) < 150.0:
				best = z
		if not best.is_empty():
			var n: Node3D = best["n"]
			g.S["cars"] = [{"k": "sedan", "c": "a51d2a", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}]
			g.S["cur"] = 0
			var f: Vector3 = n.global_basis.z
			var c: Node3D = g.spawn_car(g.S["cars"][0], n.global_position + f * 13.0 + Vector3(0, 0.15, 0), atan2(-f.x, -f.z))
			g.car = c
			g._drive_on()
			c.on = true
			c.linear_velocity = -f * 13.0
			note("ram %d" % int(best["id"]))
	await hold_to(58.0)
	# أ يطلع: ب ياخذ الباقين
	if A:
		note("leaving with %d" % g.life.tr.size())
		g.S["set"]["net"] = false
		await hold_to(61.0)
	else:
		await hold_to(70.0)
		note("mine %d of %d" % [g.life.tr.filter(func(z: Dictionary) -> bool: return not z.has("rem")).size(), g.life.tr.size()])
	log_f.flush()
	quit()
