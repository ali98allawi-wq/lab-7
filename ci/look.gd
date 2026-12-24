extends SceneTree
# صور المدينة الجديدة: من فوگ، من الشارع، وبالحركة

var g: Node
var n: int = 0


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func shot(t: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/l%02d_%s.jpg" % [n, t], 0.88)


func w(px: float, py: float) -> Vector2:
	return Vector2((px - 125.0) * 4.07, py * 4.07)


func air(a: Vector2, y: float, b: Vector2, t: String) -> void:
	var c := Camera3D.new()
	c.far = 5000.0
	c.fov = 50.0
	g.sv.add_child(c)
	c.position = Vector3(a.x, y, a.y)
	c.look_at(Vector3(b.x, 0, b.y), Vector3.UP)
	c.make_current()
	for q in g.hud:
		q.modulate.a = 0.0
	await sec(0.6)
	await shot(t)
	for q in g.hud:
		q.modulate.a = 1.0
	c.queue_free()
	g.cam.make_current()


func stand(p: Vector2, h: float, t: String) -> void:
	g.in_car = false
	g.me_x = p.x
	g.me_z = p.y
	g.me_g = g.ground_y(p)
	g.me_y = 0.0
	g.me_h = h
	g.cam_h = h
	await sec(1.4)
	await shot(t)


func drive(p: Vector2, t: String, d: float = 1.0) -> void:
	var e: Dictionary = g.nav.snap_road(p.x, p.y)
	var f: Vector2 = Vector2(e["f"]) * d
	var q: Vector2 = Vector2(e["p"]) + Vector2(-f.y, f.x) * g.city.lane(e["e"])
	g.car_x = q.x
	g.car_z = q.y
	g.car_h = atan2(f.x, f.y)
	g.car_gy = g.ground_y(q)
	g.cam_h = g.car_h
	g.in_car = true
	g.v = 0.0
	await sec(1.6)
	await shot(t)


func _run() -> void:
	await sec(0.2)
	g = current_scene
	var t0: int = Time.get_ticks_msec()
	while not g.ready_ok:
		await process_frame
	print("LOOK LOAD DONE ms ", Time.get_ticks_msec() - t0)
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(2)
	g.hour = 10.0
	var home: Dictionary = g.city.places[0]
	var hp := Vector2(home["x"], home["rz"])
	await stand(Vector2(home["x"] - 1.0, home["z"] + 12.0), 0.0, "home")
	await stand(hp + Vector2(0, -7.0), PI / 2.0, "street")
	await drive(hp, "drive")
	await drive(hp, "drive2", -1.0)
	await air(hp + Vector2(-260, 260), 160.0, hp, "air_center")
	await air(w(300, 700), 420.0, w(480, 520), "air_port")
	await air(w(640, 780), 300.0, w(715, 640), "air_airport")
	await air(w(560, 330), 330.0, w(520, 60), "air_north")
	await air(w(940, 560), 300.0, w(900, 420), "air_delta")
	await drive(w(560, 100), "hill")
	await drive(w(430, 160), "hill2")
	await drive(w(730, 40), "hill3", -1.0)
	await stand(w(500, 105), PI, "hill_foot")
	var i: int = 0
	for q in g.city.docks:
		i += 1
		await stand(Vector2(q["e"]) - Vector2(q["o"]) * 6.0, atan2(q["o"].x, q["o"].y), "dock%d" % i)
	for p in g.city.places:
		await stand(Vector2(p["x"] + 6.0, p["rz"] - 6.5), PI, "p_" + str(p["id"]))
	await stand(Vector2(g.city.MOSQUE.x, g.city.MOSQUE.y + 30.0), PI, "mosque")
	g.hour = 21.0
	g._sky_update(1.0)
	await drive(hp, "night")
	await stand(hp + Vector2(0, -7.0), PI / 2.0, "night_street")
	print("LOOK DONE ", n)
	quit()
