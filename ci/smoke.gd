extends SceneTree
# يفتح اللعبة ويجرب القوائم والمحلات والمحاكاة ويصوّر. يشتغل على GitHub بس

var g: Node
var n: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("user://")
	for f in ["save.json", "settings.json", "solo.json", "era"]:
		if FileAccess.file_exists("user://" + f):
			DirAccess.remove_absolute("user://" + f)
	# حفظ من النسخ القديمة لازم ينشال مرة وحدة ويبقى احتياطه
	var st := FileAccess.open("user://settings.json", FileAccess.WRITE)
	st.store_string(JSON.stringify({"pid": "0123456789abcdef", "made": true, "q": 2, "aq": false, "js": 1.2, "who": {"name": "قديم", "g": "m"}}))
	st.close()
	DirAccess.make_dir_recursive_absolute("user://worlds")
	var ow := FileAccess.open("user://worlds/00000000000000aa.json", FileAccess.WRITE)
	ow.store_string(JSON.stringify({"id": "00000000000000aa", "name": "عالم قديم"}))
	ow.close()
	var o := FileAccess.open("user://save.json", FileAccess.WRITE)
	o.store_string(JSON.stringify({"cars": [{"k": "suv", "c": "1f7fd1", "e": 0.6, "b": 0.7, "p": 0.6, "d": 0.4, "f": 0.5, "paid": 9000, "m": {"r": 2, "h": 2}}, {"k": "sport", "c": "e8432e"}], "cur": 0, "name": "حويدر", "g": "m", "wear": {"shirt": "navy", "pants": "jeans", "head": "cap"}, "owned": ["head:cap"], "cash": 77777, "lvl": 5, "q": 2}))
	o.close()
	change_scene_to_file("res://main.tscn")
	_run()


func wait(k: int) -> void:
	for i in k:
		await process_frame


func sec(t: float) -> void:
	await create_timer(t).timeout


func shot(t: String) -> void:
	await wait(3)
	n += 1
	var img: Image = root.get_texture().get_image()
	if img != null:
		img.save_jpg("shots/%02d_%s.jpg" % [n, t], 0.8)
	print("SHOT ", n, " ", t)


func check(ok: bool, t: String) -> void:
	print(("PASS " if ok else "SCRIPT ERROR FAIL ") + t)


# ملف صوت صغير نولّده بالفحص
func tone(path: String, sec_n: int) -> void:
	var w := AudioStreamWAV.new()
	var b := PackedByteArray()
	b.resize(22050 * sec_n * 2)
	for i in 22050 * sec_n:
		b.encode_s16(i * 2, int(sin(i * 0.12) * 6000.0))
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	w.save_to_wav(path)


# نسوق السيارة لنقطة الشغل ونوگف
func park(q: Vector2) -> void:
	g.in_car = true
	g.car_x = q.x
	g.car_z = roundf(q.y / 140.0) * 140.0 + (3.4 if q.y > roundf(q.y / 140.0) * 140.0 else -3.4)
	g.car_h = PI / 2.0
	g.cam_h = g.car_h
	g.v = 0.0


