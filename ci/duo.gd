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
		var w: Dictionary = g.Store.new_world("بغداد", g.pname)
		g.Store.save_world(w)
		g._enter_world(w)
	else:
		await wait(5.0)
		g._near_panel()
		await hold(func() -> bool: return not g.net.rooms.is_empty(), 60.0)
		g.net.join(g.net.rooms.keys()[0])
	await hold(func() -> bool: return g.mode == "play" and g.net.players.size() == 1, 90.0)
	check(g.net.players.size() == 1, "two players")
	g.hour = 10.0
	var fr: int = g.net.players.keys()[0]
	var d: Dictionary = g.city.docks[0]
	g.in_car = false
	g.me_x = d["x"] + (2.6 if who == "a" else 0.4)
	g.me_z = d["z"]
	g.me_h = PI / 2.0
	g.cam_h = PI / 2.0
	flag("at_" + who)
	await until("at_a")
	await until("at_b")
	await wait(2.0)
	if who == "a":
		g._slow()
		check(g.near_act.get("act", "") == "boat", "boat button")
		g._enter_place()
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
	check(g.rides.bst == "go" and far < 1.2, "together on the water %.1f m, state %s" % [far, g.rides.bst])
	check(g.rides.live.size() == 1, "one boat for both %d" % g.rides.live.size())
	if who == "b":
		await pic("b_ride")
		g.yaw = 1.3
		g.yaw_hold = 5.0
		await wait(0.6)
		await pic("b_ride_side")
	await hold(func() -> bool: return not g.rides.on_boat(), 70.0)
	check(g.city.pier_at(g.pos2()) == 1, "both land")
	flag("land_" + who)
	await until("land_a")
	await until("land_b")
	# التكسي
	g.me_pose = ""
	g.me_x = 1400.0 + (0.0 if who == "a" else 5.0)
	g.me_z = 420.0 + 9.8
	g.car_x = 1400.0
	g.car_z = 480.0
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
		g.me_z = g.rides.cab.position.z + (3.0 if g.rides.cab.position.z > 420.0 else -3.0)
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
		g.me_z = o["car"].position.z + (6.0 if o["car"].position.z < 420.0 else -6.0)
		g.cam_h = 0.0 if g.me_z < o["car"].position.z else PI
		await wait(0.3)
		await pic("c_taxi_go")
		flag("seen")
		await until("cab_gone")
		check(g.net.players[fr]["kind"] != "taxi", "his own car is back")
	# الموسيقى: صاحبي يسمع سيارتي إذا عالية وقريب
	if who == "a":
		g.car_x = 1400.0
		g.car_z = 424.0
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
		g.me_x = 1408.0
		g.me_z = 424.0
		await wait(2.5)
		var pl: Node = g.net.players[fr].get("mp")
		check(pl != null and pl.playing and pl.volume_db > -30.0 and pl.gd.bus == "cars", "hears the car at 8 m %.0f dB" % (pl.volume_db if pl != null else -99.0))
		g.me_x = 1423.0
		await wait(2.5)
		check(pl.volume_db < -50.0, "silent at 23 m %.0f dB" % pl.volume_db)
		g.me_x = 1408.0
		flag("heard")
		await until("low")
		await wait(2.5)
		check(pl.volume_db < -50.0, "silent when he turns it down %.0f dB" % pl.volume_db)
		flag("heard2")
	print("DUO DONE")
	await wait(2.0)
	quit()
