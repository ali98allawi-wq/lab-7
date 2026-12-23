extends SceneTree
# استوديو: يصوّر كل المركبات والناس بدون اللعبة

const Cars = preload("res://cars.gd")
const People = preload("res://people.gd")
var cars: Cars
var root3: Node3D
var cam: Camera3D
var n: int = 0


func _initialize() -> void:
	_run()


func shot(t: String, at: Vector3, yaw: float, d: float, h: float) -> void:
	cam.position = at + Vector3(sin(yaw) * d, h, cos(yaw) * d)
	cam.look_at(at)
	for i in 6:
		await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/s%02d_%s.jpg" % [n, t], 0.88)


func look(g: String, w: Dictionary, f: Dictionary = {}) -> Dictionary:
	var fc: Dictionary = People.default_face(g)
	fc.merge(f, true)
	var wr: Dictionary = People.default_wear(g)
	wr.merge(w, true)
	return People.look(g, "cf9a72", wr, fc)


func _foam_mats(n: Node) -> Array:
	var out: Array = []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if c.mesh != null:
			for i in c.mesh.get_surface_count():
				var m: Material = c.get_active_material(i)
				if m is ShaderMaterial and (m.shader == cars.car_sh or m.shader == cars.glass_sh):
					out.append(m)
	return out


func wait(k: float) -> void:
	await create_timer(k).timeout