func extra() -> void:
	# الكلام بصيغة الولد والبنت
	var T: Script = g.Talk
	check(T.fill("<شلونك/شلونج> {n}", false, false, "أبو سجاد") == "شلونك أبو سجاد" and T.fill("<شلونك/شلونج> {n}", false, true, "أم محمد") == "شلونج أم محمد", "gender talk")
	var bad: int = 0
	for l in [T.HELLO, T.BACK, T.BYE, T.RIDE, T.SLOW, T.FAST, T.PAID, T.GOT] + T.CHATS + T.DEAL + T.SELL.values():
		for q in l:
			for k in 4:
				var o: String = T.fill(q, k % 2 == 1, k > 1, "علي")
				if o.contains("<") or o.contains("/") or o.contains("[") or o.contains("{"):
					bad += 1
	check(bad == 0 and T.place_in("وين المطعم؟") == "food", "talk templates")
	check(T.BYE.has("في أمان الله {n}") and not T.reply("مع السلامة", false, false, "علي", {"weather": 0, "hour": 9.0}).contains("وعليكم"), "bye reply")
	# الموسيقى
	tone("user://t1.wav", 3)
	check(g.music.add_file("user://t1.wav") and g.music.songs.size() == 1, "music add")
	check(not g.music.add_file("res://version.gd"), "music refuses other files")
	g.music.play(0)
	await sec(0.8)
	check(g.music.me.playing and g.music.on, "music plays")
	await foot(1300.0, 849.8, PI / 2.0)
	g.music.open()
	await sec(0.8)
	await shot("music")
	g.close_now()
	g.music.stop()
	# الدردشة وجواب الناس
	var fp: Dictionary = place("food")
	await foot(fp["x"] + 5.0, fp["in"].position.y + 7.0, PI)
	g.open_chat()
	await sec(0.5)
	await shot("chat_bar")
	g.send_chat("وين البانزين؟")
	await sec(2.2)
	check(g.dialog == null and g.chat_list.size() == 2 and g.nav.target.get("id", "").begins_with("fuel"), "chat reply shows the way")
	await shot("chat_reply")
	g.nav.clear()
	# الرقصات
	g.in_car = false
	g.dance_box.visible = true
	await sec(0.6)
	await shot("dance_menu")
	for i in 6:
		g.start_dance(i)
		await sec(1.0 if i < 4 else 4.0)
		if i >= 4:
			await shot("dance_%d" % i)
		check(g.me_node.want == "dance" and g.me_node.dance == i, "dance %d" % i)
	g.joy = Vector2(0, -0.5)
	await sec(0.4)
	g.joy = Vector2.ZERO
	check(g.me_pose == "", "walking stops the dance")
	# الماطور والبايسكل
	var keep: Array = g.garage.duplicate(true)
	var kc: int = g.cur
	for k in ["bike", "scooter", "chopper", "tour", "race"]:
		var c: Dictionary = g.trade.new_car(k, 1.0, 1.0)
		c["d"] = 1.0
		c["f"] = 1.0
		c["c"] = {"bike": "d9a21a", "scooter": "31566e", "chopper": "8e1220", "tour": "0e2742", "race": "17432f"}[k]
		g.garage.append(c)
		g.take_car(g.garage.size() - 1)
		park(Vector2(900.0, 843.0))
		await sec(1.2)
		g.gas_id = 5
		await sec(2.5)
		check(g.v > 2.0, k + " rides")
		await shot("ride_" + k)
		g.steer = 0.8
		g.yaw = 1.5
		await sec(0.3)
		await shot("ride_side_" + k)
		g.steer = 0.0
		if k == "race" or k == "bike" or k == "chopper":
			g._dir(g._wheel_c() + Vector2(0, -88) * g.joy_size)
			g.v = maxf(g.v, 7.0)
			g.yaw = 1.5
			await sec(0.9)
			check(g.lift > 0.7, k + " front wheel up")
			await shot("lift_" + k)
			g._dir(g._wheel_c() + Vector2(0, 88) * g.joy_size)
			g.yaw = 1.5
			await sec(0.8)
			check(g.stand > 0.7 and g.lift < 0.3, k + " stands on the pedals")
			await shot("stand_up_" + k)
			g.dir_v = Vector2.ZERO
		g.gas_id = -1
		g.v = 0.0
		g.yaw = 2.4
		await sec(0.8)
		await shot("stand_" + k)
		g.yaw = 0.0
	# التوصيل بالماطور
	g.jobs.start("food")
	check(g.jobs.st == "go", "food job")
	g.in_car = false
	g.me_x = g.jobs.spot.x
	g.me_z = g.jobs.spot.y
	await sec(1.5)
	check(g.jobs.st == "carry", "order taken in the circle")
	await shot("food_take")
	await sec(0.5)
	var c0: int = g.cash
	var x0: float = g.xp + g.level * 1000.0
	park(g.jobs.ring + Vector2(-9.0, 0.0))
	g.v = 2.5
	await sec(0.5)
	await shot("food_job")
	park(g.jobs.ring)
	await sec(1.5)
	check(g.xp + g.level * 1000.0 > x0 + 13.0, "job gives experience")
	check(g.cash > c0 and int(g.jobs.stat["food"]) == 1, "order paid")
	await sec(0.6)
	await shot("food_paid")
	g.jobs.start("taxi")
	check(g.jobs.kind == "", "no taxi on a motorcycle")
	# التكسي
	g.garage = keep
	g.take_car(kc)
	g.jobs.start("taxi")
	check(g.jobs.st == "call", "taxi job")
	park(g.jobs.ring + Vector2(-9.0, 0.0))
	g.v = 3.0
	await sec(1.0)
	await shot("taxi_call")
	park(g.jobs.ring)
	g.yaw = 1.2
	g.yaw_hold = 60.0
	var t: float = 0.0
	var hs: int = 0
	while g.jobs.st != "ride" and t < 25.0:
		await sec(0.2)
		t += 0.2
		if g.jobs.busy() and float(g.jobs.hop["k"]) > hs * 0.33:
			await shot("taxi_hop%d" % hs)
			hs += 1
	g.yaw_hold = 0.0
	check(g.jobs.st == "ride", "passenger in")
	await sec(0.6)
	g.yaw = 2.6
	await sec(0.6)
	await shot("taxi_ride")
	g.yaw = 0.0
	c0 = g.cash
	park(g.jobs.ring)
	t = 0.0
	while g.jobs.st == "ride" and t < 8.0:
		await sec(0.2)
		t += 0.2
	check(g.cash > c0 and int(g.jobs.stat["taxi"]) == 1, "taxi paid")
	await sec(0.8)
	await shot("taxi_paid")
	g.jobs.open()
	await sec(0.6)
	await shot("jobs")
	g.close_now()
	g.jobs.stop()
	# خلص البانزين: سطحة بفلوس
	var fu: float = g.my_car()["f"]
	g.my_car()["f"] = 0.0
	park(Vector2(700.0, 5 * 140.0 + 3.6))
	g.in_car = true
	g.v = 0.0
	g._slow()
	check(g.near_act.get("act", "") == "tow_call", "tow truck offer")
	await shot("tow_call")
	c0 = g.cash
	g._enter_place()
	await sec(2.6)
	g._slow()
	check(g.cash < c0 and g.near_act.get("act", "") == "fuel", "tow truck brings to the station")
	await shot("tow_done")
	g.my_car()["f"] = fu
	# تبويب الماطورات بالمعرض
	var p: Dictionary = place("show1")
	await foot(p["x"], p["in"].position.y + 6.2, PI)
	g.trade.show_tab = "two"
	g._enter_place()
	await sec(1.4)
	await shot("show_two")
	var gs: int = g.garage.size()
	g.trade._show_close()
	g.trade.show_tab = "buy"
	check(g.garage.size() == gs, "show closes")


