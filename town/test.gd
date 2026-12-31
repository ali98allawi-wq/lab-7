extends SceneTree
# فحص اللعبة كاملة: يلعب وحده وياخذ صور

var g: Node = null
var ok: int = 0
var bad: int = 0


func _initialize() -> void:
	if FileAccess.file_exists("res://only.txt"):
		quit()
		return
	go()


func say(n: String, c: bool, more: Variant = "") -> void:
	if c:
		ok += 1
	else:
		bad += 1
	print("PASS " if c else "FAIL ", n, " ", more)


func wait(s: float) -> void:
	# بدون رسم وإحنا ننتظر: الفحص يصير أسرع هواي
	root.disable_3d = true
	# يحتاج --fixed-fps
	RenderingServer.render_loop_enabled = false
	var t0: int = Time.get_ticks_msec()
	for i in maxi(1, int(s * 60.0)):
		await process_frame
	root.disable_3d = quick
	RenderingServer.render_loop_enabled = not quick
	print("WAIT %.1f s: %d ms/frame  " % [s, (Time.get_ticks_msec() - t0) / maxi(1, int(s * 60.0))], g.pf)
	g.pf.clear()


var quick: bool = false


func fast(k: bool) -> void:
	quick = k
	root.disable_3d = k
	RenderingServer.render_loop_enabled = not k


