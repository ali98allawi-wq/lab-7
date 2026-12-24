extends SceneTree
# الناس ما يدخلون ببعض، السلام للي گدامي، البانزين والمستوى

var g: Node
var n: int = 0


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
	root.get_texture().get_image().save_jpg("shots/q%02d_%s.jpg" % [n, t], 0.85)


func foot(x: float, z: float, h: float, w: float = 1.2) -> void:
	g.in_car = false
	g.me_pose = ""
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	g.yaw = 0.0
	g.tick = 0.0
	await sec(w)


func place(id: String) -> Dictionary:
	for p in g.city.places:
		if p["id"] == id:
			return p
	return {}


func gap(x: float, z: float) -> float:
	return Vector2(g.me_x - x, g.me_z - z).length()


# التكسي يلف من جنب سيارة واگفة بدربه
func cab() -> void:
	g.in_car = false
	g.car_x = 2700.0
	g.car_z = 1411.0
	await foot(2360.0, 1413.4, 0.0, 2.0)
	g.rides.order(place("wash"))
	var t: float = 0.0
	var put: bool = false
	var side: float = 0.0
	while g.rides.cst == "come" and t < 70.0:
		await process_frame
		t += 1.0 / 60.0
		var r: Node = g.rides
		if not put and r.wi < r.way.size() and r.full - r.done > 60.0 and r.cv > 4.0:
			# نقطة على دربه بعد 26 متر
			var at: Vector2 = Vector2(r.cab.position.x, r.cab.position.z)
			var need: float = 26.0
			var d := Vector2(0, 1)
			for k in range(r.wi, r.way.size()):
				var l: float = at.distance_to(r.way[k])
				d = (Vector2(r.way[k]) - at).normalized()
				if l >= need:
					at += d * need
					break
				need -= l
				at = r.way[k]
			g.car_x = at.x
			g.car_z = at.y
			g.car_h = atan2(d.x, d.y)
			put = true
		side = maxf(side, absf(r.dodge))
		if put and side > 2.0 and side < 2.2:
			await shot("cab_goes_around")
	check(put, "a car stood in the taxi's way")
	check(side > 2.0, "taxi moved to the side %.1f" % side)
	check(g.rides.cst == "here", "taxi arrived after %.0f s" % t)
	g.rides.drop_cab()


func _run() -> void:
	await sec(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(1)
	g.hour = 10.0
	g.cash = 90000
	# محل الملابس: أوگف بنفس نقطة البايعة والزبون
	var p: Dictionary = place("clothes")
	await foot(p["x"], p["door"]["z"] - 4.0, PI, 4.0)
	var se: Dictionary = g.shops.cur["seller"]
	g.me_x = se["x"]
	g.me_z = se["z"]
	await sec(0.6)
	check(gap(se["x"], se["z"]) > 0.5, "not inside the seller %.2f" % gap(se["x"], se["z"]))
	var cu: Dictionary = {}
	for q in g.shops.cur["npcs"]:
		if q != se:
			cu = q
	check(not cu.is_empty(), "a customer is here")
	var low: float = 9.0
	for i in 40:
		if i % 10 == 0:
			g.me_x = cu["x"]
			g.me_z = cu["z"]
			await sec(0.25)
		await process_frame
		low = minf(low, gap(cu["x"], cu["z"]))
	check(low > 0.42, "not inside the customer %.2f" % low)
	await shot("shop")
	# الزباين بيناتهم
	low = 9.0
	var bad: int = 0
	for i in 60:
		await sec(0.25)
		var l: Array = g.shops.cur["npcs"]
		for a in l.size():
			for b in a:
				if l[a].has("sit") or l[b].has("sit"):
					continue
				var d: float = Vector2(l[a]["x"] - l[b]["x"], l[a]["z"] - l[b]["z"]).length()
				low = minf(low, d)
				if d < 0.4:
					bad += 1
	check(bad < 12, "customers do not stand in each other: closest %.2f, %d samples" % [low, bad])
	# السلام: بس الي گدامي
	g.me_x = se["x"]
	g.me_z = float(se["z"]) + 2.6
	g.me_h = PI
	g.cam_h = PI
	await sec(0.3)
	for q in g.shops.cur["npcs"]:
		q["say"] = 0.0
	g.hello()
	var ans: int = 0
	for q in g.shops.cur["npcs"]:
		ans += int(q["say"] > 0.0)
	check(ans == 1 and se["say"] > 0.0, "only the one in front answers: %d" % ans)
	await sec(0.6)
	await shot("hello_one")
	await sec(3.0)
	g.me_h = 0.0
	g.cam_h = 0.0
	for q in g.shops.cur["npcs"]:
		q["say"] = 0.0
	g.hello()
	check(se["say"] <= 0.0, "nobody behind me answers")
	# الشارع: الناس تلف من جنبي
	await foot(2360.0, 1413.4, 0.0, 6.0)
	var pd: Dictionary = {}
	for i in 60:
		if not g.crowd.peds.is_empty():
			pd = g.crowd.peds[0]
			break
		await sec(0.5)
	check(not pd.is_empty(), "a walker is near")
	if not pd.is_empty():
		var sm: Dictionary = pd
		g.me_x = sm["x"] + sm["d"] * 4.0
		g.me_z = sm["z"]
		var x0: float = sm["x"]
		low = 9.0
		for i in 160:
			await process_frame
			low = minf(low, Vector2(sm["x"] - g.me_x, sm["z"] + sm["oz"] - g.me_z).length())
			if i == 60:
				await shot("walker")
		check(low > 0.45, "walker goes around me %.2f, walked %.1f" % [low, absf(sm["x"] - x0)])
		g.me_x = sm["x"]
		g.me_z = sm["z"] + sm["oz"]
		await sec(0.4)
		check(Vector2(sm["x"] - g.me_x, sm["z"] + sm["oz"] - g.me_z).length() > 0.45, "I cannot stand inside him")
	# البانزين: سيارة تمشي 4 كم تصرف العُشر
	var c: Dictionary = g.my_car()
	c["f"] = 1.0
	g.car_x = 2510.0
	g.car_z = 1407.4
	g.car_h = PI / 2.0
	g.in_car = true
	g.v = 15.0
	var z0: float = g.car_x
	g.gas_id = 5
	var lim: int = 0
	while absf(g.car_x - z0) < 90.0 and lim < 1500:
		lim += 1
		await process_frame
	check(lim < 1500, "road is free")
	g.gas_id = -1
	g.v = 0.0
	var used: float = (1.0 - c["f"]) / absf(g.car_x - z0) * 1000.0
	check(used > 0.012 and used < 0.0145, "a tank lasts %.0f km" % (1.0 / used))
	check(g.xp_need() == 150.0, "level 1 needs %.0f" % g.xp_need())
	await cab()
	print("PEOPLE DONE ", n)
	quit()