# الفندق: ماكو فلوس، حجز، صعود، نوم، تمديد، حفظ، انتهاء، امتلاء
func hotel_test() -> void:
	var h: Node = g.hotel
	var p: Dictionary = place("hotel")
	g.hour = 14.0
	g._sky_update(1.0)
	await foot(p["x"] + 3.0, p["door"]["z"] + 26.0, PI)
	await shot("hotel_front")
	# هدية المستوى تغيّر الرصيد، فنبدي الخبرة من الصفر
	print("HOTEL XP before ", g.xp, " of ", g.xp_need())
	g.xp = 0.0
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await sec(1.0)
	await shot("hotel_in")
	await foot(p["x"] + 10.0, p["in"].position.y + 9.0, PI)
	await shot("hotel_lifts")
	await foot(p["x"] - 7.0, p["in"].position.y + 19.0, PI - 0.5)
	await shot("hotel_seats")
	await foot(p["x"], p["in"].position.y + 6.8, PI)
	check(g.near_act.get("act", "") == "hotel", "hotel marker")
	var c0: int = g.cash
	g.cash = 20
	g._enter_place()
	await sec(1.0)
	h._pay(false)
	await sec(0.4)
	check(g.cash == 20 and h.mine() == 0 and h.said != "", "hotel no money")
	await shot("hotel_poor")
	g.cash = 5000
	h.nights = 2
	h._panel(false)
	await shot("hotel_panel")
	h._pay(false)
	check(g.cash == 4850 and h.mine() == 101, "hotel book")
	check(absf(h.left() - 46.0) < 0.2, "hotel checkout at noon")
	await foot(p["x"] + 14.0, p["in"].position.y + 2.9, PI)
	var t: float = 0.0
	while h.up == 0 and t < 8.0:
		await sec(0.2)
		t += 0.2
	check(h.up == 101, "circle takes the player up")
	await sec(1.6)
	await shot("room")
	g.cam_h = 0.4
	await sec(0.6)
	await shot("room2")
	g.cam_h = -PI / 2.0
	g.joy = Vector2(0, -1)
	await sec(3.0)
	g.joy = Vector2.ZERO
	var o: Vector2 = h.origin(101)
	check(absf(g.me_x - o.x) < 4.4 and absf(g.me_z - o.y) < 4.0, "stay inside the room")
	g._save()
	g.me_x = 0.0
	h.reset()
	g.apply_state(g.Store.read(g.Store.SOLO))
	h.restore()
	check(h.up == 101 and g.me_x > 2900.0, "room is kept after reopening")
	var dn: int = g.days
	h._sleep()
	await sec(0.3)
	await shot("sleep")
	t = 0.0
	while h.sleeping and t < 6.0:
		await sec(0.2)
		t += 0.2
	await sec(1.5)
	check(not h.sleeping and g.days == dn + 1 and absf(g.hour - 7.0) < 0.3 and h.mine() == 101, "sleep until morning")
	await shot("morning")
	h.open(true)
	await sec(0.4)
	h._pay(true)
	check(g.cash == 4775 and h.mine() == 101 and h.left() > 50.0, "hotel extend cash %d left %.0f" % [g.cash, h.left()])
	h.rooms["101"]["u"] = h.now() - 0.1
	t = 0.0
	while h.up != 0 and t < 8.0:
		await sec(0.2)
		t += 0.2
	check(h.up == 0 and h.mine() == 0 and g.me_x < 2500.0, "expired: back to the lobby")
	await sec(2.0)
	for no in [201, 202]:
		h.rooms[str(no)] = {"p": "x", "n": "غيري", "u": h.now() + 30.0}
	h.pick = 1
	h.open()
	await sec(0.5)
	await shot("hotel_full")
	c0 = g.cash
	h._pay(false)
	check(g.cash == c0 and h.mine() == 0, "hotel full")
	h.rooms = {}
	h._pay(false)
	check(h.mine() == 201, "suite booked")
	h.go_up()
	await sec(2.6)
	await shot("suite")
	g.cam_h = 0.6
	await sec(0.6)
	await shot("suite2")
	g.cam_h = PI
	g.me_h = PI
	await sec(0.6)
	await shot("suite3")
	var cq: Vector2 = Vector2(g.cam.position.x, g.cam.position.z) - h.origin(201)
	check(cq.x > -3.4 and cq.x < 6.0 and cq.y > -2.5 and cq.y < 4.5, "camera stays inside the suite")
	h.go_down()
	await sec(2.5)
	check(h.up == 0, "back down")
	await shot("lobby_back")
	g.cash = c0