func shot(n: String) -> void:
	root.disable_3d = false
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg("res://shots/%s.jpg" % n, 0.85)
	print("DRAW ", n, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if quick:
		fast(true)


func press(n: String) -> bool:
	var b: Node = g.ui.win.find_child(n, true, false) if g.ui.win != null else null
	if b is Button and not b.disabled:
		b.pressed.emit()
		return true
	return false


func spot_i(k: String) -> int:
	for i in g.world.J["spot"].size():
		if g.world.J["spot"][i]["k"] == k:
			return i
	return -1


# يوگف اللاعب بدائرة المحل
func at_spot(k: String) -> Dictionary:
	var i: int = spot_i(k)
	var s: Dictionary = g.world.J["spot"][i]
	g.spot_skip = -1
	g.spot_in = -1
	g.put_me(Vector3(s["p"][0], 0.25, s["p"][1]), float(s["yaw"]) + PI)
	await wait(0.6)
	return s


func car_to(at: Vector3, yw: float) -> void:
	g.world.stream(at, true)
	g.car.linear_velocity = Vector3.ZERO
	g.car.angular_velocity = Vector3.ZERO
	g.car.global_transform = Transform3D(Basis(Vector3.UP, yw), at + Vector3(0, 0.25, 0))
	g.car.reset_physics_interpolation()
	g.piv = at


# لمسة حقيقية على الشاشة
func touch(p: Vector2, on: bool, i: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * p
	e.index = i
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func drag(a: Vector2, b: Vector2, i: int = 0) -> void:
	for k in 8:
		var e := InputEventScreenDrag.new()
		e.position = root.get_final_transform() * a.lerp(b, (k + 1) / 8.0)
		e.relative = (b - a) / 8.0
		e.index = i
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame


func finger(p: Vector2) -> void:
	touch(p, true)
	await process_frame
	await process_frame
	touch(p, false)
	await process_frame
	await process_frame


func mid(n: String) -> Vector2:
	var b: Control = g.ui.win.find_child(n, true, false)
	return b.get_global_rect().get_center()


func hands() -> void:
	g.bot = {}
	g.put_me(g.home(), 0.0)
	await wait(0.5)
	var p0: Vector3 = g.me.global_position
	print("HANDS ", g.mode, " ", g.pad.driving, " ", g.car.v if g.car != null else 0.0, " ", g.want_out)
	var b: Vector2 = g.pad.base()
	touch(b, true, 0)
	await drag(b, b + Vector2(0, -90), 0)
	await wait(1.0)
	print("HANDS2 ", g.pad.stick, " ", g.pad.fingers, " ", g.me.mode, " ", g.me.act_on, " ", g.me.vel, " ", g.cy, " ", g.me.lock, " ", g.me.global_position, " vis ", g.pad.visible, " ", g.ui.kind, " busy ", g.ui.busy(), " swim ", g.swim_on)
	say("touch stick", g.me.global_position.distance_to(p0) > 1.5, g.me.global_position.distance_to(p0))
	var c0: float = g.cy
	touch(Vector2(800, 300), true, 1)
	await drag(Vector2(800, 300), Vector2(950, 300), 1)
	say("touch look", absf(angle_difference(g.cy, c0)) > 0.3, g.cy - c0)
	touch(Vector2(950, 300), false, 1)
	touch(b, false, 0)
	await wait(0.3)
	await finger(g.pad.spots()["menu"][0])
	say("touch menu", g.ui.kind == "menu", g.ui.kind)
	await finger(mid("map"))
	say("touch tile", g.ui.kind == "map", g.ui.kind)
	await process_frame
	var z0: float = g.ui.mz
	var m: Vector2 = g.ui.mv.get_global_rect().get_center()
	touch(m + Vector2(-60, 0), true, 0)
	touch(m + Vector2(60, 0), true, 1)
	await drag(m + Vector2(60, 0), m + Vector2(170, 0), 1)
	say("pinch", g.ui.mz > z0 * 1.2, g.ui.mz / z0)
	touch(m + Vector2(-60, 0), false, 0)
	touch(m + Vector2(170, 0), false, 1)
	var o0: Vector2 = g.ui.mo
	touch(m, true, 0)
	await drag(m, m + Vector2(-100, -40), 0)
	touch(m + Vector2(-100, -40), false, 0)
	say("map drag", g.ui.mo.distance_to(o0) > 40.0, g.ui.mo - o0)
	g.nav.stop()
	await finger(m)
	say("map tap", not g.nav.goal.is_empty())
	await finger(mid("close"))
	say("touch close", g.ui.win == null)
	g.nav.stop()
	g.ui.settings("ctl")
	await process_frame
	await finger(mid("snd"))
	await shot("70_sound")
	g.ui.close()
	g.bot = {"stick": Vector2.ZERO}


func night() -> void:
	g.world.hour = 22.0
	var c: Node3D = g.fleet[0]
	g.put_me(c.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.5)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	var s: Array = g.nav.snap(g.home())
	var e: Dictionary = g.nav.edges[s[0]]
	var d: Vector3 = (e["p"][3] - e["p"][2]).normalized()
	car_to(e["p"][2] + d.cross(Vector3.UP) * 2.0, atan2(d.x, d.z))
	g.bot = {"gas": 0.4}
	await wait(1.2)
	print("BEAM ", g.beams[0].visible, " ", g.beams[0].global_transform, " car ", g.car.global_position, " lamp ", g.car.lamp)
	await shot("61_night_a")
	g.bot = {"gas": 0.0, "brake": 1.0}
	g.cy += 2.6
	await wait(0.3)
	await shot("61_night_b")
	await wait(1.0)
	g.leave()
	await wait(4.0)
	g.world.hour = 9.0


func go() -> void:
	await process_frame
	var t0: int = Time.get_ticks_msec()
	g = load("res://game.gd").new()
	g.hold = true
	g.dry = true
	root.add_child(g)
	while not g.ready_ok and Time.get_ticks_msec() < 420000:
		await process_frame
	print("NEWS ", await g.live.look(), " ", g.live.next)
	g.dry = true
	print("REPORT ", await g.acc._req("/rest/v1/rpc/city_report", {"code": "ci", "dev": "ci", "d": g.rec.pack(true)}))
	print("LOAD ms ", Time.get_ticks_msec() - t0)
	g.S["money"] = 400000
	g.S["cars"] = [{"k": "sedan", "c": "c9ced2", "p": 1.0, "d": 0.9, "e": 1.0, "b": 1.0, "f": 0.8, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}]
	g.S["tale"] = -1
	g.S["free"] = false
	g.S["made"] = true
	g.S["name"] = "علي"
	g.ui.title()
	await wait(1.6)
	await shot("01_title")
	press("set")
	await wait(0.2)
	await shot("02_settings")
	say("tabs", press("ctl"))
	await shot("02_settings_ctl")
	press("me")
	await wait(0.2)
	await shot("02_settings_me")
	press("more")
	await shot("02_settings_about")
	g.ui.title()
	g.ui.account("")
	await wait(0.2)
	await shot("03_account")
	g.bot = {"stick": Vector2.ZERO}
	say("guest", press("guest"))
	await wait(1.6)
	say("lobby", g.ui.kind == "lobby", g.ui.kind)
	await wait(1.0)
	await shot("03_lobby")
	press("go")
	await wait(1.8)
	say("play", g.mode == "walk", g.mode)
	await shot("04_welcome")
	g.ui.close()
	# الفلوس: الرصيد كامل والسعر مختصر
	var D = g.Data
	say("money text", D.full(5504) == "5\u00a0504\u00a0000" and D.full(0) == "0" and D.cash(250) == "250K" and D.cash(1800) == "1.8M" and D.cash(20000) == "20M" and D.cash(1000) == "1M" and D.cash(1234) == "1.234M", [D.full(5504), D.full(0), D.cash(250), D.cash(1800), D.cash(20000), D.cash(1000), D.cash(1234)])
	var home: Vector3 = g.me.global_position
	# ألعاب المتنزه: ولا كرسي ولا عمود ولا شجرة جواها
	for q in g.world.J["ins"]:
		if String(q[0]).begins_with("play_"):
			var c := Vector2(q[1], q[3])
			var near: float = 99.0
			for w in g.world.J["ins"]:
				if w[0] == "wbench":
					near = minf(near, c.distance_to(Vector2(w[1], w[3])))
			for w in g.world.J["lamps"]:
				near = minf(near, c.distance_to(Vector2(w[0], w[1])))
			for w in g.world.J["trees"]:
				near = minf(near, c.distance_to(Vector2(w[1], w[2])))
			say("play clear " + q[0], near > 9.0, near)
			var side: float = 1.0 if q[0] == "play_a" else -1.0
			g.put_me(Vector3(c.x - 17.0 * side, 0.3, c.y + 2.0), 0.0)
			g.cy = PI / 2.0 * side
			await wait(1.5)
			await shot("04_" + q[0])
	g.put_me(home, 0.0)
	if FileAccess.get_file_as_string("res://want.txt").contains("p:"):
		await parts()
		quit()
		return
	if FileAccess.file_exists("res://prof.txt"):
		await night()
		await hands()
		for q in g.world.J["ins"]:
			if q[0] == "yacht":
				var yt := Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3]))
				g.world.stream(yt.origin, true)
				await stairs(yt, q[4])
				await ladder(yt)
				break
		await crash()
		for z in 2:
			await online()
		quit()
		return
	await wait(2.0)
	await shot("05_start")
	say("on ground", absf(g.me.global_position.y - 0.15) < 0.2, g.me.global_position)
	say("car near", g.fleet.size() == 1 and g.fleet[0].global_position.distance_to(g.me.global_position) < 45.0, g.fleet[0].global_position)
	# مشي وهرولة وركض
	var p0: Vector3 = g.me.global_position
	g.bot = {"stick": Vector2(0, -0.7)}
	await wait(2.0)
	say("walks", g.me.global_position.distance_to(p0) > 2.0, g.me.global_position.distance_to(p0))
	await shot("06_jog")
	g.bot = {"stick": Vector2.ZERO}
	await wait(6.0)
	print("INFO traffic ", g.life.tr.size(), " folk ", g.life.folk.size())
	if FileAccess.file_exists("res://prof.txt"):
		quit()
		return
	say("traffic", g.life.tr.size() >= 4 and g.life.folk.size() >= 3)
	await shot("07_people")
	if g.life.folk.size() > 0:
		var q: Dictionary = g.life.folk[0]
		g.put_me(q["n"].global_position + Vector3(1.4, 0.1, 0.6), 0.0)
		g.cy = 0.6
		await wait(0.7)
		await shot("08_near_ped")
		var sk2: bool = g.life.shake()
		for f2 in g.life.folk:
			if sk2 or not is_instance_valid(f2["n"]):
				break
			g.put_me(f2["n"].global_position + Vector3(1.0, 0.1, 0.4), 0.0)
			await wait(0.15)
			sk2 = g.life.shake()
		say("shake", sk2)
		await wait(1.6)
		await shot("08_shake")
		g.me.act_stop()
	for k in ["dn_hip", "dn_samba", "dn_belly", "sit_m", "drink_m"]:
		g.me.act(k)
		g.cy = g.me.yaw + PI * 0.85
		await wait(1.6)
		await shot("09_%s" % k)
		g.me.act_stop()
		await wait(0.3)
	# السيارة
	var c: Node3D = g.fleet[0]
	g.put_me(c.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.5)
	await shot("10_by_car")
	g._tap("ride")
	for i in 16:
		await wait(0.3)
		if g.mode == "drive":
			break
	say("drive", g.mode == "drive", g.mode)
	# سياقة وحدها على خط الشارع
	var r: Array = g.free_curb(g.car.global_position, g.car)
	car_to(r[0], r[1])
	await wait(0.6)
	var a: Vector3 = g.car.global_position
	g.bot = {"gas": 0.6}
	await wait(3.0)
	await shot("11_drive")
	say("moves", g.car.global_position.distance_to(a) > 14.0, g.car.global_position.distance_to(a))
	g.bot = {"brake": 1.0}
	await wait(2.5)
	g.bot = {"gas": 0.0}
	# قائمة مفتوحة وهو بالسيارة: ما ترجع ولا تمشي
	# بدون زحمة، حتى ما تدفعه سيارة ويغشنا القياس
	for q9 in g.life.tr:
		q9["n"].queue_free()
	g.life.tr.clear()
	g.life.add_t = 60.0
	car_to(r[0], r[1])
	await wait(1.5)
	for k in ["map", "menu", "bag", "task"]:
		var b0: Vector3 = g.car.global_position
		g._tap(k)
		await wait(2.5)
		say("car stays " + k, g.ui.busy() and g.car.global_position.distance_to(b0) < 0.03, g.car.global_position.distance_to(b0))
		g.ui.close()
		await wait(0.4)
	g.bot = {"gas": 0.8}
	await wait(2.0)
	g._tap("map")
	g.bot = {"gas": 0.0}
	var back: float = 0.0
	for i in 25:
		await wait(0.2)
		back = minf(back, g.car.v)
	say("rolling car stops in map", absf(g.car.v) < 0.3 and back > -0.5, [g.car.v, back])
	g.ui.close()
	g.bot = {"brake": 1.0}
	await wait(2.0)
	say("brake still reverses", g.car.v < -1.5, g.car.v)
	g.bot = {"gas": 0.0}
	g._tap("map")
	await wait(3.0)
	say("backing car stops in map", absf(g.car.v) < 0.3, g.car.v)
	g.ui.close()
	await wait(0.3)
	car_to(r[0], r[1])
	await wait(0.6)
	g.life.add_t = 0.0
	# عمود ينكسر
	var pl: Dictionary = {}
	for k in g.world.poles:
		for p in g.world.poles[k]:
			if p["k"] == "#a" and p["at"].origin.distance_to(g.car.global_position) < 160.0:
				pl = p
	if not pl.is_empty():
		var o: Vector3 = pl["at"].origin
		var rr: Array = g.nav.snap(o)
		var e: Dictionary = g.nav.edges[rr[0]]
		var d: Vector3 = ((o - rr[3]) * Vector3(1, 0, 1)).normalized()
		car_to(o - d * 8.0, atan2(d.x, d.z))
		await wait(0.3)
		g.car.linear_velocity = d * 14.0
		g.bot = {"gas": 1.0}
		for i in 14:
			await wait(0.12)
			if pl["free"] > 0.0:
				break
		say("pole falls", pl["free"] > 0.0, g.car.v)
		await wait(0.4)
		await shot("12_pole")
	g.bot = {"brake": 1.0}
	await wait(2.0)
	# محلات السيارة
	for k in ["gas", "fix", "wash", "tune"]:
		var s: Dictionary = g.world.J["spot"][spot_i(k)]
		g.spot_skip = -1
		g.spot_in = -1
		car_to(Vector3(s["p"][0], 0.2, s["p"][1]), float(s["yaw"]))
		g.card()["e"] = 0.5
		g.card()["d"] = 0.3
		g.card()["f"] = 0.3
		g.bot = {"gas": 0.0}
		await wait(1.0)
		say("spot " + k, g.ui.kind == k, g.ui.kind)
		await shot("20_%s" % k)
		if k == "tune":
			var v0: float = g.car.vmax
			g.ui.pg.t_m["h"] = 2
			g.ui.pg.t_m["r"] = 2
			g.ui.pg.t_c = "a5121c"
			g.ui.pg.re_tune()
			await wait(0.8)
			await shot("20_tune2")
			say("inner tab", press("inner") and press("o2"))
			await wait(0.4)
			await shot("20_tune3")
			say("tune cart", press("cart"))
			await wait(0.3)
			await shot("20_tune4")
			say("tune do", press("do"))
			await wait(0.5)
			say("in new car", g.mode == "drive" and g.car != null and str(g.card()["c"]) == "a5121c")
			say("engine faster", g.car.vmax > v0 * 1.05 and g.world.sun.visible, [v0, g.car.vmax])
			await wait(1.0)
			await shot("20_tuned")
		elif k in ["fix", "wash"]:
			say(k + " do", press(k))
		g.ui.close()
	g.bot = {"brake": 1.0}
	await wait(1.0)
	g.bot = {"stick": Vector2.ZERO}
	g.leave()
	for i in 20:
		await wait(0.3)
		if g.mode == "walk":
			break
	say("out", g.mode == "walk", g.mode)
	for k in ["market", "food", "pharm", "clinic", "clothes", "hotel", "cars", "jobs"]:
		await at_spot(k)
		await wait(0.5)
		var want: String = {"market": "goods", "food": "goods", "pharm": "goods", "clothes": "wear", "jobs": "work"}.get(k, k)
		say("spot " + k, g.ui.kind == want, g.ui.kind)
		await shot("30_%s" % k)
		if k == "market":
			say("buy water", press("water") and press("buy"))
			say("buy tools", press("tools") and press("buy") and int(g.S["bag"].get("tools", 0)) == 1)
			await shot("30_market2")
		if k == "clothes":
			await cloth()
		if k == "cars":
			for i in 7:
				press("next")
				await wait(0.25)
			await shot("30_cars2")
			var n: int = g.S["cars"].size()
			say("buy car", press("buy") and g.S["cars"].size() == n + 1)
			await wait(1.0)
			await shot("30_cars3")
		if k == "hotel":
			for n in [101, 301]:
				if g.ui.kind != "hotel":
					await at_spot(k)
					await wait(0.5)
				say("hotel opens", g.ui.kind == "hotel", n)
				say("free tab", press("tab_free"))
				await shot("30_hotel_f%d" % n)
				g.ui.pg.hotel("free", n)
				say("pick", g.ui.pg.h_n == n)
				await wait(0.2)
				await shot("30_hotel_a%d" % n)
				say("rent", press("rent" if n == 101 else "own"))
				await wait(0.2)
				await shot("30_hotel_b%d" % n)
				g.room.src = "res://rt%d.bin" if n == 101 else "res://data/room%d.bin"
				g.room.jobs.clear()
				var tr: int = Time.get_ticks_msec()
				say("enter room", press("go"))
				await wait(2.2)
				print("ROOM ms ", Time.get_ticks_msec() - tr, " kind ", g.room.built)
				say("in room", g.mode == "room" and g.room.num == n and g.me.global_position.y < -290.0 and g.me.global_position.y > -302.0, g.me.global_position)
				await shot("31_room%d" % n)
				var rp: Vector3 = g.me.global_position
				g.cy += 1.6
				g.bot = {"stick": Vector2(0, -0.6)}
				await wait(1.2)
				g.bot = {"stick": Vector2.ZERO}
				say("walks in room", g.me.global_position.distance_to(rp) > 0.4, g.me.global_position.distance_to(rp))
				await shot("31_room%d_b" % n)
				g.room.leave()
				await wait(2.0)
				say("back out", g.mode == "walk" and g.me.global_position.y > -1.0, g.me.global_position)
				# يطلع من الدائرة ويرجع: لازم تنفتح مرة ثانية
				g.put_me(g.me.global_position + Vector3(6, 0.2, 0), 0.0)
				await wait(0.5)
		if g.ui.win != null:
			g.ui.close()
		await wait(0.2)
	g.put_me(g.fount.position + Vector3(9, 0.2, 9), 0.0)
	g.cy = PI * 1.25
	await wait(1.5)
	await shot("32_fountain")
	# القوائم
	g.ui.menu()
	await wait(0.2)
	await shot("40_menu")
	g.ui.bag()
	await shot("40_bag")
	g.ui.garage()
	await shot("40_garage")
	g.ui.acts()
	await shot("40_acts")
	g.ui.tasks()
	await shot("40_tasks")
	g.ui.map()
	await wait(0.3)
	await shot("41_map")
	say("map aim", press("hotel"))
	await wait(0.3)
	await shot("41_map2")
	say("route", g.nav.path.size() > 1, g.nav.path.size())
	g.ui.close()
	await wait(1.2)
	await shot("42_arrows")
	# الخريطة الصغيرة: السهم الأبيض بالنص، والخط والرموز موجودين فعلاً بالصورة
	var im: Image = root.get_texture().get_image()
	var mc: Vector2 = g.pad.get_global_transform_with_canvas() * (g.pad.mini.position + g.pad.mini.size / 2.0) * (float(im.get_width()) / root.get_visible_rect().size.x)
	var mr: float = 86.0 * float(im.get_width()) / root.get_visible_rect().size.x
	var white: int = 0
	var gold: int = 0
	for yy in range(int(-mr), int(mr)):
		for xx in range(int(-mr), int(mr)):
			if Vector2(xx, yy).length() < mr * 0.9:
				var px: Color = im.get_pixel(int(mc.x) + xx, int(mc.y) + yy)
				if Vector2(xx, yy).length() < mr * 0.08 and px.r > 0.93 and px.g > 0.93 and px.b > 0.93:
					white += 1
				if absf(px.r - 1.0) < 0.05 and absf(px.g - 0.69) < 0.06 and px.b < 0.25:
					gold += 1
	say("minimap arrow and line", white > 20 and gold > 40 and g.pad.mkn > 0 and g.pad.sgn > 0, [white, gold, g.pad.mkn, g.pad.sgn])
	await online()
	await crash()
	# شغل كامل
	g.jobs.start("food")
	await wait(0.5)
	for st in 2:
		var jp: Vector3 = g.jobs.now["p"]
		g.put_me(jp + Vector3(0.5, 0.2, 0), 0.0)
		await wait(0.9)
		await shot("43_job%d" % st)
	say("job paid", int(g.S["jobs"]) == 1, g.S["jobs"])
	if g.ui.win != null:
		g.ui.close()
	# تكسي
	g.jobs.start("taxi")
	await wait(0.4)
	g.put_me(g.jobs.now["p"] + Vector3(3, 0.2, 3), 0.0)
	await wait(1.0)
	await shot("44_taxi")
	g.jobs.cancel("")
	# سباحة وبلم
	if g.ui.busy():
		g.ui.close()
	await wait(0.3)
	var pr: Array = g.world.J["pier"]
	g.put_me(Vector3(float(pr[0]) - 40.0, -1.0, float(pr[1]) + 14.0), 0.0)
	await wait(1.5)
	say("swims", g.swim_on, g.me.global_position)
	# وگعة من فوگ للماي: إيديه ما تبقى معلگة
	g.me.reset()
	g.swim_on = false
	g.put_me(Vector3(float(pr[0]) - 40.0, 9.0, float(pr[1]) + 14.0), 0.0)
	await wait(2.5)
	g.bot = {"stick": Vector2(0, -1)}
	await wait(1.5)
	var hi: float = -9.0
	for i in 24:
		await wait(0.1)
		for aj in [g.me.ARM_L, g.me.ARM_R]:
			hi = maxf(hi, (g.me.sk.global_transform * g.me.sk.get_bone_global_pose(aj + 2)).origin.y)
	say("arms in water after fall", g.swim_on and hi < g.World.SEA + 0.45, [g.swim_on, hi - g.World.SEA])
	g.bot = {"stick": Vector2(0, -1)}
	await wait(2.0)
	await shot("50_swim")
	g.bot = {"stick": Vector2.ZERO}
	await wait(1.0)
	await shot("50_tread")
	g.cy += 1.6
	await wait(0.4)
	await shot("50_tread2")
	g.bot = {"stick": Vector2(0, -1)}
	await wait(1.2)
	g.cy += 1.6
	g.bot = {"stick": Vector2(1, 0)}
	await wait(0.6)
	await shot("50_swim2")
	g.bot = {"stick": Vector2.ZERO}
	var b: Node3D = g.boats[0]
	g.put_me(b.global_position + Vector3(1.5, 0.6, 0), 0.0)
	await wait(0.2)
	g._board()
	say("boat", g.mode == "boat", g.mode)
	g.bot = {"gas": 1.0}
	var bp: Vector3 = b.global_position
	await wait(4.0)
	await shot("51_boat")
	var hd2: Vector3 = (g.me.sk.global_transform * g.me.sk.get_bone_global_pose(g.me.ARM_R + 2)).origin
	say("hand on tiller", hd2.distance_to(g.me.reach_at) < 0.16, hd2.distance_to(g.me.reach_at))
	g.bot = {"gas": 0.0}
	for q in [[1.3, "a"], [2.6, "b"]]:
		g.cy = g.boat_h + q[0]
		g.cp = -0.5
		g.idle_look = -9.0
		await wait(0.8)
		await shot("51_boat_" + q[1])
	g.cp = -0.15
	say("sails", b.global_position.distance_to(bp) > 6.0, b.global_position.distance_to(bp))
	g.bot = {"stick": Vector2.ZERO}
	g.mode = "walk"
	g.boat = null
	g.me.reset()
	g.pad.driving = false
	# السفينة: أرضية وسياج ودرج
	for q in g.world.J["ins"]:
		if q[0] != "yacht":
			continue
		var yt := Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * float(q[5])), Vector3(q[1], q[2], q[3]))
		g.put_me(yt * Vector3(1.59, 4.2, -16.0), float(q[4]))
		await wait(1.0)
		var y0: float = g.me.global_position.y
		say("on deck", absf(y0 - (yt * Vector3(0, 3.7, 0)).y) < 0.5, y0)
		g.cy = q[4] + 0.6
		await wait(0.4)
		await shot("52_deck")
		g.cy = q[4]
		g.bot = {"stick": Vector2(0, -0.6)}
		await wait(4.5)
		g.bot = {"stick": Vector2.ZERO}
		say("climbs ship stairs", g.me.global_position.y > y0 + 2.4, [y0, g.me.global_position.y, yt.affine_inverse() * g.me.global_position])
		await shot("52_up")
		await shot("52_up")
		# ينزل نفس الدرج
		g.put_me(yt * Vector3(1.59, 6.9, -11.2), float(q[4]) + PI)
		g.cy = q[4] + PI
		await wait(0.5)
		var y1: float = g.me.global_position.y
		g.bot = {"stick": Vector2(0, -0.6)}
		await wait(2.0)
		g.cp = -0.5
		await shot("52_down")
		await wait(3.5)
		g.bot = {"stick": Vector2.ZERO}
		say("goes down ship stairs", y1 - g.me.global_position.y > 2.6, [y1, g.me.global_position.y, yt.affine_inverse() * g.me.global_position])
		await ladder(yt)
		# يمشي لجهة السياج: ما يطلع برّه
		g.put_me(yt * Vector3(0.0, 4.2, -15.6), float(q[4]))
		await wait(0.6)
		g.cy = q[4] + PI
		g.bot = {"stick": Vector2(0, -0.6)}
		await wait(3.5)
		g.bot = {"stick": Vector2.ZERO}
		say("ship rail holds", g.me.global_position.y > y0 - 0.6, yt.affine_inverse() * g.me.global_position)
		await shot("52_rail")
		g.put_me(yt * Vector3(0.6, 4.6, 12.0), float(q[4]))
		g.cy = q[4] + 2.6
		await wait(1.0)
		await shot("52_bow")
		break
	# أوقات وطقس
	g.put_me(g.home(), 0.0)
	for h in [18.2, 22.0]:
		g.world.hour = h
		await wait(1.0)
		await shot("60_h%d" % int(h))
	g.call_car(0, true)
	await wait(0.6)
	var cc: Node3D = g.near_car()
	for q in g.fleet:
		if q.has_meta("card") and q.get_meta("card") == g.S["cars"][0]:
			cc = q
	g.put_me(cc.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.4)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	g.world.hour = 10.0
	await wait(0.8)
	# الجسر: بداية عدلة، وميل ثابت، وظهر مستوي
	for e in g.world.J["nav"]["e"]:
		if e["k"] != "bridge":
			continue
		var pb: Array = e["p"]
		var mx: float = 0.0
		var run: float = 0.0
		var flat: float = 0.0
		for i in range(1, pb.size()):
			var a1 := Vector3(pb[i - 1][0], pb[i - 1][1], pb[i - 1][2])
			var b1 := Vector3(pb[i][0], pb[i][1], pb[i][2])
			var l1: float = Vector2(b1.x - a1.x, b1.z - a1.z).length()
			run += l1
			mx = maxf(mx, absf(b1.y - a1.y) / l1)
			if b1.y < 0.06 and flat == run - l1:
				flat = run
		say("bridge shape", mx < 0.13 and flat > 5.0, [mx, flat])
		var s0 := Vector3(pb[0][0], pb[0][1], pb[0][2])
		var s1 := Vector3(pb[2][0], pb[2][1], pb[2][2])
		var dr: Vector3 = (s1 - s0).normalized()
		car_to(s0 - dr * 4.0 + dr.cross(Vector3.UP) * 3.0, atan2(dr.x, dr.z))
		g.cy = atan2(dr.x, dr.z)
		g.idle_look = 9.0
		await wait(1.0)
		await shot("64_bridge")
		g.cy += PI / 2.0
		g.cp = -0.5
		g.idle_look = -9.0
		await wait(0.8)
		await shot("64_bridge_foot")
		g.cy = atan2(dr.x, dr.z)
		g.cp = -0.15
		g.idle_look = 9.0
		g.bot = {"gas": 0.8}
		var up: float = 1.0
		var slow: float = 0.0
		var was: float = 0.0
		for i in 30:
			await wait(0.15)
			slow = maxf(slow, was - g.car.v)
			was = g.car.v
			up = minf(up, g.car.global_basis.y.y)
		say("bridge drive", g.car.global_position.y > 1.5 and up > 0.97 and slow < 0.8, [g.car.global_position.y, up, slow])
		await shot("64_bridge2")
		g.bot = {"brake": 1.0}
		await wait(0.8)
		var md: Array = pb[pb.size() / 2]
		g.cam.look_at_from_position(s0 + dr.cross(Vector3.UP) * 34.0 + Vector3(0, 9, 0) + dr * 10.0, Vector3(md[0], 2.0, md[2]))
		g.set_process(false)
		await wait(0.2)
		await shot("64_bridge_side")
		g.set_process(true)
		break
	var r2: Array = g.free_curb(g.home(), g.car)
	car_to(r2[0], r2[1])
	g.bot = {"gas": 0.5}
	await wait(2.0)
	await shot("61_night_drive")
	g.world.hour = 11.0
	g.set_weather("rain")
	g.world.cloud = 0.95
	g.wet_t = 0.9
	await wait(2.0)
	await shot("62_rain")
	g.set_weather("clear")
	g.world.cloud = 0.3
	# التل
	var tp: Array = g.world.J["top"]
	g.bot = {"brake": 1.0}
	car_to(Vector3(tp[0], float(tp[1]), tp[2]), 1.2)
	await wait(1.5)
	say("on hill", g.car.global_position.y > float(tp[1]) - 1.0, g.car.global_position)
	await shot("63_top")
	g.leave()
	for i in 20:
		await wait(0.3)
		if g.mode == "walk":
			break
	await hands()
	for q in g.rec.bad:
		print("REC ", q["t"], " ", q["k"], " ", q["s"])
	print("REC n ", g.rec.evs.size(), " size ", JSON.stringify(g.rec.pack(true)).length(), " ", g.rec.evs.slice(-14))
	print("PHYS ms ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " proc ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	print("STREET DONE ok ", ok, " bad ", bad)
	quit()


# لاعب ثاني وهمي بنفس الخادم: يدخل، يمشي، يسوق، يكتب، ويرسل بيانات خربانة
func online() -> void:
	var N: Node = g.net
	N.room_n = "citytest%d" % randi()
	N.log_l = []
	N.on = true
	var acc: Script = load("res://account.gd")
	var w := WebSocketPeer.new()
	w.connect_to_url("%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [acc.URL.replace("https://", "wss://"), acc.KEY])
	var t0: int = Time.get_ticks_msec()
	var up: bool = false
	var hear: Dictionary = {}
	var hb: Array = [Time.get_ticks_msec(), Time.get_ticks_msec(), 0, ""]
	var tx := func(ev: String, d: Dictionary) -> void:
		d["i"] = "abcdef0123"
		w.send_text(JSON.stringify({"topic": "realtime:" + N.room_n, "event": "broadcast", "payload": {"type": "broadcast", "event": ev, "payload": d}, "ref": "5"}))
	var pump := func() -> bool:
		# بسرعة حقيقية: الخادم يقطع الي يرسل دفعات
		OS.delay_msec(12)
		w.poll()
		if Time.get_ticks_msec() - int(hb[0]) > 15000 and w.get_ready_state() == WebSocketPeer.STATE_OPEN:
			hb[0] = Time.get_ticks_msec()
			w.send_text(JSON.stringify({"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": "hb"}))
		if w.get_ready_state() == WebSocketPeer.STATE_CLOSED and not hear.has("cut"):
			hear["cut"] = true
			print("NET cut ", w.get_close_code(), " ", w.get_close_reason(), " ms ", Time.get_ticks_msec() - int(hb[1]), " heard ", hb[2], " last ", hb[3])
		var r: bool = false
		while w.get_available_packet_count() > 0:
			var x: String = w.get_packet().get_string_from_utf8()
			hb[2] = int(hb[2]) + 1
			hb[3] = x.substr(0, 300)
			if x.contains("phx_reply") and x.contains("ok"):
				r = true
			for k in ["\"w\"", "\"p\"", "\"m\""]:
				if x.contains("\"event\":" + k):
					hear[k] = true
		return r
	while Time.get_ticks_msec() - t0 < 15000 and w.get_ready_state() != WebSocketPeer.STATE_OPEN:
		w.poll()
		await process_frame
	w.send_text(JSON.stringify({"topic": "realtime:" + N.room_n, "event": "phx_join", "payload": {"config": {"broadcast": {"self": false}, "private": false}}, "ref": "1"}))
	t0 = Time.get_ticks_msec()
	root.disable_3d = true
	while Time.get_ticks_msec() - t0 < 15000 and not (up and N.joined):
		up = pump.call() or up
		await process_frame
	root.disable_3d = false
	say("online joins", up and N.joined, [up, N.joined, w.get_ready_state()])
	if not (up and N.joined):
		N.on = false
		return
	var at: Vector3 = g.me.global_position + Vector3(sin(g.cy), 0, cos(g.cy)) * 4.0
	tx.call("w", {"n": "صديقك", "l": 7, "w": {"hd": "x10", "fit": "x6c", "hat": "cap_white", "glass": "", "mask": "", "bag": "bag_blue"}, "c": {"k": "roadster", "c": "a5121c", "m": {"h": 0, "r": 2, "t": 1, "s": 0, "n": 0}}})
	# بيانات خربانة: لازم ما توگع اللعبة
	tx.call("p", {"s": "hack", "t": {}})
	tx.call("p", {"s": [9, 1e30, "x", null, 0, 0, 0, 0, 0, 0, 0, 5], "t": 1.0})
	tx.call("w", {"n": [1], "w": 5, "c": "z"})
	tx.call("w", {"n": "صديقك", "l": 7, "w": {"hd": "x10", "fit": "x6c", "hat": "cap_white", "glass": "", "mask": "", "bag": "bag_blue"}, "c": {"k": "roadster", "c": "a5121c", "m": {"h": 0, "r": 2}}})
	var tt: float = 100.0
	var hop: float = 0.0
	var side: Vector3 = Vector3(sin(g.cy), 0, cos(g.cy)).cross(Vector3.UP)
	for ph in 2:
		tx.call("w", {"n": "صديقك", "l": 7, "w": {"hd": "x10", "fit": "x6c", "hat": "cap_white", "glass": "", "mask": "", "bag": "bag_blue"}, "c": {"k": "roadster", "c": "a5121c", "m": {"h": 0, "r": 2}}})
		t0 = Time.get_ticks_msec()
		var c0: float = N.clock
		var last: float = -9.0
		root.disable_3d = true
		while N.clock - c0 < 3.0 and Time.get_ticks_msec() - t0 < 20000:
			pump.call()
			var e: float = N.clock - c0
			if e - last > 0.15:
				last = e
				var p: Vector3 = at + side * (e * 1.4 - 2.0) + (Vector3(sin(g.cy), 0, cos(g.cy)) * 4.0 if ph == 1 else Vector3.ZERO)
				var y: float = atan2(side.x, side.z)
				var q := Quaternion(Vector3.UP, y)
				tx.call("p", {"s": [ph, p.x, 0.15 if ph == 0 else 0.0, p.z, y, 1.4, q.x, q.y, q.z, q.w, 0.0, ""], "t": 100.0 + ph * 10.0 + e})
			await process_frame
		root.disable_3d = false
		if ph == 0:
			tx.call("m", {"n": "صديقك", "t": "هلو علي، تعال يمي"})
			root.disable_3d = true
			for z in 60:
				pump.call()
				await process_frame
			root.disable_3d = false
		var o: Dictionary = N.others.get("abcdef0123", {})
		say("friend " + ("walks" if ph == 0 else "drives"), not o.is_empty() and o["man" if ph == 0 else "car"] != null and o["at"].distance_to(at) < 9.0, N.others.size())
		await shot("71_online%d" % ph)
	say("chat arrives", N.log_l.size() == 1 and N.log_l[0][1] == "هلو علي، تعال يمي", N.log_l)
	g.ui.chat()
	say("chat says", N.say("هلو بيك"))
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		pump.call()
		await process_frame
	await shot("72_chat")
	say("friend hears me", hear.size() == 3 and not hear.has("cut"), hear)
	g.ui.close()
	# عداد المشاهدين بالفندق
	g.ui.spot = g.world.J["spot"][spot_i("hotel")]
	g.ui.spot_i = spot_i("hotel")
	g.ui.pg.hotel("all", 204)
	tx.call("v", {"r": g.ui.spot_i * 1000 + 204})
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000 and g.ui.win.find_child("eyes", true, false) == null:
		pump.call()
		await process_frame
	say("eye counter", g.ui.win.find_child("eyes", true, false) != null)
	await shot("73_eyes")
	g.ui.close()
	tx.call("x", {})
	print("NET left")
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and not N.others.is_empty():
		pump.call()
		await process_frame
	say("friend leaves", N.others.is_empty())
	print("NET sent ", N.sent, " got ", N.got)
	w.close()
	N.on = false
	await wait(0.2)


# الدعمات: كل حالة نسجل شگد تحركت السيارتين وشگد فترت
func crash() -> void:
	var e: Dictionary = {}
	for q in g.nav.edges:
		if q["hw"] > 7.0 and q["p"].size() > 8 and (e.is_empty() or q["p"].size() > e["p"].size()):
			e = q
	var k: int = e["p"].size() / 2
	var o: Vector3 = e["p"][k]
	var f: Vector3 = (e["p"][k + 1] - o).normalized()
	var s: Vector3 = f.cross(Vector3.UP)
	g.life.add_t = 1e9
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	for q in g.life.folk:
		q["n"].queue_free()
	g.life.folk.clear()
	if g.mode != "drive":
		if g.ui.win != null:
			g.ui.close()
		var c9: Node3D = g.spawn_car(g.S["cars"][0], o + Vector3(0, 0.3, 0), atan2(f.x, f.z))
		await wait(1.0)
		g.put_me(c9.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
		await wait(0.6)
		g._tap("ride")
		for i in 30:
			await wait(0.3)
			if g.mode == "drive":
				break
	if g.mode != "drive":
		say("crash test has car", false, g.mode)
		return
	# الاسم، مكان سيارتي، سرعتي، مكانها، اتجاهها، سرعتها، كبيرة
	var L: Array = [
		["rear", o - f * 14.0 + s * 0.6, f, 14.0, o, f, 0.0, false],
		["side", o - f * 14.0, f, 20.0, o + s * 0.9, s, 0.0, false],
		["light", o - f * 8.0, f, 3.5, o, f, 0.0, false],
		["bus", o - f * 14.0, f, 14.0, o, s, 0.0, true],
		["them", o, f, 0.0, o - s * 11.0 + f * 1.3, s, 13.0, false],
		["fast", o - f * 20.0, f, 32.0, o + s * 1.2, s, 0.0, false]]
	var R: Dictionary = {}
	for c in L:
		g.life.add_t = 1e9
		for q in g.life.tr:
			q["n"].queue_free()
		g.life.tr.clear()
		var guard: int = 0
		while guard < 4000 and (g.life.tr.is_empty() or bool(g.life.tr[0]["big"]) != c[7] or c[7] and g.life.tr[0]["n"].mass < 6000.0):
			guard += 1
			for q in g.life.tr:
				q["n"].queue_free()
			g.life.tr.clear()
			g.life._spawn_car()
		if g.life.tr.is_empty():
			say("crash spawn " + c[0], false)
			continue
		var q: Dictionary = g.life.tr[0]
		var n: RigidBody3D = q["n"]
		g.S["hp"] = 100.0
		g.card()["e"] = 1.0
		var p := PackedVector3Array()
		for i in 12:
			p.append(c[4] + c[5] * (i * 5.0))
		q["p"] = p
		q["i"] = 0
		q["turn"] = 0
		q["v"] = c[6]
		q["top"] = maxf(0.01, c[6])
		n.global_transform = Transform3D(Basis.looking_at(-c[5], Vector3.UP), c[4])
		n.reset_physics_interpolation()
		car_to(c[1], atan2(c[2].x, c[2].z))
		await physics_frame
		g.car.linear_velocity = c[2] * c[3]
		g.bot = {"gas": 0.0, "hand": false}
		var a0: Vector3 = n.global_position
		var m0: Vector3 = g.car.global_position
		var y0: float = n.global_rotation.y
		var top: float = 0.0
		var tilt: float = 1.0
		var mt: float = 1.0
		var hit_v: float = -1.0
		var cv: float = 0.0
		for i in 150:
			await physics_frame
			if q["loose"] > 0.0 and hit_v < 0.0:
				hit_v = g.car.linear_velocity.length()
				m0 = g.car.global_position
				a0 = n.global_position
			if hit_v >= 0.0:
				cv = maxf(cv, 0.0)
				top = maxf(top, n.linear_velocity.length())
			tilt = minf(tilt, n.global_basis.y.y)
			mt = minf(mt, g.car.global_basis.y.y)
			if i == 149:
				g.cp = -0.35
				await shot("74_%s" % c[0])
		var w: Dictionary = {"their_move": snappedf(n.global_position.distance_to(a0), 0.01), "their_spin": snappedf(rad_to_deg(absf(angle_difference(y0, n.global_rotation.y))), 0.1), "their_top": snappedf(top, 0.1), "tilt": snappedf(tilt, 0.01), "my_hit": snappedf(hit_v, 0.1), "my_move": snappedf(g.car.global_position.distance_to(m0), 0.01), "my_tilt": snappedf(mt, 0.01), "y": snappedf(n.global_position.y, 0.01)}
		R[c[0]] = w
		print("CRASH ", c[0], " ", w)
		if c[0] == "light":
			g.car.global_position += Vector3(0, 0, 0) - f * 12.0
			for i in 60:
				await wait(0.1)
				if q["loose"] <= 0.0:
					break
			say("driver goes on after light hit", q["loose"] <= 0.0, q["loose"])
	say("rear hit pushes", R["rear"]["their_move"] > 1.5 and R["rear"]["their_top"] < 14.0, R["rear"])
	say("side hit throws and spins", R["side"]["their_move"] > 2.0 and R["side"]["their_spin"] > 8.0 and R["side"]["their_top"] < 18.0, R["side"])
	say("light hit is small", R["light"]["their_move"] < 1.6 and R["light"]["tilt"] > 0.97, R["light"])
	say("bus is heavy", R["bus"]["their_top"] < R["rear"]["their_top"], R["bus"])
	for k9 in ["rear", "side", "bus", "light", "them"]:
		say("stays on wheels " + k9, R[k9]["my_tilt"] > 0.85 and R[k9]["tilt"] > 0.85, [R[k9]["my_tilt"], R[k9]["tilt"]])
	say("they hit me", R["them"]["my_move"] > 0.5, R["them"])
	say("fast hit harder", R["fast"]["their_move"] > R["side"]["their_move"] and R["fast"]["their_top"] < 30.0, R["fast"])
	g.life.add_t = 0.0
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	car_to(o - f * 8.0, atan2(f.x, f.z))
	g.bot = {"brake": 0.0}
	await wait(0.5)
	g.leave()
	for i in 20:
		await wait(0.3)
		if g.mode == "walk":
			break
	g.bot = {}


func stairs(yt: Transform3D, h: float) -> void:
	for d in 2:
		var up: bool = d == 0
		g.put_me(yt * (Vector3(1.59, 4.0, -15.9) if up else Vector3(1.59, 6.9, -11.2)), h + (0.0 if up else PI))
		g.cy = h + (0.0 if up else PI)
		g.cp = -0.45
		await wait(0.6)
		var y: float = g.me.global_position.y
		g.bot = {"stick": Vector2(0, -0.6)}
		await wait(0.75)
		await shot("75_%s" % ("up" if up else "down"))
		await wait(4.6)
		g.bot = {"stick": Vector2.ZERO}
		say("ship stairs " + ("up" if up else "down"), absf(g.me.global_position.y - y) > 2.6, [y, g.me.global_position.y, yt.affine_inverse() * g.me.global_position])


# البلم يم السفينة: ينزل بالماي مو عليها، وبعدها السلم صعود ونزول
func ladder(yt: Transform3D) -> void:
	var B: Node3D = g.boats[0]
	var b0: Transform3D = B.global_transform
	B.global_position = yt * Vector3(6.4, 0, -10.5)
	B.global_position.y = -1.7
	B.rotation = Vector3(0, atan2(yt.basis.z.x, yt.basis.z.z), 0)
	g.put_me(B.global_position + Vector3(0, 1.5, 0), 0.0)
	g._board()
	await wait(0.5)
	say("in boat by ship", g.mode == "boat", g.mode)
	g._unboard()
	await wait(0.4)
	say("leaves boat into water", g.swim_on and g.mode == "walk" and g.me.global_position.y < -1.7, [g.mode, g.swim_on, g.me.global_position.y])
	g._swim_out()
	say("no jump onto ship", g.swim_on, yt.affine_inverse() * g.me.global_position)
	var w: Vector3 = yt * Vector3(5.2, 0, -13.2)
	g.me.global_position = Vector3(w.x, -2.6, w.z)
	await wait(0.3)
	say("ladder button", g.pad.can_climb and g.near_ladder().size() == 3)
	g._tap("ride")
	g.cy = atan2(-yt.basis.x.x, -yt.basis.x.z) + 0.7
	g.cp = -0.1
	g.bot = {"stick": Vector2(0, -1.0)}
	await wait(1.3)
	await shot("76_lad1")
	await wait(0.7)
	await shot("76_lad2")
	await wait(1.1)
	await shot("76_lad3")
	await wait(2.2)
	g.bot = {"stick": Vector2.ZERO}
	await wait(0.4)
	say("climbs onto deck", not g.lad_on and not g.swim_on and absf((yt.affine_inverse() * g.me.global_position).y - 3.7) < 0.3, yt.affine_inverse() * g.me.global_position)
	await shot("76_deck")
	g.put_me(yt * Vector3(2.8, 3.9, -13.4), 0.0)
	await wait(0.4)
	say("ladder button on deck", g.pad.can_climb)
	g._tap("ride")
	await wait(1.3)
	g.bot = {"stick": Vector2(0, 1.0)}
	await wait(3.8)
	g.bot = {"stick": Vector2.ZERO}
	say("ladder down to water", g.swim_on and not g.lad_on, yt.affine_inverse() * g.me.global_position)
	B.global_transform = b0
	g._hulls()
	g.swim_on = false
	g.me.lock = ""
	g.me.reset()


func cloth() -> void:
	await wait(0.6)
	await shot("30_clothes1")
	say("pick shirt", press("j2"))
	say("to cart", press("add"))
	await wait(0.4)
	await shot("30_clothes2")
	for q7 in [["bot", "b2"], ["shoes", "h7"], ["hat", "cap_red"], ["glass", "gl_gold"], ["mask", "mask_blue"], ["bag", "bag_army"]]:
		say("try " + q7[1], press("cat_" + q7[0]) and press(q7[1]) and press("add"))
		await wait(0.9)
		await shot("34_%s" % q7[0])
	press("cat_helm")
	press("helm_moto")
	await wait(0.9)
	await shot("34_helm")
	press("cat_hat")
	press("cap_red")
	press("cat_glass")
	press("gl_gold")
	press("cat_mask")
	press("mask_blue")
	press("cat_face")
	await wait(0.5)
	await shot("35_body")
	for q7 in ["f_face", "f_hair", "f_beard", "f_eye"]:
		press(q7)
		await wait(0.6)
		await shot("35_%s" % q7)
	press("f_hair")
	say("hair", press("hair_short01"))
	press("f_beard")
	say("beard", press("beard_full"))
	await wait(0.6)
	await shot("35_look")
	press("close")
	press("cat_top")
	press("j2")
	await wait(0.8)
	await shot("35_all")
	say("open cart", press("cart"))
	await wait(0.2)
	await shot("35_cart")
	var fp: Array = []
	for c5 in g.fleet:
		fp.append(c5.global_position)
	say("buy look", press("buy"))
	await wait(0.6)
	say("cars keep place", g.fleet.size() == fp.size() and (fp.is_empty() or g.fleet[0].global_position.distance_to(fp[0]) < 0.7), [g.fleet.size(), fp.size()])
	for c5 in g.fleet:
		say("driver looks like me", str(c5.get_meta("look_av")) == g.look_key(), c5.get_meta("look_av"))
	if not g.fleet.is_empty():
		g.ui.close()
		g.put_me(g.fleet[0].global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
		await wait(0.4)
		g._tap("ride")
		for z5 in 20:
			await wait(0.3)
			if g.mode == "drive":
				break
		say("rides after new look", g.mode == "drive", g.mode)
		g.cy += 2.4
		await wait(0.4)
		await shot("33_new_driver")
		g.leave()
		for z5 in 20:
			await wait(0.3)
			if g.mode == "walk":
				break
		say("out after new look", g.mode == "walk", g.mode)
	await wait(0.3)
	say("wears", g.S["wear"]["top"] == "j2" and g.S["wear"]["bot"] == "b2" and g.S["wear"]["hat"] == "cap_red" and g.S["wear"]["beard"] == "full" and g.S["have"].size() == 7, g.S["wear"])
	await shot("35_street")


func part(k: String) -> void:
	match k:
		"drive":
			await foot()
			await p_drive()
		"kinds":
			await foot()
			await p_kinds()
		"cut":
			await foot()
			await p_cut()
		"hud":
			await foot()
			await p_hud()
		"park":
			await foot()
			await p_park()
		"gun":
			await foot()
			await p_gun()
		"ears":
			await foot()
			await p_ears()
		"spots":
			await foot()
			await p_spots()
		"saga":
			await foot()
			await p_saga()
		"saga1", "saga2", "saga3", "saga4", "saga5", "saga6", "saga7":
			await foot()
			await p_saga(int(k.right(1)) - 1)
		"saga3b":
			way0 = 1
			await foot()
			await p_saga(2)
		"sea":
			await foot()
			await p_sea()
		"quest":
			await foot()
			await p_quest()
		"cabin":
			await foot()
			await p_cabin()
		"hug":
			await foot()
			await p_hug()
		"zoo":
			await foot()
			await p_zoo()
		"nour":
			await foot()
			await p_nour()
		"lots":
			await foot()
			await p_lots()
		"look":
			await foot()
			await p_look()
		"grip":
			await foot()
			await p_grip()
		"snd":
			await foot()
			await p_snd()
		"talk":
			await foot()
			await p_talk()
		"chase":
			await foot()
			await p_chase()
		"free":
			await foot()
			await p_free()
		"day":
			await foot()
			await p_day()
		"doc":
			await doc_test()
		"lic":
			await foot()
			await p_lic()
		"jobpics":
			await foot()
			await p_jobpics()
		"net":
			await foot()
			await p_net()
		"girl":
			g.look()
			g.S["wear"] = {"g": "f", "b": "f1", "skin": 1, "hair": "ponytail01", "hc": "241a14", "brow": "eyebrow008", "eye": "brown", "top": "fw1", "bot": "fj2", "shoes": "h1", "mask": ""}
			await foot()
			await p_tale()
		"fix":
			await foot()
			await p_fix()
		"long":
			await foot()
			await p_long()
		"moto":
			await foot()
			await p_moto()
		"sky":
			await foot()
			await p_sky()
		"mock":
			await foot()
			await p_mock()
		"worn":
			g.ui.close()
			var e0: Dictionary = g.nav.edges[g.nav.snap(g.home())[0]]
			var a0: Vector3 = e0["p"][0]
			var b0: Vector3 = e0["p"][e0["p"].size() - 1]
			await foot()
			await p_worn(a0.lerp(b0, 0.1), (b0 - a0).normalized())
		"roll":
			await foot()
			await p_roll()
		"box":
			await foot()
			await p_box()
		"hurt":
			await foot()
			await p_hurt()
		"room":
			await foot()
			await p_room()
		"gate":
			await foot()
			await p_gate()
		"tale":
			await foot()
			await p_tale()
		"pals":
			await foot()
			await p_pals()
		"toss":
			await foot()
			await p_toss()
		"iraq":
			await foot()
			await p_iraq()
		"bike":
			await foot()
			await p_bike()
		"dent":
			await foot()
			await p_dent()
		"ui":
			await foot()
			await p_ui()
		"walk":
			await foot()
			await p_walk()
		"ship":
			await foot()
			await p_ship()
		"crash":
			await crash()
		"online":
			await online()
		"cloth":
			await at_spot("clothes")
			await wait(0.5)
			await cloth()
		"folk":
			g.ui.close()
			g.put_me(Vector3(g.home()), 0.0)
			await wait(1.0)
			for i in 12:
				var w: Dictionary = g.life.Folk.anyone(i)
				var t0: int = Time.get_ticks_msec()
				g.life.Folk.mesh(w, 0, true)
				var t1: int = Time.get_ticks_msec()
				g.life.Folk.mesh(w, 1, true)
				print("INFO build ", i, " lod0 ", t1 - t0, "ms lod1 ", Time.get_ticks_msec() - t1, "ms")
				var m = g.Man.new()
				g.add_child(m)
				var l: Dictionary = g.look()
				l["mh"] = w
				l["g"] = str(w["b"]).left(1)
				m.setup(l, 0)
				m.ready_up()
				m.global_position = g.me.global_position + Vector3((i % 6 - 2.5) * 0.85, 0, 3.0 - (i / 6) * 1.3)
				m.yaw = PI
				m.rotation.y = PI
				m.state("stop")
			g.me.visible = false
			g.put_me(g.me.global_position + Vector3(0, 0, 5.5), 0.0)
			g.cy = 0.0
			g.cp = -0.05
			await wait(1.5)
			await shot("80_folk")


# سرعة المشي والركض، الجسر، القفل، الساحل، الدرج، الگعدة، البراد، والضرب
func p_walk() -> void:
	g.ui.close()
	var h0: Vector3 = g.home()
	for q in [[0.25, 1.0, 2.0], [0.5, 2.5, 4.4], [0.75, 4.6, 6.6], [1.0, 5.8, 6.7]]:
		g.put_me(h0, 0.0)
		g.cy = 0.0
		g.bot = {"stick": Vector2(0, -q[0])}
		await wait(1.6)
		say("stick %.2f" % q[0], g.me.vel > q[1] and g.me.vel < q[2], g.me.vel)
	g.bot = {}
	# قفل الركض بالإصبع
	g.put_me(h0, 0.0)
	await wait(0.3)
	var b: Vector2 = g.pad.base()
	touch(b, true, 3)
	await wait(0.1)
	g.pad._stick(g.pad.lock_at(), b)
	await wait(0.2)
	await shot("81_lock")
	touch(g.pad.lock_at(), false, 3)
	await wait(1.5)
	say("run lock", g.pad.run_lock and g.me.vel > 5.5, [g.pad.run_lock, g.me.vel])
	touch(b, true, 3)
	await wait(0.1)
	touch(b, false, 3)
	await wait(1.2)
	say("lock off", not g.pad.run_lock and g.me.vel < 1.0, [g.pad.run_lock, g.me.vel])
	# الجسر الخشب
	for q in g.world.J["ins"]:
		if q[0] == "pier":
			g.put_me(Vector3(q[1], -0.1, q[3]) + Basis(Vector3.UP, float(q[4])) * Vector3(0.2, 0, -8.0), 0.0)
			g.cy = float(q[4])
			await wait(0.8)
			g.bot = {"stick": Vector2(0, -1)}
			await wait(1.2)
			var lo: float = 9.0
			var fl: int = 0
			for i in 20:
				await wait(0.1)
				lo = minf(lo, g.me.vel)
				fl += 1 if g.me.fly else 0
			await shot("82_pier")
			g.bot = {}
			say("pier speed", lo > 5.5 and fl == 0, [lo, fl, g.me.global_position])
			break
	# الساحل: يدخل ويطلع بدون رجفة
	var z: float = 380.0
	while g.world.ground_y(-120.0, z) > -3.2 and z < 480.0:
		z += 0.5
	g.put_me(Vector3(-120.0, -2.0, z), PI)
	g.cy = PI
	var sw: int = 0
	var was: bool = g.swim_on
	g.bot = {"stick": Vector2(0, -1)}
	for i in 90:
		await wait(0.1)
		if g.swim_on != was:
			sw += 1
			was = g.swim_on
		if i == 25:
			await shot("83_shore")
	g.bot = {}
	say("shore clean", sw <= 2 and not g.swim_on and g.me.global_position.y > -1.75, [sw, g.swim_on, g.me.global_position, z])
	# گعدة وبراد
	g._near(1.0)
	for k in ["wbench", "pbench", "busstop"]:
		for q in g.world.J["ins"]:
			if q[0] == k:
				var s: Array = g.SEATS[k][0]
				var f: float = float(q[4]) + float(s[3])
				var at: Vector3 = Vector3(q[1], float(q[2]) + 0.05, q[3]) + Basis(Vector3.UP, float(q[4])) * Vector3(s[0], 0, s[1])
				g.put_me(at + Vector3(sin(f), 0, cos(f)) * 0.9, f)
				await wait(0.5)
				say("sit button " + k, g.pad.near.any(func(x: Array) -> bool: return x[0] == "sit"), g.pad.near)
				if k == "wbench":
					await shot("84_btn")
				g._tap("n_sit")
				g.cy = f + 2.2
				await wait(2.8)
				await shot("84_" + k)
				var hp: Vector3 = g.me.global_transform * (g.me.sk.transform * g.me.sk.get_bone_global_pose(0)).origin
				say("sits on " + k, absf(hp.y - float(q[2]) - float(s[2]) - 0.095) < 0.05 and Vector2(hp.x - at.x, hp.z - at.z).length() < 0.2, [hp - at])
				g.bot = {"stick": Vector2(0, -1)}
				await wait(2.6)
				g.bot = {}
				say("stands up", g.me.act_on == "", g.me.act_on)
				break
	var c: Array = g.Data.COOLERS[2]
	g.put_me(Vector3(c[0], 0.2, c[1]) + Vector3(sin(c[3]), 0, cos(c[3])) * 1.2, float(c[3]) + PI)
	await wait(0.5)
	say("drink button", g.pad.near.any(func(x: Array) -> bool: return x[0] == "drink"), g.pad.near)
	g._tap("n_drink")
	g.cy = float(c[3]) + 2.4
	await wait(1.4)
	await shot("85_drink")
	g.me.act_stop()
	# ضرب
	g.put_me(h0, 0.0)
	await wait(3.0)
	if g.life.folk.size() > 0:
		var q: Dictionary = g.life.folk[0]
		q["on"] = "stand"
		q["t"] = 9.0
		g.put_me(q["n"].global_position + Vector3(0, 0.05, -0.85), 0.0)
		g.cy = 1.2
		await wait(0.3)
		g._tap("hit")
		await wait(0.24)
		await shot("86_punch")
		await wait(0.1)
		say("punch lands", int(q.get("hits", 0)) == 1, q.get("hits", 0))
		await wait(0.1)
		await shot("86_punch2")


func p_ship() -> void:
	for q in g.world.J["ins"]:
		if q[0] == "yacht":
			var yt := Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3]))
			g.world.stream(yt.origin, true)
			await stairs(yt, q[4])
			await ladder(yt)
			# يطفر من السفينة: لازم يوصل للماي ويسبح
			g.put_me(yt * Vector3(2.9, 3.9, -13.4), 0.0)
			await wait(0.3)
			g.me.global_position = yt * Vector3(6.0, 4.2, -13.4)
			g.me.fly = true
			for i in 30:
				await wait(0.1)
				if g.swim_on:
					break
			say("jump from ship swims", g.swim_on, [g.me.global_position, g.me.fly])
			break


# جولة بالمدينة بالليل: يصيد كل فريم بطيء وكل تجهيز رسم جديد
func pipes() -> Array:
	var o: Array = []
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		o.append(int(Performance.get_monitor(m)))
	return o


func p_roll() -> void:
	g.ui.close()
	g.world.hour = 21.0
	var c: Node3D = g.fleet[0]
	g.put_me(c.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.4)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	var ways: Array = []
	var n: int = g.nav.snap(g.home())[0]
	var e: Dictionary = g.nav.edges[n]
	var node: int = e["b"]
	var used: Dictionary = {}
	for i in 60:
		var pick: int = -1
		for k in g.nav.adj[node]:
			if not used.has(k) and (pick < 0 or g.nav.edges[k]["k"] != "hill"):
				pick = k
		if pick < 0:
			pick = g.nav.adj[node][i % g.nav.adj[node].size()]
		used[pick] = true
		var q: Dictionary = g.nav.edges[pick]
		var l: Array = Array(q["p"])
		if q["a"] != node:
			l.reverse()
		node = q["b"] if q["a"] == node else q["a"]
		ways.append_array(l)
	car_to(ways[0], 0.0)
	for i in 30:
		await process_frame
	var base: Array = pipes()
	print("ROLL start ", base, " known ", g.world.meshes.size())
	var at: Vector3 = ways[0]
	var wi: int = 1
	var seen: Dictionary = {}
	var ms: Array = []
	var big: int = 0
	var made: int = 0
	var was: Array = base
	var td: Array = [0, 0]
	RenderingServer.frame_pre_draw.connect(func() -> void: td[0] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: td[1] = Time.get_ticks_usec())
	var bufs: Array = [0, 0, 0, 0]
	for f in 700:
		var left: float = 2.4
		while left > 0.0 and wi < ways.size():
			var d: float = at.distance_to(ways[wi])
			if d <= left:
				left -= d
				at = ways[wi]
				wi += 1
			else:
				var dir: Vector3 = (ways[wi] - at) / d
				at += dir * left
				left = 0.0
				g.car.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), at + Vector3(0, 0.05, 0))
				g.car.linear_velocity = Vector3.ZERO
				g.piv = at
				g.cy = atan2(dir.x, dir.z)
		if f % 200 == 100 and g.car.puffs.is_valid():
			g.car.puffs.call(at, Vector3.ZERO, 9.0)
		var t0: int = Time.get_ticks_usec()
		await process_frame
		var dt: float = (Time.get_ticks_usec() - t0) / 1000.0
		var now: Array = pipes()
		var nb: Array = [int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) / 1024, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1024, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
		var vid: RID = root.get_viewport_rid()
		var extra: String = " logic %d draw %d gpu %d setup %d buf %+d tex %+d nodes %+d tris %d sky %s day %.2f" % [(td[0] - t0) / 1000, (td[1] - td[0]) / 1000, int(RenderingServer.viewport_get_measured_render_time_gpu(vid)), int(RenderingServer.get_frame_setup_time_cpu()), nb[0] - bufs[0], nb[1] - bufs[1], nb[2] - bufs[2], nb[3], g.world.sky_live, g.world.hour]
		bufs = nb
		ms.append(dt)
		var fresh: Array = []
		for q in g.life.tr:
			var nm: String = "%s" % q["l"]
			if not seen.has(nm):
				seen[nm] = true
				fresh.append(nm)
		if now != was or dt > 400.0:
			var dd: Array = []
			for i in 5:
				dd.append(now[i] - was[i])
			made += dd[1] + dd[2] + dd[3] + dd[4]
			big += 1
			print("SLOW f%d %d ms pipes %s new cars %s folk %d at %s" % [f, int(dt), dd, fresh, g.life.folk.size(), Vector3i(at)] + extra)
		was = now
	ms.sort()
	print("ROLL median ", int(ms[350]), " p95 ", int(ms[665]), " max ", int(ms[-1]), " events ", big)
	say("little prepared while driving", made <= 12, made)


