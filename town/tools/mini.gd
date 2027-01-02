extends "res://test.gd"
func go() -> void:
	await process_frame
	g = load("res://game.gd").new()
	g.hold = true
	g.dry = true
	root.add_child(g)
	fast(true)
	while not g.ready_ok and Time.get_ticks_msec() < 420000:
		await process_frame
	print("READY ", Time.get_ticks_msec())
	g.S["money"] = 400000
	g.S["cars"] = [{"k": "sedan", "c": "c9ced2", "p": 1.0, "d": 0.9, "e": 1.0, "b": 1.0, "f": 0.8, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}]
	g.S["tale"] = -1; g.S["free"] = false; g.S["made"] = true; g.S["name"] = "علي"; g.S["lic"] = {"car": 1, "moto": 1, "big": 1}
	g.ui.title(); g.bot = {"stick": Vector2.ZERO}
	await wait(1.0)
	g.ui.account(""); await wait(0.2); press("guest"); await wait(1.2); press("go"); await wait(1.5); g.ui.close()
	print("MODE ", g.mode)
	var w: String = OS.get_environment("DO")
	for k in w.split(","):
		if k.begins_with("p_"):
			await part(k.substr(2))
		else:
			await call("m_" + k)
	print("SUM ok ", ok, " bad ", bad)
	quit()
func m_page() -> void:
	g.ui.gate.update_page(6, "أسلحة جديدة: الطلقة القريبة حادة وقوية، والبعيدة مكتومة وبيها صدى وتوصلك متأخرة، وصوت خاص للإصابة")
	g.ui.gate.update_bar(0.70, "24.8 من 33.7 ميگا")
	await wait(0.4); await shot("m_update")
	g.ui.gate.must_page(6, "أسلحة جديدة: الطلقة القريبة حادة وقوية، والبعيدة مكتومة وبيها صدى وتوصلك متأخرة، وصوت خاص للإصابة", func() -> void: pass)
	await wait(0.4); await shot("m_must")
	g.ui.gate.update_page(6, "قصير"); g.ui.gate.update_fail(func() -> void: pass)
	await wait(0.4); await shot("m_fail")
	g.ui.bar = null; g.ui.loading(0.4); await wait(0.3); await shot("m_load"); g.ui.bar = null
	g.ui.close(); g.mode = "walk"; g.pad.visible = true