func _run() -> void:
	await process_frame
	root3 = Node3D.new()
	root.add_child(root3)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("d9cdb4")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("eef4ff")
	e.environment.ambient_light_energy = 0.5
	root3.add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.9, 0.6, 0)
	s.light_energy = 0.8
	root3.add_child(s)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("6a7074")
	pm.material = fm
	fl.mesh = pm
	root3.add_child(fl)
	cam = Camera3D.new()
	cam.fov = 40
	root3.add_child(cam)
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	cars = Cars.new(vm)
	cars.sky(Color("1c9fc0"), Color("f3dcb4"))
	var t0: int = Time.get_ticks_msec()
	var men: Array = [look("m", {}, {"hair": "side", "beard": "short", "mus": "thick"}), look("m", {"shirt": "dish", "cover": "shemagh"}, {"beard": "full", "mus": "handle"}), look("m", {"shirt": "navy", "glass": "sun"}, {"hair": "quiff", "beard": "stubble"}), look("m", {"shirt": "green", "glass": "clear"}, {"hair": "curly"}), look("f", {}), look("f", {"shirt": "abaya", "cover": "hijab4"}), look("f", {"shirt": "pink", "cover": "none"}, {"hair": "pony"}), look("f", {"shirt": "white", "cover": "none", "glass": "gold"}, {"hair": "long"})]
	var ps: Array = []
	for i in men.size():
		var p: Node3D = cars.person(men[i])
		root3.add_child(p)
		p.position = Vector3(-4.2 + i * 1.2, 0, 0)
		ps.append(p)
	print("PEOPLE MS ", Time.get_ticks_msec() - t0)
	await wait(0.6)
	await shot("idle", Vector3(-1.8, 1.0, 0), 0.15, 9.0, 0.8)
	await shot("idle2", Vector3(2.0, 1.0, 0), -0.15, 7.0, 0.8)
	for i in 8:
		ps[i].state(["wave", "raise", "eat", "work", "hold", "clap", "talk", "sit"][i])
	await wait(1.6)
	await shot("poses", Vector3(-1.8, 1.0, 0), 0.15, 9.0, 0.6)
	await shot("poses2", Vector3(2.0, 1.0, 0), -0.6, 7.0, 0.6)
	await shot("face1", Vector3(-3.6, 1.6, 0), 0.2, 2.6, 0.1)
	await shot("face2", Vector3(1.2, 1.55, 0), -0.2, 2.6, 0.1)
	for p in ps:
		p.state("walk")
	for k in 50:
		for i in 8:
			ps[i].position.z += (1.4 if i % 2 == 0 else 5.6) * 0.0166
		await create_timer(0.0166).timeout
	for i in 8:
		ps[i].position.z = 0.0
		ps[i].last = Vector3.INF
	await shot("walk", Vector3(0, 1.0, 0), 0.7, 9.0, 0.6)
	for p in ps:
		p.visible = false
	var k2: int = 0
	for k in ["sedan", "pickup", "roadster", "classic", "royal", "sport", "scooter", "chopper", "tour", "race", "bike", "taxi", "tipper", "semi"]:
		t0 = Time.get_ticks_msec()
		var c: Dictionary = {"k": k, "c": "" if k in ["taxi", "tipper", "semi"] else Cars.COLORS[k2 % Cars.COLORS.size()], "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 1.0, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}}
		if c["c"] == "":
			c["c"] = "d9a21a"
		k2 += 1
		var g: Node3D = cars.make_player(c, men[k2 % 8], 0)
		root3.add_child(g)
		print("CAR ", k, " MS ", Time.get_ticks_msec() - t0)
		var d: float = Cars.DATA[k]["l"] * 2.9 + 0.8
		g.rotation.z = Cars.roll(g, 1.0, 0.0, 5.0, true)
		await wait(0.5)
		await shot(k + "_a", Vector3(0, 0.7, 0), 0.75, d, 1.4)
		await shot(k + "_b", Vector3(0, 0.7, 0), 1.75, d * 0.75, 1.0)
		await shot(k + "_c", Vector3(0, 0.7, 0), 3.7, d, 1.7)
		Cars.door(g, Cars.door_name(g, true), 1.0)
		for q in 40:
			Cars.door_step(g, 0.02)
		Cars.lights(g, 1.0, 1.0)
		g.rotation.z = Cars.roll(g, 1.0, 0.9, 9.0, true)
		await wait(0.2)
		await shot(k + "_d", Vector3(0.4, 0.9, 0), 1.2, d * 0.55, 0.9)
		g.queue_free()
		await process_frame
	# التعديلات
	for i in 4:
		var c2: Dictionary = {"k": ["sedan", "pickup", "royal", "sport"][i], "c": "8e1220", "e": 1.0, "b": 1.0, "p": 1.0, "d": [1.0, 0.2, 1.0, 1.0][i], "f": 1.0, "job": ["taxi", "", "box", ""][i], "pas": men[1], "m": {"r": i + 1, "h": i, "o": 0, "t": i, "s": i % 3, "n": i + 1}}
		var g2: Node3D = cars.make_player(c2, men[0], 1)
		g2.position.x = -7.5 + i * 5.0
		root3.add_child(g2)
	await wait(0.4)
	await shot("mods_a", Vector3(-2.5, 0.8, 0), 0.5, 15, 3.0)
	await shot("mods_b", Vector3(2.5, 0.8, 0), 3.6, 14, 3.0)
	for c in root3.get_children():
		if c.has_meta("hull") or c.has_method("state"):
			c.queue_free()
	await wait(0.2)
	# الناس الجاهزين
	var av: Array = []
	for i in People.AV_ALL.size():
		var id: String = People.AV_ALL[i]
		var l2: Dictionary = look(id.substr(0, 1), {})
		l2["av"] = id
		var p2: Node3D = cars.person(l2)
		p2.position = Vector3(-4.4 + (i % 8) * 1.25, 0, 60 + (i / 8) * 8)
		root3.add_child(p2)
		av.append(p2)
	await wait(0.7)
	for r in 3:
		await shot("av%d" % r, Vector3(0, 1.0, 60 + r * 8), 0.12, 7.0 if r < 3 else 9.0, 0.7)
	await shot("avface", Vector3(-3.5, 1.6, 60), 0.2, 2.6, 0.1)
	await shot("avface2", Vector3(1.5, 1.55, 76), 0.1, 2.6, 0.1)
	var hero: Array = [look("m", {}, {"hair": "side", "beard": "short", "mus": "thick"}), look("f", {"shirt": "pink", "cover": "none"}, {"hair": "pony"})]
	for i in 2:
		var p3: Node3D = cars.person(hero[i])
		p3.position = Vector3(4.6 + i * 1.25, 0, 76)
		root3.add_child(p3)
		av.append(p3)
	for sp in [1.4, 3.3, 5.8]:
		for p in av:
			p.state("walk")
		for r in 4:
			for k in 14 if r > 0 else 60:
				for p in av:
					p.position.z += sp * 0.0166
				await create_timer(0.0166).timeout
			var zc: float = av[0].position.z
			for i in av.size():
				av[i].position.z = zc + (i / 8) * 8
			if r > 0:
				# نصوّر وهم يمشون، حتى تبين الخطوة نفسها
				cam.position = Vector3(7.5, 1.4, zc + 10.0)
				cam.look_at(Vector3(0, 0.95, zc + 16.0))
				for k in 8:
					for p in av:
						p.position.z += sp * 0.0166
					await create_timer(0.0166).timeout
				n += 1
				root.get_texture().get_image().save_jpg("shots/s%02d_go%d_%d.jpg" % [n, int(sp), r], 0.88)
	for p in av:
		p.visible = false
	# الصعود خطوة خطوة
	for q in [["sedan", 6], ["semi", 8], ["chopper", 7], ["sport", 2], ["royal", 2], ["pickup", 2], ["taxi", 2]]:
		var kk: String = q[0]
		var cb: Node3D = cars.make_player({"k": kk, "c": "8e1220", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 1.0, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}}, hero[0])
		cb.position = Vector3(0, 0, 120)
		root3.add_child(cb)
		var dr: Node3D = cb.get_meta("driver")
		dr.visible = false
		var d5: Dictionary = Cars.DATA[kk]
		var dn: String = Cars.door_name(cb, true)
		Cars.door(cb, dn, 1.0)
		for e2 in 60:
			Cars.door_step(cb, 0.05)
		var man: Node3D = cars.person(hero[0])
		root3.add_child(man)
		var at := Vector3(float(d5["side"]), 0, 120 + float(d5["seat"][2]) + 0.1)
		var big: float = 7.0 if kk == "semi" else 5.0
		for k in q[1]:
			for e2 in 26:
				man.board(dr, float(k) / (q[1] - 1), at, -PI / 2.0 if kk != "chopper" else -0.5)
				await process_frame
			await shot("bd_%s%d" % [kk, k], Vector3(0.5, 0.8 if kk != "semi" else 1.4, 120), 0.9 if kk != "chopper" else 0.5, big, 0.7)
		# الركاب بكل المقاعد
		dr.visible = true
		var rid: Array = []
		man.off_board()
		for s4 in cb.get_meta("seats"):
			var p4: Node3D = cars.person(hero[rid.size() % 2])
			root3.add_child(p4)
			rid.append([p4, s4])
		man.visible = false
		Cars.door(cb, dn, 0.0)
		for e2 in 40:
			Cars.door_step(cb, 0.05)
			for p7 in rid:
				p7[0].seat_in(p7[1])
			await process_frame
		await shot("ps_" + kk, Vector3(0, 1.0 if kk != "semi" else 1.8, 120), -0.7, big, 1.2)
		for p7 in rid:
			p7[0].queue_free()
		man.queue_free()
		cb.queue_free()
	# الرقصات والحركات على الماطور
	for d2 in 6:
		var pr: Array = []
		for i in 2:
			var m2: Node3D = cars.person(hero[i])
			m2.position = Vector3(-0.8 + i * 1.6, 0, 130)
			root3.add_child(m2)
			m2.dance_on(d2)
			pr.append(m2)
		for k in 6:
			await wait([0.45, 0.4, 0.42, 0.7, 0.9, 1.1][k] if d2 < 4 else [1.9, 1.5, 0.8, 0.9, 1.2, 1.6][k])
			await shot("dn%d_%d" % [d2, k], Vector3(0, 0.95, 130), 0.25, 4.0, 0.5)
		for m2 in pr:
			m2.queue_free()
	# كل الأيقونات بورقة وحدة
	var cl := CanvasLayer.new()
	root3.add_child(cl)
	var Icon: GDScript = preload("res://icon_pad.gd")
	for i in Icon.BIG.size():
		var ic: Control = Icon.new()
		ic.kind = Icon.BIG[i]
		ic.tone = Color(["d9860a", "e8432e", "0c8f92", "8a3fb0"][i % 4])
		ic.size = Vector2(100, 100)
		ic.position = Vector2(20 + (i % 10) * 124, 20 + floorf(i / 10.0) * 150)
		cl.add_child(ic)
	await wait(0.3)
	await shot("icons", Vector3(0, 0.8, 160), 1.35, 4.0, 0.4)
	cl.queue_free()
	for k3 in ["race", "bike", "chopper"]:
		var c3: Node3D = cars.make_player({"k": k3, "c": "8e1220", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 1.0, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}}, hero[0])
		c3.position = Vector3(0, 0, 135)
		root3.add_child(c3)
		for i in 3:
			for e2 in 20:
				Cars.roll(c3, 0.0, 0.0, 8.0, true)
				Cars.stunt(c3, [0.0, 1.0, 0.0][i], [0.0, 0.0, 1.0][i])
				await process_frame
			await shot("st_%s%d" % [k3, i], Vector3(0, 0.8, 135), 1.35, 4.0, 0.4)
		c3.queue_free()
	# الحبل والصوندة
	var rp := preload("res://rope.gd").new()
	rp.setup(20, 0.032, Color("e2b04a"), true)
	root3.add_child(rp)
	rp.length = 3.6
	for k in 90:
		rp.pull(Vector3(-1.4, 0.45, 140), Vector3(1.4, 0.45, 140), 0.0166)
	await shot("rope_loose", Vector3(0, 0.4, 140), 0.3, 3.2, 0.5)
	for k in 90:
		rp.pull(Vector3(-1.85, 0.45, 140), Vector3(1.85, 0.45, 140), 0.0166)
	await shot("rope_tight", Vector3(0, 0.4, 140), 0.3, 3.2, 0.5)
	print("ROPE ", rp.pts[10], " ms=", 0)
	var t9: int = Time.get_ticks_usec()
	for k in 100:
		rp.pull(Vector3(-1.4, 0.45, 140), Vector3(1.4, 0.45, 140), 0.0166)
	print("ROPE COST us=", (Time.get_ticks_usec() - t9) / 100)
	rp.queue_free()
	# الرغوة
	for i in 3:
		var fc: Node3D = cars.make_player({"k": "sedan", "c": "8e1220", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 1.0, "m": {"r": 0, "h": 0, "o": 0, "t": 0, "s": 0, "n": 0}}, hero[0])
		fc.position = Vector3(-5.0 + i * 5.0, 0, 160)
		fc.rotation.y = 0.4
		root3.add_child(fc)
		var l3: Array = _foam_mats(fc)
		var vals: PackedFloat32Array = [PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), PackedFloat32Array([0.55, 0.55, 0.55, 0.55, 0.55, 0.55, 0.55, 0.55]), PackedFloat32Array([1, 0.9, 0.2, 0, 0, 0, 0.4, 0.9])][i]
		for m in l3:
			m.set_shader_parameter("foam_z", Vector3(1.05, 1.6, 2.5))
			m.set_shader_parameter("foam_on", 1.0)
			m.set_shader_parameter("foam", vals)
			m.set_shader_parameter("foam_at", fc.position)
			m.set_shader_parameter("foam_h", Vector2(sin(0.4), cos(0.4)))
		await shot("foam%d" % i, fc.position + Vector3(0, 0.7, 0), 0.9, 7.0, 1.8)
		await shot("foamnear%d" % i, fc.position + Vector3(0, 0.7, 0), 0.9, 3.4, 1.0)
	print("STUDIO DONE")
	quit()
