extends Node
# مسجل الأخطاء: يقيس كل فريم، ويكتب شنو سوى اللاعب وشنو صار، ويلگى الغلط وحده

class Ear extends Logger:
	var l: Array = []
	var m := Mutex.new()

	func _log_error(fn: String, file: String, line: int, code: String, why: String, _ed: bool, kind: int, bt: Array) -> void:
		var s: String = "%s %s:%d %s | %s %s" % [["E", "W", "S", "SH"][clampi(kind, 0, 3)], file, line, fn, code, why]
		for b in bt:
			if b != null and b.get_frame_count() > 0:
				s += " <- " + b.format(0, 2).replace("\n", " ")
		m.lock()
		if l.size() < 400:
			l.append([Time.get_ticks_msec(), s.left(420)])
		m.unlock()

const FILE := "user://rec.json"
const LEN := 3600
var game: Node = null
var ear: Ear
var evs: Array = []
var bad: Array = []
var errs: Dictionary = {}
var fps: Array = []
var prev: Dictionary = {}
var was: Dictionary = {}
var ring: Array = []
var ri: int = 0
var sec: Array = []
var sec_t: float = 0.0
var chk_t: float = 0.0
var keep_t: float = 20.0
var wait: Array = []
var stuck_t: float = 0.0
var gas_t: float = 0.0
var skip_t: float = 3.0
var last_p := Vector3.INF
var last_c := Vector3.INF
var seen: Dictionary = {}
var sending: bool = false


# وين راح الوقت بالوگفة: كود، تجهيز الرسم، أو انتظار الشاشة
var tm: Array = [0, 0, 0, 0]


func _ready() -> void:
	process_priority = 100
	get_tree().process_frame.connect(func() -> void: tm[0] = Time.get_ticks_msec())
	RenderingServer.frame_pre_draw.connect(func() -> void: tm[2] = Time.get_ticks_msec())
	RenderingServer.frame_post_draw.connect(func() -> void: tm[3] = Time.get_ticks_msec())
	ear = Ear.new()
	OS.add_logger(ear)
	ring.resize(LEN)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if d is Dictionary and bool(d.get("live", false)):
		prev = d
	ev("start", "نسخة %d" % game.live.n)


func _exit_tree() -> void:
	OS.remove_logger(ear)


func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED:
		ev("app", "paused")
		keep(false)
	elif w == NOTIFICATION_APPLICATION_RESUMED:
		ev("app", "resumed")
		skip_t = 3.0


func now() -> float:
	return snappedf(Time.get_ticks_msec() / 1000.0, 0.01)


func ev(k: String, s: String) -> void:
	evs.append("%.2f %s: %s" % [Time.get_ticks_msec() / 1000.0, k, s])
	if evs.size() > 500:
		evs = evs.slice(100)


# آخر ثواني قبل الغلط، 8 أسطر بالثانية
func tail(s: float) -> Array:
	var o: Array = []
	var t0: float = now()
	var lt: float = -1.0
	for i in LEN:
		var q: Variant = ring[(ri + i) % LEN]
		if q == null or float(q[0]) < t0 - s:
			continue
		if float(q[0]) - lt >= 0.12:
			lt = q[0]
			o.append(q)
	return o


func oops(k: String, s: String, gap: float = 8.0) -> void:
	var t: float = now()
	if t - float(seen.get(k, -99.0)) < gap:
		return
	seen[k] = t
	ev("BAD " + k, s)
	bad.append({"t": t, "k": k, "s": s, "st": state(), "rows": tail(3.0)})
	if bad.size() > 40:
		bad.pop_front()


var was_ms: int = 0
var was_pl: Array = []


func state() -> Dictionary:
	var p: Vector3 = game.here() if game.mode != "menu" else Vector3.ZERO
	return {"mode": game.mode, "me": game.me.mode if game.me != null else "", "act": game.me.act_on if game.me != null else "", "lock": game.me.lock if game.me != null else "", "ui": game.ui.kind, "p": [snappedf(p.x, 0.1), snappedf(p.y, 0.1), snappedf(p.z, 0.1)], "money": game.S["money"], "av": game.S["av"], "room": game.room.num if game.mode == "room" else 0, "spot": game.spot_in}


# ============ كل فريم ============