# كل سيارة: تسوق وتبرك، وبابها ينفتح والشخص يطلع وينزل
func cars_test() -> void:
	var keep: Array = g.garage.duplicate(true)
	var kc: int = g.cur
	for k in g.Cars.DATA:
		var c: Dictionary = g.trade.new_car(k, 1.0, 1.0)
		c["f"] = 1.0
		c["d"] = 1.0
		g.garage = [c]
		g.take_car(0)
		g.crowd.cars = []
		park(Vector2(900.0, 843.0))
		await sec(0.8)
		g.gas_id = 5
		var top: float = 0.0
		for z in 25:
			await sec(0.2)
			top = maxf(top, g.v)
		g.v = maxf(g.v, 3.0)
		top = g.v + 0.01 if top > 2.0 else 0.0
		check(top > 2.0, k + " drives")
		if not g.Cars.TWO.has(k):
			g.yaw = 0.5
			await shot("drive_" + k)
		g.gas_id = -1
		g.brake_id = 6
		await sec(0.3)
		check(g.v < top, k + " brakes")
		g.brake_id = -1
		g.v = 0.0
		g.slip = 0.0
		g.steer = 0.0
		g.yaw = 0.0
		await sec(0.3)
		g._toggle_car()
		if k in ["sedan", "sport", "semi", "chopper"]:
			await sec(0.9)
			g.yaw = 2.0
			await shot("out_" + k)
		var t1: float = 0.0
		while not (not g.in_car and g.ent.is_empty()) and t1 < 9.0:
			await sec(0.1)
			t1 += 0.1
		check(not g.in_car and g.ent.is_empty(), k + " get out")
		if k == "sedan":
			await shot("beside_sedan")
		g._toggle_car()
		var t: float = 0.0
		while not (g.in_car and g.ent.is_empty()) and t < 9.0:
			await sec(0.1)
			t += 0.1
			if k == "sedan" and absf(t - 1.0) < 0.05:
				await shot("in_sedan")
		check(g.in_car, k + " get in")
	g.garage = keep
	g.take_car(kc)


