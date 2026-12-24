extends SceneTree
# فحص التجربة: يسوق ويمشي ويتسلق وحده، ويقيس، ويصور
var st: Node3D
var ok: int = 0
var bad: int = 0


func _initialize() -> void:
	_go.call_deferred()


func say(n: String, c: bool, s: String) -> void:
	print("%s %s %s" % ["PASS" if c else "FAIL", n, s])
	if c: ok += 1
	else: bad += 1


func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("shots/%s.jpg" % n, 0.9)
	RenderingServer.render_loop_enabled = false
	print("SHOT ", n)


# ننتظر بوقت الفيزياء مو الساعة، لأن الرسم هنا بطيء
func wait(s: float) -> void:
	for i in int(s * 120.0):
		await physics_frame


func put(c: Node3D, p: Vector3, h: float, v: float) -> void:
	c.wake()
	c.global_transform = Transform3D(Basis(Vector3.UP, h), p)
	c.linear_velocity = Vector3(sin(h), 0, cos(h)) * v
	c.angular_velocity = Vector3.ZERO
	c.steer = 0.0
	c.reset_physics_interpolation()
	st.piv = c.global_position + Vector3(0, 1.4, 0)
	st.piv_v = c.linear_velocity
	st.cy = h
	st.idle_look = 9.0


func drive(c: Node3D) -> void:
	if st.car != null:
		st.car.on = false
	st.car = c
	c.on = true
	st.mode = "drive"
	st.me.visible = false
	st.pad.driving = true