# اللفة بدون غاز ما تبطّي السيارة، والبريك يوگفها بسرعة
func p_drive() -> void:
	g.S["lic"] = {"car": 1}
	g.ui.close()
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	g.life.add_t = 999.0
	var best: Array = []
	for e in g.nav.edges:
		for i in e["p"].size() - 1:
			var a: Vector3 = e["p"][i]
			var b: Vector3 = e["p"][i + 1]
			if best.is_empty() or a.distance_to(b) > best[2]:
				best = [a, b, a.distance_to(b)]
	var d: Vector3 = (best[1] - best[0]).normalized()
	print("ROAD ", best)
	for k in ["pickup", "suv", "sport"]:
		var q: Dictionary = {"k": k, "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
		g.S["cars"].append(q)
		var c0: Vector3 = best[0] + d * 6.0
		g.world.stream(c0, true)
		var b: Node3D = g.spawn_car(q, c0 + Vector3(0, 0.3, 0), atan2(d.x, d.z))
		await wait(0.8)
		g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
		await wait(0.3)
		g._tap("ride")
		for i in 20:
			await wait(0.3)
			if g.mode == "drive":
				break
		say("in " + k, g.mode == "drive" and g.car == b, g.mode)
		car_to(c0, atan2(d.x, d.z))
		await wait(0.5)
		g.car.linear_velocity = d * 22.0
		g.bot = {"gas": 0.0}
		await wait(0.2)
		var v0: float = g.car.linear_velocity.length() * 3.6
		var y0: float = g.car.global_rotation.y
		# يسار ويمين حتى يبقى بالشارع
		for z in [0.35, -0.7, 0.7, -0.35]:
			g.bot = {"gas": 0.0, "steer": 1.0 if z > 0.0 else -1.0}
			await wait(absf(z))
		var v1: float = g.car.linear_velocity.length() * 3.6
		say("turning keeps speed " + k, v1 > v0 - 8.0, [v0, v1, g.car.hit])
		await shot("drive_" + k)
		car_to(c0, atan2(d.x, d.z))
		await wait(0.4)
		g.car.linear_velocity = d * 27.0
		g.bot = {"gas": 0.0, "brake": 1.0}
		await process_frame
		await process_frame
		say("rolling " + k, g.car.v > 24.0, g.car.v)
		var n: int = 0
		var tilt: float = 1.0
		while g.car.v > 0.6 and n < 400:
			await process_frame
			tilt = minf(tilt, g.car.global_basis.y.y)
			n += 1
			if n == 40:
				await shot("brake_" + k)
		say("brakes fast " + k, n > 60 and n < 135 and tilt > 0.97, [n / 60.0, tilt])
		g.bot = {}
		g.leave()
		await wait(3.5)
	await foot()
	await p_worn(best[0] + d * 6.0, d)
	g.life.add_t = 0.0


# اللفة قوية بدون انقلاب، وما تنعوج، ودخان البنيد حسب الحالة، وبالصفر تزحف
func p_worn(c0: Vector3, d: Vector3) -> void:
	var q: Dictionary = {"k": "sedan", "c": "24435f", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "dn": [[0, 0, 1, 0.2]], "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"].append(q)
	g.world.stream(c0, true)
	var b: Node3D = g.spawn_car(q, c0 + Vector3(0, 0.3, 0), atan2(d.x, d.z))
	await wait(0.8)
	g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	say("old dents gone", not q.has("dn"))
	for e in [1.0, 0.45, 0.2, 0.0]:
		car_to(c0, atan2(d.x, d.z))
		g._clear_smoke()
		q["e"] = e
		g.bot = {"gas": 0.0}
		await wait(2.2)
		var white: int = 0
		var black: int = 0
		for z in g.sm_p:
			if z[2] < 1.9 and float(z[6]) > 1.6:
				if float(z[5]) > 0.5:
					white += 1
				else:
					black += 1
		say("hood smoke %.2f" % e, (white == 0 and black == 0) if e == 1.0 else (white > 5 and black == 0 if e > 0.0 else black > 15 and white == 0), [white, black])
		g.cy = atan2(-d.x, -d.z) + 0.5
		await wait(0.4)
		await shot("hood_%d" % int(e * 100.0))
		g.cy = atan2(d.x, d.z)
	# الي ينرسل للباقين، والي يوصل منهم
	say("smoke is sent", g.net._state()[0] == 1 and g.hood_e <= 0.004, g.hood_e)
	await foot()
	await p_others(c0, d)
	car_to(c0, atan2(d.x, d.z))
	q["e"] = 0.0
	g.bot = {"gas": 1.0}
	await wait(4.0)
	say("crawls at zero", g.car.v > 0.8 and g.car.v < 3.4, g.car.v * 3.6)
	await shot("crawl")
	q["e"] = 1.0
	car_to(c0, atan2(d.x, d.z))
	await wait(0.3)
	g.car.linear_velocity = d * 14.0
	var y0: float = g.car.global_rotation.y
	g.bot = {"gas": 0.0, "steer": 1.0}
	await wait(1.0)
	var yaw: float = rad_to_deg(absf(angle_difference(y0, g.car.global_rotation.y)))
	say("turns into street", yaw > 45.0 and g.car.global_basis.y.y > 0.97, [yaw, g.car.global_basis.y.y])
	g.bot = {}
	g.leave()
	await wait(3.0)


# ثلاث لاعبين بسيارات: سليمة، نص خربانة، خربانة. والنسخة القديمة الي ما ترسل الحالة
func p_others(c0: Vector3, d: Vector3) -> void:
	var N: Node = g.net
	g.S["cars"][-1]["e"] = 1.0
	await wait(2.2)
	g._clear_smoke()
	var side: Vector3 = d.cross(Vector3.UP)
	var ids: Array = ["aabbccdd01", "aabbccdd02", "aabbccdd03", "aabbccdd04"]
	var es: Array = [1.0, 0.25, 0.0, null]
	var qt := Quaternion(Vector3.UP, atan2(d.x, d.z))
	var at: Array = []
	for i in 4:
		at.append(c0 + d * (9.0 + 7.0 * (i / 2)) + side * (2.4 if i % 2 == 0 else -2.4))
		N._hear("w", {"i": ids[i], "pid": "aabbccddee%02d" % i, "u": 1, "n": "لاعب %d" % i, "l": 1, "w": {"g": "m", "b": "m0", "top": "t2", "bot": "b1", "shoes": "h1"}, "c": {"k": "sedan", "c": "c9ced2", "m": {}}})
	for f in 40:
		for i in 4:
			var pk: Dictionary = {"i": ids[i], "s": [1, at[i].x, at[i].y, at[i].z, 0.0, 0.0, qt.x, qt.y, qt.z, qt.w, 0.0, ""], "t": N.clock}
			if es[i] != null:
				pk["e"] = es[i]
			N._hear("p", pk)
		N._move(0.1)
		await wait(0.1)
	var n: Array = [0, 0, 0, 0]
	var bad: int = 0
	for z in g.sm_p:
		if z[2] < 1.9 and float(z[6]) > 1.6:
			var near: int = 0
			for i in 4:
				if at[i].distance_to(z[0]) < at[near].distance_to(z[0]):
					near = i
			n[near] += 1
			if (float(z[5]) > 0.5) != (near == 1):
				bad += 1
	say("others see smoke", n[0] == 0 and n[3] == 0 and n[1] > 5 and n[2] > 12 and bad == 0, [n, bad])
	await shot("others")
	for i in ids:
		N._gone(i)


# خلفيات للصور التوضيحية: بدون أزرار السلام والرقص
func p_mock() -> void:
	g.ui.close()
	g.world.hour = 11.0
	var e0: Dictionary = g.nav.edges[g.nav.snap(g.home())[0]]
	var a0: Vector3 = e0["p"][0]
	var b0: Vector3 = e0["p"][e0["p"].size() - 1]
	var d: Vector3 = (b0 - a0).normalized()
	var c0: Vector3 = a0.lerp(b0, 0.35)
	var side: Vector3 = d.cross(Vector3.UP)
	var yw: float = atan2(d.x, d.z)
	g.S["tale"] = -1
	g.life.add_t = 9999.0
	g.S["wear"]["bag"] = "bag_army"
	g.S["wear"]["top"] = "t2"
	g.world.stream(c0, true)
	var N: Node = g.net
	var id: String = "aabbccdd01"
	var tt: Array = [0.0]
	var say_p := func(at: Vector3, y: float, act: String, n: int) -> void:
		for f in n:
			N._hear("p", {"i": id, "s": [0, at.x, at.y, at.z, y, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, act], "t": N.clock})
			N._move(0.1)
			await wait(0.1)
	N._hear("w", {"i": id, "pid": "aabbccddee01", "u": 1, "n": "علاوي", "l": 3, "w": {"g": "m", "b": "m1", "skin": 2, "hair": "short02", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "top": "t1", "bot": "b1", "shoes": "h1"}, "c": {}})
	g.pad.only = ["menu", "map", "bag", "task", "bug", "update", "chat", "jump", "hit"]
	for q in [["m_wheel", 2.6, 1.5, "", 9], ["m_dance", 1.9, 1.5, "dn_hip", 9], ["m_dance2", 1.9, 1.5, "dn_hip", 15], ["m_shake2", 1.0, 1.1, "shake1", 13], ["m_shake3", 1.0, 1.1, "shake1", 17]]:
		g.put_me(c0 + Vector3(0, 0.1, 0), yw)
		g.cy = yw
		await say_p.call(c0 + d * q[1] + side * q[2], yw + PI + 0.35, "", 14)
		await say_p.call(c0 + d * q[1] + side * q[2], yw + PI + 0.35, q[3], q[4])
		g._near_step() if g.has_method("_near_step") else null
		g.pad.near = []
		await shot(q[0])
		g.pad.visible = false
		await shot(q[0] + "_c")
		g.pad.visible = true
	N._gone(id)
	# الجنطة من ورا: هسه، وبدون حمالات
	var Fk: GDScript = load("res://folk.gd")
	var Ft: GDScript = load("res://fit.gd")
	for z in ["m_bag_now", "m_bag_new"]:
		if z == "m_bag_new":
			for k in Ft.H["a"].keys():
				if str(k).begins_with("strap"):
					Ft.H["a"].erase(k)
			Fk.meshes.clear()
			g.S["wear"]["shoes"] = "h7"
		g.put_me(c0 + Vector3(0, 0.1, 0), yw)
		await wait(1.2)
		var ca := Camera3D.new()
		ca.fov = 40.0
		root.add_child(ca)
		for w in [["b", PI + 0.5], ["f", 0.55]]:
			g.pad.visible = false
			var y: float = g.me.rotation.y + float(w[1])
			ca.look_at_from_position(g.me.global_position + Vector3(sin(y) * 2.0, 1.45, cos(y) * 2.0), g.me.global_position + Vector3(0, 1.15, 0))
			ca.make_current()
			await wait(0.4)
			await shot(z + "_" + w[0])
		ca.queue_free()
		g.cam.make_current()
	g.pad.visible = true
	# بالسيارة
	g.S["cars"].append({"k": "sedan", "c": "24435f", "p": 1.0, "d": 1.0, "e": 0.8, "b": 1.0, "f": 0.7, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}})
	var b: Node3D = g.spawn_car(g.S["cars"][-1], c0 + Vector3(0, 0.3, 0), yw)
	await wait(0.8)
	g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	g.pad.only = []
	g.bot = {"gas": 1.0}
	await wait(2.0)
	g.bot = {}
	await shot("m_drive")
	g.pad.visible = false
	await shot("m_drive_c")
	g.pad.visible = true