func _process(dt: float) -> void:
	if not game.ready_ok:
		return
	skip_t -= dt
	var p: Vector3 = game.here() if game.mode != "menu" else Vector3.ZERO
	var c: Vector3 = game.cam.global_position
	var drive: bool = game.mode == "drive" and game.car != null
	var v: float = game.car.v if drive else game.me.vel
	var row: Array = [now(), snappedf(dt * 1000.0, 0.1), game.mode, snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(v, 0.01), snappedf(game.pad.stick.x, 0.01), snappedf(game.pad.stick.y, 0.01), snappedf(game.cy, 0.01), snappedf(c.x, 0.01), snappedf(c.y, 0.01), snappedf(c.z, 0.01), ",".join(PackedStringArray(game.pad.held.keys()))]
	ring[ri] = row
	ri = (ri + 1) % LEN
	sec.append(dt * 1000.0)
	sec_t += dt
	# الوقت الحقيقي بين فريمين (dt مقصوص وما يبين الوگفات الطويلة)، وشگد تجهيز رسم صار بيه
	var ms: int = Time.get_ticks_msec()
	var gap_ms: int = ms - was_ms if was_ms > 0 else 0
	# [كود هالفريم، باقي الفريم الي قبله، تجهيز رسمه، انتظار وفيزياء]
	var cut: Array = [ms - int(tm[0]), int(tm[2]) - was_ms, int(tm[3]) - int(tm[2]), int(tm[0]) - int(tm[3])]
	was_ms = ms
	# شنو أكل الوقت من كود اللعبة، بالملي ثانية
	var eat: Array = []
	if gap_ms > 60:
		for k in game.pf:
			if int(game.pf[k]) > 15000:
				eat.append("%s %d" % [k, int(game.pf[k]) / 1000])
	game.pf.clear()
	var pl: Array = []
	for m in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		pl.append(int(Performance.get_monitor(m)))
	if gap_ms > 60 and skip_t < 0.0 and game.mode != "menu":
		var df: Array = []
		for i in pl.size():
			df.append(pl[i] - int(was_pl[i]) if was_pl.size() == pl.size() else 0)
		oops("hitch" if gap_ms < 400 else "freeze", "%d ms %s %s رسم %s وقت %s ذاكرة %d صور %d ناس %d سيارات %d" % [gap_ms, eat, game.life.hot, df, cut, int(OS.get_static_memory_usage() / 1048576.0), int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0), game.life.folk.size(), game.life.tr.size()], 3.0)
	was_pl = pl
	if sec_t >= 5.0:
		sec.sort()
		var vr: RID = get_viewport().get_viewport_rid()
		fps.append([now(), game.mode, int(p.x), int(p.z), snappedf(sec.size() / sec_t, 0.1), snappedf(sec[int(sec.size() * 0.95)], 0.1), snappedf(sec[-1], 0.1), snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vr), 0.1), snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vr), 0.1), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000), int(get_viewport().scaling_3d_scale * 100.0), game.low_n])
		if fps.size() > 240:
			fps = fps.slice(40)
		sec = []
		sec_t = 0.0
	_watch(dt, p, c, v, drive)
	_changes()
	_errors()
	_taps()
	keep_t -= dt
	if keep_t < 0.0:
		keep_t = 20.0
		keep(true)


var was_mode: String = ""


func _watch(dt: float, p: Vector3, c: Vector3, v: float, drive: bool) -> void:
	if game.mode != was_mode:
		# من يبدل بين السيارة والمشي مكان القياس يتبدل، مو اللاعب ينط
		was_mode = game.mode
		last_p = Vector3.INF
	var still: bool = game.ui.busy() or skip_t > 0.0 or game.mode == "menu"
	if not still and last_p.is_finite():
		var j: float = p.distance_to(last_p)
		var top: float = maxf(1.2, (absf(v) + 6.0) * dt * 3.0)
		if j > top:
			oops("jump", "اللاعب نط %.2f متر بفريم" % j)
		var cj: float = c.distance_to(last_c)
		if cj > maxf(1.5, (absf(v) + 14.0) * dt * 3.0) and j < top and game.idle_look > 0.15:
			oops("camera", "الكاميرا نطت %.2f متر" % cj)
	last_p = p if not still else Vector3.INF
	last_c = c
	# يدفع العصا وما يتحرك
	if not still and game.mode == "walk" and game.me.mode == "walk" and game.pad.stick.length() > 0.5 and not game.swim_on and absf(game.me.vel) < 0.15:
		stuck_t += dt
		if stuck_t > 0.9:
			oops("stuck", "العصا مدفوعة واللاعب واگف. act=%s lock=%s" % [game.me.act_on, game.me.lock])
			stuck_t = 0.0
	else:
		stuck_t = 0.0
	if not still and drive and game.pad.held.has("gas") and absf(v) < 0.4:
		gas_t += dt
		if gas_t > 1.6:
			var q: Dictionary = game.card()
			oops("car_stuck", "بانزين مدفوع والسيارة واگفة. تانكي %.2f حالة %.2f" % [float(q.get("f", -1)), float(q.get("e", -1))])
			gas_t = 0.0
	else:
		gas_t = 0.0
	chk_t -= dt
	if chk_t > 0.0 or still:
		return
	chk_t = 1.0
	if game.mode == "walk" and p.y < -3.6:
		oops("under", "اللاعب جوه الأرض %.1f" % p.y)
	if drive:
		var av: String = str(game.car.get_meta("look_av", ""))
		if av != game.look_key():
			oops("driver", "السايق بشكل %s واللاعب %s" % [av, game.look_key()], 60.0)
	if int(game.S["money"]) < 0:
		oops("money", "الفلوس بالسالب")


