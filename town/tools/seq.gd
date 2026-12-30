extends "res://pose.gd"
# تسجيل حركة اللعبة نفسها (عظام وأغراض) إلى بلندر
var rec: Dictionary = {}
var prn: Dictionary = {}
var fr: int = 0


func add_prop(n: Node3D, tag: String) -> void:
	for c in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if not (c is MeshInstance3D) or c.mesh == null or c.name.to_lower().contains("glow") or c.name.to_lower().contains("shad"):
			continue
		var l: Array = []
		for s in c.mesh.get_surface_count():
			var a: Array = c.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[0]
			var ix: Variant = a[Mesh.ARRAY_INDEX]
			if ix == null or ix.is_empty():
				ix = PackedInt32Array(range(v.size()))
			var col: Variant = a[Mesh.ARRAY_COLOR]
			var k: Array = []
			if col != null:
				for q in col:
					k.append_array([snappedf(q.r, 0.001), snappedf(q.g, 0.001), snappedf(q.b, 0.001), snappedf(q.a, 0.001)])
			var m: Material = c.material_override if c.material_override != null else (c.get_surface_override_material(s) if c.get_surface_override_material(s) != null else c.mesh.surface_get_material(s))
			var al: Array = [0.5, 0.5, 0.5, 1.0]
			if m is StandardMaterial3D:
				al = [m.albedo_color.r, m.albedo_color.g, m.albedo_color.b, m.albedo_color.a]
			var f: Array = []
			for q in v:
				f.append_array([snappedf(q.x, 0.00001), snappedf(q.y, 0.00001), snappedf(q.z, 0.00001)])
			l.append({"v": f, "i": Array(ix), "c": k, "al": al, "std": m is StandardMaterial3D})
		print("PROP ", c.name, " ", c.mesh.get_aabb().size)
		var id: String = "%s/%s#%d" % [tag, c.name, prn.size()]
		prn[id] = c
		rec["props"][id] = {"s": l, "t": []}


func begin() -> void:
	rec = {"men": [], "props": {}, "n": 0}
	prn = {}


func snap(men: Array) -> void:
	while rec["men"].size() < men.size():
		rec["men"].append([])
	for i in men.size():
		var m = men[i]
		var sk: Skeleton3D = m.sk
		var b: Array = []
		var q0: Transform3D = sk.global_transform
		for j in sk.get_bone_count():
			var q: Quaternion = sk.get_bone_pose_rotation(j)
			b.append_array([snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)])
		var p: Vector3 = sk.get_bone_pose_position(0) - sk.get_bone_rest(0).origin
		rec["men"][i].append({"q": b, "p": [p.x, p.y, p.z], "x": _tf(q0)})
	for id in prn:
		var c: MeshInstance3D = prn[id]
		rec["props"][id]["t"].append(_tf(c.global_transform) if is_instance_valid(c) and c.is_visible_in_tree() else [])
	rec["n"] += 1


func _tf(t: Transform3D) -> Array:
	var o: Array = []
	for v in [t.basis.x, t.basis.y, t.basis.z, t.origin]:
		o.append_array([snappedf(v.x, 0.00001), snappedf(v.y, 0.00001), snappedf(v.z, 0.00001)])
	return o


func run(men: Array, sec: float, each: Callable = Callable()) -> void:
	for i in int(sec * 60.0):
		await process_frame
		for m in men:
			if m.act_on != "":
				m.act_step(false)
		if each.is_valid():
			each.call(i / 60.0)
		fr += 1
		if fr % 2 == 0:
			snap(men)


func save(n: String) -> void:
	var f := FileAccess.open("/tmp/ch/seq_%s.json" % n, FileAccess.WRITE)
	f.store_string(JSON.stringify(rec))
	f.close()
	print("SEQ ", n, " ", rec["n"], " props ", rec["props"].size())


