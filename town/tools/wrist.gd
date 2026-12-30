extends "res://pose.gd"
# كل قطعة على كل جسم، والرسغ والكاحل ملويين بكل الاتجاهات
func go() -> void:
	W = Node3D.new()
	root.add_child(W)
	await process_frame
	var F = load("res://folk.gd")
	F.ok()
	var n: int = 0
	var T: Array = []
	for k in F.H["p"]:
		var sl: String = F.H["p"][k]["slot"]
		if sl in ["top", "suit", "dress"]:
			for b in F.H["p"][k]["v"].keys():
				if OS.get_environment("LEG") == "":
					T.append([k, b])
		elif sl in ["bot", "shoes"] and OS.get_environment("LEG") != "":
			for b in F.H["p"][k]["v"].keys():
				if b in ["m0", "f0", "f2"]:
					for z in ["shoes01", "toigo_ankle_boots_male" if b[0] == "m" else "toigo_ankle_boots_female", "shoes05"] if sl == "bot" else []:
						T.append([k, b, z])
	if OS.get_environment("LOD") == "1":
		T = T.filter(func(q): return q[1] in ["m0", "f1"])
	for q in T:
		var b: String = q[1]
		var g: String = b.left(1)
		var l: Dictionary = look(q[0], g, b)
		if q.size() > 2:
			l = look("male_casualsuit04_top" if g == "m" else "female_casualsuit01_top", g, b)
			l["mh"]["bot"] = q[0]
			l["mh"]["shoes"] = q[2]
		if F.H["p"][q[0]]["slot"] in ["suit", "dress"] or q[0] in ["dish", "abaya"]:
			l["mh"]["bot"] = ""
		var m: Man = man(l)
		await tick([m], 3 if OS.get_environment("LOD") in ["", "0"] else 2)
		if OS.get_environment("LOD") == "1":
			m.setup(l, 1)
			await tick([m], 1)
			m.setup(l, 1)
			await tick([m], 3)
		for r in [Vector3.ZERO, Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)]:
			m.sk.reset_bone_poses()
			for i in [9, 17]:
				m.sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(r.x, r.y, r.z)))
			for i in [12, 20]:
				m.sk.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(r.x + r.z, 0, 0)))
			m.sk.force_update_all_bone_transforms()
			dump("%s%s-%s-%d" % [q[0], "+" + q[2] if q.size() > 2 else "", b, [Vector3.ZERO, Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.7), Vector3(0, 0, -0.7)].find(r)], [m])
		m.queue_free()
		n += 1
	print("DONE ", n)
	quit()