func p_bike() -> void:
	g.ui.close()
	for k in ["race", "chopper", "scooter"]:
		var c: Array = g.free_curb(g.home())
		g.put_me(c[0] + Vector3(0, 0.1, 0), 0.0)
		var q: Dictionary = {"k": k, "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
		g.S["cars"].append(q)
		var b: Node3D = g.spawn_car(q, c[0] + Vector3(0, 0.1, 0), c[1])
		await wait(0.8)
		say("bike stands " + k, b.global_basis.y.y > 0.97, b.global_basis.y.y)
		g.put_me(b.global_transform * Vector3(1.6, 0.05, 0.4), c[1])
		g.cy = c[1] + 2.2
		await wait(0.3)
		g._tap("ride")
		await wait(1.0)
		if k == "race":
			await shot("87_mount")
		for i in 12:
			await wait(0.2)
			if g.mode == "drive":
				break
		say("rides " + k, g.mode == "drive", g.mode)
		await shot("87_%s" % k)
		g.bot = {"gas": 1.0}
		await wait(2.4)
		say("bike goes " + k, b.v > 6.0 and b.global_basis.y.y > 0.93, [b.v, b.global_basis.y.y])
		g.bot = {"gas": 0.4, "steer": 1.0}
		await wait(0.55)
		await shot("87_lean_%s" % k)
		say("leans " + k, absf(b.lean) > 0.12, b.lean)
		g.bot = {"brake": 1.0}
		for i in 40:
			await wait(0.1)
			if b.v < 1.0:
				break
		g.bot = {}
		await wait(0.6)
		g.cy = b.global_rotation.y + PI / 2.0
		await wait(0.7)
		await shot("87_side_%s" % k)
		say("bike upright " + k, b.global_basis.y.y > 0.93 and absf(b.v) < 1.5, [b.global_basis.y.y, b.v])
		g._tap("exit")
		await wait(1.8)
		say("gets off " + k, g.mode == "walk", g.mode)
	# دعمة قوية: يوگع من الماطور
	var bk: Node3D = g.fleet[-1]
	g.put_me(bk.global_transform * Vector3(1.2, 0.05, 0.3), 0.0)
	await wait(0.3)
	g._tap("ride")
	for i in 16:
		await wait(0.2)
		if g.mode == "drive":
			break
	if g.mode == "drive":
		bk.linear_velocity = bk.global_basis.z * 14.0
		await wait(0.1)
		bk.pre_v = bk.linear_velocity
		bk.linear_velocity = Vector3.ZERO
		bk.hit = 13.0
		await wait(0.5)
		await shot("87_fall")
		say("thrown off", g.mode == "walk" and g.me.mode == "rag", [g.mode, g.me.mode])
		await wait(4.0)


func p_kinds() -> void:
	g.ui.close()
	g.world.hour = 11.0
	g.life.add_t = 9999.0
	var ks: Array = g.Data.CARS
	for w0 in FileAccess.get_file_as_string("res://want.txt").split(" "):
		if w0.begins_with("k:"):
			ks = w0.substr(2).strip_edges().split(",")
	for k in ks:
		var e0: Dictionary = g.nav.edges[g.nav.snap(g.home())[0]]
		var a0: Vector3 = e0["p"][0]
		var b0: Vector3 = e0["p"][e0["p"].size() - 1]
		var d: Vector3 = (b0 - a0).normalized()
		var c0: Vector3 = a0.lerp(b0, 0.2)
		var yw: float = atan2(d.x, d.z)
		g.put_me(c0 + Vector3(0, 0.1, 0), yw)
		var q: Dictionary = {"k": k, "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
		g.S["cars"].append(q)
		var b: Node3D = g.spawn_car(q, c0 + Vector3(0, 0.3, 0), yw)
		await wait(1.2)
		var h0: float = b.global_position.y
		var sd: float = float(g.Cars.DATA[k]["side"])
		g.put_me(b.global_transform * Vector3(sd, 0.05, float(g.Cars.DATA[k].get("seat", [0, 0, 0])[2]) + 0.1), yw)
		await wait(0.3)
		g._tap("ride")
		for i in 20:
			await wait(0.25)
			if g.mode == "drive":
				break
		say("rides " + k, g.mode == "drive", [g.mode, h0])
		g.cy = yw + 0.6
		await wait(0.5)
		await shot("k_%s_a" % k)
		g.cy = yw + 2.6
		await wait(0.4)
		await shot("k_%s_b" % k)
		g.cy = yw
		g.bot = {"gas": 1.0}
		var top: float = 0.0
		for i in 12:
			await wait(0.3)
			top = maxf(top, b.v)
		say("goes " + k, top > (4.0 if k == "bike" else 8.0) and b.global_basis.y.y > 0.9, [snappedf(top * 3.6, 0.1), snappedf(b.global_basis.y.y, 0.01)])
		await shot("k_%s_c" % k)
		g.bot = {"brake": 1.0}
		for i in 40:
			await wait(0.1)
			if b.v < 0.6:
				break
		g.bot = {}
		await wait(0.4)
		g._tap("exit")
		for i in 14:
			await wait(0.25)
			if g.mode == "walk":
				break
		say("gets off " + k, g.mode == "walk", g.mode)
		if g.mode != "walk":
			g.mode = "walk"
			b.on = false
			g.car = null
			g.pad.driving = false


# مشهد رجل الظل من أوله لآخره
func p_cut() -> void:
	g.ui.close()
	if g.ui.win != null:
		g.ui.win.queue_free()
		g.ui.win = null
	g.S["name"] = "علي"
	g.S["tale"] = 0
	g.tale.cut()
	await wait(0.4)
	g.tale._line(2)
	for i in 17:
		var t0: float = g.tale.u
		root.disable_3d = true
		while g.tale.on == "cut" and g.tale.i == 2 and g.tale.u < (i + 1) * 0.5:
			await process_frame
		root.disable_3d = false
		await shot("cut_%02d" % i)
		if i in [4, 6, 8, 12, 15]:
			say("cut %d" % i, true, [snappedf(g.tale.u, 0.01), g.tale.act.mode, g.tale.act.act_on, g.tale.act.global_position - g.tale.c0, snappedf(g.tale.zc, 0.01), g.Car.mark_i, g.sm_i])
	g.tale._line(3)
	await wait(0.8)
	await shot("cut_talk")
	say("stands again", g.tale.act.mode == "walk" and g.tale.act.global_basis.y.y > 0.99, g.tale.act.mode)


func tapw(k: String) -> void:
	g._tap(k)
	await wait(0.25)


# الشاشة الجديدة كلها: مشي، سياقة، الدائرة، المربعات، القفل، المقاعد، راكب، بلم، سكرول
func p_hud() -> void:
	g.S["lic"] = {"car": 1}
	g.ui.close()
	g.world.hour = 11.0
	g.S["tale"] = -1
	g.S["name"] = "علي"
	g.life.add_t = 9999.0
	g.dry = true
	var e0: Dictionary = g.nav.edges[g.nav.snap(g.home())[0]]
	var a0: Vector3 = e0["p"][0]
	var b0: Vector3 = e0["p"][e0["p"].size() - 1]
	var d: Vector3 = (b0 - a0).normalized()
	var c0: Vector3 = a0.lerp(b0, 0.35)
	var sd: Vector3 = d.cross(Vector3.UP)
	var yw: float = atan2(d.x, d.z)
	g.world.stream(c0, true)
	for q in g.fleet.duplicate():
		g.fleet.erase(q)
		q.queue_free()
	var N: Node = g.net
	var id: String = "aabbccdd01"
	g.S["friends"] = []
	var w := func(i: String, nm: String, l: int, gg: String) -> void:
		N._hear("w", {"i": i, "pid": i + "aa", "u": 1, "n": nm, "l": l, "w": {"g": gg, "b": gg + "1", "skin": 2, "hair": "short02" if gg == "m" else "ponytail01", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "top": "p5" if gg == "m" else "fw1", "bot": "b1" if gg == "m" else "fj2", "shoes": "h1", "mask": ""}, "c": {"k": "suv", "c": "1f5e3a", "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}})
	var say_p := func(i: String, m: int, at: Vector3, y: float, act: String, x: Dictionary, n: int) -> void:
		for f in n:
			var q := Quaternion(Vector3.UP, y)
			var pk: Dictionary = {"i": i, "s": [m, at.x, at.y, at.z, y, 0.0, q.x, q.y, q.z, q.w, 0.0, act], "t": N.clock}
			pk.merge(x)
			N._hear("p", pk)
			N._move(0.1)
			# الشبكة تمشي على الوقت الحقيقي، والفحص أسرع منه
			var ck1: float = N.clock
			await wait(0.1)
			N.clock = maxf(N.clock, ck1 + 0.1)
	w.call(id, "علاوي", 7, "m")
	g.put_me(c0 + Vector3(0, 0.1, 0), yw)
	g.cy = yw
	var at: Vector3 = c0 + d * 2.0 + sd * 1.6
	var pc: Vector3 = c0 + d * 9.0 + sd * 2.6
	var cq := Quaternion(Vector3.UP, yw + 0.3)
	var park: Dictionary = {"k": [pc.x, pc.y, pc.z, cq.x, cq.y, cq.z, cq.w], "l": 128}
	await say_p.call(id, 0, at, yw + PI + 0.35, "", park, 12)
	var o: Dictionary = N.others[id]
	say("parked car seen", o["car"] != null and o["car"].visible and not o["car"].get_meta("mo").get_meta("driver").visible and o["man"].visible)
	await shot("h_walk")
	g.pad.slots_on = true
	g.S["sl"] = ["stone", "tools", "can", "band", ""]
	g.S["bag"]["band"] = 3
	await shot("h_walk_slots")
	g.slot(1)
	g.slot(4)
	await wait(0.3)
	say("slot picker", g.ui.kind == "slot", g.ui.kind)
	await shot("h_slot_pick")
	press("water")
	await wait(0.2)
	say("slot filled", g.S["sl"][4] == "water" and g.ui.win == null, g.S["sl"])
	g.pad.slots_on = false
	await tapw("dots")
	say("wheel", g.pad.wheel == "main" and g.pad.wheel_items().size() >= 2, g.pad.wheel_items())
	await shot("h_wheel")
	var wc: Vector2 = g.pad.wheel_at()
	await finger(wc + Vector2.from_angle(-PI / 2.0 + TAU / g.pad.wheel_items().size() * 0.5) * 115.0)
	await wait(0.3)
	say("friend list opens by touch", g.ui.kind == "around", g.ui.kind)
	await shot("h_around")
	press("add_" + id)
	await wait(0.2)
	g.ui.close()
	g.ui.acts()
	await wait(0.2)
	await shot("h_moves")
	press("shake")
	await wait(1.9)
	say("hand waits", g.me.wait_hand and g.me.act_on == "shake1", [g.me.wait_hand, g.me.act_on])
	await shot("h_offer")
	await say_p.call(id, 0, at, yw + PI + 0.35, "", park, 2)
	N._hear("d", {"i": id, "to": N.id, "a": "shake", "st": "go"})
	await wait(0.2)
	say("hand goes on", not g.me.wait_hand)
	await wait(2.6)
	g.me.act_stop()
	g.put_me(c0 + Vector3(0, 0.1, 0), yw)
	g.cy = yw
	N._hear("f", {"i": id, "to": N.id, "st": "ask"}) if g.acc.on() else null
	N.inv = {"i": id, "a": "friend", "till": N.clock + 12.0}
	await say_p.call(id, 0, at, yw + PI + 0.35, "dn_hip", park, 12)
	g.near_t = 0.0
	await wait(0.3)
	say("dance pill", g.pad.near.any(func(q: Array) -> bool: return q[0] == "party") and g.pad.near.any(func(q: Array) -> bool: return q[0] == "yes"), g.pad.near)
	await shot("h_dance")
	N.yes()
	await finger((g.pad.pills()[g.pad.pills().size() - 1][1] as Rect2).get_center())
	await wait(0.4)
	say("dances the same", g.me.act_on == "dn_hip", g.me.act_on)
	await say_p.call(id, 0, at, yw + PI + 0.35, "dn_hip", park, 2)
	await shot("h_dance2")
	g.me.act_stop()
	await say_p.call(id, 0, at - d * 0.7 - sd * 0.3, yw + PI + 0.35, "shake_w", park, 22)
	g.near_t = 0.0
	await wait(0.2)
	say("greet pill", g.pad.near.any(func(q: Array) -> bool: return q[0] == "shake"), g.pad.near)
	say("friend green", N.others[id]["tag"].nm.modulate.g > N.others[id]["tag"].nm.modulate.r + 0.2)
	await shot("h_greet")
	g._tap("n_shake")
	await wait(0.4)
	say("greets", g.me.act_on == "shake2", g.me.act_on)
	await wait(2.5)
	g.me.act_stop()
	# اللاسلكي: ضغط وفك، والصديق ينسمع
	var V: GDScript = load("res://voice.gd")
	var tone := PackedFloat32Array()
	for z in 2000:
		tone.append(0.5 * sin(TAU * 440.0 * z / 8000.0))
	var st0: Array = [0, 0]
	var pkb: PackedByteArray = V.pack(tone, st0)
	var back: PackedVector2Array = V.open(pkb, [0, 0])
	var er: float = 0.0
	for z in range(200, 2000):
		er = maxf(er, absf(back[z].x - tone[z] * 1.6 * 32000.0 / 32768.0))
	say("voice survives packing", pkb.size() == 1000 and er < 0.12, [pkb.size(), er])
	N._hear("a", {"i": id, "k": "talk", "d": Marshalls.raw_to_base64(pkb), "h": [0, 0]})
	await wait(0.2)
	say("friend's voice plays", g.voice.talk.has(id), g.voice.names())
	await shot("h_voice")
	# سيارة علاوي: مقفولة وبعدها مفتوحة وأصعد راكب
	await say_p.call(id, 0, pc - sd * 3.0, yw, "", park, 4)
	var rs: Node3D = g.ride.seat_node(id, 0)
	g.put_me(o["car"].global_transform * Vector3(-1.9, 0.1, 0.0), yw)
	await wait(0.3)
	say("ride button for his car", g.ride.near_o == id and g.pad.can_ride, g.ride.near_o)
	g.enter()
	say("locked keeps out", g.mode == "walk", g.mode)
	park["l"] = 64
	await say_p.call(id, 1, pc, yw + 0.3, "", {"l": 1}, 5)
	g.enter()
	await wait(0.4)
	await say_p.call(id, 1, pc, yw + 0.3, "", {"l": 1}, 4)
	say("passenger", g.mode == "pass" and g.me.global_position.distance_to(g.ride.seat_node(id, g.ride.pas_s).global_position) < 0.05, [g.mode, g.ride.pas_s])
	g.cy = yw + 1.9
	await shot("h_pass")
	g.ui.seats()
	await wait(0.2)
	await shot("h_seats_pass")
	press("seat_2")
	await wait(0.2)
	say("changes seat", g.ride.pas_s == 2, g.ride.pas_s)
	g.ui.close()
	for i in 14:
		await say_p.call(id, 1, pc + d * i * 0.8, yw, "", {}, 1)
	await say_p.call(id, 1, pc + d * 10.4, yw, "", {}, 5)
	say("moves with the car", g.me.global_position.distance_to(o["car"].global_position) < 3.0, g.me.global_position.distance_to(o["car"].global_position))
	g._tap("exit")
	await wait(0.4)
	say("gets out", g.mode == "walk" and g.me.scale.x > 0.99 and absf(g.me.global_position.y - o["car"].global_position.y) < 0.4, [g.mode, g.me.global_position])
	N._gone(id)
	# سيارتي
	var q2: Dictionary = {"k": "sedan", "c": "24435f", "p": 1.0, "d": 1.0, "e": 0.8, "b": 1.0, "f": 0.7, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"].append(q2)
	g.put_me(c0 + Vector3(0, 0.1, 0), yw)
	var b: Node3D = g.spawn_car(q2, c0 + Vector3(0, 0.3, 0), yw)
	await wait(0.8)
	g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
	await wait(0.2)
	g.ride.lock()
	say("locked", q2.get("lk", false) and b.wave > 0.5)
	g.cy = yw + 2.6
	await wait(0.1)
	await shot("h_lock_flash")
	g._tap("ride")
	await wait(0.3)
	say("own lock keeps me out", g.mode == "walk", g.mode)
	g.ride.lock()
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	say("drives", g.mode == "drive", g.mode)
	g.cy = yw
	g.bot = {"gas": 1.0}
	await wait(1.6)
	g.bot = {}
	await shot("h_drive")
	g.pad.slots_on = true
	await shot("h_drive_slots")
	g.pad.slots_on = false
	await tapw("dots")
	await tapw("w_car")
	await shot("h_wheel_car")
	await tapw("w_right")
	say("right on", b.sig == 1 and not b.haz)
	g.pad.wheel = ""
	g.bot = {"gas": 0.5, "steer": 1.0}
	await wait(1.6)
	g.bot = {"gas": 0.4, "steer": 0.0}
	await wait(0.8)
	say("indicator off after the turn", b.sig == 0, [b.sig, g.ride.turned])
	g.bot = {"brake": 1.0}
	for i in 30:
		await wait(0.1)
		if b.v < 0.5:
			break
	g.bot = {}
	await tapw("w_left")
	await tapw("w_haz")
	say("hazards cancel it", b.haz and b.sig == 0)
	g.cy = g.facing() + 0.7
	b.blink_t = 0.1
	await wait(0.05)
	b.blink_t = 0.1
	await shot("h_haz_back")
	g.cy = g.facing() + 2.5
	await wait(0.6)
	b.blink_t = 0.75
	await shot("h_haz_front")
	await tapw("w_haz")
	await tapw("w_eng")
	say("engine off", b.dead)
	await tapw("w_eng")
	say("engine on", not b.dead)
	g.ui.seats()
	await wait(0.2)
	await shot("h_seats")
	press("seat_0")
	await wait(0.3)
	say("owner moves over", b.at_seat == 0, b.at_seat)
	g.ui.close()
	g.cy = g.facing() + 2.7
	await wait(0.3)
	await shot("h_seat_moved")
	g.ride.pick_seat(-1)
	g.ui.radio()
	await wait(0.3)
	await shot("h_radio")
	press("fm_2")
	await wait(0.3)
	say("radio plays", g.fm == 2, g.fm)
	g.ui.close()
	g.set_fm(-1)
	q2["e"] = 0.0
	g.pad.wheel = "car"
	await wait(0.2)
	say("tow offered", g.pad.wheel_items().any(func(z: Array) -> bool: return z[0] == "w_tow"))
	g.pad.wheel = ""
	g.S["money"] = 5000
	g.ride.tow()
	await wait(1.8)
	var fx: Dictionary = g.nearest_spot("fix", b.global_position)
	say("towed", Vector2(float(fx["p"][0]) - b.global_position.x, float(fx["p"][1]) - b.global_position.z).length() < 6.0, b.global_position)
	await wait(1.0)
	await shot("h_tow")
	g.ui.close()
	g.mode = "walk"
	b.on = false
	g.car = null
	g.pad.driving = false
	# سكرول بالإصبع فوگ الأزرار
	g.look()
	g.ui.pg.wr = g.S["wear"].duplicate(true)
	g.ui.pg.cat = "top"
	g.ui.pg.wear()
	await wait(1.0)
	var sc: ScrollContainer = null
	for z in g.ui.win.find_children("*", "ScrollContainer", true, false):
		if z.get_v_scroll_bar().max_value > z.size.y + 40.0:
			sc = z
	if sc != null:
		var cc: Vector2 = sc.get_global_rect().get_center()
		var was: String = str(g.ui.pg.wr)
		var v0: int = sc.scroll_vertical
		touch(cc + Vector2(-40, 120), true)
		await process_frame
		await drag(cc + Vector2(-40, 120), cc + Vector2(-40, -120))
		touch(cc + Vector2(-40, -120), false)
		await wait(0.3)
		say("finger scrolls over clothes", sc.scroll_vertical > v0 + 60 and str(g.ui.pg.wr) == was, [v0, sc.scroll_vertical, str(g.ui.pg.wr) == was])
		await shot("h_scroll")
	else:
		say("finger scrolls over clothes", false, "no list")
	g.ui.close()
	# علاوي بالبلم
	var bt: Array = g.world.J["boats"][0]
	var bp := Vector3(bt[0], g.World.SEA, bt[1])
	g.world.stream(bp, true)
	w.call(id, "علاوي", 7, "m")
	var out: Vector3 = bp
	for a in 16:
		var z: Vector3 = bp + Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0)) * 14.0
		if g.world.ground_y(z.x, z.z) < g.World.SEA - 1.0:
			out = z
			break
	g.put_me(bp + Vector3(0, 1.2, 0), 0.0)
	g.near_boat()
	await say_p.call(id, 2, out, 0.7, "sit_m", {"b": [0, 0.7, 2.0]}, 10)
	o = N.others[id]
	say("boat moves with him", g.boats[0].global_position.distance_to(o["man"].global_position) < 1.6, [g.boats[0].global_position, o["man"].global_position])
	var ca := Camera3D.new()
	ca.fov = 40.0
	root.add_child(ca)
	ca.look_at_from_position(out + Vector3(5, 2.6, 5), out + Vector3(0, 0.6, 0))
	ca.make_current()
	await say_p.call(id, 2, out, 0.7, "sit_m", {"b": [0, 0.7, 2.0]}, 3)
	await shot("h_boat")
	ca.queue_free()
	g.cam.make_current()
	N._gone(id)
	g.tale._clean()
	g.tale.on = ""
	g.S["tale"] = -1
	g.mode = "walk"
	g.pad.only = []
	await wait(0.3)


# صور مستويات الشغل
func p_jobpics() -> void:
	g.ui.close()
	g.pad.visible = false
	g.me.visible = false
	g.life.add_t = 9999.0
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 42.0
	var at: Array = [g.home(), Vector3(-60, 0, 392), Vector3(118, 0, 70)]
	var hr: Array = [10.0, 15.5, 17.4]
	var ks: Dictionary = {"taxi": ["taxi", "taxi", "taxi"], "food": ["scooter", "sedan", "roadster"], "box": ["pickup", "tipper", "semi"]}
	for k in ks:
		for i in 3:
			g.world.hour = hr[i]
			var c: Array = g.free_curb(at[i])
			g.put_me(c[0] + Vector3(0, 0.2, 60), 0.0)
			for q in g.life.tr:
				q["n"].queue_free()
			g.life.tr.clear()
			g.life.calm(c[0], 80.0)
			var n: Node3D = g.cars.make_player({"k": ks[k][i], "c": "f2b705" if k == "taxi" else ["f2b705", "c9ced2", "c4552d"][i], "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}, g.look(), 0)
			n.get_meta("driver").visible = false
			g.add_child(n)
			n.global_transform = Transform3D(Basis(Vector3.UP, c[1]), c[0])
			g.cars.lights(n, 2.0 if i == 2 else 0.0, 0.0)
			var l: float = float(g.Cars.DATA[ks[k][i]]["l"])
			var t: Transform3D = n.global_transform
			pc.look_at_from_position(t * Vector3(2.1 + l * 0.55, 0.9 + l * 0.22, l + 2.6 + l * 0.35), t * Vector3(0, 0.55 + l * 0.12, 0.2))
			pc.make_current()
			await wait(0.8)
			await shot("job_%s%d" % [k, i + 1])
			n.queue_free()


# الإجازة: القائمة، المشهد، السياقة، الفشل بثلاث دعمات، النجاح، والمحفظة
func p_lic() -> void:
	g.ui.close()
	g.S["lic"] = {}
	g.S["money"] = 100
	g.S["lvl"] = 1
	g.S["name"] = "علاوي"
	g.S["pid"] = "a1b2c3d4e5f6"
	var s: Dictionary = g.nearest_spot("lic", g.here())
	say("office on the map", not s.is_empty())
	var f := Vector3(sin(float(s["yaw"])), 0, cos(float(s["yaw"])))
	var p := Vector3(s["p"][0], 0.3, s["p"][1])
	var pc := Camera3D.new()
	g.add_child(pc)
	g.put_me(p + f * 6.0, 0.0)
	pc.fov = 55.0
	pc.look_at_from_position(p + f * 11.0 + Vector3(0, 2.4, 0), p - f * 4.0 + Vector3(0, 2.6, 0))
	pc.make_current()
	await wait(0.8)
	await shot("lic_office")
	g.cam.make_current()
	pc.queue_free()
	# بدون إجازة ما يسوق
	var q: Dictionary = {"k": "suv", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"] = [q]
	var c: Array = g.free_curb(g.home())
	var b: Node3D = g.spawn_car(q, c[0] + Vector3(0, 0.3, 0), c[1])
	await wait(0.6)
	g.put_me(b.global_transform * Vector3(float(g.Cars.DATA["suv"]["side"]), 0.1, 0.0), c[1])
	await wait(0.3)
	g._tap("ride")
	await wait(0.5)
	say("no licence no drive", g.mode == "walk", g.mode)
	g.put_me(p, 0.0)
	await wait(0.8)
	say("menu opens", g.ui.kind == "lic", g.ui.kind)
	await shot("lic_menu")
	press("lic_car")
	say("paid", int(g.S["money"]) == 95, g.S["money"])
	await wait(1.2)
	await film_run("lica")
	await wait(1.6)
	await film_run("licb")
	await wait(1.4)
	say("driving", g.lic.st == "go" and g.mode == "drive" and g.ride.own().get_meta("card").get("exam", false), [g.lic.st, g.mode])
	await wait(0.6)
	await shot("lic_drive")
	for i in 3:
		g.car.hit = 6.0
		await wait(0.4)
	say("three crashes fail", g.lic.st == "bad", [g.lic.st, g.lic.hits, g.lic.q["e"]])
	await shot("lic_bad")
	await wait(6.4)
	say("starts again", g.lic.st == "go" and g.lic.hits == 0 and g.lic.at_n == 0, [g.lic.st, g.lic.hits])
	for i in 6:
		if i == 5:
			g.car.linear_velocity = Vector3.ZERO
		g.car.global_position = g.lic.pts[i] + Vector3(0, 0.4, 0)
		g.car.linear_velocity = Vector3.ZERO
		await wait(0.6)
		if i == 2:
			await shot("lic_mid")
	await wait(1.4)
	await film_run("licc")
	await wait(1.4)
	say("has it", g.S["lic"].has("car") and g.mode == "walk" and g.tale.on == "", [g.S["lic"], g.mode, g.tale.on])
	await shot("lic_card")
	g.ui.close()
	g.lic.wallet()
	await wait(0.4)
	await shot("lic_wallet")
	press("doc_id")
	await wait(0.3)
	await shot("lic_id")
	g.ui.close()
	g.S["lvl"] = 11
	g.ui.work()
	await wait(0.3)
	await shot("lic_work")
	g.ui.close()
	# أجرة طلب
	var m0: int = int(g.S["money"]) * 1000 + int(g.S["cent"])
	g.jobs.start("food")
	for i in 2:
		g.put_me(g.jobs.now["p"], 0.0)
		await wait(0.5)
	var d: int = int(g.S["money"]) * 1000 + int(g.S["cent"]) - m0
	say("job pays 420 to 2420", d >= 420 and d <= 2420, d)
	await shot("lic_paid")


# المواقف: گراج، القائمة، الترك دقيقة، الاستدعاء، ومشهد الشراء
func p_park() -> void:
	g.ui.close()
	g.world.hour = 11.0
	g.S["lic"] = {"car": 1}
	g.S["money"] = 20000
	g.S["cars"] = []
	for c in g.fleet.duplicate():
		g.fleet.erase(c)
		c.queue_free()
	g.car = null
	var P: Array = g.world.J["park"]
	say("many P", P.size() > 45, P.size())
	var bad: Array = []
	for q in P:
		if not q.has("lot"):
			var h: Dictionary = g.me._ray(Vector3(q["p"][0], 3, q["p"][1]), Vector3(q["p"][0], -2, q["p"][1]), 1)
	var l: Transform3D = g.parks._lt(0)
	g.put_me(l * Vector3(0, 0.3, 9.0), 0.0)
	g.world.stream(l.origin, true)
	await wait(1.6)
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 55.0
	pc.look_at_from_position(l * Vector3(7.0, 5.5, 14.0), l * Vector3(-0.5, 0.4, -1.5))
	pc.make_current()
	await wait(0.3)
	await shot("park_lot")
	g.cam.make_current()
	pc.queue_free()
	# شراء
	g.put_me(Vector3(g.nearest_spot("cars", g.here())["p"][0], 0.3, g.nearest_spot("cars", g.here())["p"][1]), 0.0)
	await wait(1.0)
	say("showroom", g.ui.kind == "cars", g.ui.kind)
	var m0: int = g.S["money"]
	press("buy")
	await wait(1.4)
	await film_run("buy")
	await wait(1.6)
	var paid: int = m0 - int(g.S["money"])
	say("first car cheap", g.S["cars"].size() == 1 and g.tale.on == "" and g.mode == "walk", [paid, g.S["cars"].size(), g.mode])
	await shot("park_bought")
	g.ui.close()
	var q0: Dictionary = g.S["cars"][0]
	# متروكة
	g.put_me(g.home(), 0.0)
	await wait(0.4)
	g.parks.left_t = 44.0
	await wait(2.0)
	await shot("park_warn")
	g.parks.left_t = 59.5
	await wait(1.4)
	say("left car goes to a park", g.ride.own() == null and q0.has("pk"), q0.get("pk"))
	g.ui.garage()
	await wait(0.4)
	await shot("park_menu")
	press("find_0")
	await wait(0.4)
	say("arrow to the park", Vector2(g.nav.goal["p"].x - float(q0["pk"][0]), g.nav.goal["p"].z - float(q0["pk"][1])).length() < 1.0, g.nav.goal)
	g.put_me(Vector3(q0["pk"][0], 0.3, q0["pk"][1]), 0.0)
	await wait(1.0)
	say("P opens the list", g.ui.kind == "garage", g.ui.kind)
	await shot("park_here")
	press("take_0")
	await wait(1.0)
	say("car comes out free", g.ride.own() != null and int(g.S["money"]) == m0 - paid, g.S["money"])
	await shot("park_out")
	g.fleet.erase(g.ride.own())
	g.ui.garage()
	await wait(0.3)
	press("call_0")
	await wait(0.4)
	say("call costs 5K", int(g.S["money"]) == m0 - paid - 5 and g.ride.own() != null, g.S["money"])
	# ثاني سيارة أغلى
	g.put_me(Vector3(g.nearest_spot("cars", g.here())["p"][0], 0.3, g.nearest_spot("cars", g.here())["p"][1]), 0.0)
	await wait(1.0)
	await shot("park_dealer2")
	g.ui.close()


# السلاح: الحمل، التصويب، التعبئة، أثر الطلقات، المحل، والموت
func p_gun() -> void:
	g.ui.close()
	g.world.hour = 10.0
	g.S["money"] = 20000
	g.S["lvl"] = 15
	g.S["guns"] = {}
	g.S["lic"] = {"car": 1, "gun": 1}
	g.S["ammo"] = {}
	g.S["sl"] = ["stone", "", "", "", ""]
	var s: Dictionary = g.world.J["spot"][43]
	g.put_me(Vector3(s["p"][0], 0.3, s["p"][1]), 0.0)
	await wait(1.4)
	say("weapon shop opens", g.ui.kind == "guns", g.ui.kind)
	await shot("gun_shop1")
	press("next")
	await wait(0.3)
	press("buy")
	await wait(0.4)
	await shot("gun_shop2")
	press("next")
	await wait(0.3)
	press("buy")
	await wait(0.3)
	for z in ["c1", "s1", "h1", "g1", "b2"]:
		press(z)
		await wait(0.15)
	await wait(0.3)
	await shot("gun_shop3")
	var m0: int = g.S["money"]
	press("fit")
	await wait(0.3)
	say("tuning paid", int(g.S["money"]) == m0 - 230, m0 - int(g.S["money"]))
	press("next")
	await wait(0.3)
	press("buy")
	await wait(0.2)
	press("ammo")
	await wait(0.2)
	say("three guns in slots", g.S["guns"].size() == 3 and g.S["sl"].count("g17") == 1, [g.S["sl"], g.S["ammo"]])
	g.ui.close()
	# مكان مفتوح ووراه بناية
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.put_me(o, g.parks.LOTS[1][3] + PI)
	g.cy = g.me.yaw
	g.cp = -0.06
	await wait(0.8)
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 36.0
	for k in ["g17", "ak47", "ak74"]:
		g.guns.take(k)
		await wait(0.7)
		var me: Node3D = g.me
		pc.make_current()
		for v in [["a", Vector3(0.9, 1.35, 2.6)], ["b", Vector3(-2.6, 1.35, 0.9)]]:
			pc.look_at_from_position(me.global_transform * v[1], me.global_position + Vector3(0, 1.0, 0))
			await wait(0.05)
			await shot("gun_%s_low_%s" % [k, v[0]])
		g.cam.make_current()
		g.guns.aim_on = true
		await wait(1.0)
		await shot("gun_%s_view" % k)
		var bs := Basis(Vector3.UP, g.me.aim_y)
		pc.make_current()
		for v in [["a", Vector3(0.9, 1.45, 2.4)], ["b", Vector3(-2.5, 1.45, 0.5)], ["c", Vector3(2.3, 1.6, 0.9)]]:
			pc.look_at_from_position(me.global_position + bs * v[1], me.global_position + Vector3(0, 1.15, 0))
			await wait(0.05)
			await shot("gun_%s_aim_%s" % [k, v[0]])
		g.guns.mine(k)["n"] = 5
		g.guns.load_gun()
		for i in 4:
			await wait([0.45, 0.45, 0.45, 0.35][i])
			await shot("gun_%s_rel%d" % [k, i])
		await wait(1.6)
		say("reloaded " + k, int(g.guns.mine(k)["n"]) == int(g.Gun.G[k]["mag"]), [g.guns.mine(k)["n"], g.S["ammo"][k]])
		g.cam.make_current()
		g.guns.aim_on = false
		await wait(0.3)
	# رمي
	g.guns.aim_on = true
	await wait(0.6)
	var n0: int = int(g.guns.mine("ak74")["n"])
	g.pad.held["hit"] = true
	await wait(0.55)
	await shot("gun_fire1")
	await wait(0.4)
	g.pad.held.erase("hit")
	await shot("gun_fire2")
	say("fires", int(g.guns.mine("ak74")["n"]) < n0 - 4, [n0, g.guns.mine("ak74")["n"]])
	say("bullet holes", g.guns.ho_l.filter(func(q: Dictionary) -> bool: return q["n"] != null).size() > 2)
	g.cp = -0.55
	await wait(0.5)
	g.pad.held["hit"] = true
	await wait(0.4)
	await shot("gun_ground")
	g.pad.held.erase("hit")
	# يصوّب ويمشي على جنب ولورا
	g.cp = -0.06
	for v in [["side", Vector2(1, 0)], ["back", Vector2(0, 0.6)]]:
		g.pad.stick = v[1]
		await wait(0.8)
		pc.make_current()
		pc.look_at_from_position(g.me.global_position + Basis(Vector3.UP, g.me.aim_y) * Vector3(1.6, 1.4, 2.8), g.me.global_position + Vector3(0, 0.95, 0))
		await shot("gun_walk_" + v[0])
		g.cam.make_current()
	g.pad.stick = Vector2.ZERO
	# مات
	g.guns.hurt(300.0, -g.me.fwd(), "")
	await wait(1.4)
	await shot("gun_die1")
	await wait(1.2)
	await shot("gun_die2")
	await wait(4.5)
	say("wakes at the clinic", g.mode == "walk" and float(g.S["hp"]) > 50.0 and g.held_k == "", [g.mode, g.S["hp"], g.S["ammo"]])
	await shot("gun_clinic")
	pc.queue_free()


func p_spots() -> void:
	var sp: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var ks: Dictionary = {}
	for e in g.nav.edges:
		ks[e["k"]] = int(ks.get(e["k"], 0)) + 1
	print("SP edges ", ks)
	print("SP ships ", g.ships, " boats ", g.world.J["boats"], " pier ", g.world.J["pier"], g.world.J["place"])
	var types: Dictionary = {}
	for q in g.world.J["ins"]:
		types[q[0]] = int(types.get(q[0], 0)) + 1
	print("SP types ", types)
	var ray := func(a: Vector3, b: Vector3) -> Dictionary: return sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	var n: int = 0
	for q in g.world.J["ins"]:
		if str(q[0]).begins_with("t_") or n > 40:
			continue
		var c := Vector3(q[1], 0, q[3])
		if absf(c.x) > 420 or absf(c.z) > 380:
			continue
		g.world.stream(c, true)
		await g.get_tree().physics_frame
		await g.get_tree().physics_frame
		var h0: Dictionary = ray.call(c + Vector3(0, 60, 0), c + Vector3(0, 0.6, 0))
		if h0.is_empty() or h0["position"].y < 4.0 or h0["position"].y > 11.0:
			continue
		var y: float = h0["position"].y
		var ok: bool = true
		var b := Basis(Vector3.UP, float(q[4]))
		for i in range(-1, 2):
			for j in range(-1, 2):
				var z: Vector3 = c + b * Vector3(i * 3.0, 0, j * 3.0)
				var h: Dictionary = ray.call(z + Vector3(0, 60, 0), z + Vector3(0, 0.6, 0))
				if h.is_empty() or absf(h["position"].y - y) > 0.12:
					ok = false
		if not ok:
			continue
		for d in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
			var f: Vector3 = b * d
			var r: float = 3.0
			var pk: float = y
			while r < 14.0:
				r += 0.25
				var z: Vector3 = c + f * r
				var h: Dictionary = ray.call(z + Vector3(0, 60, 0), z + Vector3(0, 0.05, 0))
				if h.is_empty() or h["position"].y < 1.0:
					break
				pk = maxf(pk, h["position"].y)
			if r < 14.0 and pk < y + 1.3:
				var fr: Dictionary = ray.call(c + f * (r + 0.5) + Vector3(0, 1.2, 0), c + f * (r + 7.0) + Vector3(0, 1.2, 0))
				if fr.is_empty():
					n += 1
					print("SP roof ", q[0], " c ", c.snappedf(0.1), " y ", snappedf(y, 0.01), " yaw ", q[4], " dir ", d, " r ", r, " rail ", snappedf(pk - y, 0.01))


# القصة: كل فصل من أوله لآخره، والتجربة تنقل اللاعب للأماكن وتخلص الأعداء
var way0: int = 0


func p_saga(only: int = -1) -> void:
	g.ui.close()
	g.S["tale"] = -1
	g.S["lvl"] = 25
	g.S["money"] = 500
	g.S["lic"] = {"car": 1}
	g.S["guns"] = {}
	g.S["ammo"] = {}
	g.S["cars"] = [{"k": "sport", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}]
	g.S["cur"] = 0
	var Z: Node3D = g.saga
	var F: Node3D = g.tale._film()
	fast(true)
	for c in 7:
		if only >= 0 and c != only and not (only == 2 and c == 2):
			continue
		for way in (range(way0, 2) if c == 2 else [0]):
			g.S["saga"] = {"c": c, "s": 0}
			await wait(0.5)
			Z.start()
			await wait(0.2)
			var t0: int = Time.get_ticks_msec()
			var shots: Dictionary = {}
			var stuck: float = 0.0
			var n: int = 0
			while Z.live and Time.get_ticks_msec() - t0 < 200000:
				await g.get_tree().process_frame
				g.S["hp"] = 100.0
				if F.on and F.i >= 0:
					var id: String = "sg%d%d_%d_%02d" % [c, way, int(g.S["saga"].get("s", 0)), F.i]
					var sp: Dictionary = F.steps[F.i] if F.i < F.steps.size() else {}
					var mid: float = 0.55 * (F.len_s if sp.has("say") else float(sp.get("len", 1.0)))
					if F.u >= mid and not shots.has(id):
						shots[id] = 1
						n += 1
						await shot(id)
						print("SG ", id, " ", Time.get_ticks_msec() - t0)
					elif F.u > mid + 0.2 and sp.has("say"):
						F.tap()
					continue
				if g.ui.kind == "ask":
					await shot("sg%d_ask" % c)
					press("yes" if way == 0 else "no")
					await wait(0.3)
					continue
				var mb: Node = g.ui.win.find_child("mash", true, false) if g.ui.win != null else null
				if mb != null and Z.mash < 1.0:
					if Z.mash > 0.45 and not shots.has("mash"):
						shots["mash"] = 1
						await shot("sg2_mash")
					mb.pressed.emit()
					await wait(0.05)
					continue
				if g.ui.veil.color.a > 0.05:
					continue
				if not Z.L.is_empty() and Z.alive() > 0 and not g.nav.goal.is_empty() and g.here().distance_to(Z.L[0]["n"].global_position) < 60.0:
					var kf: String = "foe%d%d%d" % [c, way, int(g.S["saga"].get("s", 0))]
					if not shots.has(kf):
						Z.alarm = true
						if stuck > 2.4:
							shots[kf] = 1
							g.cy = atan2(Z.L[0]["n"].global_position.x - g.here().x, Z.L[0]["n"].global_position.z - g.here().z)
							await wait(0.4)
							await shot("sg_" + kf)
							for q in Z.L.duplicate():
								if q["on"] != "dead":
									Z.hit(q["n"], 200.0, Vector3(1, 0, 0))
							await wait(1.0)
							await shot("sg_" + kf + "_d")
						stuck += g.get_process_delta_time()
						continue
				stuck = 0.0
				# لحاگ: نبقى وراه بمسافة
				if Z.lead != null and is_instance_valid(Z.lead) and Z.lead_v > 0.0:
					var lp: Vector3 = Z.lead.global_position - Z.lead.global_basis.z * 26.0
					if not shots.has("lead%d" % c) and Z.lead_s > 50.0:
						shots["lead%d" % c] = 1
						await shot("sg%d_lead" % c)
					if g.mode == "drive":
						g.car.global_position = Vector3(lp.x, g._gy(lp + Vector3(0, 0.6, 0)) + 0.1, lp.z)
						g.car.linear_velocity = Vector3.ZERO
						g.car.global_rotation = Vector3(0, Z.lead.rotation.y, 0)
					else:
						lp = Z.lead.global_position - Z.lead.global_basis.z * 14.0
						g.me.global_position = Vector3(lp.x, 0.3, lp.z)
					continue
				# يحتاج سيارة
				if c != 3 and str(Z.told_k).contains("اصعد ب") and g.mode == "walk" or c == 0 and int(g.S["saga"]["s"]) == 1 and g.mode == "walk":
					var oc: Node3D = g.ride.own()
					if oc != null:
						g.me.global_position = oc.global_transform * Vector3(2.0, 0.2, 0.0)
						await wait(0.3)
						g._tap("ride")
						await wait(2.4)
					continue
				if Z.told_k.contains("انزل من السيارة") and g.mode == "drive":
					g._tap("exit")
					await wait(1.5)
					continue
				if Z.told_k.contains("البلم") and g.mode == "drive" and c == 3:
					g._tap("exit")
					await wait(1.5)
					continue
				if Z.told_k.contains("ذب البضاعة"):
					for p in Z.props:
						if is_instance_valid(p) and p.visible and p.global_position.y > 0.4 and p is MeshInstance3D:
							g.me.global_position = p.global_position + Vector3(0, -0.3, 0) + g.ships[0].basis.x * 1.05
							g.swim_on = false
							await wait(0.6)
							if not shots.has("deck"):
								shots["deck"] = 1
								await shot("sg3_deck")
							await wait(2.6)
							break
					continue
				if g.nav.goal.is_empty():
					continue
				# الهدف: ننقله يمه
				var gp: Vector3 = g.nav.goal["p"]
				if c == 0 and int(g.S["saga"]["s"]) == 1 and Z.cars_l.is_empty():
					var ah: PackedVector3Array = g.nav.find(g.here(), gp)
					var w: Vector3 = ah[mini(ah.size() - 1, 6)]
					g.car.global_position = Vector3(w.x, g._gy(w + Vector3(0, 0.6, 0)) + 0.2, w.z)
					await wait(0.4)
					continue
				if not Z.cars_l.is_empty() and not shots.has("chase%d" % c):
					shots["chase%d" % c] = 1
					var ph: PackedVector3Array = g.nav.find(g.here(), gp)
					var s0: float = 0.0
					for i in range(1, mini(ph.size(), 60)):
						var d: Vector3 = ph[i] - ph[i - 1]
						var l: float = d.length()
						var y: float = atan2(d.x, d.z)
						while s0 < l:
							s0 += 19.0 * g.get_process_delta_time()
							var pt: Vector3 = ph[i - 1] + d * minf(1.0, s0 / l) + Vector3(-cos(y), 0, sin(y)) * 1.9
							g.car.global_transform = Transform3D(Basis(Vector3.UP, y), Vector3(pt.x, g._gy(pt + Vector3(0, 0.6, 0)) + 0.12, pt.z))
							g.car.linear_velocity = g.car.global_basis.z * 19.0
							g.cy = y + PI
							await g.get_tree().process_frame
							if i > 1 and fmod(Z._trail_len(), 60.0) < 3.0 and shots.size() < 60:
								await shot("sg%d_chase%d" % [c, int(Z._trail_len() / 60.0)])
							if Z._trail_len() > 260.0:
								break
						s0 -= l
						if Z._trail_len() > 260.0:
							break
				if g.mode == "drive":
					g.car.global_position = Vector3(gp.x, g._gy(gp + Vector3(0, 0.8, 0)) + 0.1, gp.z)
					g.car.linear_velocity = Vector3.ZERO
				elif g.mode == "boat":
					g.boat.global_position = Vector3(gp.x, g.boat.global_position.y, gp.z)
				else:
					if g.held_k != "" and Z.L.is_empty() == false:
						Z.L.map(func(q: Dictionary) -> void: Z.hit(q["n"], 200.0, Vector3(1, 0, 0)))
					g.put_me(Vector3(gp.x, maxf(gp.y, 0.3), gp.z), g.me.yaw)
				await wait(0.3)
			say("chapter %d way %d" % [c + 1, way], not Z.live and int(g.S["saga"]["c"]) == c + 1, [g.S["saga"], n, "shots", Z.told_k])
			Z.stop = true
			await wait(1.5)
			g.ui.close()
	fast(false)


# البحر: الساحل، البلم، بعيد، ومطر، ليل
func p_sea() -> void:
	g.ui.close()
	g.world.hour = 16.5
	g.pad.visible = false
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 58.0
	pc.far = 2500.0
	var b: Vector3 = g.boats[0].global_position
	g.put_me(Vector3(36, 0.4, 440), 0.0)
	await wait(1.0)
	for q in [["shore", Vector3(20, 2.4, 446), Vector3(70, -1.0, 500)], ["beach", Vector3(-20, 1.6, 452), Vector3(-60, -1.6, 462)], ["boat", b + Vector3(5, 2.2, 7), b + Vector3(0, 0.2, 0)], ["open", Vector3(100, 1.2, 640), Vector3(180, 0.0, 760)], ["ship", Vector3(-30, 6.0, 470), Vector3(-74, 0.0, 513)], ["high", Vector3(0, 60, 380), Vector3(60, 0, 640)]]:
		pc.global_position = q[1]
		g.cam.global_position = q[1]
		pc.look_at(q[2])
		pc.make_current()
		g.world.stream(q[1], true)
		await wait(0.2)
		g.world.sea_n.position = Vector3(q[1].x, g.World.SEA, q[1].z)
		await shot("sea_" + q[0])
	g.world.storm = 1.0
	g.wet_t = 1.0
	pc.global_position = Vector3(100, 1.6, 640)
	g.world.sea_n.position = Vector3(100, g.World.SEA, 640)
	g.world.waterm.set_shader_parameter("storm", 1.0)
	pc.look_at(Vector3(180, 0.0, 760))
	await shot("sea_storm")
	g.world.storm = 0.0
	g.cam.make_current()
	pc.queue_free()
	g.pad.visible = true
	# بلم يمشي
	g.put_me(b + Vector3(1.5, 0.5, 0), 0.0)
	await wait(0.3)
	g._tap("ride")
	await wait(0.6)
	g.bot = {"gas": 1.0}
	g.boat_h = 0.4
	await wait(3.0)
	say("sailing", g.mode == "boat" and g.boat_v > 3.0, [g.mode, g.boat_v])
	await shot("sea_sail")
	g.bot = {}
	await wait(3.0)
	g._unboard()
	await wait(1.0)
	g.put_me(g.home(), 0.0)
	await wait(0.5)
	say("off boat", g.mode == "walk", g.mode)


func p_quest() -> void:
	g.ui.close()
	g.S["q"] = {}
	g.S["money"] = 100
	g.S["gem"] = 5
	var Q: Node = g.quest
	Q.fresh()
	for i in 5:
		Q.tab = i
		Q.menu()
		await wait(0.3)
		await shot("qs_tab%d" % i)
	Q.tab = 3
	Q.menu()
	await wait(0.2)
	say("login gift", press("login") and int(g.S["money"]) == 105 and not g.S["q"]["in"], g.S["money"])
	await wait(0.2)
	await shot("qs_gift2")
	# سبعة أيام ورا بعض، وبعدها يوم فايت
	var seen: Array = []
	for i in range(1, 9):
		g.off_s += 86400.0
		Q.fresh()
		seen.append(Q.step_n())
		Q.login()
	say("seven days then again", seen == [1, 2, 3, 4, 5, 6, 0, 1], seen)
	g.off_s += 86400.0 * 3
	Q.fresh()
	say("missed day restarts", Q.step_n() == 0)
	Q.login()
	# كل مهمة تنعد وتنوخذ مرة وحدة
	var ok_all: bool = true
	for d in 30:
		var p: Array = Q.pick(d)
		var ks: Dictionary = {}
		for i in p:
			ks[Q.DAY[i][0]] = 1
		ok_all = ok_all and p.size() == 6 and ks.size() == 6
	say("six different tasks every day", ok_all)
	var gem0: int = int(g.S["gem"])
	for z in Q.list("d"):
		Q.count(z[2][0], float(z[2][1]))
	say("all done", Q.gifts() >= 6, Q.gifts())
	Q.tab = 0
	Q.menu()
	await wait(0.3)
	await shot("qs_done")
	var m0: int = int(g.S["money"])
	var sum: int = 0
	for z in Q.list("d"):
		sum += int(z[2][4])
		say("take " + z[2][0], press("d%d" % z[1]))
		await wait(0.05)
	for z in Q.list("d"):
		Q.take(z)
	say("paid once", int(g.S["money"]) - m0 >= sum and int(g.S["money"]) - m0 < sum + 60 and int(g.S["gem"]) > gem0, [int(g.S["money"]) - m0, sum, g.S["gem"], gem0])
	Q.shook("aa")
	Q.shook("aa")
	Q.shook("bb")
	say("handshake once per player", float(g.S["q"]["wc"].get("f_shake", 0)) == 2.0, g.S["q"]["wc"])
	g.ui.close()
	# يتعبى من اللعب نفسه
	g.S["q"] = {}
	Q.fresh()
	g.S["money"] = 5000
	g.put_me(g.home(), 0.0)
	g.bot = {"stick": Vector2(0, -1), "fast": true}
	await wait(6.0)
	g.bot = {}
	say("walking counts", float(g.S["q"]["c"].get("walk", 0.0)) > 0.008 or float(Q.acc.get("walk", 0.0)) > 0.008, [g.S["q"]["c"], Q.acc])
	g._drink()
	g.off_s = 0.0
	g.off_to = 0.0
	g.S["q"] = {}
	Q.fresh()


# السايق والراكب بكل سيارة من قريب: ماكو شي داخل بشي
func p_cabin() -> void:
	g.ui.close()
	g.world.hour = 11.0
	g.pad.visible = false
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.05, 12.0)
	g.world.stream(o, true)
	g.put_me(o + Vector3(12, 0.3, 0), 0.0)
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 46.0
	pc.near = 0.02
	for k in g.Data.CARS:
		var c: Node3D = g.cars.make_player({"k": k, "c": "8a2430", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}, g.look(), 1)
		g.add_child(c)
		c.global_position = o
		for i in 20:
			g.Cars.roll(c, 0.0, 0.0, 6.0, true)
			await process_frame
		var d: Node3D = c.get_meta("driver")
		var p: Vector3 = d.global_position
		pc.make_current()
		pc.look_at_from_position(p + Vector3(-0.55, 1.05, 1.35), p + Vector3(0, 0.75, 0.25))
		await shot("cab_%s_a" % k)
		pc.look_at_from_position(p + Vector3(1.25, 1.0, 0.35), p + Vector3(0, 0.72, 0.25))
		await shot("cab_%s_b" % k)
		c.queue_free()
		await wait(0.05)
	g.cam.make_current()
	pc.queue_free()
	g.pad.visible = true


func p_hug() -> void:
	g.ui.close()
	g.world.hour = 11.0
	g.pad.visible = false
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.05, 12.0)
	g.put_me(o + Vector3(12, 0.3, 0), 0.0)
	await wait(0.5)
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 36.0
	var a: Node3D = g.tale._actor(g.look())
	var b: Node3D = g.tale._actor(g.saga.l_sarmad())
	g.saga.hc = [o, Vector3(0, 0, 1)]
	var u: float = 0.0
	fast(true)
	for z in [0.6, 1.0, 2.6, 4.4]:
		while u < z:
			u += 1.0 / 60.0
			g.saga.hug_step(a, b, u)
			await process_frame
		g.saga.hug_step(a, b, u)
		pc.make_current()
		pc.look_at_from_position(o + Vector3(1.9, 1.5, 0.7), o + Vector3(0, 1.25, 0))
		await shot("hug_%02d" % int(z * 10))
	if FileAccess.file_exists("/tmp/hugc.json"):
		var L: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hugc.json"))
		for i in L.size():
			a.HUG = L[i]
			for k in 30:
				g.saga.hug_step(a, b, 2.5)
				await process_frame
			for v in 3:
				pc.look_at_from_position(o + [Vector3(1.9, 1.6, 0.7), Vector3(-1.9, 1.6, 0.7), Vector3(0.7, 1.8, 2.1)][v], o + Vector3(0, 1.25, 0))
				await shot("hug_c%d_%d" % [i, v])
	fast(false)
	a.queue_free()
	b.queue_free()
	pc.queue_free()
	g.cam.make_current()
	g.pad.visible = true


func p_zoo() -> void:
	g.ui.close()
	g.world.hour = 11.0
	g.pad.visible = false
	var Z: Node3D = g.zoo
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 40.0
	say("animals", Z.birds.size() > 20 and Z.rabs.size() == 6 and Z.cows.size() >= 4, [Z.birds.size(), Z.rabs.size(), Z.cows.size()])
	g.put_me(Z.PARK + Vector3(0, 0.3, 24), PI)
	await wait(1.0)
	for i in 3:
		var r: Dictionary = Z.rabs[i]
		pc.make_current()
		pc.look_at_from_position(r["p"] + Vector3(0.9, 0.45, 0.9), r["p"] + Vector3(0, 0.12, 0))
		await shot("zoo_rab%d" % i)
		g.cam.make_current()
	g.put_me(Z.rabs[0]["p"] + Vector3(2.0, 0.3, 0), 0.0)
	for i in 4:
		await wait(0.12)
		var r: Dictionary = Z.rabs[0]
		Z.hold = true
		pc.make_current()
		pc.look_at_from_position(r["p"] + Vector3(1.1, 0.4, 1.1), r["p"] + Vector3(0, 0.15, 0))
		await shot("zoo_hop%d" % i)
		Z.hold = false
		g.cam.make_current()
	for i in 5:
		await wait(0.13)
		Z.hold = true
		var n: Node3D = Z.birds[0]["n"]
		pc.make_current()
		pc.look_at_from_position(n.global_position + Vector3(0.75, [0.4, -0.35, 0.3, -0.3, 0.6][i], 0.7), n.global_position + Vector3(0, 0.12, 0))
		await shot("zoo_bird%d" % i)
		g.cam.make_current()
		Z.hold = false
	if not Z.cows.is_empty():
		var c: Node3D = Z.cows[0]["n"]
		g.put_me(c.global_position + Vector3(12, 1.0, 0), 0.0)
		await wait(4.0)
		pc.make_current()
		pc.look_at_from_position(c.global_position + Vector3(4.2, 2.0, 4.2), c.global_position + Vector3(0, 0.6, 0))
		Z.cows[0]["g"] = 1.0
		await wait(0.1)
		await shot("zoo_cow0")
		pc.look_at_from_position(c.global_position + Vector3(14, 5.0, 14), c.global_position + Vector3(0, 0.6, 0))
		await shot("zoo_cow1")
		pc.look_at_from_position(Z.cows[1]["n"].global_position + Z.cows[1]["n"].global_basis.x * 3.6 + Vector3(0, 1.2, 0), Z.cows[1]["n"].global_position + Vector3(0, 0.6, 0))
		Z.cows[1]["g"] = 1.0
		Z.cows[1]["o"] = -fmod(g.now_s(), 34.0) + 3.0
		await wait(1.0)
		await shot("zoo_cow2")
	g.cam.make_current()
	pc.queue_free()
	g.pad.visible = true


func p_nour() -> void:
	g.ui.close()
	g.world.hour = 10.0
	g.put_me(g.home(), 0.0)
	await wait(0.5)
	var p: Vector3 = g.me.global_position
	g.me.visible = false
	g.marks_off = true
	var brows: Array = ["eyebrow008", "eyebrow009", "eyebrow012", "eyebrow010", "eyebrow011", "eyebrow007"]
	for i in 6:
		var l: Dictionary = g.look()
		l["mh"] = {"b": ["f1", "f0"][i % 2], "skin": ["f1", "f1", "f2", "f1", "f2", "f1"][i], "hair": "long01", "hc": "0d0b0a", "brow": brows[i], "eye": "brown", "face": {"eyeSize": 0.7, "lips": 0.6, "chinWidth": -0.5, "noseWidth": -0.6, "noseLength": -0.4, "headWidth": -0.2, "cheekbones": 0.3}, "top": "toigo_fisherman_sweater", "topc": "" if i < 3 else "cdb998", "bot": "female_casualsuit01_bot", "botc": "1d1f23", "shoes": "toigo_ankle_boots_female", "shoesc": "23252a"}
		l["g"] = "f"
		var m: Node3D = g.tale._actor(l)
		m.global_position = p
		await wait(0.6)
		var pc := Camera3D.new()
		g.add_child(pc)
		pc.fov = 34.0
		pc.make_current()
		var f: Vector3 = m.global_basis.z
		pc.look_at_from_position(p + f * 3.4 + Vector3(0, 1.2, 0), p + Vector3(0, 0.86, 0))
		await wait(0.2)
		await shot("nour_%da" % i)
		pc.look_at_from_position(p + f * 0.95 + m.global_basis.x * 0.25 + Vector3(0, 1.56, 0), p + Vector3(0, 1.47, 0))
		await wait(0.2)
		await shot("nour_%db" % i)
		pc.queue_free()
		m.queue_free()


# ندور أراضي فاضية للگراجات: مستطيل ما بي بناية ولا شجرة، يم الشارع
func p_lots() -> void:
	g.ui.close()
	var sp: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var out: Array = []
	var T: Array = g.world.J["trees"]
	var L: Array = g.world.J["lamps"]
	for e in g.nav.edges:
		if e["k"] != "st":
			continue
		var l: PackedVector3Array = e["p"]
		var hw: float = e["hw"]
		for k in range(2, l.size() - 2, 2):
			var m: Vector3 = l[k]
			var d: Vector3 = (l[k + 1] - l[k - 1]).normalized()
			for sd in [1.0, -1.0]:
				var r: Vector3 = d.cross(Vector3.UP) * sd
				for back in [4.5, 7.0, 10.0]:
					var c: Vector3 = m + r * (hw + back + 5.5)
					g.world.stream(c, true)
					await g.get_tree().physics_frame
					var bx := BoxShape3D.new()
					bx.size = Vector3(17.0, 2.2, 11.0)
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = bx
					q.collision_mask = 1
					var yw: float = atan2(-r.x, -r.z)
					q.transform = Transform3D(Basis(Vector3.UP, yw), c + Vector3(0, 1.65, 0))
					if not sp.intersect_shape(q, 1).is_empty():
						continue
					# أرض مستوية
					var ys: Array = []
					for x in [-7.5, 0.0, 7.5]:
						for z in [-5.0, 0.0, 5.0]:
							var w: Vector3 = q.transform.basis * Vector3(x, 0, z) + c
							var h: Dictionary = g.me._ray(w + Vector3(0, 3, 0), w - Vector3(0, 3, 0), 1)
							ys.append(h["position"].y if not h.is_empty() else -9.0)
					if ys.max() - ys.min() > 0.06:
						continue
					# الطريق للشارع مفتوح
					var iv: Transform3D = q.transform.affine_inverse()
					var ok: bool = true
					for t in T + L:
						var px: float = float(t[1]) if t.size() > 4 and t[0] is float and T.has(t) else float(t[0])
						var pz: float = float(t[2]) if T.has(t) and t.size() > 4 else float(t[1])
						var lp: Vector3 = iv * Vector3(px, 0, pz)
						if absf(lp.x) < 8.8 and lp.z > -6.2 and lp.z < 6.2:
							ok = false
							break
					if ok:
						out.append([snappedf(c.x, 0.01), snappedf(ys.max(), 0.01), snappedf(c.z, 0.01), snappedf(yw, 0.001), hw, back])
						break
	print("LOTS ", out.size(), " ", JSON.stringify(out))


func p_look() -> void:
	g.ui.close()
	g.world.hour = 11.0
	for i in [36, 50, 45, 15]:
		var s: Dictionary = g.world.J["spot"][i]
		var f := Vector3(sin(float(s["yaw"])), 0, cos(float(s["yaw"])))
		var p := Vector3(s["p"][0], 0.3, s["p"][1])
		g.put_me(p - f * 3.0, 0.0)
		g.world.stream(p, true)
		await wait(1.0)
		var pc := Camera3D.new()
		g.add_child(pc)
		pc.fov = 60.0
		var d := Vector3(cos(float(s["yaw"])), 0, -sin(float(s["yaw"])))
		for z in 2:
			pc.look_at_from_position(p + d * (14.0 if z == 0 else -14.0) + Vector3(0, 3.5, 0), p - d * (4.0 if z == 0 else -4.0) + Vector3(0, 2.5, 0))
			pc.make_current()
			await wait(0.2)
			await shot("look_%d_%d" % [i, z])
		pc.queue_free()


# وين يروح الوقت وهو يسوق: كل فريم أطول من 45 ملي ينطبع ويه القسم الي أكله
func p_long() -> void:
	g.ui.close()
	var c: Array = g.free_curb(g.home())
	var q: Dictionary = {"k": "sport", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"].append(q)
	var b: Node3D = g.spawn_car(q, c[0] + Vector3(0, 0.3, 0), c[1])
	await wait(1.0)
	g.put_me(b.global_transform * Vector3(float(g.Cars.DATA["sport"]["side"]), 0.1, 0.0), c[1])
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	print("LONG mode ", g.mode, " car ", g.car)
	if g.car == null:
		return
	RenderingServer.render_loop_enabled = false
	var worst: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var e: Dictionary = g.nav.edges[0]
	var k: int = 0
	var t0: int = Time.get_ticks_usec()
	g.pf.clear()
	for f in 60 * 60:
		# السيارة تمشي على خط الشارع 20 متر بالثانية
		var p: PackedVector3Array = e["p"]
		if k >= p.size() - 1:
			var end: Vector3 = p[p.size() - 1]
			var l: Array = []
			for z in g.nav.edges:
				if (z["p"][0] as Vector3).distance_to(end) < 4.0:
					l.append(z)
			e = l[rng.randi() % l.size()] if not l.is_empty() else g.nav.edges[rng.randi() % g.nav.edges.size()]
			k = 0
			continue
		if g.car == null:
			print("LONG out at ", f, " ", g.mode)
			break
		var at: Vector3 = g.car.global_position
		var to: Vector3 = p[k + 1]
		var d: Vector3 = (to - at) * Vector3(1, 0, 1)
		if d.length() < 2.0:
			k += 1
			continue
		if d.length() > 120.0:
			g.car.global_position = p[k] + Vector3(0, 0.4, 0)
		d = d.normalized()
		g.car.global_basis = Basis(Vector3.UP, atan2(d.x, d.z))
		g.car.linear_velocity = d * 20.0 + Vector3(0, minf(0.0, g.car.linear_velocity.y), 0)
		await process_frame
		var t1: int = Time.get_ticks_usec()
		g.S["hp"] = 100.0
		if t1 - t0 > 9000:
			var m: Array = []
			for z in g.pf:
				if g.pf[z] > 1000:
					m.append("%s %.1f" % [z, g.pf[z] / 1000.0])
			worst.append([(t1 - t0) / 1000, f, g.life.folk.size(), m])
		t0 = t1
		g.pf.clear()
	RenderingServer.render_loop_enabled = true
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for z in worst.slice(0, 45):
		print("LONG ", z)
	print("LONG count ", worst.size())
	p_vram()


# منو ماخذ ذاكرة الصور
func p_vram() -> void:
	print("VRAM total ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), " buf ", int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0))
	var seen: Dictionary = {}
	var F: GDScript = load("res://folk.gd")
	for k in F.texs:
		seen[F.texs[k]] = "folk " + str(k)
	var todo: Array = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var ms: Array = []
		if n is GeometryInstance3D:
			ms.append(n.material_override)
			var me: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh != null else null)
			if me != null:
				for i in me.get_surface_count():
					ms.append(me.surface_get_material(i))
		for m in ms:
			if m == null:
				continue
			for pr in m.get_property_list():
				if pr["type"] == TYPE_OBJECT:
					var x: Variant = m.get(pr["name"])
					if x is Texture and not seen.has(x):
						seen[x] = "%s %s %s" % [n.name, pr["name"], x.resource_path]
	var o: Array = []
	for x in seen:
		if x is ImageTexture or x is CompressedTexture2D or x is PortableCompressedTexture2D:
			var im: Image = x.get_image()
			if im != null:
				o.append([im.get_data_size() / 1048576.0, "%dx%d f%d %s" % [im.get_width(), im.get_height(), im.get_format(), seen[x]]])
		elif x is Texture2DArray:
			o.append([x.get_width() * x.get_height() * x.get_layers() * 4 / 1048576.0, "array %dx%dx%d f%d %s" % [x.get_width(), x.get_height(), x.get_layers(), x.get_format(), seen[x]]])
	o.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var su: float = 0.0
	for z in o:
		su += z[0]
	print("VRAM found ", su, " of ", o.size())
	for z in o.slice(0, 40):
		print("VRAM ", snappedf(z[0], 0.1), " ", z[1])


# لاعب ثاني على نت تعبان: تأخير يتغير، رسائل تضيع وتوصل بغير ترتيبها. الحركة لازم تبقى ناعمة والاسم لازگ
func p_net() -> void:
	g.ui.close()
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	g.life.add_t = 9999.0
	var N: Node = g.net
	var c0: Vector3 = g.home()
	var id: String = "aabbccdd77"
	N._hear("w", {"i": id, "pid": "aabbccddee77", "u": 1, "n": "علاوي", "l": 3, "w": {"g": "m", "b": "m1", "skin": 2, "hair": "short02", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "top": "t1", "bot": "b1", "shoes": "h1"}, "c": {"k": "sedan", "c": "c9ced2", "m": {}}})
	RenderingServer.render_loop_enabled = false
	for z in [["run good", 0, 5.2, 0.05, 0.03, 0.0], ["run bad", 0, 5.2, 0.12, 0.22, 0.10], ["car good", 1, 22.0, 0.05, 0.03, 0.0], ["car bad", 1, 22.0, 0.12, 0.22, 0.10], ["car awful", 1, 22.0, 0.20, 0.45, 0.20]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var v: float = z[2]
		var r: float = 9.0 if z[1] == 0 else 45.0
		var way := func(t: float) -> Array:
			var a: float = t * v / r
			return [c0 + Vector3(cos(a) * r, 0.15, sin(a) * r), atan2(-sin(a), cos(a))]
		var fly: Array = []
		var t0: float = 500.0
		var now: float = t0
		var fr: int = 0
		N.clock = t0
		var next: float = t0
		var seen: Array = []
		var tag: float = 0.0
		var hold: int = 0
		while now < t0 + 14.0:
			fr += 1
			now += 1.0 / 30.0
			N.clock = now
			if N.clock >= next:
				next += 0.16
				var w: Array = way.call(next)
				var q := Quaternion(Vector3.UP, w[1])
				if rng.randf() >= z[5]:
					fly.append([N.clock + z[3] + rng.randf() * z[4], {"i": id, "s": [z[1], snappedf(w[0].x, 0.01), 0.15, snappedf(w[0].z, 0.01), snappedf(w[1], 0.01), v, 0.0, snappedf(q.y, 0.001), 0.0, snappedf(q.w, 0.001), 0.0, ""], "t": snappedf(next, 0.01)}])
			for y in fly.duplicate():
				if N.clock >= y[0]:
					N._hear("p", y[1])
					fly.erase(y)
			N._move(1.0 / 30.0)
			if fr % 3 == 0 or fr < 60:
				await process_frame
				N.clock = now
			var o: Dictionary = N.others.get(id, {})
			if N.clock > t0 + 4.0 and not o.is_empty():
				seen.append([N.clock, o["at"]])
				if z[1] == 0 and o["man"] != null:
					var hp: Vector3 = o["man"].sk.global_transform * o["man"].sk.get_bone_global_pose(5).origin
					tag = maxf(tag, Vector2(o["tag"].global_position.x - hp.x, o["tag"].global_position.z - hp.z).length())
		# السرعة الظاهرة كل عُشر ثانية مقارنة بالحقيقية، وشگد بعيد عن الخط
		var worst: float = 0.0
		var sum: float = 0.0
		var n: int = 0
		var off: float = 0.0
		var i: int = 0
		for k in range(1, seen.size()):
			off = maxf(off, absf(Vector2(seen[k][1].x - c0.x, seen[k][1].z - c0.z).length() - r))
			if seen[k][0] - seen[i][0] >= 0.1:
				var e: float = absf((seen[k][1] as Vector3).distance_to(seen[i][1]) / (seen[k][0] - seen[i][0]) - v) / v
				worst = maxf(worst, e)
				sum += e
				n += 1
				i = k
		say("net " + z[0], worst < (0.25 if z[4] < 0.1 else 0.6) and sum / maxi(n, 1) < 0.10 and off < (0.6 if z[5] < 0.15 else 0.9) and tag < 0.03, {"worst": snappedf(worst, 0.01), "mean": snappedf(sum / maxi(n, 1), 0.001), "off": snappedf(off, 0.01), "tag": snappedf(tag, 0.001), "n": n})
		N._gone(id)
		await wait(0.2)
		N._hear("w", {"i": id, "pid": "aabbccddee77", "u": 1, "n": "علاوي", "l": 3, "w": {"g": "m", "b": "m1", "skin": 2, "hair": "short02", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "top": "t1", "bot": "b1", "shoes": "h1"}, "c": {"k": "sedan", "c": "c9ced2", "m": {}}})
	N._gone(id)
	RenderingServer.render_loop_enabled = true


# تصليحات 29/12: المحرك المطفي، المقاعد، الراديو، الدخان، والأسماء
func p_fix() -> void:
	g.ui.close()
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	g.life.add_t = 9999.0
	g.world.hour = 11.0
	var c: Array = g.free_curb(g.home())
	var q: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"].append(q)
	var b: Node3D = g.spawn_car(q, c[0] + Vector3(0, 0.3, 0), c[1])
	await wait(1.0)
	for s in 4:
		g.put_me(b.global_transform * Vector3(float(g.Cars.DATA["sedan"]["side"]), 0.1, 0.0), c[1])
		await wait(0.3)
		g._tap("ride")
		for i in 20:
			await wait(0.3)
			if g.mode == "drive":
				break
		say("in %d" % s, g.mode == "drive", g.mode)
		if g.mode != "drive":
			return
		if s == 0:
			# محرك مطفي
			await wait(0.5)
			g._tap("w_eng")
			var p0: Vector3 = b.global_position
			for k in ["gas", "brake"]:
				g.pad.held = {k: true}
				await wait(1.5)
			say("engine off does nothing", b.dead and b.global_position.distance_to(p0) < 0.08, [b.dead, b.global_position.distance_to(p0)])
			await shot("fix_off")
			g.pad.held = {}
			g._tap("w_eng")
			# الراديو
			g.ui.radio()
			await wait(0.3)
			await shot("fix_radio")
			press("fm_1")
			await wait(1.0)
			await shot("fix_radio2")
			g.ui.close()
			var rp: AudioStreamPlayer = g.snd.loops["radio"]
			say("radio in car", rp.playing and rp.volume_db > -8.0, rp.volume_db)
			g.pad.wheel = "main"
			await wait(0.1)
			await shot("fix_wheel")
			say("radio in the wheel", g.pad.wheel_items().any(func(z: Array) -> bool: return z[0] == "w_radio"))
			g.pad.wheel = ""
			g.leave()
			for i in 20:
				await wait(0.3)
				if g.mode == "walk":
					break
			var vs: Array = []
			var f: Vector3 = b.global_basis.z
			for d in [2.5, 12.0, 24.0, 40.0]:
				g.put_me(b.global_position + f * d, c[1])
				await wait(1.6)
				vs.append(snappedf(rp.volume_db, 0.1) if rp.playing else -99.0)
			say("radio fades by distance", vs[0] > vs[1] + 3.0 and vs[1] > vs[2] + 3.0 and vs[3] < -30.0, vs)
			g.put_me(b.global_position + f * 5.0, c[1])
			await wait(1.6)
			say("radio comes back", rp.playing and rp.volume_db > -16.0, rp.volume_db)
			g.tunes.off()
			await wait(0.4)
			say("radio off", not rp.playing and g.fm < 0)
			continue
		g.ride.pick_seat(s - 1)
		await wait(0.4)
		var sp: Dictionary = g.pad.spots()
		say("no pedals in seat %d" % s, not sp.has("gas") and not sp.has("left") and sp.has("exit"), sp.keys())
		await shot("fix_seat_%d" % s)
		g.leave()
		await wait(0.5)
		var l: Vector3 = b.global_transform.affine_inverse() * g.me.global_position
		say("out at own door %d" % s, g.mode == "walk" and signf(l.x) == ([-1.0, -1.0, 1.0][s - 1]) and (l.z < -0.2 if s > 1 else l.z > -0.6), l)
		await shot("fix_out_%d" % s)
	g.put_me(b.global_position + b.global_basis.z * 30.0, 0.0)
	await wait(0.6)
	g.ui.map()
	await wait(0.6)
	for z in g.ui.win.find_children("*", "Label", true, false):
		if z.text == "سيارتي":
			(z.get_parent().get_parent() as Button).pressed.emit()
	await wait(0.4)
	await shot("fix_map")
	say("arrow to my car", str(g.nav.goal.get("i", "")) == "car" and g.nav.arrows.visible_instance_count > 0, [g.nav.goal, g.nav.arrows.visible_instance_count])
	g.ui.close()
	await wait(0.5)
	await shot("fix_arrow")
	g.nav.stop()
	# اللوحة من قريب، بكاميرا ثانية
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 40.0
	pc.look_at_from_position(b.global_transform * Vector3(0.5, 1.15, -4.3), b.global_transform * Vector3(0, 0.75, -2.4))
	pc.make_current()
	await wait(0.4)
	await shot("fix_plate")
	g.cam.make_current()
	pc.queue_free()
	# الدخان: فوگ البنيد وما يوصل للجام
	g.put_me(b.global_transform * Vector3(float(g.Cars.DATA["sedan"]["side"]), 0.1, 0.0), c[1])
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	q["e"] = 0.15
	var best: Array = []
	for e in g.nav.edges:
		for i in e["p"].size() - 1:
			var a: Vector3 = e["p"][i]
			var z: Vector3 = e["p"][i + 1]
			if best.is_empty() or a.distance_to(z) > best[2]:
				best = [a, z, a.distance_to(z)]
	var dr: Vector3 = (best[1] - best[0]).normalized()
	g.world.stream(best[0], true)
	b.global_transform = Transform3D(Basis(Vector3.UP, atan2(dr.x, dr.z)), best[0] + dr * 4.0 + Vector3(0, 0.3, 0))
	b.linear_velocity = Vector3.ZERO
	b.reset_physics_interpolation()
	await wait(2.0)
	await shot("fix_smoke_0")
	var worst: float = 9.0
	for i in 90:
		b.linear_velocity = dr * 14.0
		await process_frame
		for z in g.sm_p:
			if z[2] < float(z[6]) and z.size() > 9:
				worst = minf(worst, (b.get_global_transform_interpolated().affine_inverse() * Vector3(z[0])).z)
	await shot("fix_smoke_1")
	q["e"] = 0.0
	await wait(2.0)
	await shot("fix_smoke_2")
	say("smoke stays on the hood", worst > 0.2, worst)


# الماطور: ما ينقلب، ما يطير، ما يبطّي باللفة، الواگف يبقى واگف، والإيد على المقود
func p_moto() -> void:
	g.ui.close()
	g.S["lic"] = {"car": 1, "moto": 1, "bike": 1, "truck": 1, "taxi": 1}
	g.world.hour = 11.0
	for q in g.life.tr:
		q["n"].queue_free()
	g.life.tr.clear()
	g.life.add_t = 9999.0
	var best: Array = []
	for e in g.nav.edges:
		for i in e["p"].size() - 1:
			var a: Vector3 = e["p"][i]
			var b: Vector3 = e["p"][i + 1]
			if best.is_empty() or a.distance_to(b) > best[2]:
				best = [a, b, a.distance_to(b)]
	var d: Vector3 = (best[1] - best[0]).normalized()
	var c0: Vector3 = best[0] + d * 6.0
	var yw: float = atan2(d.x, d.z)
	for k in ["chopper", "race", "tour", "scooter", "bike"]:
		var q: Dictionary = {"k": k, "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
		g.S["cars"].append(q)
		g.world.stream(c0, true)
		var b: Node3D = g.spawn_car(q, c0 + Vector3(0, 0.3, 0), yw)
		await wait(1.0)
		var p0: Vector3 = b.global_position
		await wait(1.5)
		say("parked still " + k, b.global_position.distance_to(p0) < 0.05 and b.global_basis.y.y > 0.98, [b.global_position - p0, b.global_basis.y.y])
		g.put_me(b.global_transform * Vector3(float(g.Cars.DATA[k]["side"]), 0.1, 0.0), yw)
		await wait(0.3)
		g._tap("ride")
		for i in 20:
			await wait(0.3)
			if g.mode == "drive":
				break
		say("in " + k, g.mode == "drive", g.mode)
		if g.mode != "drive":
			continue
		var up: float = 1.0
		var air: int = 0
		var gap: float = 0.0
		for z in [[1.0, 0.0, 70], [1.0, 1.0, 50], [1.0, -1.0, 90], [0.0, 1.0, 50], [1.0, 0.0, 40]]:
			g.bot = {"gas": z[0] * {"race": 0.3, "tour": 0.4}.get(k, 1.0), "steer": z[1]}
			RenderingServer.render_loop_enabled = false
			for i in int(z[2]):
				await process_frame
				if g.car == null:
					break
				up = minf(up, g.car.global_basis.y.y)
				var on: int = 0
				for w in g.car.wh:
					on += 1 if w["on"] else 0
				air += 1 if on < 3 else 0
		RenderingServer.render_loop_enabled = true
		say("never falls " + k, up > 0.90 and air < 12, [up, air])
		# لفة ثابتة بدون بانزين: السرعة ما تطيح
		car_to(c0, yw)
		g.bot = {"gas": 0.0}
		await wait(0.4)
		var s0: float = 7.0 if k == "bike" else 14.0
		g.car.linear_velocity = d * s0
		var y0: float = yw
		for z in [0.35, -0.7, 0.35]:
			g.bot = {"gas": 0.0, "steer": signf(z)}
			await wait(absf(z))
		say("no brake in turn " + k, g.car.linear_velocity.length() > s0 * 0.80, [s0, g.car.linear_velocity.length()])
		car_to(c0, yw)
		await wait(0.4)
		g.car.linear_velocity = d * 8.0
		for sd in [1.0, -1.0]:
			g.bot = {"gas": 0.3, "steer": sd}
			await wait(0.45)
			var man: Node3D = g.car.model.get_meta("driver")
			for i in 2:
				var hb: int = man.ARM_L + 2 if i == 0 else man.ARM_R + 2
				var h: Vector3 = man.sk.global_transform * man.sk.get_bone_global_pose(hb).origin
				gap = maxf(gap, h.distance_to(man.global_transform * Vector3(man.grips[i])))
			g.cy = g.car.global_rotation.y + (2.2 if sd > 0.0 else 0.0)
			g.idle_look = 0.0
			await shot("m_%s_%d" % [k, int(sd)])
		say("hands on bars " + k, gap < 0.14, gap)
		g.idle_look = 9.0
		g.bot = {"gas": 0.0, "brake": 1.0}
		await wait(1.6)
		g.bot = {}
		g.leave()
		await wait(3.0)
		b.queue_free()
		g.fleet.erase(b)
	# السيارة: الإيدين ويه الستيرن، والكاميرا أعلى
	var qs: Dictionary = {"k": "roadster", "c": "24435f", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	g.S["cars"].append(qs)
	var c: Node3D = g.spawn_car(qs, c0 + Vector3(0, 0.3, 0), yw)
	await wait(1.0)
	g.put_me(c.global_transform * Vector3(2.0, 0.1, 0.2), yw)
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	g.bot = {"gas": 0.6}
	await wait(1.5)
	await shot("m_car_cam")
	g.bot = {"gas": 0.2, "steer": 1.0}
	await wait(0.5)
	g.cy = c.global_rotation.y + 2.5
	g.cp = -0.45
	g.idle_look = 0.0
	await shot("m_car_wheel")
	g.bot = {"brake": 1.0}
	await wait(3.0)
	g.bot = {}
	g.leave()
	await wait(3.5)


# الوقت والطقس واحد عند الكل، والمطر برّه بس
func p_sky() -> void:
	g.ui.close()
	g.hold = false
	var t0: float = g.now_s()
	g.world.hour = 3.0
	await wait(0.5)
	say("same hour for all", absf(angle_difference(g.world.hour / 24.0 * TAU, g.hour_at(g.now_s()) / 24.0 * TAU)) < 0.01, [g.world.hour, g.hour_at(t0)])
	say("server date read", (func() -> bool:
		g.server_time(PackedStringArray(["Server: x", "Date: Tue, 29 Dec 2026 08:50:00 GMT"]))
		var ok: bool = absf(Time.get_unix_time_from_system() + g.off_to - 1798534200.0) < 1.0 and g.synced
		g.off_s = 0.0
		g.off_to = 0.0
		g.synced = false
		return ok).call())
	var n: Dictionary = {"clear": 0, "cloud": 0, "rain": 0}
	for z in 2000:
		n[g.weather_at(z * 300.0 + 5.0)] += 1
	say("always clear", n["rain"] == 0 and n["cloud"] == 0, n)
	# لاعب ثاني ساعته من السيرفر، وجهازي متأخر
	g.net._hear("w", {"i": "aaaa000001", "pid": "aaaa0000aaaa", "sv": 1, "t": Time.get_unix_time_from_system() + 4000.0, "n": "س", "l": 2, "w": {}, "c": {}})
	say("clock from other player", absf(g.off_to - 4000.0) < 0.5, g.off_to)
	g.net._gone("aaaa000001")
	g.look()
	g.ui.pg.wr = g.S["wear"].duplicate(true)
	g.ui.pg.cat = "top"
	g.ui.pg.wear()
	await wait(1.6)
	say("no rain in wardrobe", not g.rain.visible and not g.rain.emitting)
	await shot("s_ward")
	g.ui.close()
	await wait(1.0)
	g.room.src = "res://rt%d.bin"
	g.room.jobs.clear()
	g.room.enter(g.nearest_spot("hotel", g.here()), 101)
	await wait(2.0)
	say("no rain in room", g.mode == "room" and not g.rain.visible, g.mode)
	g.room.leave()
	await wait(1.6)
	g.me.act("dn_hip")
	await wait(14.0)
	say("keeps dancing", g.me.act_on == "dn_hip", g.me.act_on)
	g.me.act_stop()
	g.off_s = 0.0
	g.off_to = 0.0
	g.hold = true


func p_dent() -> void:
	g.ui.close()
	var c: Array = g.free_curb(g.home())
	var q0: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}
	var b: Node3D = g.spawn_car(q0, c[0] + Vector3(0, 0.2, 0), c[1])
	await wait(0.8)
	g.put_me(c[0] + Vector3(3.2, 0.1, 0), 0.0)
	b.queue_free()
	g.fleet.erase(b)
	await wait(0.2)
	# سيارة وحش: النزول والكاميرا
	var q: Dictionary = {"k": "sedan", "c": "24435f", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 3, "r": 2, "t": 1, "s": 2, "n": 0}}
	g.S["cars"].append(q)
	var m: Node3D = g.spawn_car(q, c[0] + Vector3(0, 0.2, 0), c[1])
	await wait(1.0)
	g.put_me(m.global_transform * Vector3(2.0, 0.1, 0.3), 0.0)
	await wait(0.3)
	g._tap("ride")
	for i in 20:
		await wait(0.3)
		if g.mode == "drive":
			break
	await wait(1.2)
	await shot("88_high")
	g._tap("exit")
	for i in 4:
		await wait(0.42)
		await shot("88_out%d" % i)
	await wait(1.5)
	say("leaves high car", g.mode == "walk" and g.me.global_position.y < 0.6, [g.mode, g.me.global_position.y])


func p_ui() -> void:
	g.ui.close()
	g.net.log_l = [["سيف", "هلو شباب منو يتسابق؟", false], ["Ali", "اني جاي للكورنيش", true], ["نور", "انتظروني دقيقة أصبغ سيارتي", false]]
	g.ui.mini_chat()
	await wait(0.4)
	await shot("89_chat")
	g.ui.acts()
	await wait(0.3)
	await shot("89_acts")
	g.ui.close()
	g.acc.st = "in"
	g.acc.tok = {"prov": "discord", "name": "Ali", "uid": "x", "access": "", "refresh": "", "till": 0.0}
	g.ui.account("")
	await wait(0.3)
	await shot("89_acc")
	say("other provider asks", press("google") and g.ui.kind == "ask")
	await shot("89_acc2")
	g.ui.wipe_ask()
	await wait(0.2)
	await shot("89_wipe")
	g.acc.st = "guest"
	g.acc.tok = {}
	g.ui.cities()
	await wait(0.3)
	await shot("89_city")
	g.ui.close()


var punch_gap: Array = []


func p_box() -> void:
	g.me.punched.connect(func() -> void:
		if g.life.folk.is_empty():
			return
		var m: Node3D = g.me
		var o: Vector3 = g.life.folk[0]["n"].global_position
		punch_gap = [snappedf((o - m.global_position).length(), 0.01)]
		for a in [m.ARM_L, m.ARM_R]:
			var h: Vector3 = (m.sk.global_transform * m.sk.get_bone_global_pose(a + 2)).origin
			punch_gap.append(snappedf((h - m.global_position).dot(m.fwd()), 0.01)))
	g.ui.close()
	var c: Array = g.free_curb(g.home())
	var o := Vector3(-cos(c[1]), 0, sin(c[1]))
	g.put_me(c[0] + o * 9.0 + Vector3(0, 0.1, 0), c[1])
	if g.life.folk.is_empty():
		g.life._spawn_folk()
	var q: Dictionary = g.life.folk[0]
	q["n"].global_position = g.me.global_position + g.me.fwd() * 1.7
	q["hits"] = 0
	q["on"] = "stand"
	q["t"] = 9.0
	g.cy = c[1] + PI / 2.0
	g.cp = -0.05
	await wait(1.0)
	for n in 3:
		q["on"] = "stand"
		q["t"] = 9.0
		g._tap("hit")
		for i in 6:
			await wait(0.08)
			await shot("86_box%d%d" % [n, i])
		say("fist gap %d" % n, true, [punch_gap])
		say("hit lands %d" % n, int(q["hits"]) == n + 1 or n == 2 and q["n"].mode != "walk", [q["hits"], g.me.act_on])
	await wait(1.4)
	say("back to idle", g.me.act_on == "" and g.me.lock == "", g.me.act_on)
	# الملابس: تتغير على الجسم من يختارها، حتى لو الدور مسدود
	g.put_me(g.home(), 0.0)
	g.ui.gate.closet()
	await wait(0.6)
	var F: GDScript = load("res://folk.gd")
	for i in 3:
		F.mesh(F.anyone(900 + i), 0, false)
	g.ui.pg.mine = false
	for k in ["j2", "iq1"]:
		g.ui.pg.choose(k)
		await wait(1.6)
		var m: Node = g.stage.get_child(0)
		say("shows " + k, str(m.look["mh"]["top"]) == str(g.Data.piece(k)[6]), m.look["mh"]["top"])
		await shot("86_try_" + k)
	# شريط الوجه: يتغير وهو يسحب، بدون ما يرفع إصبعه
	g.ui.pg.f_tab = "face"
	g.ui.pg.face()
	await wait(0.5)
	var sl: HSlider = g.ui.win.find_child("s_noseLength", true, false)
	say("face slider", sl != null)
	if sl != null:
		var seen := {}
		for i in 30:
			sl.value = -1.0 + i * 0.066
			await wait(0.05)
			seen[str(g.stage.get_child(0).look["mh"]["face"].get("noseLength", 0.0))] = true
		say("face moves while dragging", seen.size() >= 3, seen.keys())
		await wait(1.2)
		say("face ends right", absf(float(g.stage.get_child(0).look["mh"]["face"].get("noseLength", 0.0)) - sl.value) < 0.06, sl.value)
		await shot("88_nose")
	# شكلي: الشعر واللحية تبين قبل الحفظ
	g.ui.pg.face()
	await wait(0.4)
	for z in [["hair", "afro01"], ["hair", ""], ["beard", g.Data.BEARDS[1][0]]]:
		g.ui.pg.wr[z[0]] = z[1]
		g.ui.pg._redo()
		await wait(1.2)
		await shot("87_face_%s_%s" % z)
	g.ui.close()


func p_room() -> void:
	g.ui.close()
	var s: Dictionary = g.nearest_spot("hotel", g.here())
	for n in [101, 301]:
		g.room.src = "res://rt%d.bin" if n == 101 else "res://data/room%d.bin"
		g.room.jobs.clear()
		g.room.warm(1 if n < 300 else 2)
		await wait(1.0)
		var t0: int = Time.get_ticks_msec()
		g.room._build(1 if n < 300 else 2)
		print("ROOM build ms ", Time.get_ticks_msec() - t0)
		g.room.enter(s, n)
		await wait(1.8)
		await shot("31_room%d" % n)
		say("room meshes %d" % n, g.room.n.get_children().any(func(c: Node) -> bool: return c is MeshInstance3D and c.mesh is ArrayMesh), g.room.n.get_child_count())
		g.room.leave()
		await wait(1.6)


func p_gate() -> void:
	# حفظ قديم ما بيه تقدم: يبدي بالشكل والمشهد. والي عنده تقدم ما ينلمس
	var keep: Dictionary = g.S
	var old := {"cars": [{"k": "sedan", "c": "c9ced2", "f": 0.8}], "money": 6000, "lvl": 1, "jobs": 0, "made": true, "set": {"fps": 30}}
	say("untouched starts story", not g.take_state(old) and int(g.S["tale"]) == 0 and not g.S["made"] and int(g.S["set"]["fps"]) == 30, g.S["tale"])
	old["jobs"] = 3
	say("progress kept", g.take_state(old) and g.S["made"] and int(g.S["tale"]) == -1, g.S["tale"])
	g.S = keep
	# اللعبة انسدت وهو بالمتصفح: من تنفتح تكمل الدخول
	var was: String = g.acc.st
	g.acc.st = "guest"
	g.acc.prov = "google"
	g.acc.login_url("google")
	var key: String = g.acc.gate
	var B: Node = g.acc.get_script().new()
	B.game = null
	B.setup()
	say("login resumes", B.st == "wait" and B.gate == key and B.code_v == g.acc.code_v and B.prov == "google", B.st)
	B.game = g
	var asked := []
	B.fake = func(p: String, b: Dictionary, _a: bool) -> Array:
		asked.append(p)
		return [200, {"code": "abc"}] if p.contains("v1/login") else ([200, {"access_token": "a", "refresh_token": "r", "user": {"id": "u"}}] if p.contains("pkce") else [500, null])
	await B._poll()
	say("code fetched", asked.size() >= 2 and asked[1].contains("pkce"), asked)
	B.free()
	g.acc.stop_wait()
	g.acc._wait_keep(false)
	g.acc.st = was
	g.acc._keep()
	g.ui.close()
	g.mode = "walk"
	var c: Array = g.S["cars"]
	g.mode = "menu"
	g.S["cars"] = c.slice(0, 1) + [{"k": "race", "c": "1f5e3a", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.5, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}}]
	g.acc.st = "in"
	g.acc.tok = {"prov": "discord", "name": "ali_2001", "uid": "x", "access": "", "refresh": "", "till": 0.0}
	g.Account.just = "Discord"
	g.ui.title()
	await wait(1.2)
	await shot("90_in")
	press("acc")
	await wait(0.2)
	await shot("90_pop")
	say("swap", press("swap"))
	await wait(0.2)
	await shot("90_bye")
	press("no")
	g.acc.st = "guest"
	g.acc.tok = {}
	g.ui.title()
	g.ui.gate.providers("")
	await wait(0.3)
	await shot("90_prov")
	g.ui.gate.wait_("جاري تسجيل الدخول...")
	await wait(0.3)
	await shot("90_wait")
	for q in 3:
		g.S["set"].merge({"q": q, "res": q, "sh": q, "far": [0.7, 1.0, 1.2][q], "aa": q > 0, "glow": q == 2}, true)
		g.apply_settings()
		g.ui.gate.shown = ""
		g.ui.title()
		g.ui.win.visible = false
		await wait(1.2)
		await shot("q%d" % q)
	g.S["set"].merge({"q": 1, "res": 1, "sh": 1, "far": 1.0, "aa": true, "glow": false}, true)
	g.apply_settings()
	g.ui.title()
	g.ui.win.visible = false
	await wait(2.0)
	await shot("hero")
	g.S["cur"] = 1
	g.net.log_l = [["سيف", "الي يريد تكسي يجي للكورنيش", false], ["نور", "منو يتسابق؟", false]]
	g.quest.count("job", 6)
	g.ui.gate.lobby()
	await wait(1.6)
	await shot("90_lobby")
	press("lb_task")
	await wait(0.2)
	say("lobby tasks", g.ui.kind == "tasks")
	press("close")
	say("back to lobby", g.ui.kind == "lobby", g.ui.kind)
	press("l_news")
	await wait(0.2)
	await shot("90_news")
	g.ui.gate.lobby()
	press("lb_wear")
	await wait(0.8)
	await shot("90_closet")
	g.ui.pg.choose("b1")
	press("close")
	await wait(0.4)
	say("closet back to lobby", g.ui.kind == "lobby" and g.stage == null, g.ui.kind)
	press("l_guide")
	await wait(0.2)
	press("close")
	say("guide back to lobby", g.ui.kind == "lobby", g.ui.kind)
	g.live.next = {"n": 5, "f": "x", "z": 20000000}
	g.ui.gate.update_page(5, "شخصيات جديدة، ماطورات، قصة رجل الظل، وشاشات جديدة")
	g.ui.gate.update_bar(0.46, "8.9 من 19.4 ميگا")
	await wait(0.2)
	await shot("90_update")
	g.ui.gate.update_fail(func() -> void: pass)
	await wait(0.2)
	await shot("90_updfail")
	g.live.next = {}
	g.ui.bar = null
	g.ui.loading(0.6)
	await wait(0.2)
	await shot("90_loading")
	g.ui.title()
	g.ui.gate.scene("lobby")
	for t in ["screen", "ctl", "snd", "me", "more"]:
		g.ui.settings(t)
		await wait(0.2)
		await shot("91_" + t)
	g.ui.settings("ctl")
	press("s_bar")
	await wait(0.2)
	say("steer bar", str(g.S["set"]["steer"]) == "bar" and g.pad.steer_k == "bar")
	g.S["cur"] = 0
	g.ui.play()
	await wait(1.6)
	say("enter from lobby", g.mode == "walk", g.mode)
	if g.mode == "walk":
		var b: Node3D = g.fleet[0]
		g.car = b
		g._drive_on()
		await wait(0.4)
		await shot("92_bar")
		g.S["set"]["steer"] = "stick"
		g.apply_settings()
		await wait(0.2)
		await shot("92_stick")
		g.S["set"]["steer"] = "btn"
		g.apply_settings()
		g.leave()
		await wait(5.0)
		g.pad.visible = true
		g.S["set"].merge({"q": 1, "res": 1, "sh": 1, "far": 1.0, "aa": true, "glow": false}, true)
		g.apply_settings()


# يمشي بالمشهد جملة جملة: صورة بنص كل خطوة، والحلگ لازم يتحرك وقت الكلام ويوگف بعده
func film_run(pre: String) -> void:
	var f: Node3D = g.tale.film
	var n: int = 0
	var mute: Array = []
	while f != null and f.on and n < 60:
		var k: int = f.i
		var s: Dictionary = f.steps[k]
		var mx: float = 0.0
		var half: bool = false
		var fr: int = 0
		RenderingServer.render_loop_enabled = false
		while f.on and f.i == k and fr < 900:
			await process_frame
			fr += 1
			var m: Node3D = f.cast.get(f.talker)
			if m != null and s.has("say"):
				mx = maxf(mx, m.say_s)
			var at: Array = [0.55] if s.has("say") else [0.3, 0.62, 0.93]
			for z in at.size():
				if not half and fr == int(float(at[z]) * f.len_s * 60.0):
					RenderingServer.render_loop_enabled = true
					await shot("%s_%02d%s" % [pre, k, "abc"[z]])
					RenderingServer.render_loop_enabled = false
			if f.said and f.go != null and f.go.visible:
				f.tap()
		if s.has("say") and mx < 0.2:
			mute.append([s["say"], mx])
		n += 1
	RenderingServer.render_loop_enabled = true
	say("film %s all talk" % pre, mute.is_empty() and n > 0, [n, mute])


func p_tale() -> void:
	g.ui.close()
	g.S["cars"] = []
	for c in g.fleet.duplicate():
		g.fleet.erase(c)
		c.queue_free()
	g.S["tale"] = 0
	g.S["free"] = true
	g.S["money"] = 10
	g.S["jobs"] = 0
	g.put_me(g.home(), 0.0)
	g.tale.begin()
	await wait(0.8)
	await shot("93_face")
	say("face first", press("put"))
	await wait(0.4)
	var e: Node = g.ui.win.find_child("nick", true, false)
	say("asks name", e != null)
	if e != null:
		e.text = "علاوي"
	await shot("93_name")
	press("ok")
	await wait(1.4)
	say("cut starts", g.tale.on == "cut", g.tale.on)
	await film_run("93")
	await wait(1.6)
	say("lesson", g.tale.on == "lesson" and g.mode == "drive", [g.tale.on, g.mode])
	await shot("94_gas")
	g.bot = {"gas": 1.0}
	for i in 40:
		await wait(0.1)
		if g.tale.ls > 0:
			break
	say("gas ok", g.tale.ls == 1, g.tale.ls)
	g.bot = {"gas": 0.2, "teach": "right"}
	await wait(1.0)
	g.bot = {"gas": 0.2, "teach": "left"}
	await wait(1.0)
	say("turns ok", g.tale.ls == 3, g.tale.ls)
	await shot("94_hand")
	g.bot = {"hand": true}
	for i in 60:
		await wait(0.1)
		if g.tale.ls > 3:
			break
	say("hand ok", g.tale.ls == 4, g.tale.ls)
	g.bot = {"brake": 1.0}
	await wait(2.0)
	say("reverse ok", g.tale.ls == 5, g.tale.ls)
	g.bot = {}
	await shot("94_horn")
	g._tap("horn")
	await wait(0.6)
	say("lesson done", int(g.S["tale"]) == 2 and int(g.S["money"]) == 20, [g.S["tale"], g.S["money"]])
	await wait(1.0)
	await film_run("94")
	await wait(1.6)
	say("tour starts", g.tale.on == "" and not g.nav.goal.is_empty(), [g.tale.on, g.nav.goal])
	await shot("95_tour")
	g.leave()
	await wait(6.0)
	var s: Dictionary = g.nearest_spot("clothes", g.here())
	g.put_me(Vector3(s["p"][0], 0.2, s["p"][1]), 0.0)
	await wait(1.0)
	g.ui.pg.choose("j2")
	press("add")
	await wait(0.4)
	await shot("95_free")
	say("free outfit", g.ui.pg._sum()[0] == 0, g.ui.pg._sum())
	g.ui.pg.cart = []
	g.ui.pg.choose("t2")
	press("add")
	say("first is gift", g.ui.pg._sum()[0] == 0, g.ui.pg._sum())
	press("cart")
	press("buy")
	await wait(0.4)
	say("gift taken", not g.S["free"] and "t2" in g.S["have"], g.S["have"])
	g.ui.close()
	await wait(0.4)
	say("next stop", int(g.S["tale"]) == 3, g.S["tale"])
	await shot("95_next")
	# يشتري سيارته: يرجّع سيارة رجل الظل
	g.S["tale"] = -1
	g.S["cars"].append({"k": "suv", "c": "9aa1a8", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 1, "s": 0, "n": 0}})
	await wait(0.4)
	say("asks back", g.tale.note_k == "back")
	g.call_car(0)
	await wait(0.5)
	g.car = g.fleet[0]
	g._drive_on()
	await wait(0.4)
	var c: Array = g.nav.curb(g.home())
	g.car.global_position = c[0] + Vector3(0, 0.3, 0)
	g.car.linear_velocity = Vector3.ZERO
	await wait(2.4)
	await shot("96_back")
	say("gave back", g.tale.lent().is_empty() and g.mode == "walk", [g.S["cars"].size(), g.mode])
	await wait(7.0)
	say("story closed", g.tale.on == "", g.tale.on)


func _pal(id: String, nm: String, at: Vector3, yw: float, act: String) -> void:
	var N: Node = g.net
	N._hear("w", {"i": id, "pid": "aabbccddeeff", "u": 1, "n": nm, "l": 4, "w": {"g": "m", "b": "m0", "top": "iq1", "hat": "ish1", "shoes": "h7", "beard": "full"}, "c": {}})
	N._hear("p", {"i": id, "s": [0, at.x, at.y, at.z, yw, 0.0, 0, 0, 0, 1, 0.0, act], "t": N.clock})


func _pal_run(id: String, at: Vector3, yw: float, act: String, sec: float) -> void:
	for i in int(sec / 0.1):
		_pal(id, "سيف", at, yw, act)
		g.net._move(0.1)
		await wait(0.1)


# لاعب ثاني يركض: ينضرب، وبعدها لازم يكمل ركض مو يزحلگ بوگفة الضربة
func p_hurt() -> void:
	g.ui.close()
	var N: Node = g.net
	var id := "abcdef0777"
	g.put_me(g.home(), 0.6)
	g.cy = 0.6
	await wait(0.4)
	var f := Vector3(sin(0.6), 0, cos(0.6))
	var o0: Vector3 = g.me.global_position + f * 3.0
	var side := Vector3(f.z, 0, -f.x)
	var ck: Array = [N.clock]
	var run := func(a: Vector3, d: Vector3, v: float, act: String, sec: float) -> Vector3:
		var p: Vector3 = a
		var t: float = 0.0
		while t < sec:
			N.clock = ck[0]
			N._hear("w", {"i": id, "pid": "aabbccddee77", "u": 1, "n": "كاظم", "l": 1, "w": {"g": "m", "b": "m0", "top": "t2", "bot": "b1", "shoes": "h1"}, "c": {}})
			N._hear("p", {"i": id, "s": [0, p.x, p.y, p.z, atan2(d.x, d.z), v, 0, 0, 0, 1, 0.0, act], "t": N.clock})
			var z: float = 0.0
			while z < 0.12:
				await g.get_tree().process_frame
				var dt: float = g.get_process_delta_time()
				# بالفحص الساعة الحقيقية أسرع من وقت اللعبة
				ck[0] += dt
				N.clock = ck[0]
				N._move(dt)
				z += dt
			p += d * v * z
			t += z
		return p
	var p: Vector3 = await run.call(o0 - side * 3.0, side, 3.0, "", 1.2)
	var h: Node = N.others[id]["man"]
	say("runs before", h._loco(h.clip), [h.clip, h.speed])
	N.strike(id, 3.0, f)
	p = await run.call(p, -side, 3.0, "", 1.2)
	say("runs after hit", h.act_on == "" and h._loco(h.clip), [h.act_on, h.lock, h.clip])
	await shot("98_hurt_run")
	N.strike(id, 3.0, f)
	p = await run.call(p, side, 0.0, "", 0.35)
	await shot("98_hurt_hit")
	p = await run.call(p, side, 0.0, "", 1.6)
	say("stands after hit", h.act_on == "" and h.clip.begins_with("idle"), [h.act_on, h.lock, h.clip])
	await shot("98_hurt_stand")
	p = await run.call(p, -f, 0.0, "box_j", 0.45)
	say("punch seen", h.act_on == "box_j", h.act_on)
	await shot("98_hurt_box")
	p = await run.call(p, -f, 0.0, "box_j", 1.2)
	say("punch once", h.act_on == "", h.act_on)
	p = await run.call(p, side, 3.0, "", 1.0)
	say("runs after punch", h._loco(h.clip), h.clip)
	h.toss()
	p = await run.call(p, -f, 0.0, "", 0.30)
	await shot("98_hurt_toss")
	p = await run.call(p, -f, 0.0, "", 0.9)
	say("throw ends", h.toss_t < 0.0, h.toss_t)
	N._gone(id)
	# واحد من الشارع
	if g.life.folk.is_empty():
		g.life._spawn_folk()
	var q: Dictionary = g.life.folk[0]
	q["n"].global_position = g.me.global_position + f * 2.5
	q["hits"] = 0
	g.life.struck(q, f, 1.0)
	await wait(1.6)
	say("walker free after hit", q["n"].act_on == "", q["n"].act_on)


func p_pals() -> void:
	g.ui.close()
	var N: Node = g.net
	var id := "abcdef0123"
	g.S["friends"] = []
	g.acc.st = "in"
	g.acc.tok = {"prov": "google", "name": "Ali", "uid": "x"}
	g.put_me(g.home(), 0.6)
	g.cy = 0.6
	await wait(0.4)
	var f := Vector3(sin(0.6), 0, cos(0.6))
	var at: Vector3 = g.me.global_position + f * 1.9
	await _pal_run(id, at, 0.6 + PI, "", 1.0)
	say("near buttons", g.net.around(5.0).size() == 1, g.pad.near)
	await shot("97_near")
	g.ui.pals.card(g.net.others.keys()[0])
	await wait(0.2)
	await shot("97_card")
	press("add")
	N._hear("f", {"i": id, "to": N.id, "st": "yes"})
	say("friend added", g.S["friends"].size() == 1, g.S["friends"])
	await _pal_run(id, at, 0.6 + PI, "dn_hip", 1.0)
	say("dance button", g.pad.near.any(func(q: Array) -> bool: return q[0] == "party"), g.pad.near)
	await shot("97_ask")
	g._tap("n_party")
	await _pal_run(id, at, 0.6 + PI, "dn_hip", 1.0)
	say("dance together", g.me.act_on == "dn_hip", g.me.act_on)
	await shot("97_dance")
	g.me.act_stop()
	g.ui.pals.open("now")
	await wait(0.2)
	await shot("97_list")
	g.ui.close()
	g.ui.pals.block(id)
	await _pal_run(id, at, 0.6 + PI, "", 0.4)
	say("blocked hidden", not N.others[id]["man"].visible)
	N._gone(id)
	g.S["blocks"] = []
	g.acc.st = "guest"
	g.acc.tok = {}


func p_toss() -> void:
	g.ui.close()
	var c: Array = g.free_curb(g.home())
	var o := Vector3(-cos(c[1]), 0, sin(c[1]))
	c[0] += o * 9.0
	g.put_me(c[0] + Vector3(0, 0.1, 0), c[1])
	g.cy = c[1]
	g.cp = -0.05
	g.S["sl"] = ["stone", "", "", "", ""]
	g.pad.slots_on = true
	await wait(0.2)
	await shot("98_pick")
	g.slot(0)
	await wait(0.8)
	await shot("98_hold")
	# شخص گدامه: الحجارة تصيبه
	for q in g.life.folk.duplicate():
		q["n"].global_position = g.me.global_position + g.me.fwd() * 9.0 + Vector3(0, 0, 0)
		q["on"] = "stand"
		q["t"] = 9.0
		break
	if g.life.folk.is_empty():
		g.life._spawn_folk()
	var q: Dictionary = g.life.folk[0]
	q["n"].global_position = g.me.global_position + g.me.fwd() * 9.0
	q["hits"] = 0
	q["on"] = "stand"
	q["t"] = 9.0
	var d: Vector3 = q["n"].global_position + Vector3(0, 1.1, 0) - g.cam.global_position
	g.cy = atan2(d.x, d.z)
	await wait(0.5)
	d = q["n"].global_position + Vector3(0, 1.1, 0) - g.cam.global_position
	g.cy = atan2(d.x, d.z)
	g.cp = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.2)
	print("FOLK ", q["n"].global_position, " me ", g.me.global_position, " aim ", g.stones.aim(), " vis ", q["n"].visible)
	g._tap("hit")
	await wait(0.32)
	await shot("98_throw")
	await wait(0.10)
	await shot("98_fly")
	await wait(1.2)
	say("stone hits", int(q["hits"]) >= 1, [q["hits"], g.stones.fly.size()])
	say("stone lands", g.stones.fly.size() > 0 and g.stones.fly[-1]["n"].linear_velocity.length() < 6.0)
	# على سيارة
	var b: Node3D = g.spawn_car(g.S["cars"][0], c[0] + Vector3(sin(c[1]), 0.02, cos(c[1])) * 12.0, c[1])
	await wait(0.6)
	d = b.global_position + Vector3(0, 0.8, 0) - g.cam.global_position
	g.cy = atan2(d.x, d.z)
	g.cp = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.6)
	print("CARHIT car ", b.global_position, " aim ", g.stones.aim(), " me ", g.me.global_position)
	g._tap("hit")
	await wait(1.6)
	g.slot(0)
	g.pad.slots_on = false


func p_iraq() -> void:
	g.ui.close()
	var F: GDScript = load("res://folk.gd")
	var l: Array = []
	var c: Array = g.free_curb(g.home())
	var f := Vector3(sin(c[1]), 0, cos(c[1]))
	var r := Vector3(cos(c[1]), 0, -sin(c[1]))
	var W: Array = [{"b": "m0", "skin": "m1", "hair": "short02", "hc": "17120f", "beard": "full", "top": "dish", "topc": "f2f2ee", "hat": "shem_r", "shoes": "shoes04"}, {"b": "m3", "skin": "m2", "hair": "", "hc": "17120f", "beard": "full", "top": "dish", "topc": "8d8f92", "hat": "shem_b", "shoes": "shoes04"}, {"b": "f0", "skin": "f1", "hair": "long01", "hc": "17120f", "top": "abaya", "hat": "hijab", "hatc": "17181b", "shoes": "shoes04"}, {"b": "f2", "skin": "f1", "hair": "long01", "hc": "17120f", "top": "abaya", "topc": "3a1420", "hat": "hijab", "hatc": "c9b79a", "shoes": "shoes04"}, {"b": "m1", "skin": "m1", "hair": "short01", "hc": "17120f", "beard": "stub", "top": "dish", "topc": "c9b48c", "hat": "ghutra", "hatc": "f4f4f2", "shoes": "shoes04"}]
	for i in W.size():
		var w: Dictionary = W[i]
		w.merge({"brow": "eyebrow001" if w["b"][0] == "m" else "eyebrow008", "eye": "brown", "face": {}})
		var k: Dictionary = g.look()
		k["mh"] = w
		k["g"] = w["b"][0]
		var m: Node3D = g.Man.new()
		m.lite = true
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		g.add_child(m)
		m.sync = false
		m.setup(k, 0)
		m.ready_up()
		m.global_position = c[0] + r * (float(i) - 2.0) * 0.95 + f * 3.2
		m.yaw = c[1] + PI
		m.rotation.y = m.yaw
		if i == 1 or i == 3:
			m.vel = 1.4
			m.state("walk")
		else:
			m.state("stop")
		l.append(m)
	g.me.visible = false
	g.put_me(c[0], c[1])
	g.cy = c[1]
	await wait(0.6)
	await shot("99_iraq")
	for m in l:
		m.fixed_lod = 1
		m.yaw += 2.4
		m.rotation.y = m.yaw
	await wait(0.4)
	await shot("99_iraq_b")
	for m in l:
		m.queue_free()
	g.me.visible = true


func parts() -> void:
	var w: String = FileAccess.get_file_as_string("res://want.txt")
	for k in w.split(" ", false):
		if k.strip_edges().begins_with("p:"):
			await part(k.strip_edges().substr(2))


# المستندات: كل شي داخل اطاره بلغة عربية، وزر الاغلاق يشتغل
func doc_test() -> void:
	g.ui.close()
	g.S["name"] = "ali"
	g.S["lic"] = {"car": 1798620679}
	g.lic.show_card("car", true)
	await wait(1.0)
	await shot("doc_fresh")
	var pc: Control = g.ui.win.find_child("card_in", true, false)
	var ph: Control = pc.get_child(0)
	say("photo in card", pc.get_global_rect().encloses(ph.get_global_rect()) and absf(ph.position.x - 30.0) < 1.0, [pc.get_global_rect(), ph.get_global_rect()])
	press("close")
	await wait(0.3)
	say("fresh card closes", g.ui.kind == "" and g.ui.win == null, g.ui.kind)
	for r in 2:
		g.lic.wallet()
		await wait(0.8)
		await shot("doc_wallet%d" % r)
		for k in ["id", "car", "moto", "big"]:
			var b: Control = g.ui.win.find_child("doc_" + k, true, false)
			var pr: Rect2 = b.get_parent().get_global_rect()
			var c: Control = b.find_child("card_in", true, false)
			say("pocket %s" % k, pr.encloses(b.get_global_rect()) and ((c != null) == (k in ["id", "car"])) and (c == null or absf(c.global_position.x - b.global_position.x - 24.0) < 2.0), [pr, b.get_global_rect(), c.get_global_rect() if c != null else null])
		press("doc_car")
		await wait(0.6)
		press("close")
		await wait(0.4)
		say("back to wallet", g.ui.kind == "wallet", g.ui.kind)
	g.ui.close()
	# فلوس التجربة مرة وحدة، وبس لحسابه
	var keep: Dictionary = g.S.duplicate(true)
	var d: Dictionary = keep.duplicate(true)
	d["money"] = 29
	d["tale"] = -1
	d["jobs"] = 3
	g.take_state(d)
	say("others get nothing", int(g.S["money"]) == 29, g.S["money"])
	g.S = keep


# صور قريبة للمسكات: التلقيم خطوة خطوة، الاستيرن، البار، الحضن
func p_grip() -> void:
	g.ui.close()
	g.world.hour = 10.0
	g.S["lvl"] = 15
	g.S["guns"] = {}
	g.S["ammo"] = {}
	g.S["sl"] = ["stone", "", "", "", ""]
	for k in ["g17", "ak47"]:
		g.guns.give(k, 60)
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.put_me(o, g.parks.LOTS[1][3] + PI)
	g.cy = g.me.yaw
	g.cp = -0.06
	await wait(0.8)
	g.pad.visible = false
	g.ui.visible = false
	var pc := Camera3D.new()
	g.add_child(pc)
	pc.fov = 30.0
	pc.near = 0.05
	fast(true)
	for k in ["ak47", "g17"]:
		g.guns.take(k)
		await wait(0.7)
		g.guns.aim_on = true
		await wait(0.9)
		var bs := Basis(Vector3.UP, g.me.aim_y)
		pc.make_current()
		pc.look_at_from_position(g.me.global_position + bs * Vector3(1.75, 1.55, 1.05), g.me.global_position + bs * Vector3(0.0, 1.28, 0.22))
		await shot("grip_%s_0" % k)
		g.guns.mine(k)["n"] = 5
		g.guns.load_gun()
		var n: int = 7
		var dt: float = float(g.Gun.G[k]["load"]) / float(n + 1)
		for i in n:
			await wait(dt - 0.05)
			await shot("grip_%s_%d" % [k, i + 1])
		await wait(1.2)
		g.guns.aim_on = false
	g.guns.take("")
	var l: Vector3 = o + Vector3(0, -0.25, 0)
	g.put_me(o + Vector3(12, 0, 0), 0.0)
	pc.near = 0.02
	pc.fov = 42.0
	for k in ["sedan", "sport", "race", "scooter"]:
		var c: Node3D = g.cars.make_player({"k": k, "c": "8a2430", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}, g.look(), 1)
		g.add_child(c)
		c.global_position = l
		for i in 20:
			g.Cars.roll(c, 0.0, 0.0, 6.0, true)
			await process_frame
		var d: Node3D = c.get_meta("driver")
		var p: Vector3 = d.global_position
		pc.make_current()
		if k in ["race", "scooter"]:
			pc.look_at_from_position(p + Vector3(1.5, 1.35, 1.2), p + Vector3(0, 0.75, 0.3))
		else:
			pc.look_at_from_position(p + Vector3(0.55, 1.12, -0.12), p + Vector3(-0.02, 0.62, 0.55))
		await shot("grip_z_%s" % k)
		c.queue_free()
	pc.fov = 34.0
	var a: Node3D = g.tale._actor(g.look())
	var b: Node3D = g.tale._actor(g.saga.l_sarmad())
	g.saga.hc = [l, Vector3(0, 0, 1)]
	for i in 150:
		g.saga.hug_step(a, b, i / 60.0)
		await process_frame
	for v in [Vector3(1.9, 1.55, 0.6), Vector3(0.7, 1.6, 1.9), Vector3(-1.9, 1.5, -0.5), Vector3(-0.6, 1.6, -1.9)]:
		pc.look_at_from_position(l + v, l + Vector3(0, 1.25, 0))
		await shot("grip_zh_%d" % int(v.x * 10 + 50))
	a.queue_free()
	b.queue_free()
	g.cam.make_current()
	g.pad.visible = true
	g.ui.visible = true


# صوت السيارة: صافي جوّه، مكتوم وهادي برّه، يرجع من يصعد، والقفل يطفيه
func p_snd() -> void:
	g.ui.close()
	g.S["lic"] = {"car": 1}
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.world.stream(o, true)
	var q: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}
	g.S["cars"] = [q]
	g.S["cur"] = 0
	var b: Node3D = g.spawn_car(q, o, 0.0)
	await wait(0.6)
	var hood: int = AudioServer.get_bus_index("hood")
	var idle: AudioStreamPlayer = g.snd.loops["idle"]
	var lv: Array = []
	for r in 2:
		g.put_me(b.global_transform * Vector3(2.0, 0.2, 0.2), 0.0)
		await wait(0.4)
		g._tap("ride")
		for i in 24:
			await wait(0.3)
			if g.mode == "drive":
				break
		await wait(1.6)
		say("inside clear", g.mode == "drive" and idle.playing and not AudioServer.is_bus_effect_enabled(hood, 0), [g.mode, idle.volume_db, g.open_k])
		lv.append(idle.volume_db)
		g._tap("exit")
		for i in 24:
			await wait(0.3)
			if g.mode == "walk":
				break
		await wait(2.0)
		var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(hood, 0)
		say("outside dull", g.mode == "walk" and idle.playing and AudioServer.is_bus_effect_enabled(hood, 0) and lp.cutoff_hz < 700.0 and idle.volume_db < lv[-1], [idle.volume_db, lp.cutoff_hz, g.open_k])
	g.put_me(b.global_position + Vector3(9, 0.2, 0), 0.0)
	await wait(1.5)
	say("fades away", idle.volume_db < -14.0, idle.volume_db)
	g.put_me(b.global_position + Vector3(2.4, 0.2, 0), 0.0)
	await wait(1.0)
	g.ride.lock()
	await wait(1.5)
	say("lock stops it", not idle.playing, idle.volume_db)
	# فصل واحد باليوم
	g.S["tale"] = -1
	g.S["lvl"] = 25
	g.S["saga"] = {"c": 1, "s": 0, "d": g.quest.day()}
	say("next chapter tomorrow", not g.saga.open_now(), g.S["saga"])
	g.S["saga"]["d"] = g.quest.day() - 1
	say("opens next day", g.saga.open_now(), g.S["saga"])
	# فلوس التجربة ترجع
	var d: Dictionary = g.S.duplicate(true)
	d["money"] = 5029
	d["gift"] = 1
	g.take_state(d)
	say("money back to normal", int(g.S["money"]) == 29 and int(g.S["gift"]) == 2, g.S["money"])
	g.take_state(g.S.duplicate(true))
	say("only once", int(g.S["money"]) == 29, g.S["money"])


# أزرار اللعب: أماكنها، ما تتداخل، والمايك 10 أمتار واللاسلكي للفريق بس
# المطاردة: سايق ضعيف وعادي وقوي، بعد شگد يضيعهم وشگد تنضر سيارته
func p_chase() -> void:
	var Z: Node = g.saga
	var far: Vector3 = g.here()
	for q in g.world.J["spot"]:
		var p := Vector3(q["p"][0], 0.3, q["p"][1])
		if p.distance_to(g.here()) > far.distance_to(g.here()):
			far = p
	for dr in [["weak", 13.0, 6.0], ["normal", 18.0, 8.0], ["good", 23.0, 10.5]]:
		await foot()
		g.S["hp"] = 100.0
		var q: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 1.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}
		g.S["cars"] = [q]
		g.S["cur"] = 0
		var ph: PackedVector3Array = g.nav.find(g.here(), far)
		var back: PackedVector3Array = ph.duplicate()
		back.reverse()
		for i in 3:
			ph.append_array(back if i % 2 == 0 else g.nav.find(back[-1], far))
		g.world.stream(ph[0], true)
		g.car = g.spawn_car(q, ph[0] + Vector3(0, 0.3, 0), 0.0)
		g._drive_on()
		var i: int = 1
		var v: float = 0.0
		var pos: Vector3 = ph[0]
		var t: float = 0.0
		var one: float = -1.0
		var all: float = -1.0
		var on: bool = false
		# بدون رسم حتى يخلص أسرع (يحتاج --fixed-fps)
		RenderingServer.render_loop_enabled = false
		while t < 200.0 and i < ph.size() - 1 and all < 0.0:
			var dt: float = 1.0 / Engine.physics_ticks_per_second
			await g.get_tree().physics_frame
			t += dt
			var want: float = dr[1]
			var ahead: float = pos.distance_to(ph[i])
			for k in range(i, mini(i + 12, ph.size() - 1)):
				if (ph[k] - ph[k - 1]).angle_to(ph[k + 1] - ph[k]) > 0.45 and ahead < (v * v - dr[2] * dr[2]) / 14.0 + 3.0:
					want = dr[2]
				ahead += ph[k].distance_to(ph[k + 1])
			v = move_toward(v, want, (4.6 if want > v else 9.0) * dt)
			var st: float = v * dt
			while i < ph.size() - 1 and pos.distance_to(ph[i]) < st:
				st -= pos.distance_to(ph[i])
				pos = ph[i]
				i += 1
			var d: Vector3 = (ph[i] - pos).normalized()
			pos += d * st
			var y: float = atan2(d.x, d.z)
			g.car.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(g.car.global_basis.get_euler().y, y, 0.15)), Vector3(pos.x, g._gy(pos + Vector3(0, 0.6, 0)) + 0.12, pos.z))
			g.car.linear_velocity = d * v
			g.car.last_v = d * v
			g.car.v = v
			g.car.hit = 0.0
			g.cy = y + PI
			if not on and t > 4.0:
				on = true
				Z.chaser(38.0, "suv", "0c0d0f", true)
				Z.chaser(62.0, "sedan", "23262b", true)
			if on:
				pass
				if dr[0] == "normal" and absf(t - 12.0) < dt * 0.51:
					RenderingServer.render_loop_enabled = true
					await shot("chase_mid")
					RenderingServer.render_loop_enabled = false
				if fmod(t, 1.0) < dt:
					var z0: Dictionary = Z.cars_l[0]
					var hh: Dictionary = g.me._ray(z0["n"].global_position + Vector3(0, 1.4, 0), pos + Vector3(0, 1.2, 0), 1)
					print("CH %.0f v %.1f gap %.0f v0 %.1f los %s esc %.1f oops %.1f hit %s" % [t, v, Z._trail_len() - z0["s"] - 65.0, z0["v"], z0["los"], z0["esc"], z0["oops"], hh.get("collider", null)])
				var n: int = Z.cars_l.filter(func(z: Dictionary) -> bool: return z["gone"]).size()
				if n > 0 and one < 0.0:
					one = t - 4.0
				if n == 2:
					all = t - 4.0
		RenderingServer.render_loop_enabled = true
		print("CHASE ", dr[0], " first ", one, " all ", all, " car ", q["e"], " hp ", g.S["hp"])
		say("chase " + dr[0], all > 0.0 and float(q["e"]) > 0.35 and float(g.S["hp"]) > 40.0, [one, all, q["e"], g.S["hp"]])
		for z in Z.cars_l:
			z["n"].queue_free()
		Z.cars_l.clear()
		Z._chasers(0.01)
		say("timer clears", g.pad.timer == "", g.pad.timer)


