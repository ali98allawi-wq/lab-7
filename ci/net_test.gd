extends SceneTree
# ثلاث لاعبين: واحد يسوي عالم، اثنين يدخلون، بعدين الأول يطلع والعالم يبقى عند الاثنين

var g: Node
var who: String = "host"


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	for a in OS.get_cmdline_user_args():
		who = a
	_run()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func pic(t: String) -> void:
	root.get_texture().get_image().save_jpg("shots/%s.jpg" % t, 0.85)


func names() -> Array:
	var out: Array = []
	for id in g.net.players:
		out.append(g.net.players[id]["n"])
	return out


# كل لاعب يكتب شنو يشوف كل نص ثانية بملف مشترك، وبعدين نقارن ويه صاحب العالم
func note_world() -> void:
	var o: Dictionary = {"cars": {}, "peds": {}, "at": Time.get_unix_time_from_system()}
	for q in g.traffic:
		if q["id"] >= 0:
			o["cars"][str(q["id"])] = [q["x"], q["z"], q["s"]]
	for q in g.peds:
		if q["id"] >= 0:
			o["peds"][str(q["id"])] = [q["x"], q["z"]]
	var f := FileAccess.open("/tmp/w_%s_%d.json" % [who, int(o["at"] * 4.0) % 100000], FileAccess.WRITE)
	f.store_string(JSON.stringify(o))


func compare() -> bool:
	var ok: bool = false
	var seen: int = 0
	var worst: float = 0.0
	var miss: int = 0
	var raw: float = 0.0
	var gaps: Array = []
	var late: int = 0
	for k in 40:
		note_world()
		var key: int = int(Time.get_unix_time_from_system() * 4.0) % 100000
		await wait(0.25)
		for d in [0, 1, -1]:
			var p: String = "/tmp/w_host_%d.json" % (key + d)
			if not FileAccess.file_exists(p):
				continue
			var h: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if not (h is Dictionary) or absf(float(h["at"]) - Time.get_unix_time_from_system()) > 0.7:
				continue
			for q in g.traffic:
				if q["id"] < 0:
					continue
				seen += 1
				if h["cars"].has(str(q["id"])):
					var c: Array = h["cars"][str(q["id"])]
					raw = maxf(raw, Vector2(c[0] - q["x"], c[1] - q["z"]).length())
					var gap: float = Vector2(c[0] - q["x"], c[1] - q["z"]).length()
					gaps.append(gap)
					# انقطاع الرسائل نحسبه لحده: لازم يكون نادر
					if g.crowd.age > 0.6:
						late += 1
						continue
					if gap > 6.0:
						print("GAP ", snappedf(gap, 0.1), " id=", q["id"], " host_speed=", snappedf(c[2], 0.1), " age=", snappedf(g.crowd.age, 0.01), " file=", snappedf(Time.get_unix_time_from_system() - float(h["at"]), 0.01), " fps=", Engine.get_frames_per_second(), " host=", [snappedf(c[0], 0.1), snappedf(c[1], 0.1)], " me=", [snappedf(q["x"], 0.1), snappedf(q["z"], 0.1)])
					worst = maxf(worst, Vector2(c[0] - q["x"], c[1] - q["z"]).length() - float(c[2]) * 0.8)
				else:
					miss += 1
			for q in g.peds:
				if q["id"] >= 0 and h["peds"].has(str(q["id"])):
					seen += 1
					var c2: Array = h["peds"][str(q["id"])]
					worst = maxf(worst, Vector2(c2[0] - q["x"], c2[1] - q["z"]).length() - 1.0)
			break
	ok = seen > 60 and late * 20 < seen and worst < 4.0 and miss * 12 < seen
	gaps.sort()
	print("GAPS mid=", snappedf(gaps[gaps.size() / 2], 0.01), " p95=", snappedf(gaps[int(gaps.size() * 0.95)], 0.01))
	print("WORLD SAME ", ok, " seen=", seen, " worst=", snappedf(worst, 0.01), " raw=", snappedf(raw, 0.01), " miss=", miss, " late=", late)
	return ok


