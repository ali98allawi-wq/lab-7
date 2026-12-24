extends SceneTree
# البداية من أول شاشة، وبعدين كل شي جديد بالتحديث 3.8

var g: Node
var n: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("user://worlds")
	var st := FileAccess.open("user://settings.json", FileAccess.WRITE)
	st.store_string(JSON.stringify({"pid": "0123456789abcdef", "made": true, "q": 1, "aq": false, "who": {"name": "قديم", "g": "m"}}))
	st.close()
	FileAccess.open("user://era", FileAccess.WRITE).store_string("3")
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func shot(t: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/f%02d_%s.jpg" % [n, t], 0.88)


func check(ok: bool, t: String) -> void:
	print(("PASS " if ok else "SCRIPT ERROR FAIL ") + t)


func hold(c: Callable, s: float) -> bool:
	var k: float = 0.0
	while not c.call() and k < s:
		await sec(0.1)
		k += 0.1
	return c.call()


# زر داخل النافذة حسب اسمه أو كتابته
func btn(t: String, at: Node = null) -> Button:
	for q in (at if at != null else g.ui).find_children("*", "Button", true, false):
		if (q.name == t or q.text == t or q.text.begins_with(t)) and q.is_visible_in_tree() and not q.is_queued_for_deletion():
			return q
	return null


func tap(t: String) -> bool:
	var b: Button = btn(t)
	if b == null or b.disabled:
		print("SCRIPT ERROR FAIL no button ", t)
		return false
	b.pressed.emit()
	await sec(0.3)
	return true


func at(id: String) -> Dictionary:
	for p in g.city.places:
		if p["id"] == id:
			return p
	return {}


func foot(x: float, z: float, h: float) -> void:
	g.in_car = false
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	await sec(1.6)


func _run() -> void:
	for i in 6:
		await sec(0.35)
		await shot("start")
	g = current_scene
	check(await hold(func() -> bool: return g.ready_ok and g.mode == "menu" and not g.load_box.visible, 60.0), "menu comes")
	check(not g.made and g.pname == "لاعب" and g.fresh, "old progress is gone")
	g.auto_q = false
	g.set_quality(1)
	await sec(2.5)
	await shot("menu")
	await tap(g.Store.CITY_N)
	await sec(0.6)
	await shot("city_card")
	btn("city").pressed.emit()
	await sec(0.8)
	check(g.front.busy(), "loading shows")
	await shot("loading")
	check(await hold(func() -> bool: return g.maker.on(), 10.0), "maker opens")
	await sec(2.0)
	await shot("maker_look")
	await tap("أنثى")
	await sec(1.5)
	await shot("maker_look_f")
	await tap("ذكر")
	await tap("dice")
	await tap("+")
	check(g.maker.age == 23, "age goes up")
	await tap("التالي")
	await sec(1.8)
	await shot("maker_wear")
	await tap("التالي")
	await sec(1.0)
	await shot("maker_move")
	await tap("تمام")
	check(await hold(func() -> bool: return g.mode == "play", 25.0), "play starts")
	await hold(func() -> bool: return not g.front.busy(), 20.0)
	await sec(1.2)
	await shot("news")
	check(btn("يلا نبدي") != null, "news once")
	await tap("يلا نبدي")
	g.hour = 11.0
	await sec(1.5)
	await shot("hud_foot")
	check(g.made and g.net.wid == g.Store.CITY, "in the city")
	# الشاشة: ولا شي يركب على شي
	for car in [false, true]:
		g.in_car = car
		if car:
			g.car_x = 900.0
			g.car_z = 843.4
			g.car_h = PI / 2.0
		await sec(1.2)
		var bad: Array = []
		var vis: Array = g.hud.filter(func(c: Control) -> bool: return c.is_visible_in_tree() and c.modulate.a > 0.05 and c != g.knob and c != g.chat_lbl)
		for i in vis.size():
			for j in range(i + 1, vis.size()):
				# شريط الدم قصداً على حافة الخريطة، والستيرن مدوّر
				if vis[i] == g.mini and vis[j] == g.profile or vis[j] == g.b_wheel and vis[i] == g.b_cam:
					continue
				if vis[i].get_global_rect().grow(-2.0).intersects(vis[j].get_global_rect().grow(-2.0)) and not vis[i].is_ancestor_of(vis[j]):
					bad.append("%d/%d %s %s" % [g.hud.find(vis[i]), g.hud.find(vis[j]), vis[i].get_global_rect(), vis[j].get_global_rect()])
		for c in vis:
			if not Rect2(Vector2(-1, -1), g.ui.size + Vector2(2, 2)).encloses(c.get_global_rect()):
				bad.append("out %d %s" % [g.hud.find(c), c.get_global_rect()])
		check(bad.is_empty(), "hud has no overlap car=%s %s" % [car, bad])
		await shot("hud_%s" % ("car" if car else "walk"))
	for k in [1, 2, 0]:
		g.steer_kind = k
		g._hud()
		await sec(0.5)
		await shot("steer_%d" % k)
	for k in 4:
		g._next_cam()
		await sec(0.9)
		await shot("cam_%d" % g.cam_kind)
	g.in_car = false
	# القائمة
	await foot(1302.0, 849.8, PI / 2.0)
	g.panels.menu()
	await sec(1.0)
	await shot("menu_panel")
	for q in ["face", "car", "pack", "list", "job", "deal", "flag", "map"]:
		g.panels.menu()
		await sec(0.3)
		var b: Button = btn("tile_" + q)
		check(b != null, "tile " + q)
		if b != null:
			b.pressed.emit()
			await sec(0.9)
			await shot("tile_" + q)
	check(g.map_big_ok() if g.has_method("map_big_ok") else true, "map")
	g.close_now()
	g._open_ring()
	await sec(0.5)
	await shot("ring")
	g.close_now()
	for f in ["inbox", "guide", "moves"]:
		g.panels.call(f)
		await sec(0.6)
		await shot(f)
	g.close_now()
	for q in g.find_children("*", "Control", true, false):
		if q.get("full") == true and q.get("names") is Array:
			var no: int = 0
			for r in q.names:
				no += int(not r[1])
			check(no == 0, "map names have room %d" % no)
	# الإعدادات
	g.open_settings()
	for q in ["draw", "ctl", "snd", "city", "upd"]:
		await tap("tab_" + q)
		await sec(0.8)
		await shot("set_" + q)
		if q == "draw" or q == "ctl":
			g.options.sc.scroll_vertical = 9999
			await sec(0.3)
			await shot("set_" + q + "2")
	g.close_now()
	# الوگفة: الحركة تبدي بعد 4 ثواني
	for i in 8:
		g.idle_i = i
		g.idle_show = 6.0
		g.yaw = PI - 0.4
		g.yaw_hold = 5.0
		await sec(2.2)
		check(g.me_node.want == "dance" and g.me_node.dance == 6 + i and g.pose_now() == "i%d" % i, "idle move %d" % i)
		await shot("idle_%d" % i)
		if i == 0:
			for w in [["side", PI / 2.0], ["front", PI]]:
				var c3 := Camera3D.new()
				g.sv.add_child(c3)
				c3.position = Vector3(g.me_x + sin(g.me_h + (PI / 2.0 if w[0] == "side" else 0.45)) * 2.0, 1.6, g.me_z + cos(g.me_h + (PI / 2.0 if w[0] == "side" else 0.45)) * 2.0)
				c3.look_at(Vector3(g.me_x, 1.3, g.me_z))
				c3.fov = 45.0
				c3.make_current()
				await sec(0.5)
				await shot("phone_" + w[0])
				c3.queue_free()
				g.cam.make_current()
	g.idle_show = 0.0
	g.still = 0.0
	await hold(func() -> bool: return g.me_node.want == "dance", 15.0)
	check(g.me_node.dance == 6 + g.idle_i and g.me_node.want == "dance", "idle after 4 s")
	g.joy = Vector2(0, -0.6)
	await sec(0.5)
	check(g.me_node.want != "dance", "stick stops it")
	g.joy = Vector2.ZERO
	await _shops()
	await _life()
	await _rest()
	print("FLOW DONE")
	quit()


func _shops() -> void:
	g.cash = 20000
	var p: Dictionary = at("clothes")
	await foot(p["x"] + 2.0, p["in"].position.y + 9.0, PI)
	g.maker.open("shop")
	await sec(2.0)
	await shot("shop_shirt")
	for q in ["البنطلون", "الراس", "النظارات", "الجنطة"]:
		await tap(q)
		await sec(1.4)
		await shot("shop_" + q)
	check(g.kit.room("chips") == 1 and g.kit.room("water") == 1, "no bag: one and one")
	await tap("اشتري الجنطة")
	check(g.kit.has and g.kit.room("chips") == 20, "bag bought")
	await sec(0.6)
	await shot("shop_bag2")
	g.maker.close()
	g.yaw = 0.0
	await sec(1.0)
	await shot("bag_back")
	g.menus.pack({"water": 3, "chips": 4, "band": 2, "tools": 1})
	check(g.kit.count() == 10, "ten things")
	g.panels.bag()
	await sec(0.8)
	await shot("bag_full")
	g.close_now()
	p = at("clinic")
	await foot(p["x"] - 9.0, p["in"].position.y + 7.8, PI)
	await sec(1.5)
	await shot("clinic")
	g.cam_h = -PI / 2.0 - 0.5
	await sec(1.0)
	await shot("clinic_side")
	await foot(p["x"], p["door"]["z"] + 26.0, PI)
	await shot("clinic_out")
	await foot(p["x"] - 9.0, p["in"].position.y + 7.8, PI)
	g.life.blood = 40.0
	g.menus.open_clinic()
	await sec(0.8)
	await shot("clinic_menu")
	g.cart.finish()
	g.maker.open("buy")
	await sec(1.8)
	await shot("clinic_new")
	g.maker.close()
	p = at("food")
	await foot(p["x"] + 5.0, p["in"].position.y + 7.0, PI)
	g.menus.open_food()
	await sec(0.8)
	await shot("food_menu")
	g.cart.finish()
	g.life.blood = 50.0
	g.dine(30.0, ["8a4a26"])
	await hold(func() -> bool: return g.me_pose == "eat", 20.0)
	await sec(3.0)
	check(g.life.blood > 55.0, "food gives blood %.1f" % g.life.blood)
	g._stand_up()
	check(g.life.blood > 78.0, "rest of the food counts")
	p = at("mk2")
	await foot(p["x"], p["in"].position.y + 9.0, PI)
	g.menus.open_market()
	await sec(0.8)
	await shot("market")
	g.cart.finish()


func _life() -> void:
	# ينضرب وهو رايح لسيارته: ما يعلگ
	await foot(906.0, 847.5, PI)
	g.in_car = false
	g.car_x = 900.0
	g.car_z = 843.4
	g.car_h = PI / 2.0
	g._toggle_car()
	await sec(0.3)
	g.life.blood = 100.0
	g.life.hurt(8.0, true, Vector2(0, 1))
	await hold(func() -> bool: return not g.life.busy(), 12.0)
	check(g.ent.is_empty(), "a hit cancels getting in")
	g._toggle_car()
	await hold(func() -> bool: return g.in_car and g.ent.is_empty(), 15.0)
	check(g.in_car, "gets in after the fall")
	g.in_car = false
	await foot(1302.0, 849.8, PI / 2.0)
	g.life.blood = 100.0
	g.life.hurt(9.0, true, Vector2(1, 0))
	check(g.life.blood < 95.0 and g.life.busy(), "hit by a car hurts")
	var worst: float = 0.0
	g.cam_h = 0.4
	for k in 26:
		await sec(0.12)
		if g.me_node.rag != null and g.me_node.rag.up < 0.0:
			worst = maxf(worst, g.me_node.rag.bad())
		if k % 2 == 0:
			await shot("fall_%02d" % k)
	check(worst < 0.06, "body stays out of the ground and itself %.3f" % worst)
	for k in 9:
		await sec(0.15)
		await shot("rise_%d" % k)
	await hold(func() -> bool: return not g.life.busy() and g.me_node.want != "down", 8.0)
	check(not g.life.busy() and g.me_node.want != "down", "stands up again")
	g.life.blood = 8.0
	await sec(1.0)
	await shot("low_blood")
	var c: int = g.cash
	g.life.blood = 0.0
	await sec(2.4)
	await shot("faint")
	await hold(func() -> bool: return g.life.out <= 0.0, 12.0)
	await sec(1.2)
	await shot("wake")
	check(g.life.blood > 55.0 and g.cash == c - 50, "wakes in the clinic")


func _rest() -> void:
	# الدبة
	g.kit.cans = 2
	g.in_car = true
	g.car_x = 900.0
	g.car_z = 843.4
	g.car_h = PI / 2.0
	g.my_car()["f"] = 0.0
	await sec(1.0)
	check(g.kit.can_button() and g.dial.fuel <= 0.0, "fuel ring is empty")
	await shot("can")
	g._use_can()
	check(g.kit.cans == 1 and g.my_car()["f"] > 0.1, "can fills")
	await sec(0.6)
	check(not g.kit.can_button(), "can only when empty")
	# المهمات
	g.tasks.l = [{"i": 7, "c": 0.0, "got": false}, {"i": 0, "c": 0.0, "got": false}, {"i": 4, "c": 0.0, "got": false}]
	g.tasks.did("place", 1.0, "a1")
	g.tasks.did("place", 1.0, "a1")
	for k in 3:
		g.tasks.did("place", 1.0, "b%d" % k)
	g.tasks.did("km", 5.1)
	await sec(0.6)
	check(g.tasks.ready() == 2 and g.b_list.badge == 2, "two gifts wait %d" % g.tasks.ready())
	await shot("badge")
	var c: int = g.cash
	g.tasks.claim(g.tasks.l[0])
	check(g.cash > c and g.tasks.ready() == 1, "gift taken")
	g.panels.tasks()
	await sec(0.6)
	await shot("tasks")
	g.close_now()
	# الحفظ يرجّع كلشي
	var s: Dictionary = g.state()
	var bag: int = g.kit.count()
	g.kit.has = false
	g.kit.cans = 0
	g.bag = {}
	g.life.blood = 10.0
	g.apply_state(JSON.parse_string(JSON.stringify(s)))
	check(g.kit.has and g.kit.cans == 1 and g.kit.count() == bag and g.life.blood > 50.0 and g.tasks.ready() == 1, "save and load")
	await _park()


# البارك والقفز والهندبريك والعطل
func _park() -> void:
	g.close_now()
	g.cash = 5000
	check(g.park.spots.size() >= 18, "parking spots %d" % g.park.spots.size())
	var bad: Array = []
	for s in g.park.spots:
		if g._hit(s["p"].x, s["p"].y, 0.6, 1).z > 0.0 or g._hit(s["c"].x, s["c"].y, 1.2, 2).z > 0.0:
			bad.append(s)
	check(bad.is_empty(), "spots are free %s" % str(bad))
	g.garage.append(g.trade.new_car("sport", 0.8, 0.9))
	g.garage.append(g.trade.new_car("chopper", 0.8, 0.9))
	var s0: Dictionary = g.park.spots[1]
	await foot(s0["p"].x + 5.0, s0["p"].y + 6.0, PI + 0.6)
	await sec(0.6)
	await shot("park_mark")
	g.car_x = 900.0
	g.car_z = 843.4
	g.me_x = s0["p"].x
	g.me_z = s0["p"].y
	await hold(func() -> bool: return g.dialog != null, 5.0)
	check(g.dialog != null, "standing on P opens the list")
	await sec(2.0)
	await shot("park_list")
	await tap("car_1")
	await sec(1.0)
	await shot("park_pick")
	await tap("summon")
	await sec(1.2)
	check(g.garage[g.cur]["k"] == "sport" and g.cash == 4950 and g.pos2().distance_to(Vector2(g.car_x, g.car_z)) < 12.0, "car comes for 50")
	check(g.garage[0].has("at") and absf(g.garage[0]["at"][0] - 900.0) < 1.0, "the old car stays in the street")
	g.yaw = 0.9
	g.yaw_hold = 5.0
	await sec(0.6)
	await shot("park_came")
	# سيارتي الأولى واگفة بالشارع: أروحلها وأصعد
	await foot(900.0, 846.8, PI)
	await sec(1.6)
	check(g.park.near() == 0 and g.b_enter.visible, "my other car waits, door button")
	await shot("park_street")
	g._toggle_car()
	g.yaw = -0.9
	g.yaw_hold = 9.0
	await hold(func() -> bool: return g.ent.get("st", "") == "in", 9.0)
	g.cam_d = 4.0
	for k in 14:
		await sec(0.06)
		await shot("enter_%d" % k)
	await hold(func() -> bool: return g.in_car and g.ent.is_empty(), 12.0)
	check(g.in_car and g.cur == 0 and g.garage[1].has("at"), "drives the other car")
	# هندبريك
	g.my_car()["f"] = 1.0
	g.car_h = PI / 2.0
	g.v = 14.0
	g.side_id = 7
	await sec(0.5)
	await shot("handbrake")
	check(g.v < 13.0, "handbrake slows %.1f" % g.v)
	g.side_id = -1
	g.v = 0.0
	# صحة السيارة صفر: على كيف
	g.my_car()["b"] = 0.05
	g.gas_id = 5
	await sec(5.0)
	check(g.v > 1.0 and g.v < 7.6, "broken car crawls %.1f" % g.v)
	await shot("broken")
	g.v = 0.0
	g.gas_id = -1
	g.bag["tools"] = 1
	g._use_tools()
	check(g.my_car()["b"] > 0.3, "repair icon fixes")
	# بدون بانزين: المحرك ينطفي
	g.my_car()["f"] = 0.0
	g.gas_id = 5
	await sec(1.5)
	check(absf(g.v) < 0.2, "no fuel no move %.2f" % g.v)
	g.gas_id = -1
	g.my_car()["f"] = 1.0
	g.in_car = false
	# القفز
	await foot(1302.0, 849.8, PI / 2.0)
	for run in [false, true]:
		g.cam_h = PI / 2.0
		g.yaw = PI / 2.0
		g.yaw_hold = 9.0
		if run:
			g.joy = Vector2(1, 0).rotated(0.0)
			g.yaw = 0.0
			g.joy = Vector2(0, -1)
			await sec(1.2)
			g.yaw = 1.2
			g.yaw_hold = 9.0
		var x0: float = g.me_x
		g._hop()
		check(g.me_node.hop_t >= 0.0 and g.me_node.hop_run == run, "jump run=%s" % run)
		var top: float = 0.0
		var k: int = 0
		while g.me_node.hop_t >= 0.0 and k < 30:
			await process_frame
			top = maxf(top, g.me_node.sk.position.y - g.me_node.base_at.y)
			if k % 2 == 0:
				await shot("jump_%d_%02d" % [int(run), k])
			k += 1
		check(top > (0.4 if run else 0.2), "jump height %.2f" % top)
		if run:
			check(g.me_x - x0 > 2.0, "jump goes forward %.1f" % (g.me_x - x0))
		g.joy = Vector2.ZERO
		await sec(0.6)