func m_seats() -> void:
	await foot()
	for k in ["sedan", "sport", "pickup", "suv", "tipper", "scooter", "race"]:
		if not load("res://cars.gd").DATA.has(k):
			print("skip ", k); continue
		var q: Dictionary = {"k": k, "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
		g.S["cars"].append(q)
		var c0: Vector3 = g.home() + Vector3(0, 0.3, 0)
		var b: Node3D = g.spawn_car(q, c0, 0.0)
		await wait(0.6)
		g.put_me(b.global_transform * Vector3(1.8, 0.2, 0.2), 0.0); await wait(0.3)
		g._tap("ride")
		for i in 20:
			await wait(0.3)
			if g.mode == "drive": break
		g.ui.seats(); await wait(0.4)
		var bx: Control = null; var all: bool = true; var n: int = 0
		for z in g.ui.win.find_children("seat_*", "Button", true, false):
			bx = z.get_parent(); n += 1
			var r: Rect2 = Rect2(Vector2.ZERO, bx.size)
			if not r.encloses(Rect2(z.position, z.size)): all = false
			if absf(z.position.x + 28.0 - 210.0) > 100.0: all = false
		say("seats inside " + k, all and n > 0, n)
		await shot("m_seat_" + k)
		g.ui.close(); await foot(); await wait(0.5)
		b.global_position += Vector3(0, 0, 400); g.fleet.erase(b); b.queue_free()
func ends() -> Array:
	var o: Array = []
	for e in g.nav.edges:
		if e["k"] == "hill":
			var p: Array = Array(e["p"])
			if p[0].y > 5.0: p.reverse()
			o.append(p)
	return o
func m_road() -> void:
	await foot()
	g.world.hour = 11.0; g.world.set_hour(11.0, true)
	var zi: int = 0
	for p in ends():
		zi += 1
		for up in [true, false]:
			for off in [-3.2, 0.0, 3.2]:
				var l: Array = p.slice(0, 14)
				var d0: Vector3 = (l[1] - l[0]).normalized()
				var pre: Vector3 = l[0] - Vector3(d0.x, 0, d0.z).normalized() * 30.0; pre.y = 0.05
				var way: Array = [pre] + l
				var side: Array = []
				for i in way.size():
					var t: Vector3 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
					side.append(way[i] + Vector3(-t.z, 0, t.x) * off)
				if not up: side.reverse()
				for q in g.life.tr: q["n"].queue_free()
				g.life.tr.clear(); g.life.add_t = 999.0
				var c0: Vector3 = side[0]
				var dd: Vector3 = side[1] - side[0]
				var b: Node3D = g.fleet[0]
				g.world.stream(c0, true)
				if g.mode != "drive":
					b.global_transform = Transform3D(Basis(Vector3.UP, atan2(dd.x, dd.z)), c0 + Vector3(0, 0.3, 0)); b.reset_physics_interpolation()
					await wait(0.5)
					g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0); await wait(0.3); g._tap("ride")
					for i in 20:
						await wait(0.3)
						if g.mode == "drive": break
				car_to(c0, atan2(dd.x, dd.z)); g.car.v = 0.0
				await wait(0.5)
				var wi: int = 1; var tm: float = 0.0; var stuck: float = 0.0; var bump: float = 0.0; var vy0: float = 0.0
				root.disable_3d = true; RenderingServer.render_loop_enabled = false
				while tm < 30.0 and wi < side.size():
					var to: Vector3 = g.car.global_transform.affine_inverse() * side[wi]
					g.bot = {"stick": Vector2.ZERO, "gas": 1.0 if absf(g.car.v) < 9.0 else 0.0, "steer": clampf(-atan2(to.x, to.z) * 2.0, -1, 1)}
					await process_frame
					tm += 1.0 / 60.0
					if tm > 2.0 and absf(g.car.linear_velocity.length()) < 1.0: stuck += 1.0 / 60.0
					if tm > 1.0: bump = maxf(bump, absf(g.car.linear_velocity.y - vy0))
					vy0 = g.car.linear_velocity.y
					if Vector2(g.car.global_position.x - side[wi].x, g.car.global_position.z - side[wi].z).length() < 6.0: wi += 1
				g.bot = {"stick": Vector2.ZERO, "brake": 1.0}; await wait(1.0); g.bot = {"stick": Vector2.ZERO}
				say("road %d %s off %.1f" % [zi, "up" if up else "down", off], wi >= side.size() and stuck < 0.5, "t %.1f stuck %.1f bump %.2f dirt %d/%d" % [tm, stuck, bump, wi, side.size()])
	await foot()
	zi = 0
	for p in ends():
		zi += 1
		var d: Vector3 = (p[1] - p[0]).normalized()
		var cam := Camera3D.new(); g.add_child(cam); cam.far = 1500.0
		g.put_me(p[0] - d * 24.0 + Vector3(8, 0.5, 0), 0.0)
		await wait(1.0); g.pad.visible = false
		for k in [[-17.0, 3.2, 0.0], [-10.0, 9.0, 6.0]]:
			cam.global_position = Vector3(p[0].x, 0, p[0].z) + d * float(k[0]) + Vector3(-d.z, 0, d.x) * float(k[2]) + Vector3(0, k[1], 0); cam.look_at(p[1] + d * 3.0); cam.make_current()
			await wait(0.2); cam.make_current(); await shot("m_road%d_%d" % [zi, int(k[1])])
		cam.queue_free(); g.cam.make_current(); g.pad.visible = true