# كل فحص يبدي وهو نازل من السيارة
func foot() -> void:
	g.ui.close()
	for i in 12:
		if g.mode == "walk" or not g.mode in ["drive", "leave"]:
			return
		if g.car == null:
			g.mode = "walk"
			g.pad.driving = false
		elif g.mode == "drive":
			g.car.v = 0.0
			g.leave()
		await wait(0.5)


func p_talk() -> void:
	g.ui.close()
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.put_me(o, 0.0)
	g.world.hour = 10.0
	await wait(0.6)
	var clash := func() -> Array:
		var s: Dictionary = g.pad.spots()
		var bad: Array = []
		var z: Vector2 = g.pad.size
		for a in s:
			var c: Vector2 = s[a][0]
			if c.x < 0 or c.y < 0 or c.x > z.x or c.y > z.y or c.y + float(s[a][1]) > z.y + 1.0:
				bad.append([a, "off"])
			for b in s:
				if a < b and a.length() > 2 and b.length() > 2 and c.distance_to(s[b][0]) < float(s[a][1]) + float(s[b][1]) + 2.0:
					bad.append([a, b])
		return bad
	say("talk shows", g.pad.spots().has("talk") and g.pad.spots().has("view") and not g.pad.spots().has("walkie"), g.pad.spots().keys())
	say("no camera in wheel", not g.pad.wheel_items().any(func(q: Array) -> bool: return q[0] == "w_cam"))
	await shot("tk_walk")
	var f0: int = g.cam_far
	touch(g.pad.spots()["view"][0], true)
	await wait(0.1)
	touch(g.pad.spots()["view"][0], false)
	say("camera button", g.cam_far != f0, [f0, g.cam_far])
	g.cam_far = f0
	g.S["team"] = {"k": "gang", "id": "x1", "n": "عصابة"}
	touch(g.pad.spots()["walkie"][0], true)
	await wait(0.2)
	touch(g.pad.spots()["walkie"][0], false)
	say("not live yet", g.voice.on == "" and g.voice.mic == null)
	var q: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.9, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}
	g.S["cars"] = [q]
	g.S["cur"] = 0
	var c: Node3D = g.spawn_car(q, o + Vector3(2.4, 0, 0), 0.0)
	await wait(0.8)
	g.pad.queue_redraw()
	say("door by car", g.pad.spots().has("ride") and clash.call().is_empty(), clash.call())
	g.voice.on = ""
	touch(g.pad.spots()["talk"][0], true)
	await wait(0.4)
	say("mic opens", g.voice.on == "talk" and g.voice.mic != null, [g.voice.on, g.voice.can()])
	touch(g.pad.spots()["talk"][0], false)
	await wait(0.2)
	say("mic closes", g.voice.on == "" and not g.voice.mic.playing)
	g.voice.on = "talk"
	g.pad.queue_redraw()
	await shot("tk_all")
	g.voice.on = ""
	g.guns.give("g17", 30)
	g.guns.take("g17")
	await wait(0.6)
	say("gun no clash", g.pad.spots().has("aim") and clash.call().is_empty(), clash.call())
	await shot("tk_gun")
	g.guns.take("")
	g._tap("dots")
	g.pad.wheel = "main"
	g.pad.queue_redraw()
	await shot("tk_wheel")
	g.pad.wheel = ""
	g.car = c
	g._drive_on()
	await wait(0.8)
	say("drive no clash", g.pad.spots().has("walkie") and clash.call().is_empty(), clash.call())
	await shot("tk_drive")
	# مين يسمع مين (نشغلها هنا بس)
	var V: Node = g.voice
	var F := func(k: String, gap: float, tm: String) -> bool: return (k == "talk" and gap <= V.FAR) or (k == "walkie" and V.team() and tm == str(g.S["team"]["id"]))
	say("hearing rule", F.call("talk", 9.0, "") and not F.call("talk", 11.0, "") and F.call("walkie", 900.0, "x1") and not F.call("walkie", 5.0, "x2"))
	g.S["team"] = {}
	say("left team", not g.pad.spots().has("walkie"))
