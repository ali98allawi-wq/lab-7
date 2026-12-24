extends SceneTree
# البلم وتأجير التكسي ومشهد الشراء والنهر الجديد

var g: Node
var n: int = 0
var has_pic: bool = false


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func check(ok: bool, t: String) -> void:
	print(("PASS " if ok else "SCRIPT ERROR FAIL ") + t)


func shot(t: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/r%02d_%s.jpg" % [n, t], 0.85)


func foot(x: float, z: float, h: float) -> void:
	g.in_car = false
	g.me_pose = ""
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	g.yaw = 0.0
	g.tick = 0.0
	await sec(1.2)


func _run() -> void:
	await sec(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.auto_q = false
	g.set_quality(1)
	g.hour = 10.0
	var City: GDScript = preload("res://city.gd")
	var ct: RefCounted = g.city
	# الحفظ القديم: الي چان ورا النهر ينتقل
	var d0: Dictionary = g.state()
	d0.erase("map")
	d0["cx"] = 1190.0
	d0["cz"] = 700.0
	d0["x"] = 900.0
	d0["z"] = 843.0
	g.apply_state(d0)
	var hm: Dictionary = ct.places[0]
	check(g.pos2().distance_to(Vector2(hm["x"], hm["z"])) < 30.0 and Vector2(g.car_x, g.car_z).distance_to(Vector2(hm["x"], hm["z"])) < 30.0, "old save starts at the garage")
	for p in ct.places:
		g.nav.set_place(p)
		g.nav.update(Vector2(1500.0, 300.0))
		check(g.nav.length > 50.0 and g.nav.length < 9000.0, "way to %s %d m" % [p["id"], int(g.nav.length)])
	g.nav.clear()
	g.open_map()
	await sec(0.6)
	await shot("map")
	g.close_dialog()
	# البلم: يمشي للمسطبة، يعبر، ينزل
	var d: Dictionary = ct.docks[0]
	var e0: Vector2 = d["e"] - d["o"] * 5.0
	await foot(e0.x, e0.y, atan2(d["o"].x, d["o"].y))
	await shot("landing")
	g.joy = Vector2(0, -0.7)
	for i in 400:
		await process_frame
		if g.me_abs() < -0.9:
			break
	g.joy = Vector2.ZERO
	await sec(0.4)
	check(ct.pier_at(g.pos2()) == 0 and g.me_abs() > g.City.SEA and g.me_abs() < -0.5, "walks down to the raft, not into the water %.2f" % g.me_abs())
	check(g.near_act.get("act", "") == "boat", "boat button %s" % str(g.near_act))
	await shot("pier")
	var c0: int = g.cash
	g._enter_place()
	await sec(0.3)
	check(g.dialog != null, "asks where to go")
	await shot("boat_ask")
	g.close_now()
	var fee: int = g.rides.boat_cost(0, 1)
	g.rides._board(false, 1)
	var pr: float = g.me_x
	var hop: Array = []
	for i in 14:
		await process_frame
		if absf(g.me_x - pr) > 0.05:
			hop.append(absf(g.me_x - pr))
		pr = g.me_x
	await sec(1.4)
	check(hop.is_empty() or hop.size() == 1 and hop[0] > 2.0, "no walking on the water %s" % str(hop))
	check(g.rides.on_boat() and g.cash == c0 - fee, "sits in the boat")
	await shot("boat_sit")
	g.yaw = 1.4
	g.yaw_hold = 9.0
	await sec(3.0)
	await shot("boat_side")
	g.cam_h += 2.2
	await sec(5.0)
	check(g.rides.bst == "go" and g.rides.bv > 3.0, "boat moves %.1f" % g.rides.bv)
	await shot("boat_mid")
	check(ct.on_water(Vector2(g.state()["x"], g.state()["z"])) == false, "save spot is on land")
	g.rides.bs = g.rides.blen - 120.0
	var k: float = 0.0
	while g.rides.on_boat() and k < 90.0:
		await sec(0.5)
		k += 0.5
	check(ct.pier_at(g.pos2()) == 1, "lands on the other side after %.0f s" % k)
	await sec(0.8)
	await shot("landed")
	check(g.me_pose == "" and g.near_act.get("act", "") == "boat", "can go back")
	g.rides._board(false, 0)
	await sec(13.0)
	g.rides.act("ride_go")
	await sec(4.0)
	g._enter_place()
	await sec(3.5)
	check(ct.pier_at(g.pos2()) == 0 and not g.rides.on_boat(), "skip crosses at once")
	# التكسي: يجي، نصعد ورا، يوصلنا
	await foot(2360.0, 1413.3, PI)
	g.rides.open()
	await sec(0.6)
	await shot("cab_list")
	g.close_now()
	var to: Dictionary = {}
	for p in ct.places:
		if p["id"] == "food":
			to = p
	c0 = g.cash
	g.rides.order(to)
	check(g.rides.cst == "come", "taxi ordered")
	k = 0.0
	while g.rides.cst == "come" and k < 60.0:
		await sec(0.25)
		k += 0.25
	check(g.rides.cst == "here", "taxi arrives after %.0f s" % k)
	await sec(0.6)
	await shot("cab_here")
	var cp: Vector3 = g.rides.cab.position
	check(Vector2(cp.x, cp.z).distance_to(g.pos2()) < 14.0, "taxi stops near me %.1f" % Vector2(cp.x, cp.z).distance_to(g.pos2()))
	g.me_z = cp.z + 2.4
	g.me_x = cp.x - 2.0
	g.tick = 0.0
	await sec(0.6)
	check(g.near_act.get("act", "") == "cab_in", "taxi button")
	g._enter_place()
	var ajar: float = 0.0
	for i in 120:
		if ajar > 0.6:
			break
		await sec(0.1)
		for q in g.rides.cab.get_meta("doors").values():
			ajar = maxf(ajar, q[2])
		if i % 8 == 7:
			await shot("cab_in%d" % i)
	check(ajar > 0.6, "door opens to get in %.2f" % ajar)
	k = 0.0
	while g.rides.cst != "ride" and k < 12.0:
		await sec(0.25)
		k += 0.25
	check(g.rides.cst == "ride" and g.buddy.st == "sit", "sits in the back")
	await sec(3.0)
	var dr: Array = g.rides.cab.get_meta("doors").values()
	check(dr.all(func(q: Array) -> bool: return q[2] < 0.02), "all doors are shut on the way")
	var worst: float = 0.0
	var top: float = 0.0
	k = 0.0
	var pics: int = 0
	while g.rides.cst == "ride" and k < 260.0:
		await sec(0.25)
		k += 0.25
		top = maxf(top, g.rides.cv)
		var q := Vector2(g.rides.cab.position.x, g.rides.cab.position.z)
		# بعده عن أقرب خط شارع
		var off: float = maxf(0.0, g.city.road_d(q.x, q.y) + 6.0) if g.city._deck_y(q.x, q.y, INF) < -900.0 else 0.0
		if g.rides.yard.has("road") and g.rides.wi >= int(g.rides.yard["i"]):
			off = 0.0
		if off > 8.0 and worst <= 8.0:
			print("OFF ROAD at ", q, " way ", g.rides.wi, " ", g.rides.way)
			await shot("off_road")
		worst = maxf(worst, off)
		if int(k) % 12 == 5 and fmod(k, 1.0) == 0.0 and pics < 6:
			pics += 1
			await shot("cab_ride%d" % pics)
	check(g.rides.cst == "paid" or g.rides.cst == "off" or g.rides.cst == "", "taxi arrives, %.0f s, top %.1f m/s" % [k, top])
	check(worst < 8.0, "taxi stays on the road, %.1f m" % worst)
	k = 0.0
	ajar = 0.0
	while g.buddy.st != "" and k < 12.0:
		await sec(0.1)
		k += 0.1
		for q in g.rides.cab.get_meta("doors").values():
			ajar = maxf(ajar, q[2])
		if ajar > 0.6 and not has_pic:
			has_pic = true
			await shot("cab_open_out")
	check(ajar > 0.6, "door opens to get out %.2f" % ajar)
	check(g.buddy.st == "" and g.cash < c0, "gets out and pays %d" % (c0 - g.cash))
	var dv := Vector2(to["x"], to["door"]["z"])
	check(g.pos2().distance_to(dv) < 24.0 and g.me_z < to["rz"] - 14.0, "in the yard of the restaurant, %.1f m from the door" % g.pos2().distance_to(dv))
	await shot("cab_out")
	k = 0.0
	while g.rides.cab != null and k < 90.0:
		await sec(0.5)
		k += 0.5
	check(g.rides.cab == null, "taxi leaves")
	# تخطي
	for p in ct.places:
		if p["id"] == "wash":
			to = p
	g.rides.order(to)
	k = 0.0
	while g.rides.cst != "here" and k < 60.0:
		await sec(0.25)
		k += 0.25
	g.me_x = g.rides.cab.position.x + 2.6
	g.me_z = g.rides.cab.position.z + 2.6
	g.buddy.board_cab()
	k = 0.0
	while g.rides.cst != "ride" and k < 20.0:
		await sec(0.25)
		k += 0.25
	await sec(1.0)
	g.rides.act("ride_skip")
	k = 0.0
	while g.buddy.st != "" and k < 14.0:
		await sec(0.25)
		k += 0.25
	check(absf(g.me_x - to["x"]) < 20.0 and g.me_z > to["z"] - 20.0 and g.me_z < to["rz"] + 9.0 and g.buddy.st == "", "skip takes me there")
	g.rides.drop_cab()
	# كل الساحات: وين يدخل التكسي ووين يبقى بالشارع
	for p in ct.places:
		for dd in [1.0, -1.0]:
			var y: Dictionary = g.rides._yard(p, dd, p["x"], p["z"] + 14.0)
			print("YARD ", p["id"], " ", dd, " ", "z+%.0f dx %.0f" % [float(y["zs"]) - p["b"], y["dx"]] if not y.is_empty() else "street")
	# واگف بساحة السوبرماركت: التكسي يدخله ويطلع بيه
	var mk: Dictionary = {}
	for p in ct.places:
		if p["id"] == "mk1":
			mk = p
	await foot(mk["x"] + 3.0, mk["door"]["z"] + 12.0, 0.0)
	await sec(1.5)
	g.rides.order(to)
	check(g.rides.yard.has("p"), "taxi comes into the yard")
	k = 0.0
	while g.rides.cst != "here" and k < 60.0:
		await sec(0.25)
		k += 0.25
	await sec(0.6)
	var cy := Vector2(g.rides.cab.position.x, g.rides.cab.position.z)
	check(cy.distance_to(g.pos2()) < 14.0 and cy.y < mk["rz"] - 12.0, "waits in the yard %.1f m from me" % cy.distance_to(g.pos2()))
	g.cam_h = atan2(cy.x - g.me_x, cy.y - g.me_z)
	await sec(0.4)
	await shot("yard_here")
	g.open_map()
	await sec(0.5)
	await shot("yard_map")
	g.close_dialog()
	g.buddy.board_cab()
	k = 0.0
	while g.rides.cst != "ride" and k < 25.0:
		await sec(0.25)
		k += 0.25
	await sec(3.0)
	await shot("yard_out")
	k = 0.0
	while g.rides.wi < 3 and k < 45.0:
		await sec(0.25)
		k += 0.25
	await sec(3.0)
	var cr: Vector3 = g.rides.cab.position
	check(g.rides.cst == "ride" and g.city.road_d(cr.x, cr.z) < 1.0, "back on the road")
	g.rides.drop_cab()
	await sec(0.5)
	# الخطوات المسجلة
	var st: AudioStreamPlayer = g.sounds.shots["road0"]
	check(st.stream != null and st.stream.get_length() > 0.2 and g.sounds.shots["grass5"].stream.get_length() > 0.2, "recorded steps %.2f s" % st.stream.get_length())
	# مسجل السيارة: جوّه صافي، برّه مكتوم وأخفض، وبعيد ما ينسمع
	g.radio_on = true
	g.music.lvl = 1.0
	g.car_x = 2360.0
	g.car_z = 1407.4
	g.in_car = true
	await sec(1.0)
	var bus: int = AudioServer.get_bus_index("car")
	var inn: float = g.music.from_car()
	check(inn == 1.0 and not AudioServer.is_bus_effect_enabled(bus, 0), "clear inside")
	await shot("music_car")
	await foot(2363.0, 1407.4, 0.0)
	await sec(0.6)
	var near: float = g.music.from_car()
	check(near > 0.1 and near < 0.6 and AudioServer.is_bus_effect_enabled(bus, 0), "muffled beside the car %.2f" % near)
	g.me_x = 2372.0
	check(g.music.from_car() < near * 0.6 and g.music.from_car() > 0.0, "fades with distance %.2f" % g.music.from_car())
	g.me_x = 2381.0
	check(g.music.from_car() == 0.0, "silent after 20 m")
	g.me_x = 2366.0
	g.music.lvl = 0.3
	check(g.music.from_car() == 0.0, "low volume stays in the car")
	g.radio_on = false
	# مشهد الشراء
	g.scene.deal(true, "صالون شاه 2019", 12500, preload("res://people.gd").seeded(77, "m"), "أبو حيدر")
	check(g.scene.on and not g.b_gas.visible and not g.stick.visible and not g.mini.visible and g.b_skip.visible, "only skip is shown")
	for at in [0.8, 2.2, 3.6, 4.6, 5.6, 6.9, 7.9, 8.9, 9.8, 10.8, 11.6]:
		while g.scene.on and g.scene.t < at:
			await process_frame
		await shot("deal_%.0f" % (at * 10.0))
	while g.scene.on:
		await process_frame
	await sec(0.3)
	check(not g.b_skip.visible and g.mini.visible, "controls come back")
	g.scene.deal(false, "بيكب 2016", 9000, preload("res://people.gd").seeded(79, "m"), "أبو علي")
	await sec(1.5)
	g.scene.skip()
	await sec(1.2)
	check(not g.scene.on, "skip ends the scene")
	await shot("after")
	print("RIDE DONE ", n)
	quit()
