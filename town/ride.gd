extends Node
# السيارة: قفل وإشارات ورباعي ومحرك ومقاعد وسطحة، والصعود راكب بسيارة لاعب ثاني

const Cars = preload("res://cars.gd")
const FAR := 10.0
var game: Node = null
# راكب ويه منو، وبأي مقعد
var pas_i: String = ""
var pas_s: int = -1
var pas_v := Vector3.ZERO
var was := Vector3.ZERO
var yaw0: float = 0.0
var turned: float = 0.0
var tick: bool = false
# السيارة الي يمي مال لاعب ثاني
var near_o: String = ""


# سيارتي الموجودة بالشارع
func own() -> Node3D:
	if game.car != null and game.car.has_meta("card"):
		return game.car
	for c in game.fleet:
		if is_instance_valid(c) and c.has_meta("card"):
			return c
	return null


func shut(c: Node3D) -> bool:
	return c != null and c.has_meta("card") and bool(c.get_meta("card").get("lk", false))


# سيارتي قريبة لدرجة الريموت يوصل
func reach() -> bool:
	var c: Node3D = own()
	return c != null and (game.mode == "drive" or game.gap_to(c.global_transform, c.kind, game.here()) < FAR)


func lock() -> void:
	var c: Node3D = own()
	if c == null:
		game.ui.toast("ما عندك سيارة بالشارع. استدعيها من «سياراتي»", true)
		return
	if not reach():
		game.ui.toast("قرّب من سيارتك لحد 10 أمتار", true)
		return
	var q: Dictionary = c.get_meta("card")
	q["lk"] = not bool(q.get("lk", false))
	c.wave = 0.92
	c.blink_t = 0.0
	c.wake()
	game.snd.beep(bool(q["lk"]))
	game.ui.toast("انقفلت السيارة" if q["lk"] else "انفتحت السيارة")
	game.pad.queue_redraw()


func signal_to(d: int) -> void:
	var c: Node3D = game.car
	if c == null or game.mode != "drive":
		return
	c.haz = false
	c.sig = 0 if c.sig == d else d
	c.blink_t = 0.0
	turned = 0.0
	yaw0 = _head(c)


func hazards() -> void:
	var c: Node3D = game.car
	if c == null or game.mode != "drive":
		return
	c.haz = not c.haz
	c.sig = 0
	c.blink_t = 0.0


func engine(on: bool) -> void:
	var c: Node3D = game.car
	if c == null or game.mode != "drive" or c.dead != on:
		return
	c.dead = not on
	game.snd.hit("start1" if on else "stop")
	game.pad.queue_redraw()


static func _head(c: Node3D) -> float:
	var f: Vector3 = c.global_basis.z
	return atan2(f.x, f.z)


func step(dt: float) -> void:
	var c: Node3D = game.car
	if game.mode == "drive" and c != null:
		# الإشارة تنطفي وحدها: لف بنفس الجهة وعدّل الستيرن
		if c.sig != 0:
			var h: float = _head(c)
			turned += angle_difference(yaw0, h)
			yaw0 = h
			if turned * float(c.sig) < -0.62 and absf(c.steer) < 0.06:
				c.sig = 0
		if c.blink != tick:
			tick = c.blink
			if c.sig != 0 or c.haz:
				game.snd.hit("switch", 1.25 if tick else 1.0, 0.35)
	if game.mode == "pass":
		_ride(dt)


# ============ المقاعد ============

# مجسم سيارة اللاعب: سيارتي أو سيارة واحد ثاني
func model_of(i: String) -> Node3D:
	if i == game.net.id:
		var c: Node3D = own()
		return c.model if c != null else null
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty() or o["car"] == null or not is_instance_valid(o["car"]) or not o["car"].visible:
		return null
	return o["car"].get_meta("mo")


