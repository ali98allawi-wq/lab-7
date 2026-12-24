extends SceneTree
# كل جديد 3.9: الجامع والدي جي، الحركات، العصا، الجنطة بالسحب، سلة الملابس، الصعود فوگ السيارة، والخريطة

var g: Node
var n: int = 0


var arabic: bool = false


func _initialize() -> void:
	arabic = TranslationServer.get_locale().begins_with("ar")
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func check(ok: bool, t: String) -> void:
	print(("PASS " if ok else "SCRIPT ERROR FAIL ") + t)


func shot(t: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/x%02d_%s.jpg" % [n, t], 0.8)


func find_btn(q: Node, t: String) -> Button:
	if q is Button and q.is_visible_in_tree() and not q.is_queued_for_deletion() and (q.text.begins_with(t) or q.name == t):
		return q
	for c in q.get_children():
		if c.is_queued_for_deletion():
			continue
		var r: Button = find_btn(c, t)
		if r != null:
			return r
	return null


func ring() -> Control:
	if g.dialog == null:
		return null
	for c in g.dialog.get_children():
		if c.has_method("setup") and c.get("items") is Array:
			return c
	return null


func fresh_ring() -> void:
	if ring() == null:
		await touch(g.b_dots.get_global_rect().get_center())
		await sec(0.6)


func touch(p: Vector2, move: Vector2 = Vector2.ZERO, hold: float = 0.0) -> void:
	for down in [true, false]:
		if not down:
			if move != Vector2.ZERO:
				for i in 5:
					var d := InputEventScreenDrag.new()
					d.index = 0
					d.position = root.get_final_transform() * (p + move * (i + 1) / 5.0)
					d.relative = root.get_final_transform().basis_xform(move / 5.0)
					Input.parse_input_event(d)
					await process_frame
			if hold > 0.0:
				await sec(hold)
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = root.get_final_transform() * (p if down else p + move)
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3:
			await process_frame


func tap(t: String) -> void:
	var b: Button = find_btn(g.ui, t)
	if b == null:
		check(false, "button " + t)
		return
	await touch(b.get_global_rect().get_center())
	await sec(0.8)
	print("TAP ", t, " mode=", g.mode, " dialog=", g.dialog != null)


# نقرأ البكسل الحقيقي من الشاشة
func menu_drawn() -> bool:
	await process_frame
	await process_frame
	if not g.menu_ui.is_visible_in_tree() or not is_instance_valid(g.menu_panel):
		return false
	var img: Image = root.get_texture().get_image()
	var r: Rect2 = g.menu_panel.get_global_rect()
	var p: Vector2 = root.get_final_transform() * (r.position + Vector2(13, r.size.y * 0.8))
	return img.get_pixelv(Vector2i(p)).get_luminance() < 0.3


func back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await sec(0.8)



func finger(p: Vector2, down: bool, i: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = root.get_final_transform() * p
	e.pressed = down
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func drag(p: Vector2, d: Vector2, i: int = 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = root.get_final_transform() * p
	e.relative = root.get_final_transform().basis_xform(d)
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func foot(x: float, z: float, h: float) -> void:
	g.in_car = false
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	g.yaw = 0.0
	g.tilt = 0.0
	g.me_y = 0.0
	await sec(0.8)


func _run() -> void:
	await sec(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(1)
	g.hour = 11.0
	g.cash = 900000
	await sec(1.0)
	g.close_now()
	# ===== الجامع =====
	var o: Vector3 = g.feast.o0
	g.car_x = o.x + 60.0
	g.car_z = o.z + 50.0
	await foot(o.x, o.z + 44.0, PI)
	var t: float = 0.0
	while (g.feast.folk.size() < 10 or not g.feast.todo.is_empty()) and t < 20.0:
		await sec(0.5)
		t += 0.5
	var fn: int = g.feast.folk.size()
	check(fn > 20 and fn < 34, "people at the mosque %d" % fn)
	await sec(1.0)
	await shot("feast_quiet")
	# أغنية من الجهاز بالدي جي
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var pc := PackedByteArray()
	pc.resize(22050 * 2 * 30)
	for i in 22050 * 30:
		pc.encode_s16(i * 2, int(sin(i * 0.06) * 5000.0))
	w.data = pc
	w.save_to_wav("user://dj.wav")
	check(g.music.add_file(ProjectSettings.globalize_path("user://dj.wav")), "song added " + g.music.note)
	await foot(o.x - 15.5, o.z + 14.6, PI)
	await sec(0.6)
	check(g.near_act.get("act", "") == "dj", "dj button near the booth")
	await shot("feast_dj")
	g._enter_place()
	await sec(0.8)
	await shot("feast_dj_panel")
	check(find_btn(g.ui, "fm_0") == null, "no radio at the dj")
	g.music.play(0)
	g.close_now()
	await sec(1.5)
	check(g.music.dj and g.music.dj_on() and g.music.me.volume_db > -12.0, "dj plays %.1f" % g.music.me.volume_db)
	await foot(o.x + 2.0, o.z + 27.0, PI)
	await sec(2.0)
	var dn: int = 0
	for f in g.feast.folk:
		dn += int(f["g"].want == "dance")
	check(dn > 12, "they dance %d" % dn)
	await shot("feast_on")
	g.hour = 20.5
	await foot(o.x, o.z + 42.0, PI)
	await sec(1.5)
	await shot("feast_night")
	await foot(o.x + 14.0, o.z + 25.0, PI + 0.3)
	await sec(1.0)
	await shot("feast_chobi")
	# ما يخترق دائرة الهوسة
	g.me_x = o.x + 3.9
	g.me_z = o.z + 17.5
	await sec(0.4)
	var close: float = 9.0
	for f in g.feast.folk:
		if f["k"] == "hosa":
			close = minf(close, Vector2(f["x"] - g.me_x, f["z"] - g.me_z).length())
	check(close > 0.5, "dancers are solid %.2f" % close)
	await foot(o.x - 60.0, o.z + 60.0, PI)
	await sec(1.0)
	check(g.music.me.volume_db < -8.0, "quieter far away %.1f" % g.music.me.volume_db)
	g.music.stop()
	g.hour = 11.0
	await foot(o.x + 400.0, o.z + 60.0, PI)
	await sec(1.5)
	check(g.feast.folk.is_empty(), "people go when far")
	# ===== الحركات من قريب =====
	await foot(2592.0, 1415.0, 0.0)
	for q in [[0, 0.35, "phone"], [1, 0.3, "watch"], [2, -0.6, "hip"], [3, 0.2, "cross"], [6, -0.9, "call"]]:
		g.idle_i = q[0]
		g.still = 0.0
		g.idle_show = 30.0
		g.me_node.beat = 0.0
		for a in [0.0, q[1] * 1.6]:
			g.focus = {"t": "me", "d": 1.7, "h": 1.55, "yaw": a, "look": 1.25, "mid": true}
			g.fc_yaw = 0.0
			await sec(1.7 if a == 0.0 else 0.6)
			await shot("mv_%s" % q[2])
	g.focus = {}
	g.idle_show = 0.0
	g.idle_i = 0
	# ===== العصا =====
	await foot(2592.0, 1415.0, 0.0)
	await sec(0.4)
	check(g.stick.modulate.a == 0.0, "stick hidden")
	var p := Vector2(230, 500)
	await finger(p, true)
	check(g.stick.modulate.a == 1.0 and g.stick_c.distance_to(p) < 3.0, "stick under the finger")
	await drag(p + Vector2(30, -30), Vector2(30, -30))
	await shot("stick_walk")
	check(not g.b_lock.visible, "no run icon while walking")
	await drag(p + Vector2(0, -75) * g.joy_size, Vector2(-30, -45))
	await sec(0.6)
	check(g.b_lock.visible and not g.b_lock.lit, "run icon shows")
	await shot("stick_run")
	await drag(p + Vector2(0, -150) * g.joy_size, Vector2(0, -75))
	check(g.b_lock.lit, "run icon lights")
	await shot("stick_lock")
	await finger(p + Vector2(0, -150) * g.joy_size, false)
	var z0 := Vector2(g.me_x, g.me_z)
	await sec(1.0)
	check(g.run_lock and z0.distance_to(Vector2(g.me_x, g.me_z)) > 1.5, "keeps running")
	await shot("stick_auto")
	await finger(p, true)
	await finger(p, false)
	check(not g.run_lock, "touch stops the run")
	# ===== الجنطة =====
	g.kit.has = true
	g.bag = {"water": 3, "chips": 4, "band": 2, "tools": 1, "dates": 2, "cola": 1}
	g.kit.cans = 2
	await foot(2592.0, 1413.0, PI / 2.0)
	g.car_x = 2597.0
	g.car_z = 1410.0
	g.car_h = 0.4
	g.life.blood = 40.0
	g.my_car()["f"] = 0.4
	await sec(0.8)
	var ch: float = g.cam_h
	await touch(g.b_bag.get_global_rect().get_center())
	await sec(0.6)
	await shot("bag_all")
	check(absf(angle_difference(g.cam_h, ch)) < 0.02 and g.focus.is_empty(), "camera stays")
	await tap("tab_3")
	await shot("bag_car")
	check(find_btn(g.ui, "item_can") != null and find_btn(g.ui, "item_water") == null, "car tab")
	await tap("tab_0")
	await tap("item_band")
	await shot("bag_pick")
	await tap("bag_use")
	check(int(g.bag["band"]) == 1 and g.life.blood > 70.0, "use button")
	var dr: Control = null
	for c in g.dialog.get_children():
		if c.has_method("over"):
			dr = c
	var wp: Vector2 = find_btn(g.ui, "item_water").get_global_rect().get_center()
	var me: Vector2 = dr.me_at()
	var cr: Vector2 = dr.car_at()
	check(Rect2(0, 0, 836, 720).has_point(me) and Rect2(0, 0, 836, 720).has_point(cr), "both on screen %s %s" % [me, cr])
	await finger(wp, true)
	await drag(wp + Vector2(-60, 0), Vector2(-60, 0))
	await drag(cr + Vector2(-60, 0), Vector2(-60, 0))
	await shot("bag_wrong")
	check(dr.over(cr + Vector2(-60, 0)) == -1 or cr.distance_to(me) < 105.0, "water on the car is wrong")
	await drag(me, Vector2(-60, 0))
	await shot("bag_right")
	await finger(me, false)
	await sec(0.4)
	check(int(g.bag["water"]) == 2, "water by drag")
	dr = null
	for c in g.dialog.get_children():
		if c.has_method("over") and not c.is_queued_for_deletion():
			dr = c
	g.dialog.find_child("tab_3", true, false)
	await tap("tab_3")
	var kp: Vector2 = find_btn(g.ui, "item_can").get_global_rect().get_center()
	await finger(kp, true)
	await drag(kp + Vector2(-60, 0), Vector2(-60, 0))
	await drag(cr, Vector2(-60, 0))
	await shot("bag_can")
	await finger(cr, false)
	await sec(0.4)
	check(g.kit.cans == 1 and g.my_car()["f"] > 0.5, "can by drag %.2f" % g.my_car()["f"])
	g.close_now()
	# ===== فوگ السيارة =====
	g.car_h = 0.0
	g.car_x = 2592.0
	g.car_z = 1407.4
	g.v = 0.0
	await foot(2592.0, 1410.6, PI)
	g.me_v = 0.0
	g.joy = Vector2(0, -1)
	await sec(0.35)
	g._hop()
	await sec(0.6)
	g.joy = Vector2.ZERO
	await sec(0.7)
	check(g.me_y > 0.5, "on the car %.2f" % g.me_y)
	await shot("on_car")
	await foot(2610.0, 1415.0, PI)
	# ===== الخريطة =====
	g.open_map()
	await sec(0.8)
	await shot("map_big")
	var mv: Control = null
	for c in g.dialog.find_children("*", "Control", true, false):
		if c.get("full") == true and c.has_method("to_world"):
			mv = c
	check(mv != null, "map view")
	var mc: Vector2 = mv.get_global_rect().get_center()
	var z1: float = mv.zoom
	await finger(mc - Vector2(40, 0), true, 0)
	await finger(mc + Vector2(40, 0), true, 1)
	await drag(mc - Vector2(110, 0), Vector2(-70, 0), 0)
	await drag(mc + Vector2(110, 0), Vector2(70, 0), 1)
	await finger(mc - Vector2(110, 0), false, 0)
	await finger(mc + Vector2(110, 0), false, 1)
	check(mv.zoom > z1 * 1.5, "two fingers zoom %.2f to %.2f" % [z1, mv.zoom])
	await shot("map_zoom")
	mv.go_near("mosque")
	await sec(0.3)
	check(g.nav.target.get("n", "") == "الجامع", "go to the mosque")
	await shot("map_go")
	await tap("map_clear")
	check(g.nav.target.is_empty(), "bin clears")
	g.close_now()
	# ===== سلة الملابس =====
	var sp: Dictionary = {}
	for q in g.city.places:
		if q["ty"] == "clothes":
			sp = q
	await foot(sp["x"] + 2.0, sp["in"].position.y + 9.0, PI)
	await sec(1.0)
	g.maker.open("shop")
	await sec(1.0)
	var sh: Array = g.maker._list("shirt")
	var pn: Array = g.maker._list("pants")
	for q in sh:
		if not g.maker._mine("shirt", q) and g.People.top_of(g.gender, q[0]) != "robe":
			g.maker.wear["shirt"] = q[0]
	for q in pn:
		if not g.maker._mine("pants", q):
			g.maker.wear["pants"] = q[0]
	g.maker.want_bag = false
	g.maker._dress()
	g.maker.show()
	await sec(1.2)
	var tot: int = g.maker.total()
	var c0: int = g.cash
	await shot("shop_two")
	check(g.maker._picked().size() == 2 and tot > 0, "two pieces %d" % tot)
	await tap("buy_all")
	check(g.cash == c0 - tot and g.maker._picked().is_empty(), "one payment")
	await sec(0.5)
	await shot("shop_done")
	g.maker.close()
	print("FEAST DONE ", n)
	quit()