func touch(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = on
	e.position = p
	Input.parse_input_event(e)


func _go() -> void:
	var t0: int = Time.get_ticks_msec()
	st = load("res://st.tscn").instantiate()
	root.add_child(st)
	st.bot = {"on": true}
	await wait(3.0)
	print("LOAD ms ", Time.get_ticks_msec() - t0)
	# الأزرار: كلها داخل الشاشة، واللمس عليها يشتغل
	var pad: Control = st.pad
	var vs: Vector2 = root.get_visible_rect().size
	say("pad size", pad.size.distance_to(vs) < 2.0, str(pad.size))
	for dr in [false, true]:
		pad.driving = dr
		pad.can_ride = true
		var inside: bool = true
		var sp: Dictionary = pad.spots()
		for k in sp:
			inside = inside and Rect2(Vector2.ZERO, vs).encloses(Rect2(sp[k][0] - Vector2.ONE * sp[k][1], Vector2.ONE * sp[k][1] * 2.0))
		say("buttons inside", inside, str(sp.size()))
		pad.queue_redraw()
		await shot("00_pad_%s" % ("car" if dr else "walk"))
	touch(1, pad.spots()["gas"][0], true)
	touch(2, pad.spots()["left"][0], true)
	await process_frame
	await process_frame
	say("two fingers", pad.held.has("gas") and pad.held.has("left"), str(pad.held))
	touch(1, Vector2.ZERO, false)
	touch(2, Vector2.ZERO, false)
	pad.driving = false
	pad.can_ride = false
	await process_frame
	touch(1, pad.base() + Vector2(0, -90), true)
	await process_frame
	await process_frame
	say("stick", pad.stick.y < -0.8, str(pad.stick))
	touch(1, Vector2.ZERO, false)
	var y0: float = st.me.global_position.y
	touch(1, pad.spots()["jump"][0], true)
	await wait(0.38)
	touch(1, Vector2.ZERO, false)
	say("jump button", st.me.global_position.y > y0 + 0.2, "%.2f" % (st.me.global_position.y - y0))
	await wait(1.2)
	st.traffic = false
	for q in st.npcs:
		q["c"].on = false
		q["c"].global_position = Vector3(44.0, 0.05, -150.0 + 12.0 * st.npcs.find(q))
		q["c"].linear_velocity = Vector3.ZERO
		q["c"].freeze = true
	var quick: bool = OS.get_cmdline_user_args().has("quick")
	await shot("01_start")
	print("DRAW calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var c: Node3D = st.fleet[0]
	var u: float = c.global_transform.basis.y.y
	say("rest", absf(c.global_position.y) < 0.05 and u > 0.999 and c.freeze and c.linear_velocity.length() < 0.05, "y %.3f up %.4f v %.3f" % [c.global_position.y, u, c.linear_velocity.length()])
	# لقطات ثابتة للشارع
	var fc := Camera3D.new()
	root.add_child(fc)
	for q in [["02_street", Vector3(-5, 2.2, -60), Vector3(1, 1.4, 0), 60.0], ["03_walk", Vector3(9.6, 1.7, 30), Vector3(10.2, 1.2, 60), 60.0], ["04_houses", Vector3(3, 2.4, 60), Vector3(26, 2.2, 80), 60.0], ["05_cross", Vector3(-3, 2.0, -24), Vector3(4, 0.8, 0), 58.0], ["06_high", Vector3(-20, 22, -70), Vector3(6, 0, 0), 60.0], ["07_road", Vector3(-3, 1.1, 18), Vector3(-4.4, 0.0, 26), 55.0], ["08_lot", Vector3(5, 1.8, 98), Vector3(16, 1.0, 104), 60.0], ["09_inlot", Vector3(13, 2.0, 92), Vector3(20, 0.8, 104), 62.0], ["09_shop", Vector3(3, 1.8, 46), Vector3(18, 2.4, 53), 62.0], ["09_shop2", Vector3(9.4, 1.7, 47), Vector3(14, 1.9, 53), 62.0], ["09_man", Vector3(9.2, 1.75, 12.6), Vector3(9.8, 1.35, 14.0), 45.0], ["09_man_b", Vector3(10.6, 1.6, 12.2), Vector3(9.8, 1.0, 14.0), 60.0], ["09_tree", Vector3(-3, 1.7, 60), Vector3(-14, 4, 78), 60.0]]:
		fc.fov = q[3]
		fc.look_at_from_position(q[1], q[2])
		fc.make_current()
		await shot(q[0])
	st.cam.make_current()
	# --- المشي والركض
	var me: Node3D = st.me
	st.car = null
	st.mode = "walk"
	me.global_position = Vector3(9.8, 0.15, 26.0)
	me.yaw = 0.0
	st.cy = 0.0
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	st.bot = {"stick": Vector2.ZERO}
	await wait(0.5)
	me.yaw = 2.2
	for k in 12:
		if k == 0:
			me.jump()
		await wait(0.08 if k < 5 else 0.14)
		await shot("13_hop_%02d" % k)
	say("hop lands", not me.fly and me.vel < 0.1 and absf(me.global_position.y - 0.15) < 0.05, "y %.2f v %.2f" % [me.global_position.y, me.vel])
	me.yaw = 0.0
	st.bot = {"stick": Vector2(0, -0.4)}
	await wait(1.6)
	say("walk", me.vel > 1.2 and me.vel < 1.8 and me.clip.begins_with("walk"), "v %.2f %s" % [me.vel, me.clip])
	st.bot = {"stick": Vector2(0, -0.7)}
	await wait(1.2)
	say("jog by stick", me.vel > 3.0 and me.vel < 4.0 and me.clip.begins_with("jog"), "v %.2f %s" % [me.vel, me.clip])
	st.bot = {"stick": Vector2(0, -1)}
	await wait(1.2)
	say("run by stick", me.vel > 5.8 and me.clip.begins_with("run"), "v %.2f %s" % [me.vel, me.clip])
	st.bot = {"stick": Vector2(0, -0.35)}
	await wait(1.4)
	say("back to walk", me.vel < 1.9 and me.clip.begins_with("walk"), "v %.2f %s" % [me.vel, me.clip])
	await shot("10_walk")
	me.global_position = Vector3(9.8, 0.15, 26.0)
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	st.bot = {"stick": Vector2(0, -1), "fast": true}
	await wait(1.6)
	say("run", me.vel > 5.8, "v %.2f clip %s" % [me.vel, me.clip])
	await shot("11_run")
	await wait(0.12)
	await shot("12_run")
	me.jump()
	for k in 6:
		await wait(0.11)
		await shot("14_leap_%02d" % k)
	await wait(0.25)
	say("leap runs on", not me.fly and me.vel > 5.4 and me.clip.begins_with("run"), "v %.2f %s" % [me.vel, me.clip])
	st.bot = {"stick": Vector2(1, 0), "fast": true}
	await wait(0.25)
	await shot("13_turn")
	st.bot = {"stick": Vector2(0, -1), "fast": true}
	await wait(1.0)
	st.bot = {"stick": Vector2.ZERO}
	for k in 4:
		await wait(0.24)
		await shot("13_stop_%d" % k)
	await wait(0.4)
	say("stop", me.vel < 0.05, "v %.2f" % me.vel)
	# --- العثرة: شي واطي گدامه وهو يركض
	var bx := StaticBody3D.new()
	var bs := CollisionShape3D.new()
	var bb := BoxShape3D.new()
	bb.size = Vector3(0.9, 0.36, 0.4)
	bs.shape = bb
	bx.add_child(bs)
	var bm := MeshInstance3D.new()
	var bq := BoxMesh.new()
	bq.size = bb.size
	bm.mesh = bq
	bx.add_child(bm)
	bx.collision_layer = 1
	root.add_child(bx)
	bx.global_position = Vector3(-1.5, 0.18, 34.0)
	me.reset()
	me.global_position = Vector3(-1.5, 0.05, 27.0)
	me.yaw = 0.0
	st.cy = 1.2
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	st.bot = {"stick": Vector2(0, -1).rotated(st.cy)}
	st.idle_look = -30.0
	for k in 90:
		await wait(0.03)
		if me.mode == "fall":
			break
	say("trip", me.mode == "fall", "%s v %.1f at %s" % [me.mode, me.vel, me.global_position])
	st.bot = {"stick": Vector2.ZERO}
	for k in 13:
		await wait(0.24)
		await shot("15_trip_%02d" % k)
	await wait(0.5)
	say("trip up", me.mode == "walk" and me.global_position.y < 0.2 and me.global_position.z > 34.5, "%s %s" % [me.mode, me.global_position])
	bx.queue_free()
	# --- سيارة تضربه من الجنب
	me.global_position = Vector3(-1.5, 0.05, 30.0)
	me.yaw = 1.2
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	put(c, Vector3(-1.2, 0.02, 20.0), 0.0, 30.0 / 3.6)
	for k in 80:
		await wait(0.02)
		if me.mode == "rag":
			break
	say("struck", me.mode == "rag", me.mode)
	c.linear_velocity = Vector3.ZERO
	var deep: float = 0.0
	for k in 26:
		await wait(0.17)
		if me.rag != null:
			deep = maxf(deep, me.rag.bad())
		await shot("16_hit_%02d" % k)
		if me.mode == "walk":
			break
	await wait(0.4)
	say("struck up", me.mode == "walk" and me.rag == null and me.global_position.y < 0.2, "%s %s deep %.2f" % [me.mode, me.global_position, deep])
	# قدم على الرصيف وقدم بالشارع
	me.global_position = Vector3(8.02, 0.1, 60.0)
	me.yaw = 0.0
	me.rotation.y = 0.0
	st.cy = -0.7
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	await wait(0.8)
	await shot("14_kerb_feet")
	# --- التسلق
	var lot := Vector3.ZERO
	for p in st.world.body.get_children():
		if p.shape is BoxShape3D and absf(p.shape.size.y - 2.17) < 0.01 and p.position.x > 0.0:
			lot = p.position
	print("FENCE ", lot)
	me.global_position = Vector3(lot.x - 2.6, 0.15, lot.z - 1.3)
	me.yaw = PI / 2.0
	st.cy = PI / 2.0 - 0.75
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	var lv: Vector3 = Vector3(1, 0, 0).rotated(Vector3.UP, -st.cy)
	st.bot = {"stick": Vector2(-lv.x, -lv.z), "fast": true}
	for k in 60:
		await wait(0.02)
		if lot.x - me.global_position.x < 1.2:
			break
	st.bot = {"stick": Vector2.ZERO, "on": 1}
	var did: bool = me.try_climb()
	say("climb start", did, "h %.2f thin %s" % [me.ch, me.cthin])
	var i: int = 0
	var worst: float = 9.0
	while me.mode == "climb" and i < 40:
		await wait(0.12)
		await shot("20_climb_%02d" % i)
		i += 1
	for k in 5:
		await wait(0.13)
		await shot("21_drop_%d" % k)
	await wait(0.6)
	await shot("21_after")
	say("climb over", me.global_position.x > lot.x + 0.2 and absf(me.global_position.y - 0.15) < 0.05 and me.mode == "walk", str(me.global_position))
	# منصة واطية ثم سطح الغرفة
	var box: Array = []
	for p in st.world.body.get_children():
		if p.shape is BoxShape3D and p.position.x > 0.0 and absf(p.position.z - lot.z) < 12.0 and (absf(p.shape.size.y - 1.15) < 0.01 or absf(p.shape.size.y - 2.7) < 0.01):
			box.append(p)
	for p in box:
		me.global_position = p.position + Vector3(-p.shape.size.x / 2.0 - 0.75, -p.shape.size.y / 2.0, 0)
		me.yaw = PI / 2.0
		me.mode = "walk"
		me.vel = 0.0
		st.cy = PI / 2.0 - 0.8
		st.piv = me.global_position + Vector3(0, 1.46, 0)
		await wait(0.2)
		did = me.try_climb()
		i = 0
		while me.mode == "climb" and i < 40:
			await wait(0.16)
			if false:
				await shot("22_box%d_%02d" % [int(p.shape.size.y), i])
			i += 1
		await wait(0.4)
		say("climb box", did and absf(me.global_position.y - (p.position.y + p.shape.size.y / 2.0)) < 0.2, "h %.2f y %.2f" % [p.shape.size.y, me.global_position.y])
	# --- المصطبة: ما يدخل بيها، ويصعد فوگها
	st.bot = {"stick": Vector2.ZERO}
	me.reset()
	me.global_position = Vector3(-9.4, 0.15, 36.0)
	me.yaw = -PI / 2.0
	st.cy = -PI / 2.0 + 0.8
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	st.idle_look = -60.0
	st.bot = {"stick": Vector2(0, -0.4).rotated(st.cy + PI / 2.0)}
	await wait(1.2)
	st.bot = {"stick": Vector2.ZERO}
	say("bench solid", me.global_position.x > -10.15, str(me.global_position))
	await wait(0.3)
	did = me.try_climb()
	for k in 9:
		await wait(0.13)
		await shot("23_bench_%02d" % k)
	say("bench top", did and absf(me.global_position.y - 0.65) < 0.08 and me.mode == "walk", "%s %s" % [me.global_position, me.mode])
	# سياج الشيش فوگ الحايط: يعبره كله
	var rail := Vector3.ZERO
	for p in st.world.body.get_children():
		if p.shape is BoxShape3D and absf(p.shape.size.y - 0.76) < 0.01 and p.shape.size.z > 2.5:
			rail = p.position
	var sx: float = signf(rail.x)
	print("RAIL ", rail)
	me.reset()
	me.global_position = Vector3(rail.x - sx * 0.8, 0.15, rail.z)
	me.yaw = PI / 2.0 * sx
	st.cy = (PI / 2.0 - 0.8) * sx
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	await wait(0.3)
	did = me.try_climb()
	for k in 12:
		await wait(0.2)
		await shot("24_rail_%02d" % k)
	await wait(0.8)
	say("rail over", did and (me.global_position.x - rail.x) * sx > 0.3 and me.global_position.y < 0.3 and me.mode == "walk", str(me.global_position))
	# --- فوگ السيارة: من گدام للبنيد وبعدين السگف، ومن الجنب للسگف
	put(c, Vector3(5.9, 0.02, 20.0), 0.0, 0.0)
	await wait(0.6)
	me.reset()
	me.global_position = c.global_transform * Vector3(0.1, 0, 3.5)
	me.yaw = PI
	st.cy = PI - 0.9
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	await wait(0.3)
	did = me.try_climb()
	for k in 9:
		await wait(0.14)
		await shot("25_hood_%02d" % k)
	say("hood", did and me.global_position.y > 0.75, "%s ch %.2f" % [me.global_position, me.ch])
	st.bot = {"stick": Vector2(0, -0.4).rotated(st.cy - PI)}
	await wait(0.8)
	st.bot = {"stick": Vector2.ZERO}
	await wait(0.2)
	did = me.try_climb()
	for k in 8:
		await wait(0.17)
		await shot("25_roof_%02d" % k)
	say("roof", did and me.global_position.y > 1.3, "%s ch %.2f" % [me.global_position, me.ch])
	me.reset()
	me.global_position = c.global_transform * Vector3(1.75, 0, -0.3)
	me.yaw = -PI / 2.0
	st.cy = -PI / 2.0 + 0.8
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	await wait(0.3)
	did = me.try_climb()
	for k in 11:
		await wait(0.18)
		await shot("26_side_%02d" % k)
	await wait(0.4)
	say("roof from side", did and me.global_position.y > 1.3, "%s ch %.2f gap %.2f" % [me.global_position, me.ch, me.egap])
	me.reset()
	# --- الصعود للسيارة
	put(c, Vector3(5.9, 0.02, 20.0), 0.0, 0.0)
	me.global_position = c.global_transform * Vector3(2.4, 0, -0.6)
	me.yaw = -PI / 2.0
	st.cy = PI + 0.7
	await wait(0.4)
	st.enter()
	say("enter", st.mode == "enter", st.mode)
	for k in 16:
		await wait(0.28)
		await shot("30_enter_%02d" % k)
		if st.mode == "drive":
			break
	await wait(0.3)
	say("seated", st.mode == "drive", st.mode)
	# من الجهة الثانية: يلف حوالين السيارة
	st.leave()
	await wait(4.0)
	me.global_position = c.global_transform * Vector3(-1.7, 0, 0.4)
	st.enter()
	say("far door", st.far_side, st._door_n(true))
	var tin: float = 0.0
	var fk: int = 0
	var through: bool = false
	var hmax: float = -9.0
	var hend: float = 0.0
	var pk: float = -9.0
	fc.fov = 50.0
	fc.look_at_from_position(c.global_transform * Vector3(-3.0, 1.75, 1.9), c.global_transform * Vector3(0, 0.95, 0.0))
	fc.make_current()
	while st.mode != "drive" and tin < 9.0:
		if fmod(tin, 0.25) < 0.05:
			await shot("31_far_%02d" % fk)
			fk += 1
		await wait(0.05)
		tin += 0.05
		if st.shift_t >= 0.0:
			hend = me.head_y() - c.global_position.y
			hmax = maxf(hmax, hend)
		if st.shift_t >= 0.0 or (me.ride_on != "" and me.ride_in() > 0.99):
			pk = maxf(pk, me.poke(st._wall(true, 1.0)))
		var lp: Vector3 = c.global_transform.affine_inverse() * me.global_position
		if st.mode == "enter" and me.ride_on == "" and absf(lp.x) < 0.95 and absf(lp.z) < 2.4:
			through = true
	st.cam.make_current()
	say("enter far side", st.mode == "drive" and not through, "%.1f s" % tin)
	say("inside car", hmax < hend + 0.08 and hmax > 0.0 and pk < 0.05, "head %.2f end %.2f hand %.2f" % [hmax, hend, pk])
	# --- السياقة
	st.bot = {"gas": 1.0}
	var tm: float = 0.0
	while c.v < 27.8 and tm < 20.0:
		await wait(0.1)
		tm += 0.1
		if absf(tm - 0.5) < 0.01:
			await shot("31_launch")
	say("0-100", tm > 4.0 and tm < 11.0, "%.1f s" % tm)
	put(c, Vector3(2.0, 0.02, -40.0), 0.0, 81.0 / 3.6)
	st.bot = {"gas": 0.3}
	await wait(0.6)
	var v0: float = c.v
	st.bot = {"brake": 1.0}
	tm = 0.0
	var z0: float = c.global_position.z
	var nose: float = 0.0
	while c.v > 1.4 and tm < 6.0:
		await wait(0.05)
		tm += 0.05
		nose = maxf(nose, -c.global_transform.basis.z.y)
		if absf(tm - 1.0) < 0.01:
			await shot("32_brake")
	say("brake", tm > 1.4 and tm < 2.7, "%.0f km/h -> 5 in %.2f s, %.1f m, nose %.1f deg, yaw %.1f" % [v0 * 3.6, tm, c.global_position.z - z0, rad_to_deg(nose), rad_to_deg(c.rotation.y)])
	st.bot = {"gas": 0.0, "brake": 0.0, "steer": 0.0, "on": 1}
	await wait(0.7)
	st.cy = 2.6
	await wait(0.5)
	st.cy = 2.6
	await wait(0.02)
	await shot("33_stopped")
	fc.fov = 60
	fc.look_at_from_position(c.global_position + Vector3(-4, 2.4, -20), c.global_position + Vector3(0, 0, -6))
	fc.make_current()
	await shot("33_marks")
	st.cam.make_current()
	# بدون بانزين ولا بريك: تنزلق مو توگف
	put(c, Vector3(2.0, 0.02, -100.0), 0.0, 60.0 / 3.6)
	st.bot = {"on": 1}
	await wait(2.0)
	say("coast", c.v * 3.6 > 53.0, "60 -> %.0f after 2 s" % (c.v * 3.6))
	# لفة على 60
	put(c, Vector3(-2.0, 0.02, -110.0), 0.0, 60.0 / 3.6)
	st.bot = {"gas": 0.35, "steer": 1.0}
	var lean: float = 0.0
	for k in 16:
		await wait(0.05)
		lean = maxf(lean, absf(rad_to_deg(asin(c.global_transform.basis.x.y))))
	await shot("34_corner")
	say("corner lean", lean > 1.5 and lean < 9.0 and c.global_transform.basis.y.y > 0.9, "%.1f deg, yaw %.0f" % [lean, rad_to_deg(c.rotation.y)])
	# استدارة هاندبريك
	put(c, Vector3(0.0, 0.02, 40.0), 0.0, 55.0 / 3.6)
	st.bot = {"hand": true, "steer": -1.0}
	await wait(0.9)
	await shot("35_drift")
	print("INFO drift yaw %.0f side %.1f" % [rad_to_deg(c.rotation.y), c.side_v])
	# حافة الرصيف: بطيء وسريع
	for q in [[22.0, "36_kerb"], [55.0, "37_kerb_fast"]]:
		put(c, Vector3(5.6, 0.02, 126.0), 0.30, q[0] / 3.6)
		st.bot = {"gas": 0.25}
		var mx: float = 0.0
		var my: float = 0.0
		var lost: float = 0.0
		var done: bool = false
		for k in 60:
			await wait(0.025)
			var a: float = absf(rad_to_deg(asin(c.global_transform.basis.x.y)))
			my = maxf(my, c.global_position.y)
			if a > mx:
				mx = a
			if a > 2.4 and not done:
				done = true
				await shot(q[1])
		say(q[1], mx > 2.0 and mx < 14.0 and c.v > q[0] / 3.6 * 0.6 and c.global_transform.basis.y.y > 0.95, "tilt %.1f deg, top %.2f, v %.0f" % [mx, my, c.v * 3.6])
	# عمود
	var pl: Dictionary = {}
	for p in st.world.poles:
		if p["kg"] == 120.0 and p["at"].origin.z > 30.0 and pl.is_empty():
			pl = p
	var po: Vector3 = pl["at"].origin
	put(c, Vector3(po.x + 0.5, 0.17, po.z - 14.0), 0.0, 76.0 / 3.6)
	st.bot = {"gas": 0.2}
	for k in 60:
		await wait(0.02)
		if pl["free"] > 0.0:
			break
	await wait(0.10)
	await shot("38_pole_a")
	say("pole", pl["free"] > 0.0 and c.v * 3.6 > 55.0, "v after %.0f" % (c.v * 3.6))
	await wait(0.35)
	await shot("38_pole_b")
	await wait(0.8)
	await shot("38_pole_c")
	# حايط بيت: ما يعبر
	put(c, Vector3(12.5, 0.17, 0.0), PI / 2.0, 0.0)
	# منحدر
	put(c, Vector3(-3.9, 0.02, 78.0), 0.0, 62.0 / 3.6)
	st.bot = {"gas": 0.6}
	var top_y: float = 0.0
	var air_n: int = 0
	for k in 60:
		await wait(0.03)
		top_y = maxf(top_y, c.global_position.y)
		var n: int = 0
		for w in c.wh:
			n += 1 if w["on"] else 0
		if n == 0:
			air_n += 1
			if air_n == 6:
				await shot("39_jump")
	await wait(1.0)
	say("jump", top_y > 0.5 and air_n > 3 and c.global_transform.basis.y.y > 0.95, "top %.2f air %.2f s up %.2f" % [top_y, air_n * 0.03, c.global_transform.basis.y.y])
	# السبورت والبيكب يوگفون عدل
	for f in st.fleet:
		say("up " + f.kind, f.global_transform.basis.y.y > 0.97, "y %.2f" % f.global_position.y)
	for k in 80:
		st.bot = {"brake": 1.0 if c.v > 1.0 else 0.0, "gas": 0.6 if c.v < -1.0 else 0.0}
		await wait(0.05)
		if absf(c.v) < 1.2:
			break
	print("INFO stop v %.2f mode %s" % [c.v, st.mode])
	st.bot = {"on": 1}
	await wait(0.4)
	st.leave()
	for k in 14:
		await wait(0.28)
		await shot("39_exit_%02d" % k)
		if st.mode == "walk":
			break
	await wait(0.4)
	say("out side", me.global_position.y < 0.3 and absf((c.global_transform.affine_inverse() * me.global_position).x) > 1.5, str(c.global_transform.affine_inverse() * me.global_position))
	say("leave", st.mode == "walk", st.mode)
	await shot("40_out")
	# الأعمدة ترجع
	# --- سيارتين تمشي وحدها
	st.traffic = true
	st.bot = {"stick": Vector2.ZERO}
	var slow: Dictionary = st.npcs[0]
	var fast: Dictionary = st.npcs[1]
	put(c, Vector3(6.0, 0.02, -100.0), 0.0, 0.0)
	put(slow["c"], Vector3(-3.3, 0.05, 30.0), 0.0, 4.0)
	put(fast["c"], Vector3(3.3, 0.05, -26.0), PI, 6.0)
	slow["dir"] = 1.0
	fast["dir"] = -1.0
	me.reset()
	me.global_position = Vector3(-3.6, 0.0, 46.0)
	me.yaw = PI
	st.cy = 0.6
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	var fell: bool = false
	var near: float = 99.0
	for k in 60:
		await wait(0.15)
		fell = fell or me.mode != "walk"
		near = minf(near, me.global_position.distance_to(slow["c"].global_position))
		if near < 4.5 and k % 3 == 0:
			await shot("40_slow_%02d" % k)
	say("slow car no fall", not fell and near < 3.2, "near %.2f fell %s v %.1f" % [near, fell, slow["c"].v])
	me.reset()
	me.global_position = Vector3(3.5, 0.0, fast["c"].global_position.z + 30.0 * fast["dir"])
	if absf(me.global_position.z) > 112.0 or me.global_position.z > -24.0:
		me.global_position.z = -66.0
	st.piv = me.global_position + Vector3(0, 1.46, 0)
	fell = false
	for k in 160:
		me.global_position.x = -3.3 * float(fast["dir"]) if not fell else me.global_position.x
		await wait(0.1)
		if me.mode == "rag" and not fell:
			fell = true
			print("HIT v ", fast["c"].v)
			for j in 5:
				await wait(0.2)
				await shot("41_fast_%d" % j)
			break
	say("fast car fall", fell, "%s z %.0f v %.1f" % [me.mode, fast["c"].global_position.z, fast["c"].v])
	await wait(5.0)
	say("fast up", me.mode == "walk", me.mode)
	me.reset()
	me.global_position = Vector3(12.0, 0.15, 0.0)
	var off: float = 0.0
	var turns: Array = [0, 0]
	var ld: Array = [slow["dir"], fast["dir"]]
	for k in 300:
		await wait(0.15)
		for j in 2:
			var q: Dictionary = st.npcs[j]
			off = maxf(off, absf(q["c"].global_position.x))
			if q["dir"] != ld[j]:
				ld[j] = q["dir"]
				turns[j] += 1
		if k == 150:
			await shot("42_cars")
	say("cars loop", turns[0] > 0 and turns[1] > 1 and off < 7.4, "turns %s off %.1f v %.1f %.1f" % [turns, off, slow["c"].v, fast["c"].v])
	print("PHYS ms %.2f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))
	print("STREET DONE ok %d bad %d" % [ok, bad])
	quit()
