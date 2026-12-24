extends SceneTree
# لقطات للمدينة بس
const Town = preload("res://town.gd")
var t: Town
var cam: Camera3D


func _initialize() -> void:
	go()


func snap(n: String) -> void:
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_jpg("res://shots/%s.jpg" % n, 0.86)


func view(n: String, e: Vector3, a: Vector3, f: float = 60.0) -> void:
	cam.fov = f
	cam.look_at_from_position(e, a)
	await snap(n)
	print("DRAW ", n, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func go() -> void:
	await process_frame
	t = Town.new()
	root.add_child(t)
	var t0: int = Time.get_ticks_msec()
	t.build()
	print("INFO town ms ", Time.get_ticks_msec() - t0)
	cam = Camera3D.new()
	cam.far = 1600.0
	root.add_child(cam)
	cam.make_current()
	t.set_quality(2)
	t.set_hour(9.5)
	var nv: Array = t.J["nav"]["n"]
	var P := func(i: int) -> Vector3: return Vector3(nv[i][0], nv[i][1], nv[i][2])
	# شگد ياخذ كل شي
	if true:
		var a0: Vector3 = P.call(30) + Vector3(4, 2.2, 14)
		var a1: Vector3 = P.call(30) + Vector3(0, 4, -60)
		await view("00_all", a0, a1)
		t.sun.shadow_enabled = false
		await view("00_nosh", a0, a1)
		for r in t.ranged:
			r[0].visible = false
			r[1].visible = false
		await view("00_noranged", a0, a1)
		for r in t.ranged:
			r[0].visible = true
			r[1].visible = true
		t.sun.shadow_enabled = true
	await view("01_air", Vector3(0, 260, 620), Vector3(0, 0, 40))
	# شوارع: من تقاطع لتقاطع على ارتفاع العين
	var k: int = 0
	for e in t.J["nav"]["e"]:
		if int(e["a"]) % 9 == 2 or e["k"] == "bridge":
			var p: Array = e["p"]
			var a := Vector3(p[2][0], p[2][1] + 1.7, p[2][2])
			var b := Vector3(p[mini(7, p.size() - 1)][0], p[mini(7, p.size() - 1)][1] + 1.9, p[mini(7, p.size() - 1)][2])
			var s: Vector3 = (b - a).cross(Vector3.UP).normalized() * (float(e["hw"]) - 2.0)
			await view("10_st_%02d_%s" % [k, e["k"]], a + s, b + s * 0.4)
			k += 1
			if k > 13:
				break
	var tp: Array = t.J["top"]
	await view("30_top", Vector3(tp[0], tp[1] + 7.0, tp[2] - 12), Vector3(0, 0, 200))
	k = 0
	for e in t.J["nav"]["e"]:
		if e["k"] == "hill":
			for i in [30, 60, 90]:
				var p: Array = e["p"]
				if i + 6 < p.size():
					await view("31_hill_%d" % k, Vector3(p[i][0], p[i][1] + 2.2, p[i][2]), Vector3(p[i + 6][0], p[i + 6][1] + 1.5, p[i + 6][2]))
					k += 1
	k = 0
	var done: Dictionary = {}
	for s in t.J["spot"]:
		if done.has(s["b"]):
			continue
		done[s["b"]] = 1
		var c := Vector3(s["c"][0], 0, s["c"][1])
		var f := Vector3(sin(float(s["yaw"])), 0, cos(float(s["yaw"])))
		await view("40_%s" % s["b"], c + f * 24.0 + f.cross(Vector3.UP) * 9.0 + Vector3(0, 2.6, 0), c + Vector3(0, 4.0, 0), 62.0)
	for p in t.J["place"]:
		await view("50_%s" % p[0], Vector3(float(p[1]) + 26, 9, float(p[2]) + 34), Vector3(p[1], 3, p[2]), 60.0)
	var pr: Array = t.J["pier"]
	await view("51_beach", Vector3(float(pr[0]) - 34, 3.5, float(pr[1]) - 12), Vector3(float(pr[0]) + 40, 0, float(pr[1]) + 26))
	await view("52_sea", Vector3(float(pr[0]) + 10, 5.5, float(pr[1]) + 66), Vector3(float(pr[0]) - 60, 14, float(pr[1]) - 80))
	for h in [6.4, 17.9, 21.5]:
		t.set_hour(h)
		t.step(1.0, P.call(30))
		var a2: Vector3 = P.call(30)
		await view("60_h%02d" % int(h), a2 + Vector3(4, 2.2, 14), a2 + Vector3(0, 6, -60), 65.0)
		await view("61_h%02d" % int(h), Vector3(float(pr[0]) + 10, 5.5, float(pr[1]) + 66), Vector3(float(pr[0]) - 60, 14, float(pr[1]) - 80))
	t.cloud = 0.95
	t.wet = 1.0
	t.set_hour(12.0)
	await view("70_rain", P.call(30) + Vector3(4, 2.2, 14), P.call(30) + Vector3(0, 6, -60), 65.0)
	print("STREET DONE ok 1 bad 0")
	quit()