func m_night() -> void:
	await foot()
	for z in [[0.0, 0], [100.0, 0]]: pass
	var N: float = 0.0; var last: float = -1.0; var mono: bool = true
	for i in 8640:
		var h: float = g.hour_at(float(i)); if h < last: mono = false
		last = h; g.world.set_hour(h, false); N += 1.0 if g.world.night > 0.5 else 0.0
	say("night minutes real", N / 60.0 < 27.0 and N / 60.0 > 18.0, N / 60.0); say("hours go up", mono and last > 23.9, last)
	g.set_clock(-60.0); var a: float = absf(g.off_s); var back: bool = false
	for i in 200:
		await process_frame
		if absf(g.off_s) - a > 0.0085: back = true
		a = absf(g.off_s)
	say("clock never back", not back and g.off_s < 0.0, g.off_s)
	g.off_s = 0.0; g.off_to = 0.0
	g.put_me(g.home() + Vector3(0, 0.3, 0), 0.0)
	for h in [19.5, 0.7, 5.2, 12.0]:
		g.world.hour = h; g.world.set_hour(h, true); await wait(0.8); await shot("m_n%d" % int(h * 10))
func m_sea() -> void:
	await foot()
	g.world.hour = 11.0; g.world.set_hour(11.0, true)
	var cam := Camera3D.new(); g.add_child(cam); cam.far = 3000.0
	var pt: Array = g.world.J["pier"]
	for k in [[Vector3(pt[0], 6, pt[1] - 40), Vector3(pt[0], -2, pt[1] + 60), "pier"], [Vector3(195, 9, 60), Vector3(195, -2, 150), "river"], [Vector3(195, 60, -300), Vector3(195, 0, 300), "far"], [Vector3(pt[0] - 60, 3, pt[1] - 20), Vector3(pt[0] + 60, -2, pt[1] - 10), "beach"]]:
		g.put_me(Vector3(k[0].x, 0.4, k[0].z), 0.0); await wait(0.6); g.pad.visible = false
		cam.global_position = k[0]; cam.look_at(k[1]); cam.make_current(); await wait(0.2); cam.make_current(); await shot("m_sea_" + k[2])
	# ماكو ماي تحت المدينة: نخفي الأرض ونشوف
	cam.queue_free(); g.cam.make_current(); g.pad.visible = true
func m_sit() -> void:
	await foot()
	g.world.hour = 11.0; g.world.set_hour(11.0, true)
	g.put_me(g.home() + Vector3(0, 0.3, 0), 0.0); await wait(0.6)
	for kd in ["busstop", "wbench", "pbench"]:
		for q in g.world.J["ins"]:
			if q[0] == kd:
				var b := Basis(Vector3.UP, float(q[4])); var z: Array = g.SEATS[kd][0]
				var sp: Vector3 = Vector3(q[1], q[2], q[3]) + b * Vector3(z[0], 0, z[1])
				var f := Vector3(sin(float(q[4]) + float(z[3])), 0, cos(float(q[4]) + float(z[3])))
				g.world.stream(sp, true)
				g.put_me(sp + f * 0.8 + Vector3(0, 0.2, 0), 0.0); await wait(0.6)
				g._sit(); await wait(4.0)
				say("sits " + kd, g.me.act_on == "sit_m", g.me.act_on)
				var pv: Vector3 = g.me.global_transform * (g.me.sk.position + g.me.sk.get_bone_global_pose(0).origin)
				print("hip vs seat ", (pv - sp).snapped(Vector3.ONE * 0.01))
				g.pad.visible = false
				var cam := Camera3D.new(); g.add_child(cam); cam.fov = 40.0
				for v in 2:
					cam.global_position = sp + (f if v == 0 else f.rotated(Vector3.UP, 1.45)) * 2.8 + Vector3(0, 1.0, 0); cam.look_at(sp + Vector3(0, 0.45, 0)); cam.make_current(); await wait(0.1); cam.make_current(); await shot("m_sit_%s_%d" % [kd, v])
				cam.queue_free(); g.cam.make_current(); g.pad.visible = true
				g.bot = {"stick": Vector2(0, -1)}; await wait(4.5); g.bot = {"stick": Vector2.ZERO}
				say("stands up", g.me.act_on == "", g.me.act_on)
				break