func gun(k: String, ali: Dictionary) -> void:
	var m: Man = man(ali)
	m.gun_hold(k, Gun.build(k, {"s": 1, "h": 1, "g": 1, "b": 2} if k == "ak74" else {}), k != "g17")
	m.gun_aim = false
	await tick([m], 60)
	begin()
	add_prop(m.gun_n, "gun")
	await run([m], 1.0)
	m.vel = 1.35
	m.state("walk")
	await run([m], 2.0, func(_t: float) -> void: m.global_position.z += 1.35 / 60.0)
	m.vel = 0.0
	m.state("stop")
	await run([m], 0.8)
	m.gun_aim = true
	m.aim_y = m.yaw
	m.aim_p = 0.0
	await run([m], 1.2)
	await run([m], 1.6, func(t: float) -> void: m.aim_y = m.yaw + 0.8 * sin(t * PI * 2.0 / 1.6))
	m.aim_y = m.yaw
	await run([m], 0.3)
	m.gun_load(2.2)
	await run([m], 3.0)
	save(k)
	m.queue_free()


func go() -> void:
	W = Node3D.new()
	root.add_child(W)
	await process_frame
	Gun = load("res://gun.gd")
	var want: Array = OS.get_environment("SEQ").split(",")
	var ali: Dictionary = look()
	ali["mh"]["top"] = "male_casualsuit04_top"
	var suit: Dictionary = look("male_elegantsuit01_top", "m", "m2")
	suit["mh"]["bot"] = "male_elegantsuit01_bot"
	suit["mh"]["shoes"] = "shoes05"
	for k in ["g17", "ak74", "ak47"]:
		if k in want:
			await gun(k, ali)
	var SG: Node3D = load("res://saga.gd").new()
	W.add_child(SG)
	if "hug" in want:
		var m: Man = man(ali)
		var n: Man = man(suit)
		SG.hc = [Vector3(0, 0, 0.5), Vector3(0, 0, 1)]
		await tick([m, n], 3)
		begin()
		await run([m, n], 5.4, func(t: float) -> void: SG.hug_step(n, m, t))
		save("hug")
		m.queue_free()
		n.queue_free()
	if "shake" in want:
		var m: Man = man(ali)
		var n: Man = man(suit)
		n.global_position = Vector3(0, 0, 1.14)
		n.yaw = PI
		n.rotation.y = PI
		SG.shake_at(m, n)
		await tick([m, n], 20)
		begin()
		await run([m, n], 0.5)
		m.act("shake1")
		n.act("shake2")
		await run([m, n], 3.6)
		save("shake")
		m.queue_free()
		n.queue_free()
	for d in want:
		if not d.begins_with("dn_"):
			continue
		var m: Man = man(ali)
		await tick([m], 30)
		begin()
		m.act(d)
		await run([m], minf(6.0, maxf(4.0, m.moves[d]["len"])))
		save(d)
		m.queue_free()
	for k in want:
		if not k.begins_with("car_"):
			continue
		var C: RefCounted = load("res://cars.gd").new(StandardMaterial3D.new())
		var two: bool = k.trim_prefix("car_") in ["bike", "scooter", "chopper", "tour", "race"]
		var c: Node3D = C.make_player({"k": k.trim_prefix("car_"), "c": "8a2430", "p": 1.0, "d": 1.0, "e": 1.0, "b": 1.0, "f": 0.0, "m": {"h": 0, "r": 0, "t": 0, "s": 0, "n": 0}}, ali, 1)
		W.add_child(c)
		var dr = c.get_meta("driver")
		for i in 600:
			await process_frame
			if dr.mi.mesh != null:
				break
			OS.delay_msec(10)
		begin()
		for z in c.find_children("*", "MeshInstance3D", true, false):
			if not dr.is_ancestor_of(z) and z.is_visible_in_tree():
				add_one(z)
		for i in 240:
			C.roll(c, 0.0, 0.75 * sin(i / 60.0 * PI * 2.0 / 4.0), 5.0, true)
			await process_frame
			if i % 2 == 0:
				snap([dr])
		save(k)
		c.queue_free()
	print("MOVES ", man(ali).moves.keys())
	quit()


func add_one(z: MeshInstance3D) -> void:
	var ch: Array = z.get_children()
	for q in ch:
		z.remove_child(q)
	add_prop(z, "car")
	for q in ch:
		z.add_child(q)
