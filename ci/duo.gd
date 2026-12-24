extends SceneTree
# لاعبين: يركبون البلم سوا، وواحد يأجر تكسي والثاني يشوفه
var g: Node
var who: String = "a"


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	for q in OS.get_cmdline_user_args():
		who = q
	_run()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func pic(t: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		root.get_texture().get_image().save_jpg("shots/d_%s.jpg" % t, 0.88)


func check(ok: bool, t: String) -> void:
	print("PASS " if ok else "SCRIPT ERROR FAIL ", who, " ", t)


func flag(t: String) -> void:
	FileAccess.open("/tmp/c_" + t, FileAccess.WRITE).store_string("1")


func until(t: String, sec: float = 90.0) -> void:
	var k: float = 0.0
	while not FileAccess.file_exists("/tmp/c_" + t) and k < sec:
		await wait(0.1)
		k += 0.1


func hold(c: Callable, sec: float) -> bool:
	var k: float = 0.0
	while not c.call() and k < sec:
		await wait(0.1)
		k += 0.1
	return c.call()


func _run() -> void:
	await wait(0.3)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.pname = "حويدر" if who == "a" else "علي"
	g.made = true
	g.auto_q = false
	g.set_quality(1)
	if who == "a":
		g.account.asked = true
		g.front.enter()
	else:
		await wait(5.0)
		await wait(2.0)
		g.account.asked = true
		g.front.enter()
	await hold(func() -> bool: return g.mode == "play" and g.net.players.size() == 1, 90.0)
	check(g.net.players.size() == 1, "two players")
	g.hour = 10.0
	var fr: int = g.net.players.keys()[0]
	var d: Dictionary = g.city.docks[0]
	g.in_car = false
	g.me_x = d["x"] + d["s"].x * (1.5 if who == "a" else -1.0)
	g.me_z = d["z"] + d["s"].y * (1.5 if who == "a" else -1.0)
	g.me_g = g.City.RAFT
	g.me_h = atan2(d["o"].x, d["o"].y)
	g.cam_h = g.me_h
	flag("at_" + who)
	await until("at_a")
	await until("at_b")
	await wait(2.0)
	if who == "a":
		g._slow()
		check(g.near_act.get("act", "") == "boat", "boat button")
		g.rides._board(false, 1)
		await hold(func() -> bool: return g.rides.bst == "wait", 6.0)
		check(g.rides.bst == "wait", "boat waits for the friend")
		flag("a_in")
		await until("b_in", 20.0)
		g.rides.act("ride_go")
	else:
		await until("a_in")
		await wait(1.0)
		g._slow()
		check(g.near_act.get("act", "") == "boat_with", "ride along button %s" % str(g.near_act))
		await pic("a_wait")
		g._enter_place()
		await hold(func() -> bool: return g.rides.bst == "wait" or g.rides.bst == "go", 6.0)
		check(g.rides.seat == 1, "own seat %d" % g.rides.seat)
		flag("b_in")
	await wait(9.0)
	var far: float = g.pos2().distance_to(Vector2(g.net.players[fr]["me"].position.x, g.net.players[fr]["me"].position.z))
	check(g.rides.bst == "go" and far < 2.0, "together on the water %.1f m, state %s" % [far, g.rides.bst])
	check(g.rides.live.size() == 1, "one boat for both %d" % g.rides.live.size())
	if who == "b":
		await pic("b_ride")
		g.yaw = 1.3
		g.yaw_hold = 5.0
		await wait(0.6)
		await pic("b_ride_side")
	if who == "a":
		await wait(4.0)
		g.rides.bs = g.rides.blen - 60.0
	await hold(func() -> bool: return not g.rides.on_boat(), 70.0)
	check(g.city.pier_at(g.pos2()) == 1, "both land")
	flag("land_" + who)
	await until("land_a")
	await until("land_b")
	# الاثنين بنفس النقطة بالضبط، وسياراتهم بنفس المكان
	g.car_x = 2580.0
	g.car_z = 1410.6
	g.car_h = 0.0
	g.me_x = 2578.0
	g.me_z = 1413.6
	g.tick = 0.0
	await wait(4.0)
	far = g.pos2().distance_to(Vector2(g.net.players[fr]["me"].position.x, g.net.players[fr]["me"].position.z))
	check(far > 0.5, "players at one point move apart %.2f" % far)
	var cf: float = Vector2(g.car_x - g.net.players[fr]["car"].position.x, g.car_z - g.net.players[fr]["car"].position.z).length()
	check(cf > 2.2, "cars at one point move apart %.1f" % cf)
	await pic("apart")
	flag("ap_" + who)
	await until("ap_a")
	await until("ap_b")
	# التكسي
	g.me_pose = ""
	g.me_x = 2580.0 + (0.0 if who == "a" else 5.0)
	g.me_z = 1413.6
	g.car_x = 2580.0
	g.car_z = 1410.6
	g.tick = 0.0
	await wait(2.0)
	if who == "a":
		var to: Dictionary = {}
		for p in g.city.places:
			if p["id"] == "wash":
				to = p
		g.rides.order(to)
		check(await hold(func() -> bool: return g.rides.cst == "here", 40.0), "taxi here")
		g.me_x = g.rides.cab.position.x
		g.me_z = g.rides.cab.position.z + (3.0 if g.rides.cab.position.z > 1404.0 else -3.0)
		await wait(1.0)
		flag("cab_here")
		g.buddy.board_cab()
		check(await hold(func() -> bool: return g.rides.cst == "ride", 14.0), "taxi ride")
		await wait(5.0)
		flag("cab_go")
		await until("seen")
		g.rides.act("ride_skip")
		check(await hold(func() -> bool: return g.buddy.st == "", 15.0), "arrives")
		await hold(func() -> bool: return g.rides.cab == null, 20.0)
		await wait(1.5)
		flag("cab_gone")
	else:
		await until("cab_here")
		var o: Dictionary = g.net.players[fr]
		check(is_instance_valid(o.get("ghost")) and o["ghost"].visible, "his parked car stays")
		check(o["kind"] == "taxi" and o["car"].get_meta("driver").visible and o["me"].visible, "sees the taxi and its driver")
		var c := Vector2(o["car"].position.x, o["car"].position.z)
		g.cam_h = atan2(c.x - g.me_x, c.y - g.me_z)
		await wait(1.2)
		await pic("c_taxi")
		await wait(1.8)
		await pic("c_taxi_in")
		await until("cab_go")
		o = g.net.players[fr]
		var gap: float = Vector2(o["me"].global_position.x - o["car"].position.x, o["me"].global_position.z - o["car"].position.z).length()
		check(gap < 1.8, "friend sits inside the moving taxi %.2f" % gap)
		g.me_x = o["car"].position.x
		g.me_z = o["car"].position.z + (6.0 if o["car"].position.z < 1404.0 else -6.0)
		g.cam_h = 0.0 if g.me_z < o["car"].position.z else PI
		await wait(0.3)
		await pic("c_taxi_go")
		flag("seen")
		await until("cab_gone")
		check(g.net.players[fr]["kind"] != "taxi" and not g.net.players[fr].has("ghost"), "his own car is back")
	# الموسيقى: صاحبي يسمع سيارتي إذا عالية وقريب
	if who == "a":
		g.car_x = 2580.0
		g.car_z = 1407.4
		g.in_car = true
		g.music.lvl = 1.0
		g.radio_on = true
		g.music.tell()
		await wait(1.0)
		flag("loud")
		await until("heard")
		g.music.louder(-0.7)
		await wait(1.5)
		flag("low")
		await until("heard2")
	else:
		await until("loud")
		g.me_x = 2588.0
		g.me_z = 1407.4
		await wait(2.5)
		var pl: Node = g.net.players[fr].get("mp")
		check(pl != null and pl.playing and pl.volume_db > -30.0 and pl.gd.bus == "cars", "hears the car at 8 m %.0f dB" % (pl.volume_db if pl != null else -99.0))
		g.me_x = 2603.0
		await wait(2.5)
		check(pl.volume_db < -50.0, "silent at 23 m %.0f dB" % pl.volume_db)
		g.me_x = 2588.0
		flag("heard")
		await until("low")
		await wait(2.5)
		check(pl.volume_db < -50.0, "silent when he turns it down %.0f dB" % pl.volume_db)
		flag("heard2")
	await _new_things(fr)
	print("DUO DONE")
	await wait(2.0)
	quit()


func press(t: String) -> void:
	for q in g.ui.find_children("*", "Button", true, false):
		if q.text.begins_with(t) and q.is_visible_in_tree() and not q.is_queued_for_deletion() and not q.disabled:
			q.pressed.emit()
			return
	check(false, "button " + t)


# التحديث 3.8: الحركات والجنطة عند الصديق، والبيع والهدية والسباق
func _new_things(fr: int) -> void:
	g.music.stop()
	g.radio_on = false
	g.in_car = false
	g.me_x = 2576.0 if who == "a" else 2579.0
	g.me_z = 1413.6
	g.me_h = 0.0 if who == "a" else -PI / 2.0
	g.car_x = 2570.0 if who == "a" else 2588.0
	g.car_z = 1407.4
	g.car_h = PI / 2.0
	g.cash = 10000
	g.life.reset()
	g.scene.mute = true
	var fp: Dictionary = g.net.players[fr]
	if who == "a":
		g.kit.has = true
		g._make_me()
		g.tick = 0.0
		g.idle_i = 4
	flag("n_" + who)
	await until("n_a")
	await until("n_b")
	if who == "a":
		await hold(func() -> bool: return g.pose_now() == "i4", 15.0)
		await until("saw_idle")
		g.life.hurt(9.0, true)
		await until("saw_fall")
		await hold(func() -> bool: return not g.life.busy(), 6.0)
	else:
		g.cam_h = -PI / 2.0
		check(await hold(func() -> bool: return g.net.players[fr]["me"].want == "dance" and g.net.players[fr]["me"].dance == 10, 20.0), "sees the idle move")
		check(bool(g.net.players[fr]["me"].look.get("pack", false)), "sees the bag")
		await wait(0.6)
		await pic("e_idle")
		check(g.bubbles.draws.size() > 0, "name over the friend")
		flag("saw_idle")
		check(await hold(func() -> bool: return g.net.players[fr]["me"].want == "down", 8.0), "sees him fall")
		await wait(0.5)
		await pic("e_fall")
		flag("saw_fall")
	# تحويل فلوس لحد 500 ألف
	if who == "a":
		g._open_ring()
		await wait(0.3)
		g.close_now()
		g.deal.open_people()
		press("علي")
		await wait(0.3)
		g.deal.price = 300
		g.deal._send()
		check(g.cash == 9700 and g.deal.left() == 200, "sent 300, 200 left")
		g.deal.to = fr
		g.deal.price = 500
		g.deal._send()
		check(g.cash == 9500 and g.deal.left() == 0, "the cap holds")
		g.deal.open_send()
		g.close_now()
		flag("cash")
	else:
		await until("cash")
		check(await hold(func() -> bool: return g.cash == 10500, 8.0), "money arrives %d" % g.cash)
		# قفزة يشوفها الصديق
		await until("cam")
		g._hop()
	if who == "a":
		flag("cam")
		check(await hold(func() -> bool: return g.net.players[fr]["me"].hop_t >= 0.0, 8.0), "sees the friend jump")
	# بيع سيارة بمعارض الحبيبية
	var sp: Dictionary = g.deal._show()
	g.me_pose = ""
	g.me_x = sp["x"] + (0.0 if who == "a" else 0.4)
	g.me_z = float(sp["rz"]) - 22.0 + (0.0 if who == "a" else 2.6)
	g.me_h = 0.0 if who == "a" else PI
	g.cam_h = g.me_h
	if who == "a":
		g.garage.append(g.trade.new_car("sport", 0.9, 0.9))
		g.take_car(1, Vector2(g.me_x + 6.0, g.me_z), 0.0)
		g.cash = 1000
	else:
		g.cash = 9000
	g.tick = 0.0
	flag("s_" + who)
	await until("s_a")
	await until("s_b")
	await wait(3.0)
	g.scene.mute = false
	var n0: int = g.garage.size()
	if who == "a":
		g._slow()
		check(g.near_act.get("act", "") == "deal_on", "offer button %s" % str(g.near_act))
		g._enter_place()
		await wait(0.4)
		g.deal.ask_p = 4000
		g.deal.open_sell()
		press("اعرضها")
		await hold(func() -> bool: return not g.deal.bid.is_empty(), 25.0)
		check(g.deal.bid.get("price", 0) == 2000, "low bid arrives")
		g.deal.bid["back"] = 3000
		press("رد بهذا")
		await hold(func() -> bool: return not g.deal.bid.is_empty(), 25.0)
		press("موافق")
		check(g.garage.size() == n0 - 1 and g.cash == 4000 and g.my_car()["k"] != "sport", "sold %d" % g.cash)
		check(g.scene.on, "seller sees the scene")
		await wait(3.0)
		g.scene.skip()
		await hold(func() -> bool: return not g.scene.on, 6.0)
		check(not g.scene.on, "skip works")
	else:
		check(await hold(func() -> bool: return g.deal.shop.has(fr), 20.0), "his car is on offer")
		await wait(0.5)
		g._slow()
		check(g.near_act.get("act", "") == "deal_see", "specs button %s" % str(g.near_act))
		await pic("f_see")
		g._enter_place()
		await wait(0.8)
		g.deal.offer = 2000
		g.deal.open_buy(fr)
		await wait(0.4)
		await pic("f_buy")
		press("اعرض السعر")
		check(g.cash == 7000, "money is held")
		check(await hold(func() -> bool: return g.deal.wait_in.is_empty(), 25.0) and g.cash == 9000 and int(g.deal.shop[fr]["price"]) == 3000, "counter offer %s" % g.deal.said)
		await wait(0.4)
		await pic("f_counter")
		press("اشتري بالسعر")
		check(await hold(func() -> bool: return g.garage.size() == n0 + 1, 25.0) and g.cash == 6000 and g.my_car()["k"] == "sport", "car is mine %d" % g.cash)
		await wait(2.0)
		check(g.scene.on, "buyer sees the scene")
		await pic("f_scene")
		g.scene.skip()
		await hold(func() -> bool: return not g.scene.on, 6.0)
	flag("sold_" + who)
	await until("sold_a")
	await until("sold_b")
	g.scene.mute = true
	g.cash = 13000 if who == "a" else 7000
	g.me_x = 2576.0 if who == "a" else 2579.0
	g.me_z = 1413.6
	g.car_x = 2570.0 if who == "a" else 2588.0
	g.car_h = PI / 2.0
	# سباق
	g.in_car = true
	g.car_z = 1407.4
	g.tick = 0.0
	flag("r_" + who)
	await until("r_a")
	await until("r_b")
	await wait(2.0)
	if who == "a":
		g.deal.bet = 100
		g.deal.to = fr
		g.deal.open_race()
		await wait(0.5)
		press("تحدّى")
	else:
		await hold(func() -> bool: return g.dialog != null, 20.0)
		await wait(0.5)
		await pic("g_race_ask")
		press("قبلت")
	check(await hold(func() -> bool: return not g.deal.race.is_empty(), 10.0) and g.deal.held(), "race counts down")
	await wait(1.5)
	await pic("g_race_count")
	check(await hold(func() -> bool: return not g.deal.held(), 10.0), "race starts")
	await wait(1.5)
	await pic("g_race_go")
	if who == "a":
		var at: Vector2 = g.deal.race["at"]
		g.car_x = at.x
		g.car_z = at.y
	check(await hold(func() -> bool: return g.deal.race.is_empty(), 15.0), "race ends")
	check(g.cash == (13100 if who == "a" else 6900), "winner takes the bet %d" % g.cash)