func m_slow() -> void:
	await foot()
	var zi: int = 0
	var b: Node3D = g.fleet[0]
	g.world.stream(b.global_position, true); await wait(0.5)
	g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0); await wait(0.5); g._tap("ride")
	for i in 30:
		await wait(0.3)
		if g.mode == "drive": break
	print("IN ", g.mode)
	for p in ends():
		zi += 1
		var d: Vector3 = p[1] - p[0]; d.y = 0.0; d = d.normalized()
		var r := Vector3(-d.z, 0, d.x)
		for off in [-3.0, 3.0]:
			for an in [0.0, 0.9, -0.9, PI, PI + 0.9]:
				for q in g.life.tr: q["n"].queue_free()
				g.life.tr.clear(); g.life.add_t = 999.0
				var yw: float = atan2(d.x, d.z) + an
				var f := Vector3(sin(yw), 0, cos(yw))
				g.world.stream(p[0], true); await wait(0.1)
				var at: Vector3 = Vector3(p[0].x, 0, p[0].z) + r * off - f * 1.35
				at.y = g.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 6, 0), at - Vector3(0, 6, 0), 1)).get("position", at).y
				g.world.stream(at, true)
				g.S["cars"][0]["e"] = 0.4
				car_to(at, yw); g.car.v = 0.0; await wait(1.2)
				var a0: Vector3 = g.car.global_position
				g.bot = {"stick": Vector2.ZERO, "gas": 1.0}; await wait(1.6)
				var mv: float = a0.distance_to(g.car.global_position)
				var up: float = rad_to_deg(g.car.global_transform.basis.y.angle_to(Vector3.UP))
				g.bot = {"stick": Vector2.ZERO, "brake": 1.0}; await wait(0.8); g.bot = {"stick": Vector2.ZERO}
				say("slow %d off %.0f ang %.1f" % [zi, off, an], mv > 3.0, "moved %.1f tilt %.0f" % [mv, up])
	await foot()
func m_ak() -> void:
	g.S["guns"] = {}; g.S["sl"] = ["stone", "", "", "", ""]; g.S["akg"] = 0; g.S["lvl"] = 1
	g.world.hour = 10.0; g.world.set_hour(10.0, true)
	await foot()
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.put_me(o, g.parks.LOTS[1][3] + PI); g.cy = g.me.yaw; g.cp = -0.02
	await wait(1.5)
	say("gift", g.S["guns"].has("ak47") and int(g.S["guns"]["ak47"]["s"]) == 2 and "ak47" in g.S["sl"] and g.S["akg"] == 1, [g.S["guns"], g.S["sl"], g.S["ammo"]])
	await shot("ak_0")
	g.guns.take("ak47"); await wait(0.8)
	var cam := Camera3D.new(); g.add_child(cam); cam.fov = 26.0
	cam.global_position = g.me.global_transform * Vector3(-1.9, 1.5, 1.5); cam.look_at(g.me.global_transform * Vector3(0, 1.15, 0.2)); cam.make_current(); await wait(0.1); cam.make_current(); await shot("ak_gun")
	g.cam.make_current(); g.pad.held["hit"] = true; g.S["guns"]["ak47"]["n"] = 30; await wait(0.9); await shot("ak_hip"); g.pad.held.erase("hit"); await wait(0.3)
	g._tap("aim"); await wait(1.5)
	say("scope on", g.guns.sc and not g.me.visible and g.cam.fov < 14.0, [g.guns.sc, g.cam.fov])
	await shot("ak_scope")
	var n: int = int(g.S["guns"]["ak47"]["n"]); var p0: float = g.cp
	g.pad.held["hit"] = true; await wait(0.6); await shot("ak_fire"); g.pad.held.erase("hit")
	say("fires in scope", int(g.S["guns"]["ak47"]["n"]) < n, [n, g.S["guns"]["ak47"]["n"], g.cp - p0])
	g.guns.load_gun(); await wait(0.4); say("reload leaves scope", not g.guns.sc and g.me.visible, ""); await wait(3.0); say("back in scope", g.guns.sc, "")
	g._tap("aim"); await wait(0.6); say("scope off", not g.guns.sc and g.me.visible, ""); await shot("ak_off")
	g._tap("aim"); await wait(1.0); g.guns.take(""); await wait(0.3); say("put away", not g.guns.sc and g.me.visible, "")
	g.guns.shop(1); await wait(0.8); await shot("ak_shop"); g.ui.close()
	var S2: Dictionary = g.S.duplicate(true); g.take_state(S2); await wait(1.0)
	say("once only", int(g.S["akg"]) == 1 and int(g.S["ammo"]["ak47"]) == int(S2["ammo"]["ak47"]), g.S["ammo"])