# شنو تغير باللعبة
func _changes() -> void:
	var s: Dictionary = {"mode": game.mode, "ui": game.ui.kind, "money": int(game.S["money"]), "av": game.S["av"], "hp": int(float(game.S["hp"]) / 10.0), "spot": game.spot_in, "cars": game.S["cars"].size(), "rooms": game.S["rooms"].size(), "job": game.jobs.busy(), "act": game.me.act_on, "swim": game.swim_on}
	for k in s:
		if was.has(k) and was[k] != s[k]:
			ev(k, "%s -> %s" % [was[k], s[k]])
			if k == "mode":
				skip_t = maxf(skip_t, 0.6)
	was = s


func _errors() -> void:
	if ear.l.is_empty():
		return
	ear.m.lock()
	var l: Array = ear.l
	ear.l = []
	ear.m.unlock()
	for q in l:
		if errs.has(q[1]):
			errs[q[1]][1] += 1
		elif errs.size() < 60:
			errs[q[1]] = [snappedf(q[0] / 1000.0, 0.01), 1, state()]
			ev("ERR", str(q[1]).left(120))


# ============ اللمسات ============

func _input(e: InputEvent) -> void:
	if not (e is InputEventScreenTouch) or not e.pressed or not game.ready_ok:
		return
	var p: Vector2 = game.pad.get_global_transform_with_canvas().affine_inverse() * e.position
	if game.ui.win != null:
		var b: Control = _find(game.ui.win, p)
		var t: String = _text(b) if b != null else ""
		ev("touch", "%s [%s] %d,%d" % [t if b != null else "فراغ", game.ui.kind, int(p.x), int(p.y)])
		if b is Button and not b.disabled:
			wait.append([now() + 1.2, t, _sig(), p])
	elif not game.ui.busy():
		for k in game.pad.spots():
			var s: Array = game.pad.spots()[k]
			if p.distance_to(s[0]) < s[1] * 1.18:
				ev("button", k)
				return


func _sig() -> String:
	# نص الصفحة كله داخل بالبصمة: بعض الصفحات تتغير بمكانها وما تنفتح من جديد
	var tx: String = ""
	if game.ui.win != null:
		for q in game.ui.win.find_children("*", "Label", true, false):
			tx += q.text
	return "%s %s %s %s %d %d" % [game.mode, game.ui.kind, game.S["money"], game.ui.win.get_instance_id() if game.ui.win != null else 0, game.ui.tips.get_child_count(), (tx + str(game.ui.pg.pick) + str(game.ui.pg.wr)).hash()]


# زر انضغط وما صار شي
func _taps() -> void:
	while not wait.is_empty() and float(wait[0][0]) < now():
		var w: Array = wait.pop_front()
		if w[2] == _sig() and game.ui.kind != "" and not game.ui.busy_dark():
			oops("dead_button", "زر «%s» انضغط وما تغير شي بقائمة %s" % [w[1], game.ui.kind], 2.0)


func _find(n: Node, p: Vector2) -> Control:
	for i in range(n.get_child_count() - 1, -1, -1):
		var q: Node = n.get_child(i)
		if q is Control and not q.visible:
			continue
		var r: Control = _find(q, p)
		if r != null:
			return r
	if (n is Button or n is Slider) and (n as Control).get_global_rect().has_point(p):
		return n
	return null


func _text(n: Node) -> String:
	var o: PackedStringArray = []
	for q in n.find_children("*", "Label", true, false):
		o.append(q.text)
	return (" ".join(o)).replace("\n", " ") if not o.is_empty() else str(n.name)


# ============ الحفظ والإرسال ============

func pack(live: bool) -> Dictionary:
	var e: Array = []
	for k in errs:
		e.append([k, errs[k][0], errs[k][1], errs[k][2]])
	return {"live": live, "v": game.live.n, "len": now(), "ev": evs.slice(-300), "bad": bad, "err": e, "fps": fps}


func keep(live: bool) -> void:
	if game.dry:
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(pack(live)))


func send() -> void:
	if sending:
		return
	sending = true
	ev("report", "press")
	var d: Dictionary = pack(true)
	d["state"] = state()
	d["now"] = tail(10.0)
	d["save"] = game.S
	d["dev"] = [OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, int(OS.get_static_memory_usage() / 1048576.0)]
	if not prev.is_empty():
		d["crash"] = prev
	var r: Array = await game.acc._req("/rest/v1/rpc/city_report", {"code": str(game.live.cfg.get("code", "")), "dev": OS.get_model_name(), "d": d})
	sending = false
	if r[0] == 200 and int(r[1]) > 0:
		prev = {}
		bad = []
		errs = {}
		game.ui.toast("انرسل التقرير رقم %d" % int(r[1]))
	else:
		game.ui.toast("التقرير ما انرسل، وباقي محفوظ. جرّب بعدين (%d)" % int(r[0]), true)
		ev("report", "fail %s" % str(r))