func place(id: String) -> Dictionary:
	for p in g.city.places:
		if p["id"] == id:
			return p
	return {}


# على رجليه بنقطة، والكاميرا وراه
func foot(x: float, z: float, h: float) -> void:
	g._stand_up()
	if g.in_car:
		g.in_car = false
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	g.yaw = 0.0
	g.tick = 0.0
	await sec(1.6)


func into(id: String) -> Dictionary:
	var p: Dictionary = place(id)
	g.in_car = true
	g.car_x = p["x"]
	g.car_z = p["door"]["z"] + 9.0
	g.car_h = PI
	g.cam_h = PI
	await sec(3.0)
	await shot("front_" + id)
	g.car_z = p["in"].position.y + 12.0
	await sec(1.5)
	return p


# يسوق للباب بالدواسة ويرجّع وين وصل
func drive_in(p: Dictionary) -> float:
	g.in_car = true
	g.car_x = p["x"]
	g.car_z = p["door"]["z"] + 22.0
	g.v = 0.0
	g.gas_id = 7
	var t: float = 0.0
	while t < 35.0 and g.car_z > p["in"].position.y + 12.0:
		g.car_h = PI
		g.v = minf(g.v, 8.0)
		await sec(0.1)
		t += 0.1
		if t > 14.0 and g.car_z > p["door"]["z"]:
			break
	g.gas_id = -1
	g.v = 0.0
	return g.car_z


