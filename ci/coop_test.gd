extends SceneTree
# ست لاعبين سوا: p1 يسوق وp2 وp3 وياه، p5 يسحب p4 (خالص بانزينه)، وp6 بالماطور يركّب بعدين p3
const Cars = preload("res://cars.gd")
var g: Node
var who: String = "p1"
var bad: int = 0
const NAMES := {"p1": "حويدر", "p2": "علي", "p3": "كرار", "p4": "سجاد", "p5": "حسن", "p6": "مصطفى"}
const KIND := {"p1": "sedan", "p2": "sport", "p3": "semi", "p4": "royal", "p5": "pickup", "p6": "chopper"}


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	for a in OS.get_cmdline_user_args():
		who = a
	_run()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func pic(t: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		root.get_texture().get_image().save_jpg("shots/%s_%s.jpg" % [who, t], 0.88)


func check(ok: bool, t: String) -> void:
	print("PASS " if ok else "SCRIPT ERROR FAIL ", who, " ", t)
	if not ok:
		bad += 1


func flag(t: String) -> void:
	FileAccess.open("/tmp/c_" + t, FileAccess.WRITE).store_string("1")


func until(t: String, sec: float = 60.0) -> bool:
	var k: float = 0.0
	while not FileAccess.file_exists("/tmp/c_" + t) and k < sec:
		await wait(0.2)
		k += 0.2
	return k < sec


func id_of(n: String) -> int:
	for id in g.net.players:
		if g.net.players[id]["n"] == NAMES[n]:
			return id
	return 0


func car(x: float, z: float, h: float) -> void:
	g.car_x = x
	g.car_z = z
	g.car_h = h
	g.v = 0.0


func _run() -> void:
	await wait(0.3)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.pname = NAMES[who]
	g.made = true
	g.auto_q = false
	g.set_quality(0)
	var t: float = 0.0
	if who == "p1":
		g.account.asked = true
		g.front.enter()
	else:
		await wait(4.0 + float(who.substr(1)) * 0.6)
		await wait(2.0)
		g.account.asked = true
		g.front.enter()
	t = 0.0
	while (g.mode != "play" or g.net.players.size() < 5) and t < 120.0:
		await wait(0.2)
		t += 0.2
	check(g.net.players.size() == 5, "six players in one world")
	g.hour = 11.0
	g.garage[0] = g.trade.new_car(KIND[who], 1.0, 1.0)
	g.garage[0]["d"] = 1.0
	g.garage[0]["f"] = 1.0
	g.cur = 0
	g._make_car()
	var z0: float = 1404.0 + 4.6
	var z1: float = 1404.0 + 4.6
	match who:
		"p1":
			car(2507.0, z0, PI / 2.0)
			g.in_car = true
		"p2":
			car(2437.0, z0 + 9.0, PI / 2.0)
			g.in_car = false
			g.me_x = 2507.0
			g.me_z = z0 + 3.5
		"p3":
			car(2417.0, z0 + 9.0, PI / 2.0)
			g.in_car = false
			g.me_x = 2505.0
			g.me_z = z0 - 3.5
		"p4":
			car(2700.0, z1, PI / 2.0)
			g.garage[0]["f"] = 0.0
			g.in_car = true
		"p5":
			car(2700.0 + 2.75 + 3.3 + 2.4, z1, PI / 2.0)
			g.in_car = true
		"p6":
			car(2600.0, z0 + 2.4, PI / 2.0)
			g.in_car = true
	flag("ready_" + who)
	for k in NAMES:
		await until("ready_" + k)
	await wait(3.0)
	match who:
		"p1": await _driver()
		"p2", "p3": await _rider()
		"p4", "p5": await _tow()
		"p6": await _biker()
	print("NET ", who, " state=", g.net.state, " players=", g.net.players.size(), " process_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01), " fps=", Engine.get_frames_per_second())
	flag("done_" + who)
	for k in NAMES:
		await until("done_" + k, 330.0)
	print("COOP OK" if bad == 0 else "COOP BAD %d" % bad)
	await wait(1.0)
	quit()


func _driver() -> void:
	await until("in_p2", 200.0)
	await until("in_p3", 100.0)
	await wait(0.6)
	check(g.buddy.tables.get(g.buddy.me(), {}).size() == 2, "two passengers in my car %s" % str(g.buddy.tables))
	var x: float = g.car_x
	g.gas_id = 5
	await wait(3.5)
	flag("moving")
	await wait(2.5)
	g.gas_id = -1
	g.brake_id = 6
	await wait(3.0)
	g.brake_id = -1
	g.v = 0.0
	check(g.car_x > x + 25.0, "drove with passengers %.0f m" % (g.car_x - x))
	await wait(1.0)
	flag("stopped")
	await until("out_p2")
	await until("out_p3")
	await wait(0.8)
	check(g.buddy.tables.get(g.buddy.me(), {}).is_empty(), "seats empty again")
	var y: float = g.car_x
	g.gas_id = 5
	await wait(1.5)
	g.gas_id = -1
	check(g.car_x > y + 1.0, "can drive on")
	flag("p1_gone")


func _rider() -> void:
	# p3 يركص مثل p2، وإذا p2 بدّل يبدّل وياه
	g.in_car = false
	if who == "p2":
		g.start_dance(1)
		await until("dance_p3")
		await wait(1.5)
		await pic("dance1")
		g.start_dance(2)
		flag("dance_2")
		await until("dance_end")
		g.stop_dance()
	else:
		var hx := Vector2(g.me_x, g.me_z)
		g.me_x = 2402.0
		g.me_z = 1404.0 + 7.6
		var w8: int = 0
		for k in 60:
			await wait(0.2)
			w8 = g.dancer()
			if w8 != 0 and not g.front.busy():
				break
		g.life.reset()
		g._slow()
		print("COPY w8=", w8, " p2=", id_of("p2"), " vis=", g.b_copy.visible, " t=", g.b_copy.get_child(0).text, " can=", g._can_dance(), " pose=", g.me_pose, " path=", g.me_path.size(), " dlg=", g.dialog != null, " busy=", g.front.busy(), " cam=", g.cam_kind, " with=", g.dance_with, " st=", g.buddy.st, " ent=", g.ent)
		check(w8 == id_of("p2") and g.b_copy.visible and g.b_copy.get_child(0).text == "اركص مثل علي", "copy dance button")
		g.start_dance(1, w8)
		flag("dance_p3")
		await until("dance_2")
		await wait(3.0)
		var gap: float = absf(g.me_node.beat - g.net.players[w8]["me"].beat)
		check(g.me_pose == "d2" and gap < 0.25, "follows the new dance, beat gap %.2f" % gap)
		await pic("dance2")
		flag("dance_end")
		await wait(2.0)
		check(g.me_pose == "", "stops with him")
		g.me_x = hx.x
		g.me_z = hx.y
		await wait(1.0)
	await wait(1.0)
	if who == "p3":
		await until("in_p2", 120.0)
	var f: Dictionary = g.buddy.find()
	check(f.get("id", 0) == id_of("p1"), "sees the free seat")
	g._slow()
	check(g.b_enter.visible and g.b_enter.get_child(0).text == "اركب وياه", "ride button")
	await pic("a_before")
	g._toggle_car()
	var t: float = 0.0
	var shots: int = 0
	while g.buddy.st != "sit" and t < 25.0:
		await wait(0.1)
		t += 0.1
		if g.buddy.st == "in" and who == "p2" and shots < 5 and g.seat_k >= shots * 0.2:
			await pic("b_board%d" % shots)
			shots += 1
	check(g.buddy.st == "sit", "seated after %.1f seat %d" % [t, g.buddy.seat])
	flag("in_" + who)
	await wait(0.5)
	await pic("c_seated")
	await until("moving")
	var worst: float = 0.0
	var fast: float = 0.0
	for k in 12:
		await wait(0.1)
		var cn: Node3D = g.net.players[id_of("p1")]["car"]
		fast = maxf(fast, g.buddy.speed())
		worst = maxf(worst, Vector2(g.me_node.global_position.x - cn.position.x, g.me_node.global_position.z - cn.position.z).length())
	check(worst < 2.2 and fast > 4.0, "stays in the seat while moving %.2f at %.1f" % [worst, fast])
	g.yaw = 1.3
	g.yaw_hold = 3.0
	await wait(0.3)
	await pic("d_moving")
	await until("stopped")
	if who == "p3":
		await until("out_p2")
	g._toggle_car()
	t = 0.0
	while g.buddy.st != "" and t < 15.0:
		await wait(0.1)
		t += 0.1
		if who == "p2" and g.buddy.st == "out" and g.seat_k < 0.5 and shots < 6:
			shots = 6
			await pic("e_leaving")
	var cn2: Node3D = g.net.players[id_of("p1")]["car"]
	var d: float = Vector2(g.me_x - cn2.position.x, g.me_z - cn2.position.z).length()
	check(g.buddy.st == "" and d < 3.5 and d > 1.0, "out beside the car %.2f" % d)
	flag("out_" + who)
	if who == "p3":
		# يركب ورا صاحب الماطور
		await until("p1_gone")
		var b: Node3D = g.net.players[id_of("p6")]["car"]
		g.me_x = b.position.x
		g.me_z = b.position.z + 2.0
		await wait(1.5)
		g._toggle_car()
		t = 0.0
		while g.buddy.st != "sit" and t < 20.0:
			await wait(0.1)
			t += 0.1
			if g.buddy.st == "in" and g.seat_k >= (shots - 10) * 0.25 and shots < 14:
				shots = maxi(shots + 1, 11)
				await pic("f_bike%d" % shots)
		check(g.buddy.st == "sit", "on the back of the motorcycle after %.1f" % t)
		g.yaw = 1.3
		g.yaw_hold = 3.0
		await wait(0.5)
		await pic("g_bike")
		flag("on_bike")
		await until("bike_stop")
		check(Vector2(g.me_x - b.position.x, g.me_z - b.position.z).length() < 1.5, "rode along on the motorcycle")


func _biker() -> void:
	# الركض التلقائي قبل ما يجي الراكب
	g.in_car = false
	g.me_x = g.car_x
	g.me_z = g.car_z + 1.6
	g.me_h = PI / 2.0
	g.cam_h = PI / 2.0
	await wait(0.4)
	var x: float = g.me_x
	g.stick_id = 3
	g._stick(g.stick_c + Vector2(0, -140.0 * g.joy_size))
	check(g.lock_near, "stick far up arms auto run")
	g.stick_id = -1
	g.run_lock = g.lock_near and g._can_lock()
	g.lock_near = false
	g.joy = Vector2(0, -1)
	await wait(3.0)
	check(g.run_lock and absf(g.me_x - x) + absf(g.me_z - g.car_z) > 9.0, "runs on its own %.1f" % absf(g.me_x - x))
	g._unlock()
	await wait(1.0)
	check(g.me_v < 0.1, "stops after unlock")
	g.in_car = true
	g.tick = 0.0
	await until("on_bike", 320.0)
	var x2: float = g.car_x
	g.gas_id = 5
	await wait(3.0)
	g.gas_id = -1
	g.brake_id = 6
	await wait(2.0)
	g.brake_id = -1
	g.v = 0.0
	check(g.car_x > x2 + 8.0, "motorcycle drives with two")
	await wait(1.0)
	flag("bike_stop")


func _tow() -> void:
	# جهاز الفحص يرسم بالمعالج: السحب بعد الرقص حتى ما يبطّأ واحد الثاني
	await until("dance_end", 200.0)
	await wait(3.0)
	g._slow()
	var pull: bool = who == "p5"
	check(g.buddy.button() == "اربط الحبل", "tie button %s" % str(g.buddy.offer))
	check(g.buddy.hint.visible, "line between the cars")
	await pic("a_line")
	if pull:
		await wait(1.0)
		g.buddy.tap()
	for k in 60:
		if not g.buddy.ropes.is_empty():
			break
		await wait(0.25)
	await wait(1.0)
	check(g.buddy.pulling() if pull else g.buddy.towed(), "tied")
	await pic("b_tied")
	flag("tied_" + who)
	await until("tied_p4")
	await until("tied_p5")
	var x: float = g.car_x
	if pull:
		g.gas_id = 5
		g.yaw = 2.6
		g.yaw_hold = 9.0
	var lo: float = 100.0
	var hi: float = 0.0
	var top: float = 0.0
	for k in (260 if pull else 900):
		if pull and k > 70 and absf(g.car_x - x) > 32.0:
			break
		if not pull and FileAccess.file_exists("/tmp/c_pulled_p5"):
			break
		await wait(0.1)
		if not g.buddy.ropes.is_empty():
			var a: int = g.buddy.ropes.values()[0]
			var b: int = g.buddy.ropes.keys()[0]
			var d: float = g.buddy.hook(a, false).distance_to(g.buddy.hook(b, true))
			lo = minf(lo, d)
			hi = maxf(hi, d)
		top = maxf(top, absf(g.v))
		if pull and k == 40:
			g.joy = Vector2(0.35, 0)
		if pull and k == 50:
			g.joy = Vector2.ZERO
		if k == 30 or k == 60:
			await pic("c_pull%d" % k)
	if pull:
		g.gas_id = -1
		g.brake_id = 6
	await wait(3.0)
	g.brake_id = -1
	check(absf(g.car_x - x) > 25.0, "moved %.0f m, top %.1f m/s, gap %.1f to %.1f" % [absf(g.car_x - x), top, lo, hi])
	check(hi < 6.5 and lo > 0.4, "rope stays a sane length")
	check(not g.buddy.ropes.is_empty(), "still tied")
	await pic("d_stop")
	flag("pulled_" + who)
	await until("pulled_p4")
	await until("pulled_p5")
	if not pull:
		g.buddy.tap()
	await wait(1.5)
	check(g.buddy.ropes.is_empty(), "released on both sides")
