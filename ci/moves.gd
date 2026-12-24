extends SceneTree
# حركات 4.0: التسلق، الوگعة والگومة، الأعمدة، صناديق التوصيل، البحر

var g: Node
var n: int = 0


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	if g == null or not g.ready_ok:
		await create_timer(t).timeout
		return
	# وقت اللعبة نفسه: الفحص بطيء واللعبة تمشي على كيفها
	var to: float = g.tm + t
	while g.tm < to:
		await process_frame


func shot(t: String) -> void:
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/m%02d_%s.jpg" % [n, t], 0.86)


func check(ok: bool, t: String) -> void:
	print(("PASS " if ok else "SCRIPT ERROR FAIL ") + t)


func put(p: Vector2, h: float, y: float = NAN) -> void:
	g.in_car = false
	g.me_x = p.x
	g.me_z = p.y
	g.me_g = g.city.floor_y(p.x, p.y) if is_nan(y) else y
	g.me_y = 0.0
	g.me_vy = 0.0
	g.me_top = g.me_g
	g.me_h = h
	g.cam_h = h
	g.me_v = 0.0


# سيارة على شارع بعيدة عن الحافات
func road(p: Vector2) -> Array:
	var e: Dictionary = g.nav.snap_road(p.x, p.y)
	return [Vector2(e["p"]), Vector2(e["f"])]


# جدار خفيف: عصا لگدام وقفز، يصعد، يوگف فوگه، ويكمل للجهة الثانية. وغرض فوگ السطح
func thin() -> void:
	var c: Variant = g.city
	var done: Dictionary = {}
	for k in range(0, c.obb.size(), 8):
		var hx: float = c.obb[k + 2]
		var hz: float = c.obb[k + 3]
		if c.fence.has(k / 8) or minf(hx, hz) > 1.2 or maxf(hx, hz) < 0.4:
			continue
		var f: Vector2 = Vector2(c.obb[k + 5], c.obb[k + 4])
		var d: float = hz
		if hx < hz:
			f = Vector2(c.obb[k + 4], -c.obb[k + 5])
			d = hx
		var at := Vector2(c.obb[k], c.obb[k + 1])
		var top: float = c.obb[k + 7]
		var a: Vector2 = at - f * (d + 1.6)
		var b: Vector2 = at + f * (d + 1.6)
		var y0: float = c.floor_y(a.x, a.y, maxf(top, 0.0))
		var y1: float = c.floor_y(b.x, b.y, maxf(top, 0.0))
		var hh: float = top - y0
		var kind: String = "roof" if y0 > 3.0 else ("wall" if minf(hx, hz) < 0.3 and hh > 1.5 else "thing")
		if hh < (0.6 if kind == "roof" else (1.5 if kind == "wall" else 0.8)) or hh > 3.2 or absf(y1 - y0) > 0.3 or c.obb[k + 6] > y0 + 0.5 or done.has(kind) or at.x > c.WX:
			continue
		if g._hit(a.x, a.y, 0.4, 1, y0).z != 0.0 or g._hit(b.x, b.y, 0.4, 1, y0).z != 0.0:
			continue
		var e0: Vector2 = at - f * (d + 0.62)
		if c.ledge(e0.x, e0.y, atan2(f.x, f.y), y0).is_empty() or absf(at.x - 1700.0) > 1100.0:
			continue
		done[kind] = true
		g.life.blood = 100.0
		g.life.down = 0.0
		put(a, atan2(f.x, f.y), y0)
		g.yaw = 0.8 if kind != "roof" else 0.5
		await sec(0.5)
		await shot("over_%s_a" % kind)
		g.cam_h = atan2(f.x, f.y)
		g.joy = Vector2(0, -1)
		await sec(0.32)
		g._hop()
		var best: float = -9.0
		var t: float = 0.0
		var n1: int = 0
		var over: bool = false
		while t < 6.0 and not over:
			await sec(0.1)
			t += 0.1
			g.cam_h = atan2(f.x, f.y)
			best = maxf(best, g.me_abs() - y0)
			if n1 < 5 and t > 0.25 * (n1 + 1):
				n1 += 1
				await shot("over_%s_b%d" % [kind, n1])
			over = (g.pos2() - at).dot(f) > d + 0.45 and g.me_abs() < y0 + 0.4
		g.joy = Vector2.ZERO
		check(best > hh - 0.12, "%s %.1f m: climbs on top %.2f" % [kind, hh, best])
		check(over and g.life.down <= 0.0, "%s: goes over and lands on the feet" % kind)
		await shot("over_%s_z" % kind)
		if done.size() == 3:
			break
	check(done.has("wall") and done.has("roof"), "walls and roof things %s" % [done])


