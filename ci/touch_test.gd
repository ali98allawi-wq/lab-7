extends SceneTree
# تابلت 3:2، لاعب جديد، وجودة عالية: كل شي بلمس حقيقي مثل اللاعب، ونتأكد القائمة مرسومة فعلاً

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
	root.get_texture().get_image().save_jpg("shots/t%02d_%s.jpg" % [n, t], 0.8)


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


func _run() -> void:
	await sec(0.3)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.auto_q = false
	g.set_quality(2)
	await sec(1.0)
	print("VIEW ", root.size, " ", g.ui.size)
	# نتأكد الفحص فعلاً بجهاز عربي: عنصر عادي لازم يكون مقلوب
	check(arabic and not g.ui.is_layout_rtl(), "arabic device")
	check(Rect2(Vector2.ZERO, g.ui.size).encloses(g.menu_panel.get_global_rect()), "menu inside the screen")
	check(await menu_drawn(), "menu is on the screen")
	await shot("menu")
	var t: float = 0.0
	while not g.gfx_ok and t < 20.0:
		await sec(0.3)
		t += 0.3
	check(g.gfx_ok and g.gfx_safe == 0, "screen self check")
	# تغيّر حجم النافذة مثل ما يصير بأندرويد
	root.size = Vector2i(1400, 840)
	await sec(0.8)
	check(await menu_drawn(), "menu after resize")
	root.size = Vector2i(1400, 920)
	await sec(0.8)
	check(await menu_drawn(), "menu after resize back")
	# زر الرجوع بالقائمة يسأل قبل ما يطلع
	await back()
	check(g.dialog != null, "back asks before exit")
	await shot("ask_exit")
	await tap("لا، رجوع")
	check(await menu_drawn(), "menu after no")
	await tap("gear")
	check(g.dialog != null, "settings open")
	await tap("رجوع")
	check(await menu_drawn(), "menu after settings")
	# لاعب جديد: الشخصية أول وبعدين المدينة
	g.account.asked = true
	await tap("ابدء")
	t = 0.0
	while not g.maker.on() and t < 12.0:
		await sec(0.2)
		t += 0.2
	await sec(1.2)
	check(g.maker.on() and Rect2(Vector2.ZERO, g.ui.size).encloses(g.dialog.get_child(0).get_global_rect()), "side panel inside the screen")
	await shot("first_character")
	await tap("أنثى")
	check(g.maker.g == "f", "pick gender")
	await tap("ذكر")
	await tap("التالي")
	await tap("رجوع")
	check(not g.made and not g.maker.on() and await menu_drawn(), "menu after back from the character")
	await tap("ابدء")
	t = 0.0
	while not g.maker.on() and t < 12.0:
		await sec(0.2)
		t += 0.2
	await sec(0.8)
	await tap("التالي")
	await tap("التالي")
	await tap("تمام")
	check(g.made, "character made")
	t = 0.0
	while (g.mode != "play" or g.front.busy()) and t < 25.0:
		await sec(0.3)
		t += 0.3
	await sec(0.6)
	check(g.mode == "play" and g.dialog == null and g.stick.is_visible_in_tree(), "play starts")
	await shot("play")
	await touch(g.b_chat.get_global_rect().get_center())
	await sec(0.6)
	check(g.dialog != null and Rect2(Vector2.ZERO, g.ui.size).encloses(g.dialog.get_child(0).get_global_rect()), "chat bar inside the screen")
	await shot("chat")
	await tap("شلونكم")
	check(g.dialog == null and g.chat_list.size() > 0, "chat sent")
	# دائرة النقاط بالسيارة: المفتاح واللايت والراديو
	g.in_car = true
	await sec(1.6)
	await touch(g.b_dots.get_global_rect().get_center())
	await sec(0.6)
	var rg: Control = ring()
	check(rg != null and rg.items.size() == 5, "five things in the car circle")
	await shot("ring_car")
	await touch(rg.pads[2].get_global_rect().get_center())
	await sec(0.4)
	check(g.eng_off, "key stops the engine")
	await shot("ring_off")
	await fresh_ring()
	await touch(ring().pads[2].get_global_rect().get_center())
	await sec(0.4)
	check(not g.eng_off, "key starts the engine")
	await fresh_ring()
	await touch(ring().pads[4].get_global_rect().get_center())
	await sec(0.6)
	check(ring() != null and ring().mode == "radio" and ring().items.size() == 7, "seven stations")
	await touch(ring().pads[3].get_global_rect().get_center())
	await sec(0.8)
	check(g.radio_on and g.radio_st == 3 and g.sounds.loops["radio"].stream != null, "station 4 plays")
	await shot("ring_radio")
	g.radio_on = false
	g.close_now()
	g.in_car = false
	await sec(1.2)
	await touch(g.b_menu.get_global_rect().get_center())
	await sec(0.6)
	await tap("tile_job")
	check(find_btn(g.ui, "ابدي") != null, "jobs by touch")
	await tap("رجوع")
	for q in [["b_bag", "الجنطة"], ["b_bell", "الإشعارات"], ["b_list", "مهمات"], ["b_book", "دليل"]]:
		await touch(g.get(q[0]).get_global_rect().get_center())
		await sec(0.5)
		check(g.dialog != null, q[1] + " by touch")
		await back()
		check(g.dialog == null, q[1] + " closes")
	var ck: int = g.cam_kind
	await touch(g.b_cam.get_global_rect().get_center())
	check(g.cam_kind == ck + 1, "camera by touch")
	await touch(g.b_cam.get_global_rect().get_center())
	await touch(g.b_cam.get_global_rect().get_center())
	await sec(0.4)
	check(not g.b_menu.visible, "no buttons for photos")
	await touch(g.ui.size / 2.0)
	await sec(0.4)
	check(g.cam_kind == 0 and g.b_menu.visible, "touch brings the buttons back")
	await back()
	check(g.dialog != null, "back opens the menu page")
	await tap("gear")
	await shot("pause")
	# تعديل الأزرار بلمس حقيقي
	await tap("tab_ctl")
	await shot("controls")
	await tap("تعديل كل زر")
	await tap("أزرار السيارة")
	var gas: Rect2 = g.b_gas.get_global_rect()
	await tap("+")
	await tap("+")
	check(g.b_gas.get_global_rect().size.x > gas.size.x * 1.15, "gas pedal grows")
	var bp: Vector2 = g.b_brake.get_global_rect().get_center()
	await touch(bp, Vector2(-120, -60))
	check(g.edit_sel == "brake" and g.b_brake.get_global_rect().get_center().distance_to(bp + Vector2(-120, -60)) < 12.0, "brake moves")
	await shot("edit_car")
	await tap("أزرار المشي")
	await touch(g.b_hand.get_global_rect().get_center())
	await tap("+")
	check(g.edit_sel == "hand" and g.b_hand.scale.x > 1.05, "hand grows")
	await shot("edit_foot")
	await tap("تم")
	check(not g.edit_on and g.dialog != null, "edit closes to settings")
	var keep: Dictionary = g.pad_cfg.duplicate(true)
	g.pad_cfg = {}
	g._load_settings()
	check(g.pad_cfg.has("brake") and absf(g.pad_cfg["gas"]["s"] - keep["gas"]["s"]) < 0.01, "buttons saved")
	g._place_pads()
	await tap("رجوع")
	g.in_car = true
	await sec(0.8)
	await touch(g.b_gas.get_global_rect().get_center(), Vector2.ZERO, 0.8)
	check(g.v > 0.3 or g.car_z != 0.0, "drive with big pedal")
	# الستيرن بلمس حقيقي: نمسكه من فوگ ونلفه يمين
	check(g.b_dir[0].visible and not g.b_wheel.visible, "arrows in the car")
	g.v = 8.0
	var ha: float = g.car_h
	await touch(g.b_dir[1].get_global_rect().get_center(), Vector2.ZERO, 0.6)
	check(wrapf(g.car_h - ha, -PI, PI) < -0.08, "arrow turns right")
	g.v = 0.0
	g.steer_kind = 0
	await sec(0.3)
	check(g.b_wheel.visible and not g.stick.visible, "steering wheel in the car")
	g.v = 8.0
	var h0: float = g.car_h
	await touch(g._wheel_c() + Vector2(0, -90) * g.joy_size, Vector2(88, 70) * g.joy_size, 0.5)
	check(wrapf(g.car_h - h0, -PI, PI) < -0.08, "wheel turns right %.2f" % wrapf(g.car_h - h0, -PI, PI))
	await sec(1.0)
	check(absf(g.wheel_a) < 0.1, "wheel comes back")
	await shot("wheel")
	h0 = g.car_h
	g.v = 8.0
	await touch(g._wheel_c() + Vector2(0, -90) * g.joy_size, Vector2(-88, 70) * g.joy_size, 0.5)
	check(wrapf(g.car_h - h0, -PI, PI) > 0.08, "wheel turns left")
	await shot("big_buttons")
	g.v = 0.0
	g.in_car = false
	await back()
	await tap("العودة")
	check(g.mode == "menu" and await menu_drawn(), "menu from play")
	await tap(g.Store.CITY_N)
	await shot("city")
	await tap("city")
	t = 0.0
	while (g.mode != "play" or g.front.busy()) and t < 25.0:
		await sec(0.3)
		t += 0.3
	check(g.mode == "play" and not g.solo, "world play")
	# قائمة الرقصات بلمس حقيقي
	await sec(1.0)
	await touch(g.b_dots.get_global_rect().get_center())
	await sec(0.5)
	await touch(g.ui.size / 2.0 + Vector2(134, 0))
	await sec(0.8)
	await shot("moves")
	await tap("tile_sad")
	await sec(2.5)
	check(g.me_pose == "d5" and g.dialog == null, "sad sitting by touch")
	await shot("sad")
	await touch(g.b_dots.get_global_rect().get_center())
	await sec(0.5)
	await touch(g.ui.size / 2.0 + Vector2(134, 0))
	await sec(0.8)
	await tap("tile_sad")
	check(g.me_pose == "", "same tile again stands up")
	await touch(g.b_menu.get_global_rect().get_center())
	await sec(0.6)
	await tap("العودة")
	check(g.mode == "menu" and await menu_drawn(), "menu from the city")
	# نخفي القائمة عمداً: الفحص لازم يلاحظ ويجرّب الوضع الآمن
	g.menu_ui.modulate.a = 0.0
	g.gfx_ok = false
	t = 0.0
	while not g.gfx_ok and t < 40.0:
		await sec(0.3)
		t += 0.3
	check(g.gfx_ok and g.gfx_safe == 2, "self check notices a hidden menu")
	g.menu_ui.modulate.a = 1.0
	await sec(1.0)
	await shot("safe_mode")
	check(await menu_drawn(), "menu in safe mode")
	print("TOUCH DONE ", n)
	quit()
