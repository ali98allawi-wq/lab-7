extends SceneTree
# لقطات من داخل اللعبة لصور القوائم وشاشة التحميل

var g: Node
var c: Camera3D
var made: Array = []


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func shot(t: String) -> void:
	g.toast_lbl.visible = false
	for q in g.hud + [g.toast_lbl, g.b_skip]:
		q.modulate.a = 0.0
	g.stick.modulate.a = 0.0
	g.knob.modulate.a = 0.0
	g.bubbles.visible = false
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("shots/a_%s.png" % t)


func look(p: Vector3, to: Vector3, fov: float = 45.0) -> void:
	c.position = p
	c.look_at(to, Vector3.UP)
	c.fov = fov
	c.make_current()


func who(av: String, x: float, z: float, h: float, dance: int, look0: Dictionary = {}) -> Node3D:
	var l: Dictionary = g.People.look("f" if av.begins_with("f") else "m", "cf9a72", {}, {}) if look0.is_empty() else look0
	if av != "":
		l["av"] = av
	var n: Node3D = g.cars.person(l)
	g.sv.add_child(n)
	n.position = Vector3(x, 0.12, z)
	n.rotation.y = h
	n.fixed_lod = 0
	n._set_lod(0)
	if dance >= 0:
		n.dance_on(dance)
	made.append(n)
	return n


func car(k: String, col: String, x: float, z: float, h: float) -> void:
	var n: Node3D = g.cars.model(k, col, 0)
	g.sv.add_child(n)
	n.position = Vector3(x, 0.02, z)
	n.rotation.y = h
	made.append(n)


func clean() -> void:
	for n in made:
		n.queue_free()
	made = []


func hide_me() -> void:
	g.me_node.visible = false
	g.car_node.visible = false


func _run() -> void:
	await sec(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(2)
	g.nav.clear()
	g.show_cars = 0
	g.show_peds = 0
	g.hour = 10.0
	g.weather = 0
	c = Camera3D.new()
	c.far = 900.0
	g.sv.add_child(c)
	# شاشة التحميل: الجماعة والسيارات على شارع النهر
	var x: float = 7 * 140.0
	var z: float = 770.0
	g.in_car = false
	g.me_x = x
	g.me_z = z - 40.0
	for i in 5:
		var q: Array = [["m4", -1.7, 0.4, 9], ["f3", -0.75, -0.1, 8], ["m10", 0.25, -0.3, 6], ["f1", 1.2, 0.0, 13], ["m2", 2.1, 0.5, 12]][i]
		who(q[0], x + q[1], z + q[2], PI + q[1] * 0.12, q[3])
	car("sport", "e8432e", x - 4.3, z + 1.6, PI - 0.6)
	car("royal", "16181c", x + 4.6, z + 2.0, PI + 0.6)
	for h in [16.4, 17.0, 17.4]:
		g.hour = h
		g.me_x = x
		g.me_z = z - 40.0
		look(Vector3(x + 0.3, 1.35, z - 6.9), Vector3(x + 0.2, 1.35, z), 48.0)
		await sec(1.8)
		await shot("load_%d" % int(h * 10.0))
	clean()
	g.hour = 10.0
	await sec(0.5)
	# الملف: وجه قريب
	var pr: Dictionary = g.People.presets("m")[0]
	var lk: Dictionary = g.People.look("m", pr["skin"], {"shirt": "red", "pants": "jeans", "cover": "none", "glass": "none"}, g.People.preset_face(pr))
	who("", x, z, PI, 6, lk.duplicate())
	look(Vector3(x + 0.7, 1.55, z - 2.1), Vector3(x + 0.05, 1.35, z), 45.0)
	await sec(1.0)
	await shot("me")
	clean()
	var lb: Dictionary = lk.duplicate()
	lb["pack"] = true
	who("", x, z, 0.0, 8, lb)
	look(Vector3(x + 0.8, 1.6, z - 2.2), Vector3(x + 0.05, 1.15, z), 45.0)
	await sec(1.0)
	await shot("bag")
	clean()
	# بيع: اثنين يتفاهمون يم سيارة
	who("m10", x - 0.8, z, PI / 2.0, -1).state("talk")
	who("m4", x + 0.8, z, -PI / 2.0, 9)
	car("sedan", "f2f4f5", x, z + 2.6, PI / 2.0)
	look(Vector3(x + 0.6, 1.7, z - 5.2), Vector3(x, 1.0, z), 45.0)
	await sec(1.0)
	await shot("trade")
	clean()
	# سباق
	car("sport", "e8432e", x - 2.0, z, 0.0)
	car("sport", "1f7fd1", x + 2.0, z + 1.6, 0.0)
	look(Vector3(x + 0.6, 2.4, z - 8.5), Vector3(x, 0.8, z + 4.0), 45.0)
	await sec(0.8)
	await shot("race")
	clean()
	# الشغل: تكسي أصفر
	car("taxi", "ffc93c", x, z, 0.8)
	who("m2", x - 2.4, z - 0.6, PI, 6)
	look(Vector3(x - 0.5, 1.8, z - 6.8), Vector3(x - 0.4, 0.8, z), 45.0)
	await sec(0.8)
	await shot("work")
	clean()
	# المدينة من فوگ
	g.env.fog_enabled = false
	for q in g.city.detail_nodes + g.city.cell_nodes:
		q.visibility_range_end = 0.0
	look(Vector3(960, 150, 1000), Vector3(1040, 0, 760), 50.0)
	await sec(0.6)
	await shot("map")
	var pk: int = g.city.parks[0]
	look(Vector3((pk / 100) * 140.0 + 70.0, 60, (pk % 100) * 140.0 + 175.0), Vector3((pk / 100) * 140.0 + 70.0, 0, (pk % 100) * 140.0 + 72.0), 50.0)
	await sec(0.6)
	await shot("tasks")
	g.env.fog_enabled = true
	g.set_quality(2)
	# كراج حويدر والمزاد
	var p: Dictionary = g.city.places[0]
	g.me_x = p["x"]
	g.me_z = p["door"]["z"] + 24.0
	car("sport", "ffc93c", p["x"] + 3.0, p["door"]["z"] + 9.0, 0.7)
	look(Vector3(p["x"] - 3.0, 2.6, p["door"]["z"] + 19.0), Vector3(p["x"], 3.6, p["door"]["z"]), 60.0)
	await sec(2.5)
	await shot("garage")
	clean()
	for a in g.city.places:
		if a["id"] == "auction":
			p = a
	g.me_x = p["x"]
	g.me_z = p["door"]["z"] + 24.0
	look(Vector3(p["x"] - 6.0, 3.0, p["door"]["z"] + 30.0), Vector3(p["x"], 5.0, p["door"]["z"]), 60.0)
	await sec(3.5)
	await shot("auction")
	# نفس الشارع بالجودات الثلاثة
	g.me_x = 1300.0
	g.me_z = 849.0
	for q in 3:
		g.set_quality(q)
		g.show_cars = 0
		car("sedan", "1f7fd1", 1309.5, 844.4, PI / 2.0 + 0.5)
		look(Vector3(1303.0, 1.9, 843.0), Vector3(1312.0, 1.5, 841.5), 60.0)
		await sec(1.5)
		await shot("q%d" % q)
		clean()
	print("ART DONE")
	quit()