func seat_node(i: String, s: int) -> Node3D:
	var m: Node3D = model_of(i)
	if m == null:
		return null
	var l: Array = m.get_meta("seats", [])
	return l[s] if s >= 0 and s < l.size() else null


# المقاعد المشغولة بهالسيارة. ناقص واحد = مكان السايق
func taken(i: String) -> Dictionary:
	var o: Dictionary = {}
	for k in game.net.others:
		var z: Dictionary = game.net.others[k]
		if int(z["m"]) == 5 and str(z.get("ro", "")) == i:
			o[int(z.get("rs", -1))] = str(z["n"])
	if i == game.net.id:
		if game.mode == "drive" and game.car != null:
			o[game.car.at_seat] = game.net.me_name()
	else:
		var z: Dictionary = game.net.others.get(i, {})
		if not z.is_empty() and int(z["m"]) == 1:
			o[int(z.get("st", -1))] = str(z["n"])
	if game.mode == "pass" and pas_i == i:
		o[pas_s] = game.net.me_name()
	return o


# أقرب سيارة لاعب ثاني يمي
func near_ride(p: Vector3) -> String:
	var b: String = ""
	var bd: float = 1.7
	for i in game.net.others:
		var o: Dictionary = game.net.others[i]
		if o["no"] or o["c"].is_empty() or model_of(i) == null or model_of(i).get_meta("seats", []).is_empty():
			continue
		var d: float = game.gap_to(o["car"].global_transform, o["c"]["k"], p)
		if d < bd and absf(float(o.get("v", 0.0))) < 1.2:
			bd = d
			b = i
	return b


func hop_in(i: String) -> void:
	var o: Dictionary = game.net.others.get(i, {})
	if o.is_empty() or game.mode != "walk" or game.me.mode != "walk":
		return
	if int(o.get("l", 0)) & 128:
		game.ui.toast("السيارة مقفولة. صاحبها لازم يفتحها", true)
		return
	var l: Array = model_of(i).get_meta("seats", [])
	var t: Dictionary = taken(i)
	var best: int = -1
	var bd: float = 99.0
	for s in l.size():
		var d: float = l[s].global_position.distance_to(game.me.global_position)
		if not t.has(s) and d < bd:
			bd = d
			best = s
	if best < 0:
		game.ui.toast("ماكو مكان فارغ", true)
		return
	pas_i = i
	pas_s = best
	if game.me.act_on != "":
		game.me.act_stop()
	game.me.reset()
	game.me.vel = 0.0
	game.mode = "pass"
	game.pad.clear()
	game.pad.riding = true
	game.snd.hit("door_open")
	was = l[best].global_position
	pas_v = Vector3.ZERO
	game.idle_look = 0.0


func _ride(dt: float) -> void:
	var q: Node3D = seat_node(pas_i, pas_s)
	var me: Node3D = game.me
	if q == null:
		hop_out(true)
		return
	me.visible = true
	me.seat_in(q)
	me.vel = 0.0
	var m: Node3D = model_of(pas_i)
	me.yaw = _head(m)
	if dt > 0.0:
		pas_v = pas_v.lerp((q.global_position - was) / dt, 1.0 - exp(-dt * 8.0))
	was = q.global_position
	# نفس المقعد لاثنين: الي رقمه أصغر يبقى
	for k in game.net.others:
		var z: Dictionary = game.net.others[k]
		if int(z["m"]) == 5 and str(z.get("ro", "")) == pas_i and int(z.get("rs", -1)) == pas_s and k < game.net.id:
			var t: Dictionary = taken(pas_i)
			for s in m.get_meta("seats", []).size():
				if not t.has(s):
					pas_s = s
					return
			hop_out(true)
			return