# الوگعة والگومة: ولا طرف يدخل بالجسم ولا بالگاع ولا بالناس
func rise_gap() -> void:
	var r: Array = road(Vector2(2279, 1404))
	for m in 4:
		g.life.blood = 100.0
		g.life.down = 0.0
		put(r[0] + Vector2(-r[1].y, r[1].x) * 2.0, atan2(r[1].x, r[1].y) + m * 0.7)
		await sec(0.4)
		var p := Vector3(sin(g.me_h), 0, cos(g.me_h))
		g.life.fall([-p * 3.4, p * 3.4, Vector3(p.z, 0, -p.x) * 3.0, Vector3(-p.z, 0, p.x) * 3.6 + p][m])
		var low: float = 9.0
		var why: String = ""
		var why2: String = ""
		var dirt: float = 9.0
		var frames: int = 0
		var t: float = 0.0
		var nx: float = 0.0
		var t0: float = g.tm
		while t < 5.4:
			await process_frame
			t = g.tm - t0
			var rg: Variant = g.me_node.rag
			if rg == null:
				if t > 1.0:
					break
				continue
			if t < 1.6:
				continue
			var q: Array = rg.gap_now(g.me_node)
			frames += 1
			if q[0] < low:
				low = q[0]
				why = "%s up %.2f" % [q[1], rg.up]
			if q[2] < dirt:
				dirt = q[2]
				why2 = "%s up %.2f" % [q[3], rg.up]
			if rg.up > nx and m < 2:
				var c3: Camera3D = Camera3D.new()
				c3.fov = 40.0
				g.sv.add_child(c3)
				var mp: Vector3 = g.me_node.global_position
				var fh: float = g.me_h
				c3.look_at_from_position(mp + Vector3(cos(fh), 0, -sin(fh)) * 3.0 + Vector3(sin(fh), 0, cos(fh)) * 0.9 + Vector3(0, 1.4, 0), mp + Vector3(0, 0.45, 0), Vector3.UP)
				c3.make_current()
				await shot("rise%d_%02d" % [m, int(rg.up * 100)])
				g.cam.make_current()
				c3.queue_free()
				nx = maxf(rg.up, 0.0) + 0.11
		check(low > -0.045 and dirt > -0.045, "fall %d: body stays clear %.3f (%s), ground %.3f (%s), %d frames" % [m, low, why, dirt, why2, frames])
		await sec(0.8)