func _run() -> void:
	await wait(5)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	# مشهد الشراء إله فحص وحده
	g.scene.mute = true
	check(g.pname != "قديم" and not g.made and g.Store.worlds().is_empty() and g.quality == 2 and absf(g.joy_size - 1.2) < 0.01, "fresh start keeps only device settings")
	check(FileAccess.file_exists("user://old_save/save.json") and FileAccess.file_exists("user://old_save/worlds/00000000000000aa.json"), "old save kept as backup")
	g.pname = "حويدر"
	g.made = true
	g.wear["cover"] = "cap"
	g._make_me()
	await sec(1.5)
	await shot("menu")
	g.Store.save_world(g.Store.new_world("شباب الحبيبية", "حويدر"))
	g.start_panel()
	await sec(0.8)
	await shot("start")
	g._new_world_panel()
	await shot("new_world")
	g.close_now()
	g.menus.open_character()
	await sec(1.2)
	await shot("character")
	g.close_now()
	g.set_tab = "draw"
	g.open_settings()
	await shot("settings_menu")
	g.close_now()
	g._begin()
	check(g.cash == 20000 and g.garage.size() == 1 and g.garage[0]["k"] == "sedan" and g.level == 1, "new game")
	var second: Dictionary = g.trade.new_car("sport", 0.9, 0.9)
	second["f"] = 0.8
	g.garage.append(second)
	g.set_quality(1)
	await sec(1.5)
	await shot("street")
	g.hello()
	await sec(0.5)
	await shot("hello")
	g.cash = 90000
	# المطعم
	var p: Dictionary = place("food")
	await foot(p["x"], p["door"]["z"] + 9.0, PI)
	await shot("food_front")
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("food_in")
	await foot(p["x"] + 5.0, p["in"].position.y + 7.0, PI)
	check(g.near_act.get("act", "") == "food", "food marker")
	g._enter_place()
	await sec(1.2)
	g.cart._add("kebab", 2, 5)
	g.cart._add("pom", 1, 5)
	await shot("food_cart")
	g.cart.close_request()
	await shot("food_ask")
	g.cart.asking = false
	var c0: int = g.cash
	g.cart.run()
	check(g.cash == c0 - 28, "food pay")
	var t: float = 0.0
	while g.me_pose != "eat" and t < 25.0:
		await sec(0.3)
		t += 0.3
	print("EAT AFTER %.1f path %s" % [t, g.me_path])
	check(g.me_pose == "eat", "sit to eat")
	await shot("food_eat")
	g._stand_up()
	# الملابس
	p = place("clothes")
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("clothes_in")
	await foot(p["x"], p["in"].position.y + 5.4, PI)
	g._enter_place()
	await sec(1.0)
	g.cart._pick("shirt", "purple")
	g.cart.tab = 3
	g.cart._pick("glass", "sun")
	await sec(0.6)
	await shot("clothes_cart")
	c0 = g.cash
	g.cash = 10
	g.cart.run()
	await shot("clothes_short")
	g.cash = c0
	g.cart.run()
	check(g.wear["glass"] == "sun" and g.cash == c0 - 55, "clothes buy")
	# السوبرماركت
	p = place("mk1")
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("market_in")
	await foot(p["x"] + 14.0, p["in"].end.y - 1.9, PI)
	g._enter_place()
	await sec(1.0)
	g.cart._add("water", 3, 10)
	await shot("market_cart")
	g.cart.run()
	check(int(g.bag.get("water", 0)) == 3, "market buy")
	# الحلاق
	p = place("barber")
	await foot(p["x"], p["door"]["z"] + 8.0, PI)
	await shot("barber_front")
	await foot(p["x"] + 3.0, p["door"]["z"] - 3.0, PI)
	await shot("barber_in")
	await foot(p["x"] + 9.0, p["in"].position.y + 9.2, PI)
	g._enter_place()
	t = 0.0
	while g.turn.get("st", "") != "wait" and t < 20.0 and not g.cart.active():
		await sec(0.2)
		t += 0.2
	await sec(1.0)
	await shot("barber_wait")
	t = 0.0
	while not g.cart.active() and t < 60.0:
		await sec(0.3)
		t += 0.3
	check(g.cart.active(), "barber turn")
	await sec(1.2)
	g.cart._pick("hair", "quiff")
	g.cart._pick("beard", "full")
	g.cart._pick("mus", "handle")
	g.cart.tab = 1
	g.cart._pick("hairc", "7a4a26")
	await sec(0.5)
	await shot("barber_cart")
	g.cart.run()
	await sec(4.0)
	check(g.face["beard"] == "full", "barber buy")
	await shot("barber_done")
	# واحد ثاني رايح للكرسي: اللاعب لازم ينتظر مو يكعد فوگه
	check(g.shops.bt[true]["coming"] or not g.shops.bt[true]["client"].is_empty(), "next client called")
	g.menus.open_barber(true)
	check(g.turn.get("st", "") == "walk", "wait while the chair is taken")
	await sec(3.0)
	g._stand_up()
	g.shops.bt[true]["me"] = false
	g.shops.bt[true]["line"] = []
	await foot(p["x"] - 5.0, p["door"]["z"] - 3.0, PI)
	await shot("barber_women")
	# المزاد
	p = place("auction")
	await foot(p["x"], p["door"]["z"] + 12.0, PI)
	await shot("auction_front")
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("auction_in")
	await foot(p["x"], p["in"].position.y + 12.0, PI)
	g._enter_place()
	await sec(1.5)
	await shot("auction_panel")
	g.trade._au_start()
	for k in 60:
		g.trade.sec = 1.0
		if k % 3 == 0:
			g.trade._bid(3, 2)
		await wait(2)
		if k == 6:
			await shot("auction_bid")
		if g.trade.au.is_empty() or g.trade.au["done"]:
			break
	while not g.trade.au.is_empty() and not g.trade.au["done"]:
		g.trade._second()
	await shot("auction_end")
	g.close_dialog()
	# المعرض والكراج
	p = place("show1")
	await foot(p["x"], p["door"]["z"] + 26.0, PI)
	await sec(2.0)
	await shot("lot")
	var q: Dictionary = g.shops.cur["lot"][0]
	await foot(q["x"] + 1.5, q["z"] + 3.0, PI)
	check(g.near_act.get("act", "") == "lot", "lot marker")
	g._enter_place()
	await sec(1.2)
	await shot("lot_panel")
	g.trade.talk["offer"] = int(q["c"]["min"]) / 2
	g.trade._bargain(q)
	await sec(0.6)
	await shot("lot_refuse")
	var gs: int = g.garage.size()
	# السيارات عشوائية وممكن تكون أغلى من فلوس الفحص
	g.cash = maxi(g.cash, 900000)
	print("LOT ", g.trade.talk, " cash=", g.cash)
	g.trade.talk["offer"] = g.trade.talk["ask"]
	g.trade._bargain(q)
	check(g.garage.size() == gs + 1, "lot buy")
	var sd: int = g.trade.lot_seed
	g.hour = 23.9999
	await sec(2.5)
	check(g.hour < 1.0 and g.trade.lot_seed == sd + 1 and g.trade.lot_sold.is_empty(), "new day new cars")
	g.hour = 9.0
	g._sky_update(1.0)
	await sec(0.6)
	await shot("lot_bought")
	await foot(p["x"], p["in"].position.y + 6.2, PI)
	await shot("show_in")
	g.trade.show_tab = "buy"
	g._enter_place()
	await sec(1.4)
	await shot("show_buy")
	g.trade._offer(g.my_car())
	g.trade.show_tab = "sell"
	g.trade.open_show()
	await shot("show_sell")
	g.trade._show_close()
	# الفيتر
	await into("fix")
	g.my_car()["e"] = 0.4
	g._enter_place()
	await sec(1.5)
	g.cart._pick("e", 2)
	await shot("fix_cart")
	g.cart.run()
	await sec(1.0)
	await shot("fix_sparks")
	await sec(5.0)
	check(g.my_car()["e"] > 0.99, "fix")
	# الصبغ
	await into("paint")
	g._enter_place()
	await sec(1.5)
	await shot("paint_cart")
	g.cart._pick("col", "8a4fd0")
	await sec(1.3)
	await shot("paint_steam")
	await sec(4.0)
	check(not g.cart.lock, "paint unlock")
	g.cart._remove(g.cart.lines()[0])
	check(g.cart.lines().is_empty() and not g.cart.lock, "paint remove")
	g.cart._pick("col", "8a4fd0")
	await sec(12.0)
	await shot("paint_after")
	g.cart.run()
	check(g.my_car()["c"] == "8a4fd0", "paint buy")
	# الحجي
	await into("tune")
	g._enter_place()
	await sec(1.5)
	g.cart._pick("h", 3)
	g.cart._pick("r", 2)
	g.cart._pick("n", 1)
	g.cart._pick("s", 2)
	await sec(0.6)
	await shot("tune_cart")
	g.cart.close_request()
	g.cart.finish()
	check(int(g.my_car()["m"]["n"]) != 1, "tune revert")
	# الكراج
	await into("home")
	g._enter_place()
	await sec(1.5)
	g.trade.g_pick = 0
	g.trade.open_garage()
	await sec(0.5)
	await shot("garage")
	g.trade._garage_close()
	# البانزين
	p = place("fuel1")
	g.in_car = true
	g.car_x = p["x"]
	g.car_z = p["z"]
	g.my_car()["f"] = 0.42
	await sec(1.5)
	check(g.near_act.get("act", "") == "fuel", "fuel marker")
	g._enter_place()
	await sec(1.2)
	g.cart._add("a", 1, 6)
	g.cart._add("full", 1, 1)
	check(int(g.cart.qty.get("a", 0)) == 0 and g.cart.total() == 36, "fuel full replaces cans")
	await shot("fuel_cart")
	g.cart.run()
	check(g.my_car()["f"] > 0.99, "fuel buy")
	# الغسل
	p = place("wash")
	g.in_car = true
	g.car_x = p["x"]
	g.car_z = p["z"]
	g.car_h = PI
	g.my_car()["d"] = 0.3
	g._make_car()
	await foot(p["x"] + 10.0, p["z"] + 1.4, PI)
	await shot("wash_machine")
	g._enter_place()
	check(g.wash.step == 1, "wash start")
	for w in [["wash_water", "wash_water"], ["wash_tide", "wash_foam"], ["wash_water", "wash_rinse"]]:
		g.wash.act(w[0])
		for k in 12:
			var a: float = TAU * k / 8.0
			g.me_x = g.car_x + sin(a) * 3.6
			g.me_z = g.car_z + cos(a) * 4.2
			g.me_h = atan2(g.car_x - g.me_x, g.car_z - g.me_z)
			g.cam_h = g.me_h + 0.5
			g.spray_id = 3
			await sec(1.1)
			if k == 3:
				await shot(w[1])
				# مسكة الصوندة من الجنب ومن كدام
				for v in [["side", 1.6], ["front", 2.7], ["back", 0.15]]:
					g.cam_h = g.me_h + v[1]
					g.yaw = 0.0
					g.cam_d = 3.0
					await sec(0.4)
					await shot(w[1] + "_" + v[0])
			if g.wash.hold == "":
				break
		g.spray_id = -1
	check(g.wash.step == 0 and g.my_car()["d"] > 0.99, "wash done")
	await shot("wash_done")
	await extra()
	await cars_test()
	await hotel_test()
	# ساحة العلم والجسر
	await foot(1330.0, 860.0, 0.0)
	await shot("plaza")
	g.weather = 2
	g._sky_update(1.0)
	await sec(1.0)
	await shot("rain")
	g.weather = 0
	g.hour = 21.5
	g._sky_update(1.0)
	p = place("food")
	await foot(p["x"], p["door"]["z"] + 14.0, PI)
	await sec(4.0)
	await shot("night_front")
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("night_in")
	p = place("barber")
	await foot(p["x"], p["door"]["z"] + 12.0, PI)
	await shot("night_barber")
	g.set_quality(0)
	g.hour = 9.0
	g._sky_update(1.0)
	await foot(p["x"], p["door"]["z"] - 2.0, PI)
	await shot("low_quality")
	# مشي وسواقة حقيقية: الباب ينفتح واللاعب يدخل، والسيارة تدخل للفيتر وما تدخل للمطعم
	p = place("food")
	await foot(p["x"], p["door"]["z"] + 8.0, PI)
	g.joy = Vector2(0, -1)
	t = 0.0
	while t < 40.0 and g.me_z > p["door"]["z"] - 6.0:
		g.cam_h = PI
		await sec(0.2)
		t += 0.2
	g.joy = Vector2.ZERO
	check(p["in"].has_point(g.pos2()) and g.shops.cur["open"] > 0.5, "walk through the door")
	await foot(p["x"], p["door"]["z"] + 20.0, PI)
	check(await drive_in(p) > p["door"]["z"], "car stays outside the restaurant")
	p = place("fix")
	check(await drive_in(p) < p["door"]["z"] - 6.0, "car drives into the fitter")
	await sec(0.5)
	await shot("drive_in")
	check(g.near_act.get("act", "") == "fix", "fix marker by car")
	g.in_car = false
	for k in ["play", "net", "draw", "ctl", "snd", "upd"]:
		g.set_tab = k
		g.open_settings()
		await shot("set_" + k)
	g.open_map()
	await shot("map")
	g.close_now()
	g.menus.open_profile()
	await sec(0.6)
	await shot("profile")
	g.close_now()
	# الطقس الذكي: يوم كامل بدون ضباب خارج الصبح
	var bad: int = 0
	for k in 4000:
		g.hour = fposmod(g.hour + 0.05, 24.0)
		g._weather(3.0)
		if g.weather == 4 and (g.hour < 5.0 or g.hour > 9.5):
			bad += 1
	check(bad == 0, "fog only in the morning")
	g._restart()
	check(g.cash == 20000 and g.garage.size() == 1, "restart")
	g.to_menu()
	await sec(1.0)
	await shot("menu_again")
	print("SMOKE DONE ", n)
	quit()