func hop_out(force: bool = false) -> void:
	var o: Dictionary = game.net.others.get(pas_i, {})
	if not force and not o.is_empty() and absf(float(o.get("v", 0.0))) > 2.5:
		game.ui.toast("انتظر لحد ما توگف السيارة")
		return
	var me: Node3D = game.me
	var q: Node3D = seat_node(pas_i, pas_s)
	var p: Vector3 = me.global_position
	if q != null:
		p = model_of(pas_i).global_transform * Vector3(q.stand.x * 1.12, 0.3, q.stand.y)
	pas_i = ""
	pas_s = -1
	me.off_board()
	me.foot_sh.visible = true
	me.reset()
	me.global_position = Vector3(p.x, game._gy(p), p.z)
	me.rotation = Vector3(0, me.yaw, 0)
	game.mode = "walk"
	game.pad.riding = false
	game.pad.clear()
	game.snd.hit("door_close")


# يختار مقعد من المخطط
func pick_seat(s: int) -> void:
	if game.mode == "pass":
		if s < 0:
			game.ui.toast("مكان السايق لصاحب السيارة بس", true)
		elif not taken(pas_i).has(s):
			pas_s = s
	elif game.mode == "drive" and game.car != null:
		if s >= 0 and absf(game.car.v) > 1.5:
			game.ui.toast("وگف السيارة أول", true)
			return
		if not taken(game.net.id).has(s):
			set_seat(s)


# ينزل من باب المقعد الي هو گاعد بيه، مو من باب السايق
func seat_out() -> void:
	var c: Node3D = game.car
	var q: Node3D = c.model.get_meta("seats", [])[c.at_seat]
	var p: Vector3 = c.model.global_transform * Vector3(q.stand.x * 1.12, 0.3, q.stand.y)
	var y: float = _head(c)
	c.at_seat = -1
	Cars.sit_driver(c.model, -1)
	c.on = false
	c.sig = 0
	c.dead = false
	var me: Node3D = game.me
	me.off_board()
	me.reset()
	me.visible = true
	me.foot_sh.visible = true
	me.scale = Vector3.ONE
	me.yaw = y
	me.rotation = Vector3(0, y, 0)
	me.global_position = Vector3(p.x, game._gy(p), p.z)
	me.state("walk")
	me.clip = ""
	me.vel = 0.0
	game.mode = "walk"
	game.pad.driving = false
	game.pad.clear()
	game.car = null
	game.snd.hit("door_open")
	game.pad.queue_redraw()


func set_seat(s: int) -> void:
	var c: Node3D = game.car
	c.at_seat = s
	game.pad.held.clear()
	game.pad.steer = 0.0
	game.pad.queue_redraw()
	Cars.sit_driver(c.model, s)
	game.snd.hit("switch", 0.8, 0.6)


# ============ السطحة ============

func tow_price() -> int:
	return 0 if int(game.S["lvl"]) <= 3 else 15


# تاخذ السيارة لأقرب فيتر، وصاحبها وياها
func tow() -> void:
	var c: Node3D = own()
	if c == null:
		game.ui.toast("ما عندك سيارة بالشارع. استدعيها من «سياراتي»", true)
		return
	var s: Dictionary = game.nearest_spot("fix", c.global_position)
	if s.is_empty() or game.tale.busy() or game.jobs.busy() and game.mode != "drive":
		return
	if not game.pay(tow_price()):
		return
	game.ui.close()
	game.ui.dark("السطحة تاخذ سيارتك للفيتر", func() -> void:
		var y: float = float(s["yaw"])
		var f := Vector3(sin(y), 0, cos(y))
		var p := Vector3(s["p"][0], 0.3, s["p"][1])
		game.world.stream(p, true)
		c.linear_velocity = Vector3.ZERO
		c.angular_velocity = Vector3.ZERO
		c.global_transform = Transform3D(Basis(Vector3.UP, y), p)
		c.reset_physics_interpolation()
		c.wake()
		game.spot_skip = -1
		if game.mode != "drive":
			game.put_me(p + f.cross(Vector3.UP) * 3.0, y)
		game.piv = p
		game.ui.toast("وصلت السطحة للفيتر"))