func _run() -> void:
	await sec(0.2)
	g = current_scene
	var w: int = 0
	while not g.ready_ok:
		await process_frame
		w += 1
		if w > 4000:
			print("SCRIPT ERROR FAIL never ready")
			quit()
			return
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(1)
	g.hour = 11.0
	for q in g.hud:
		q.modulate.a = 0.0
	await sec(0.5)
	# حايط ينمسك: ندوّر على صندوق ارتفاعه 2 إلى 3.2
	var c: Variant = g.city
	var got: Dictionary = {}
	for k in range(0, c.obb.size(), 8):
		var y0: float = c.floor_y(c.obb[k], c.obb[k + 1] + c.obb[k + 3] + 3.0)
		var hh: float = c.obb[k + 7] - y0
		if hh > 2.4 and hh < 3.6 and c.obb[k + 2] > 1.0 and c.obb[k + 3] > 1.0 and absf(y0) < 0.4:
			var f: Vector2 = Vector2(c.obb[k + 5], c.obb[k + 4])
			var s: Vector2 = Vector2(c.obb[k], c.obb[k + 1]) + f * (c.obb[k + 3] + 0.62)
			if g._hit(s.x, s.y, 0.4, 1, y0).z == 0.0 and not c.ledge(s.x, s.y, atan2(-f.x, -f.y), y0).is_empty():
				got = {"p": s, "h": atan2(-f.x, -f.y), "t": c.obb[k + 7], "y": y0}
				break
	check(not got.is_empty(), "found a wall to climb %s" % [got])
	if not got.is_empty():
		put(got["p"], got["h"])
		g.yaw = 0.9
		await sec(0.4)
		g.me_v = 2.0
		check(g._grab_edge(), "grabs the edge")
		for i in 9:
			await sec(0.12)
			await shot("climb%d" % i)
		await sec(0.8)
		check(absf(g.me_abs() - float(got["t"])) < 0.3, "stands on top %.2f / %.2f" % [g.me_abs(), got["t"]])
		await shot("climb_top")
	# السطح: المشي ما يوگعه، والقفزة تنزله
	var rf: int = -1
	for i in c.fence:
		var k0: int = i * 8
		var gy: float = c.floor_y(c.obb[k0], c.obb[k0 + 1] + c.obb[k0 + 3] + 2.0, 1.0)
		if c.obb[k0 + 7] - gy > 4.0 and c.obb[k0 + 7] - gy < 8.0 and absf(gy) < 0.4 and Vector2(c.obb[k0], c.obb[k0 + 1]).distance_to(Vector2(1700, 1300)) < 260.0:
			rf = i
			break
	check(rf >= 0, "found a roof")
	if rf >= 0:
		var k0: int = rf * 8
		var f0: Vector2 = Vector2(c.obb[k0 + 5], c.obb[k0 + 4])
		var on0: Vector2 = Vector2(c.obb[k0], c.obb[k0 + 1]) + f0 * (c.obb[k0 + 3] - 2.2)
		put(on0, atan2(f0.x, f0.y), c.obb[k0 + 7])
		g.yaw = PI
		await sec(0.6)
		await shot("roof")
		g.yaw = 0.0
		g.joy = Vector2(0, -1)
		await sec(2.0)
		check(g.me_abs() > c.obb[k0 + 7] - 0.4, "walking stays on the roof %.2f / %.2f" % [g.me_abs(), c.obb[k0 + 7]])
		await shot("roof_edge")
		g.life.blood = 100.0
		g._hop()
		await sec(0.45)
		await shot("roof_vault")
		g.joy = Vector2.ZERO
		await sec(2.2)
		check(g.me_abs() < c.obb[k0 + 7] - 2.0, "a jump goes over the edge %.2f" % g.me_abs())
		await shot("roof_fell")
		await sec(6.0)
		g.life.blood = 100.0
	await thin()
	await rise_gap()
	# نزلة من ارتفاعات
	var r: Array = road(Vector2(2279, 1404))
	var side: Vector2 = r[0] + Vector2(-r[1].y, r[1].x) * 2.0
	for e in [[2.8, "wall"], [3.9, "low"], [6.5, "mid"], [14.0, "high"]]:
		g.life.blood = 100.0
		g.life.down = 0.0
		put(side, atan2(r[1].x, r[1].y))
		g.yaw = 1.2
		g.me_y = e[0]
		g.me_top = e[0] + g.me_g
		await sec(0.25)
		await shot("fall_%s_a" % e[1])
		await sec(0.5 + sqrt(e[0]) * 0.3)
		await shot("fall_%s_b" % e[1])
		if e[1] == "wall":
			check(g.life.down <= 0.0 and g.life.blood > 97.0, "a wall height lands on the feet")
			await sec(0.6)
		elif e[1] == "low":
			check(g.life.blood > 97.0, "low fall keeps blood %.0f" % g.life.blood)
			g.yaw = 1.45
			for i in 14:
				await sec(0.33)
				var c3: Camera3D = Camera3D.new()
				c3.fov = 42.0
				g.sv.add_child(c3)
				var mp: Vector3 = g.me_node.global_position
				c3.look_at_from_position(mp + Vector3(1.9, 1.7, 2.6), mp + Vector3(0, 0.45, 0), Vector3.UP)
				c3.make_current()
				await process_frame
				await shot("up%02d" % i)
				g.cam.make_current()
				c3.queue_free()
		elif e[1] == "mid":
			check(g.life.blood < 95.0 and g.life.blood > 20.0, "mid fall hurts %.0f" % g.life.blood)
			await sec(5.0)
		else:
			await sec(0.7)
			check(g.life.out > 0.0, "high fall faints")
			await sec(9.0)
			check(g.life.out <= 0.0 and g.pos2().distance_to(side) > 50.0, "wakes at the clinic")
	# عمود ضوا
	var li: int = -1
	for i in c.lamp_at.size():
		if g.posts.of.has(i) and absf(c.lamps[i * 4 + 1]) < 0.4 and Vector2(c.lamps[i * 4], c.lamps[i * 4 + 2]).distance_to(side) < 500.0:
			li = i
			break
	if li >= 0:
		var b: Vector3 = g.posts._base(li)
		var rr: Array = road(Vector2(b.x, b.z))
		var o: Vector2 = Vector2(b.x, b.z) - rr[1] * 4.6
		put(o - rr[1] * 6.0, atan2(rr[1].x, rr[1].y))
		g.in_car = true
		g.car_x = o.x
		g.car_z = o.y
		g.car_gy = b.y
		g.car_h = atan2(rr[1].x, rr[1].y)
		g.cam_h = g.car_h
		g.yaw = 0.5
		await sec(0.4)
		await shot("post_before")
		g.v = 16.0
		for i in 8:
			await sec(0.22)
			await shot("post%d" % i)
		check(g.posts.down.has(li), "post falls")
		await sec(1.0)
		await shot("post_down")
		await sec(20.0)
		check(not g.posts.down.has(li), "post comes back")
	g.v = 0.0
	# توصيل: الصندوق ينفتح
	for k in ["sedan", "suv", "chopper"]:
		g.garage[g.cur]["k"] = k
		g.car_x = r[0].x + 1.5
		g.car_z = r[0].y
		g.car_h = atan2(r[1].x, r[1].y)
		g.car_gy = 0.0
		g.cam_h = g.car_h + 0.5
		g.yaw = 0.0
		g.in_car = true
		g.jobs.start("food")
		await sec(0.3)
		g.jobs.act("job_take")
		await sec(1.2)
		await shot("box_%s_open" % k)
		await sec(1.5)
		await shot("box_%s_full" % k)
		await sec(2.6)
		check(g.jobs.st == "carry", "%s loaded" % k)
		await shot("box_%s_shut" % k)
		g.jobs.npc["x"] = g.car_x + 3.0
		g.jobs.npc["z"] = g.car_z - 1.0
		g.jobs.act("job_give")
		await sec(4.8)
		await shot("box_%s_given" % k)
		g.jobs.stop()
		g.jobs.start("taxi")
		await sec(0.5)
		if k != "chopper":
			g.cam_h = g.car_h + PI - 0.5
			await sec(0.4)
			await shot("taxi_%s" % k)
		g.jobs.stop()
	# السيارة تطب بالبحر
	g.garage[g.cur]["k"] = "sedan"
	g._make_car()
	var d: Dictionary = c.docks[1]
	g.car_x = d["e"].x + d["o"].x * 40.0
	g.car_z = d["e"].y + d["o"].y * 40.0
	g.car_gy = -3.0
	g.in_car = true
	await sec(0.8)
	await shot("sea_car")
	await sec(3.0)
	check(not c.in_sea(g.car_x, g.car_z, g.car_gy), "car back on land")
	await shot("sea_after")
	g.life.blood = 100.0
	put(Vector2(d["e"]) + Vector2(d["o"]) * 30.0, 0.0, -2.2)
	await sec(0.6)
	check(g.life.out > 0.0, "drowning goes to clinic")
	await sec(9.0)
	# الحساب: كل شي بخادم وهمي
	var ac: Variant = g.account
	var log: Array = []
	var srv: Dictionary = {"code": "", "put": "ok"}
	ac.fake = func(path: String, body: Dictionary, _auth: bool) -> Array:
		if path.begins_with("/functions"):
			return [200, {"code": srv["code"]}]
		if path.contains("grant_type=pkce"):
			srv["v"] = body["code_verifier"]
			return [200, {"access_token": "a", "refresh_token": "r", "expires_in": 3600, "user": {"id": "u1", "user_metadata": {"full_name": "علي"}}}]
		if path.ends_with("save_get"):
			return [200, {"data": null}]
		if path.ends_with("save_put"):
			srv["d"] = body
			return [200, srv["put"]]
		return [200, {}]
	ac.st = "guest"
	ac.show()
	await sec(0.3)
	await shot("acct_guest")
	var u: String = ac.login_url("google")
	check(u.contains("code_challenge=" + ac.b64url(str(ac.code_v).sha256_buffer())) and u.contains(str(ac.gate).sha256_text()) and not u.contains(ac.code_v) and not u.contains(ac.gate), "login link hides the secrets")
	ac.st = "wait"
	ac.prov = "google"
	ac.wait_t = 300.0
	ac.poll_t = 300.0
	ac.show()
	await sec(0.2)
	await shot("acct_wait")
	await ac._poll()
	check(ac.st == "wait", "still waiting")
	srv["code"] = "x1"
	await ac._poll()
	for i in 20:
		await process_frame
	check(ac.on() and ac.title() == "علي" and srv.get("v", "") == ac.code_v, "signed in %s" % ac.st)
	check(srv["d"]["take"] == true and srv["d"]["d"]["state"].has("cash"), "progress goes up")
	await shot("acct_in")
	g.close_now()
	await ac.push()
	srv["put"] = "other"
	await ac.push()
	check(ac.st == "out" and g.mode == "menu", "second device takes over")
	await sec(0.4)
	await shot("acct_out")
	print("MOVES DONE ", n)
	quit()