# الدروس: كلشي مجاني بدون ثغرات، وبعدها ترجع الأسعار


func p_free() -> void:
	g.ui.close()
	var P: RefCounted = g.ui.pg
	var D = g.Data
	g.S["tale"] = 2
	g.S["free"] = true
	g.S["money"] = 20
	g.S["gem"] = 0
	g.S["have"] = []
	g.S["skip"] = []
	g.S["gw"] = []
	g.S["bag"] = {"water": 1, "can": 1, "tools": 1}
	g.look()
	# قطع مدفوعة من كل جزء
	var by: Dictionary = {}
	for o in D.WEAR:
		var id: String = str(o[1])
		if int(o[3]) > 0 and int(o[5]) == 0 and P.slot(id) != "":
			if not by.has(P.slot(id)):
				by[P.slot(id)] = []
			by[P.slot(id)].append(id)
	print("PIECES ", by)
	g.ui.spot = g.nearest_spot("clothes", g.here())
	P.wear_open()
	var top: Array = by["top"]
	P.choose(top[0])
	press("add")
	P.choose(top[1])
	press("add")
	say("cart keeps one top", P.cart == [top[1]] and P._sum()[0] == 0, [P.cart, P._sum()])
	await wait(0.3)
	await shot("fr_wear")
	press("cart")
	await wait(0.2)
	await shot("fr_cart")
	press("buy")
	await wait(0.2)
	say("owns new top", g.S["have"] == [top[1]] and str(g.S["wear"]["top"]) == top[1] and int(g.S["money"]) == 20, [g.S["have"], g.S["wear"]["top"], g.S["money"]])
	for k in by:
		for id in by[k].slice(0, 3):
			P.choose(id)
			press("add")
			press("cart")
			press("buy")
	var c: Dictionary = {}
	for id in g.S["have"]:
		c[P.slot(id)] = int(c.get(P.slot(id), 0)) + 1
	say("one of each part", c.values().all(func(x: int) -> bool: return x == 1) and c.size() == by.size() and int(g.S["money"]) == 20, [c, g.S["have"], g.S["money"]])
	say("wears only owned", D.CATS.all(func(z: String) -> bool: return str(g.S["wear"][z]) == "" or P.has(str(g.S["wear"][z]))), g.S["wear"])
	g.ui.close()
	# الأكل: حبة وحدة
	g.ui.spot = g.nearest_spot("food", g.here())
	P.goods()
	P.g_k = "tea"
	P.goods()
	await wait(0.2)
	await shot("fr_food")
	press("buy")
	say("second refused", not press("buy") and int(g.S["bag"]["tea"]) == 1 and int(g.S["money"]) == 20, [g.S["bag"], g.S["money"]])
	P._buy("tea")
	say("no trick", int(g.S["bag"]["tea"]) == 1)
	# الغسل والبانزين والفيتر
	var q: Dictionary = {"k": "sedan", "c": "a5121c", "p": 1.0, "d": 0.4, "e": 0.5, "b": 0.6, "f": 0.2, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}
	g.S["cars"] = [q]
	g.S["cur"] = 0
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.world.stream(o, true)
	g.car = g.spawn_car(q, o, 0.0)
	g._drive_on()
	await wait(0.4)
	for k in ["wash", "gas", "fix"]:
		g.ui.spot = g.nearest_spot(k, g.here())
		g.ui.call(k)
		await wait(0.2)
		await shot("fr_" + k)
		if k == "gas":
			for z in g.ui.win.find_children("*", "Button", true, false):
				if z.custom_minimum_size.x == 134.0 and not z.disabled:
					z.pressed.emit()
					break
		else:
			press(k)
	say("services free", float(q["d"]) > 0.99 and float(q["e"]) > 0.99 and float(q["f"]) > 0.95 and int(g.S["money"]) == 20, [q, g.S["money"]])
	# السيارات والفندق والسلاح بفلوس
	g.ui.spot = g.nearest_spot("guns", g.here())
	say("guns cost", not g.free_here() and g.due(85) == 85)
	g.ui.spot = g.nearest_spot("cars", g.here())
	say("cars cost", not g.free_here())
	# تخطي محل يرجع سعره
	g.tale._done(1, false)
	g.ui.spot = g.nearest_spot("food", g.here())
	say("skipped shop costs", not g.free_here() and g.due(5) == 5, g.S["skip"])
	# نهاية الدروس: الأسعار ترجع ويجمع أكثر من قطعة
	g.tale._done(8, true)
	say("lessons over", int(g.S["tale"]) == -1 and g.S["gw"] == [], g.S["tale"])
	g.S["money"] = 5000
	g.ui.spot = g.nearest_spot("clothes", g.here())
	P.wear_open()
	var n0: int = g.S["have"].size()
	var m0: int = g.S["money"]
	for id in top.slice(0, 2):
		P.choose(id)
		press("add")
	say("prices back", P._sum()[0] > 0 and P.cart.size() == 2, P._sum())
	await shot("fr_after")
	press("cart")
	press("buy")
	say("collects more", g.S["have"].size() == n0 + 2 and int(g.S["money"]) < m0, [n0, g.S["have"], g.S["money"]])
	g.ui.close()