func _run() -> void:
	await wait(0.3)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.pname = {"host": "حويدر", "join": "علي", "third": "كرار"}[who]
	g.made = true
	g.auto_q = false
	g.set_quality(0)
	var t: float = 0.0
	if who == "host":
		g.account.asked = true
		g.front.enter()
		while g.mode != "play" and t < 30.0:
			await wait(0.2)
			t += 0.2
		print("HOST WORLD ", g.net.state, " ", g.net.wid)
		g.garage[0]["k"] = "royal"
		g.garage[0]["m"]["h"] = 3
		g._make_car()
		t = 0.0
		while g.net.players.size() < 2 and t < 90.0:
			await wait(0.2)
			t += 0.2
		g.hour = 16.0
		# أغنية من الجهاز يسمعونها الباقين
		var w3 := AudioStreamWAV.new()
		var b := PackedByteArray()
		b.resize(22050 * 60)
		for i in 22050 * 30:
			b.encode_s16(i * 2, int(sin(i * 0.12) * 6000.0))
		w3.format = AudioStreamWAV.FORMAT_16_BITS
		w3.mix_rate = 22050
		w3.data = b
		w3.save_to_wav("user://song.wav")
		print("HOST SONG ", g.music.add_file("user://song.wav"))
		g.music.play(0)
		g.music.dj = true
		g.music.tell()
		for i in 40:
			if i % 5 == 4:
				g.send_chat("تعالوا يمي")
			else:
				g.act_me("wave", "هلا شباب")
			for z in 4:
				note_world()
				await wait(0.25)
		g._save()
		print("HOST LEAVES ", names())
		quit()
		return
	await wait(3)
	await wait(3.0)
	g.account.asked = true
	g.front.enter()
	while (g.mode != "play" or not names().has("حويدر")) and t < 90.0:
		await wait(0.2)
		t += 0.2
	await wait(2.0)
	var wid: String = g.net.wid
	for id in g.net.players:
		if g.net.players[id]["n"] == "حويدر":
			var w2: Vector2 = g.net.where(id)
			g.me_x = w2.x + (0.5 if who == "join" else 2.0)
			g.me_z = w2.y + 4.5
			print("FRIEND say=", g.net.players[id]["bub"][0].text, " hour=", g.hour)
	var heard: bool = false
	var wrote: bool = false
	var hs: float = 0.0
	while not (heard and wrote) and hs < 18.0:
		await wait(0.2)
		hs += 0.2
		for id in g.net.players:
			var q: Dictionary = g.net.players[id]
			if is_instance_valid(q.get("mp")) and q["mp"].playing:
				heard = true
		for q in g.chat_list:
			if q["t"].contains("تعالوا يمي"):
				wrote = true
	var same: bool = await compare()
	# الاثنين يحجزون بنفس اللحظة: كل واحد غرفة
	g.hotel.nights = 2
	g.hotel._pay(false)
	var ht: float = 0.0
	while (g.hotel.mine() == 0 or g.hotel.rooms.size() < 2) and ht < 8.0:
		await wait(0.2)
		ht += 0.2
	var room: int = g.hotel.mine()
	print("HOTEL ", room, " ", g.hotel.rooms.keys(), " cash=", g.cash)
	same = same and room > 0 and g.hotel.rooms.size() == 2 and g.cash == 20000 - 150
	if g.net.players.size() > 0:
		heard = heard and g.music.dj_on()
	print("MUSIC heard=", heard, " chat=", wrote, " after ", hs)
	g.cam_h = PI
	g.me_h = PI
	await wait(1.5)
	if who == "join":
		pic("n2_friend")
	# الأول يطلع: العالم يبقى شغال عند الاثنين ومحفوظ، ويلتقون بيه مرة ثانية
	t = 0.0
	while names().has("حويدر") and t < 90.0:
		await wait(0.3)
		t += 0.3
	t = 0.0
	while names().is_empty() and t < 60.0:
		await wait(0.3)
		t += 0.3
	print("REJOIN after ", t, " state=", g.net.state, " with ", names())
	await wait(3.0)
	g._save()
	var ws: Array = g.Store.worlds()
	print("AFTER ", g.net.state, " mode=", g.mode, " worlds=", ws.size(), " members=", ws[0]["members"].size() if ws.size() > 0 else 0)
	print("ROOM KEPT ", g.hotel.mine() == room, " ", g.hotel.rooms.keys())
	same = same and g.hotel.mine() == room
	if heard and wrote and same and names().size() == 1 and g.net.wid == wid and g.mode == "play" and ws.size() == 1 and ws[0]["members"].size() == 3 and ws[0]["name"] == g.Store.CITY_N:
		print("NET OK")
	if who == "join":
		pic("n3_after")
	# الاثنين سوا بالعيادة: نفس الناس عند الاثنين
	for p in g.city.places:
		if p["id"] == "clinic":
			g.me_x = p["x"] + (2.0 if who == "join" else 5.0)
			g.me_z = p["in"].position.y + 12.0
	g.in_car = false
	await wait(6.0)
	var l: Array = []
	for n in g.shops.cur["npcs"]:
		l.append(n["n"])
	l.sort()
	var f := FileAccess.open("/tmp/b_%s.json" % who, FileAccess.WRITE)
	f.store_string(JSON.stringify(l))
	f.close()
	await wait(3.0)
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("/tmp/b_%s.json" % ("third" if who == "join" else "join")))
	print("PASS clinic same people" if o is Array and str(o) == str(l) and l.size() > 0 else "SCRIPT ERROR FAIL clinic people " + str(l) + str(o))
	pic("n4_clinic_" + who)
	await wait(4.0)
	quit()
