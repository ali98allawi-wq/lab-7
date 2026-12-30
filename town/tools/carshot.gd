extends SceneTree
func _initialize() -> void:
	go()
func go() -> void:
	var W := Node3D.new()
	root.add_child(W)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sk := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color("2f66a8")
	pm.sky_horizon_color = Color("b9c9d6")
	pm.ground_horizon_color = Color("8d8f90")
	pm.ground_bottom_color = Color("55575a")
	sk.sky_material = pm
	e.sky = sk
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ambient_light_energy = 0.7
	we.environment = e
	W.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	sun.light_color = Color("fff1dc")
	sun.rotation = Vector3(-0.75, 1.15, 0)
	W.add_child(sun)
	var g := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 80)
	g.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("4b4c4e")
	gm.roughness = 0.95
	g.material_override = gm
	W.add_child(g)
	for i in 6:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(9, 14 + 5 * (i % 3), 8)
		b.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color("9c8f7d"), Color("6f7a86"), Color("b3aa9b")][i % 3]
		b.material_override = m
		b.position = Vector3(-26 + i * 10.5, bm.size.y / 2, -24)
		W.add_child(b)
	var C: RefCounted = load("res://cars.gd").new(StandardMaterial3D.new())
	C.sky(Color("2f66a8"), Color("b9c9d6"))
	var cam := Camera3D.new()
	W.add_child(cam)
	cam.fov = 40
	cam.make_current()
	for k in OS.get_environment("CARS").split(","):
		var q: PackedStringArray = k.split(":")
		var c: Node3D = C.make_player({"k": q[0], "c": q[1], "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}, {"g": "m", "mh": {"b": "m0", "skin": "m1", "hair": "short04", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": "male_casualsuit04_top", "topc": "", "bot": "male_casualsuit04_bot", "botc": "", "shoes": "shoes01"}}, int(OS.get_environment("LV")))
		W.add_child(c)
		for i in 40:
			await process_frame
			OS.delay_msec(10)
		var n: int = 0
		for p in [Vector3(3.0, 1.15, 4.3), Vector3(4.5, 0.95, 0.9), Vector3(3.3, 1.5, -4.2)]:
			cam.look_at_from_position(p, Vector3(0, 0.62, 0))
			for i in 4:
				await process_frame
			root.get_texture().get_image().save_png("/tmp/cs/%s_%s_%d.png" % [OS.get_environment("TAG"), q[0], n])
			n += 1
		c.queue_free()
	quit()