# النهار والليل: كل الأشياء تتغير شوية شوية، بدون قفزات
func p_day() -> void:
	g.ui.close()
	var W: Node3D = g.world
	var was: Array = []
	var worst: Array = [0.0, 0.0, 0.0]
	for i in 24 * 360 + 1:
		# عشر ثواني حقيقية بكل خطوة تقريباً
		var h: float = i / 360.0
		W.set_hour(h, false)
		var now: Array = [W.sun.light_energy, W.night, W.sun.light_color.get_luminance()]
		if not was.is_empty():
			for z in 3:
				if absf(now[z] - was[z]) > worst[z]:
					worst[z] = absf(now[z] - was[z])
					if z == 0:
						print("STEP ", h, " ", now[z], " ", was[z])
		was = now
	say("no jumps", worst[0] < 0.03 and worst[1] < 0.03 and worst[2] < 0.03, worst)
	g.hold = true
	var o: Vector3 = g.parks._lt(1) * Vector3(0, 0.3, 12.0)
	g.put_me(o, 0.0)
	for h in [12.0, 17.5, 18.2, 18.6, 19.0, 22.0, 5.4, 6.2]:
		W.hour = h
		g.weather = "clear"
		W.set_hour(h, true)
		await wait(0.7)
		await shot("day_%04d" % int(h * 100))
	g.hold = false


# صوت الطلقة حسب البعد: القريبة حادة، البعيدة مكتومة وتوصل متأخرة
func p_ears() -> void:
	# بلا رسم: يحتاج --fixed-fps
	RenderingServer.render_loop_enabled = false
	var W: Variant = g.guns
	var on := func(k: String) -> bool:
		for p in W.ply[k][0]:
			if p.playing:
				return true
		return false
	for k in ["g17", "ak47", "ak74"]:
		for d in [0.0, 12.0, 60.0, 150.0, 300.0]:
			for x in W.ply:
				for p in W.ply[x][0]:
					p.stop()
			var a: Vector3 = g.cam.global_position + Vector3(d, 0, 0)
			var ms: int = 0
			W.hear(k, a, 1.0, d == 0.0)
			var tn: int = -1
			var tf: int = -1
			while ms < int(d / 343.0 * 1000.0) + 260:
				if tn < 0 and (on.call(k) or on.call(k + "_2") or on.call(k + "_3")):
					tn = ms
				if tf < 0 and on.call(k + "_f"):
					tf = ms
				await process_frame
				ms += int(root.get_process_delta_time() * 1000.0)
			var q: bool = (tn >= 0) == (d < 94.0) and (tf >= 0) == (d > 35.0)
			if d > 100.0:
				q = q and tf > int(d / 343.0 * 1000.0) - 60
			say("shot %s at %d m" % [k, d], q, [tn, tf])
	W.hear("im_body", g.here(), 0.9)
	say("body hit sound", on.call("im_body"))
	RenderingServer.render_loop_enabled = true
