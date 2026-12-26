extends Node3D
# اللعب سوا بالإنترنت: كل لاعب يرسل مكانه وشكله وسيارته، والباقين يشوفونه يتحرك بنعومة. ومعها دردشة.
# الي يجي من الشبكة ما نثق بيه: كل قيمة تنفحص وتتحدد قبل ما تنستعمل

const Man = preload("res://man.gd")
const Cars = preload("res://cars.gd")
const Data = preload("res://goods.gd")
const Account = preload("res://account.gd")
const MAX := 14
const LATE := 0.28
const Crash = preload("res://crash.gd")
const Lan = preload("res://lan.gd")
var lan: RefCounted = Lan.new()
var game: Node = null
var ws: WebSocketPeer = null
var room_n: String = "city1"
var id: String = ""
var on: bool = false
var joined: bool = false
var others: Dictionary = {}
var log_l: Array = []
var fresh_n: int = 0
var ref: int = 0
var beat: float = 0.0
var send_t: float = 0.0
var full_t: float = 0.0
var wait_t: float = 1.0
var tries: int = 0
var said_t: float = -9.0
var sent: int = 0
var got: int = 0
var last_l: String = ""
var last_p: Array = []
var still: float = 0.0
var clock: float = 0.0
var eye_t: float = -9.0
var last_ms: int = 0
var eye_n: int = 0
# دعوة وصلتني: {i, a, till}
var inv: Dictionary = {}


func _ready() -> void:
	id = Crypto.new().generate_random_bytes(5).hex_encode()
	lan.id = id
	lan.ver = game.live.n
	lan.hear = func(ev: String, d: Dictionary) -> void:
		if ev != "up":
			_hear(ev, d)
	lan.note = func(k: String, v: int) -> void:
		if k == "ver":
			game.ui.toast("جهاز قريب نسخته غير نسختك. حدّثوا اللعبة حتى تلعبون سوا", true)
		elif not joined:
			game.ui.toast("لگينا جهاز قريب. تگدرون تلعبون سوا")


# نگدر نرسل لأحد: بالنت أو بالهوتسبوت
func linked() -> bool:
	return joined or not lan.peers.is_empty()


# سطر الحالة بالدردشة والإعدادات
func status() -> String:
	if not bool(game.S["set"].get("net", true)):
		return "اللعب ويه الناس مطفي. شغله من الإعدادات، إضافات"
	if not others.is_empty():
		var k: int = lan.count()
		return "أنت و%d لاعب بالمدينة" % others.size() + (" (%d قريب منك)" % k if k > 0 else "")
	if joined:
		return "متصل بالنت. ماكو أحد غيرك هسه"
	return "ماكو نت. ندور على أجهزة قريبة بنفس الهوتسبوت" if lan.near() else "ماكو نت ولا هوتسبوت. تلعب لوحدك"


func want() -> bool:
	return bool(game.S["set"].get("net", true)) and (game.mode != "menu" or game.ui.gate.view == "lobby" and game.ui.gate.root != null) and game.ready_ok and (not game.dry or on)


func me_name() -> String:
	var n: String = str(game.S["name"])
	return n if n != "" else "لاعب " + id.substr(0, 3)


# ============ الوصلة ============

func _open() -> void:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 262144
	var u: String = "%s/realtime/v1/websocket?apikey=%s&vsn=1.0.0" % [Account.URL.replace("https://", "wss://"), Account.KEY]
	if ws.connect_to_url(u) != OK:
		_drop()


func _drop() -> void:
	if ws != null and game.rec != null:
		game.rec.ev("net", "انقطع %d %s" % [ws.get_close_code(), ws.get_close_reason()])
	if ws != null:
		ws.close()
	ws = null
	joined = false
	tries += 1
	wait_t = minf(60.0, 2.0 * pow(1.7, tries))
	for k in others.keys():
		if not lan.fresh(k):
			_gone(k)


func _tx(topic: String, ev: String, d: Dictionary) -> void:
	ref += 1
	ws.send_text(JSON.stringify({"topic": topic, "event": ev, "payload": d, "ref": str(ref)}))


func cast(ev: String, d: Dictionary) -> void:
	if not lan.peers.is_empty():
		lan.cast(ev, d)
	if joined:
		d["i"] = id
		_tx("realtime:" + room_n, "broadcast", {"type": "broadcast", "event": ev, "payload": d})
		sent += 1


func step(_d: float) -> void:
	# وقت حقيقي مو وقت اللعبة: حتى النبضات ما تتأخر من الجهاز يتقطع
	var now: int = Time.get_ticks_msec()
	var dt: float = clampf(float(now - last_ms) / 1000.0, 0.0, 1.0) if last_ms > 0 else 0.0
	last_ms = now
	clock += dt
	if not want():
		if ws != null:
			cast("x", {})
			_drop()
			tries = 0
			wait_t = 0.5
		elif not lan.peers.is_empty():
			cast("x", {})
		if lan.udp != null:
			lan.stop()
			for k in others.keys():
				_gone(k)
		return
	lan.step(dt)
	_wire(dt)
	if game.mode == "menu":
		for i in others.keys():
			if clock - float(others[i]["seen"]) > 9.0:
				_gone(i)
		return
	if linked():
		_send(dt)
	_move(dt)


# وصلة الإنترنت
func _wire(dt: float) -> void:
	if ws == null:
		wait_t -= dt
		if wait_t <= 0.0:
			_open()
		return
	ws.poll()
	var st: int = ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		_drop()
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	if ref == 0 or not joined and beat <= 0.0:
		_tx("realtime:" + room_n, "phx_join", {"config": {"broadcast": {"ack": false, "self": false}, "presence": {"key": ""}, "private": false}})
		beat = 20.0
	while ws != null and ws.get_available_packet_count() > 0:
		_rx(ws.get_packet().get_string_from_utf8())
	if ws == null:
		return
	beat -= dt
	if joined and beat <= 0.0:
		beat = 25.0
		_tx("phoenix", "heartbeat", {})


func _rx(t: String) -> void:
	if t.length() > 6000:
		return
	var d: Variant = JSON.parse_string(t)
	if not (d is Dictionary) or not (d.get("payload") is Dictionary):
		return
	var p: Dictionary = d["payload"]
	match str(d.get("event", "")):
		"phx_reply":
			if str(d.get("topic", "")) != "phoenix" and not joined:
				if str(p.get("status", "")) == "ok":
					joined = true
					tries = 0
					full_t = 0.0
					beat = 25.0
					if game.rec != null:
						game.rec.ev("net", "دخل " + room_n)
				else:
					if game.rec != null:
						game.rec.ev("net", "رفض: " + str(p).substr(0, 160))
					_drop()
		"phx_error", "phx_close":
			_drop()
		"broadcast":
			# الي قريب مني يوصلني مباشرة وأسرع، فنسخة النت مالته ما نحتاجها
			if p.get("payload") is Dictionary and not lan.fresh(str(p["payload"].get("i", ""))):
				got += 1
				_hear(str(p.get("event", "")), p["payload"])


# ============ الإرسال ============

func _state() -> Array:
	var h: Vector3 = game.here()
	var m: int = {"walk": 0, "enter": 0, "faint": 0, "drive": 1, "leave": 1, "boat": 2, "room": 3}.get(game.mode, 0)
	if game.swim_on:
		m = 4
	var v: float = game.me.vel
	var y: float = game.me.yaw
	var q := Quaternion.IDENTITY
	var s: float = 0.0
	if m == 1:
		v = game.car.v
		q = game.car.global_basis.get_rotation_quaternion()
		s = game.car.steer
	return [m, snappedf(h.x, 0.01), snappedf(h.y, 0.01), snappedf(h.z, 0.01), snappedf(y, 0.01), snappedf(v, 0.1), snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001), snappedf(q.w, 0.001), snappedf(s, 0.01), game.me.act_on]


func _send(dt: float) -> void:
	var L: String = game.look_key() + str(game.card().get("c", "")) + str(game.card().get("k", "")) + str(game.card().get("m", "")) + me_name()
	full_t -= dt
	if full_t <= 0.0 or L != last_l:
		last_l = L
		full_t = 14.0
		_who()
	send_t -= dt
	if send_t > 0.0:
		return
	# لوحده: نبضة خفيفة بس. ويه لاعبين: ست مرات بالثانية وهو يتحرك
	var s: Array = _state()
	var same: bool = s == last_p
	still = still + maxf(dt, 0.16) if same else 0.0
	last_p = s
	send_t = 3.0 if others.is_empty() else (0.16 if still < 0.6 else 2.0)
	var pk: Dictionary = {"s": s, "t": snappedf(clock, 0.01)}
	# حالة السيارة بس إذا تدخّن. النسخ القديمة ما تتأثر بيها
	var en: float = game.hood_e if int(s[0]) == 1 and game.mode == "drive" else 1.0
	if en < 0.5:
		pk["e"] = 0.0 if en <= 0.004 else maxf(0.01, snappedf(en, 0.01))
	cast("p", pk)


func _who() -> void:
	var c: Dictionary = game.card()
	var w: Dictionary = game.S["wear"]
	if str(game.S["pid"]) == "":
		game.S["pid"] = Crypto.new().generate_random_bytes(6).hex_encode()
	cast("w", {"pid": game.S["pid"], "u": 1 if game.acc.on() else 0, "n": me_name().substr(0, 18), "l": int(game.S["lvl"]), "w": w, "c": {"k": c["k"], "c": c["c"], "m": c["m"]} if not c.is_empty() else {}})


# أي غرفة أباوع عليها: رقم الفندق والغرفة. صفر = ولا وحدة
func eye(r: int) -> void:
	if r != eye_n:
		eye_n = r
		cast("v", {"r": r})


func eyes(r: int) -> int:
	return others.values().filter(func(o: Dictionary) -> bool: return int(o["eye"]) == r).size()


func say(t: String) -> bool:
	t = clean(t, 90)
	if t == "":
		return false
	if clock - said_t < 1.2:
		return false
	said_t = clock
	cast("m", {"n": me_name().substr(0, 18), "t": t})
	_log(me_name(), t, true)
	return linked()


# ============ الاستلام ============

static func clean(t: String, n: int) -> String:
	var o: String = ""
	for c in t.strip_edges().substr(0, n):
		var u: int = c.unicode_at(0)
		if u >= 32 and not (u >= 0x202A and u <= 0x202E) and not (u >= 0x2066 and u <= 0x2069) and u != 127 and u != 0x200F and u != 0x200E:
			o += c
	return o


static func num(v: Variant, lo: float, hi: float) -> float:
	if not (v is float or v is int):
		return clampf(0.0, lo, hi)
	var f: float = float(v)
	return clampf(f, lo, hi) if is_finite(f) else clampf(0.0, lo, hi)


static func fix_wear(w: Variant) -> Dictionary:
	return Data.fix(w)


static func fix_car(c: Variant) -> Dictionary:
	if not (c is Dictionary) or not str(c.get("k", "")) in Data.CARS:
		return {}
	var hex: String = str(c.get("c", ""))
	var o: Dictionary = {"k": str(c["k"]), "c": hex if hex.length() == 6 and hex.is_valid_hex_number() else "c9ced2", "e": 1.0, "b": 1.0, "p": 1.0, "d": 1.0, "f": 0.0, "m": {}}
	var m: Dictionary = c["m"] if c.get("m") is Dictionary else {}
	for q in Data.MODS:
		o["m"][q[0]] = int(num(m.get(q[0], 0), 0.0, float(q[3].size() - 1)))
	return o


func _hear(ev: String, d: Dictionary) -> void:
	if ev == "up":
		game.live.hint(int(num(d.get("n", 0), 0.0, 1e6)))
		return
	var i: String = str(d.get("i", ""))
	if i == id or i.length() != 10 or not i.is_valid_hex_number():
		return
	if ev == "x":
		_gone(i)
		return
	if not others.has(i):
		if others.size() >= MAX:
			return
		others[i] = {"n": "", "l": 1, "w": {}, "c": {}, "q": [], "off": INF, "seen": clock, "man": null, "car": null, "m": -1, "tag": null, "say": 0.0, "key": "", "spin": 0.0, "at": Vector3.ZERO, "msg": -9.0, "eye": 0, "pid": "", "u": false, "no": false, "ask": clock - 2.0}
		# لاعب جديد: نعرّفه بنفسنا
		full_t = minf(full_t, randf_range(0.1, 0.6))
	var o: Dictionary = others[i]
	o["seen"] = clock
	match ev:
		"w":
			o["n"] = clean(str(d.get("n", "")), 18)
			o["l"] = int(num(d.get("l", 1), 1.0, 999.0))
			o["w"] = fix_wear(d.get("w"))
			o["c"] = fix_car(d.get("c"))
			o["u"] = int(num(d.get("u", 0), 0.0, 1.0)) == 1
			var pid: String = str(d.get("pid", ""))
			if pid.length() == 12 and pid.is_valid_hex_number() and pid != o["pid"]:
				o["pid"] = pid
				if game.ui.pals.has("blocks", pid):
					o["no"] = true
					to(i, "b", {"on": 1})
		"p":
			if o["w"].is_empty() and clock - float(o["ask"]) > 3.0:
				o["ask"] = clock
				cast("q", {})
			var s: Variant = d.get("s")
			if not (s is Array) or s.size() != 12:
				return
			o["e"] = num(d.get("e", 1.0), 0.0, 1.0)
			var t: float = num(d.get("t"), 0.0, 1e7)
			var off: float = clock - t
			# فرق الساعتين: نمشي ويه أسرع وصول
			if absf(off - float(o["off"])) > 3.0 or o["off"] == INF:
				o["off"] = off
				o["q"].clear()
			else:
				o["off"] = minf(float(o["off"]) + 0.004, off)
			var q := Quaternion(num(s[6], -1, 1), num(s[7], -1, 1), num(s[8], -1, 1), num(s[9], -1, 1))
			o["q"].append({"t": t, "m": int(num(s[0], 0, 4)), "p": Vector3(num(s[1], -1500, 1500), num(s[2], -60, 400), num(s[3], -1500, 1500)), "y": num(s[4], -100, 100), "v": num(s[5], -60, 120), "q": q.normalized() if q.length() > 0.5 else Quaternion.IDENTITY, "s": num(s[10], -1, 1), "a": str(s[11])})
			if o["q"].size() > 14:
				o["q"].pop_front()
		"v":
			o["eye"] = int(num(d.get("r", 0), 0.0, 1e6))
			if game.ui.kind == "hotel" and clock - eye_t > 1.0:
				eye_t = clock
				game.ui.pg.hotel()
		"b":
			# حظرني أو شال الحظر: ما نشوف بعض
			if str(d.get("to", "")) == id:
				o["no"] = int(num(d.get("on", 1), 0.0, 1.0)) == 1 or game.ui.pals.has("blocks", o["pid"])
		"f":
			if str(d.get("to", "")) == id and not o["no"]:
				game.ui.pals.hear(i, str(d.get("st", "")))
		"d":
			if str(d.get("to", "")) == id and not o["no"]:
				_asked(i, str(d.get("a", "")), str(d.get("st", "")))
		"t":
			if o["no"] or clock - float(o.get("tt", -9.0)) < 0.7 or not (d.get("p") is Array and d.get("v") is Array) or d["p"].size() != 3 or d["v"].size() != 3:
				return
			o["tt"] = clock
			var tp := Vector3(num(d["p"][0], -1500, 1500), num(d["p"][1], -60, 400), num(d["p"][2], -1500, 1500))
			if tp.distance_to(o["at"]) < 6.0 and tp.distance_to(game.here()) < 90.0:
				if o["man"] != null:
					o["man"].toss()
				game.stones.spawn(tp, Vector3(num(d["v"][0], -30, 30), num(d["v"][1], -30, 30), num(d["v"][2], -30, 30)), false)
		"h":
			# ضربة: بس إذا الضارب قريب مني فعلاً، ومرة بالثانية
			if str(d.get("to", "")) == id and not o["no"] and clock - float(o.get("hit", -9.0)) > 0.75 and d.get("f") is Array and d["f"].size() == 2:
				var fr := Vector3(num(d["f"][0], -1, 1), 0, num(d["f"][1], -1, 1))
				var far: float = o["at"].distance_to(game.here())
				if far < (3.2 if num(d.get("k"), 0, 9) < 4.0 else 45.0):
					o["hit"] = clock
					game.got_hit(num(d.get("k"), 0.0, 6.0), fr.normalized())
		"q":
			# أحد ما يعرف شكلنا بعد
			full_t = minf(full_t, 0.3)
		"m":
			if o["no"] or game.ui.pals.has("mutes", o["pid"]) or clock - float(o["msg"]) < 0.8:
				return
			o["msg"] = clock
			var x: String = clean(str(d.get("t", "")), 90)
			if x != "":
				_log(o["n"] if o["n"] != "" else "لاعب", x, false)
				o["bub"] = x
				o["say"] = 6.0


func _log(n: String, t: String, mine: bool) -> void:
	log_l.append([n, t, mine])
	if log_l.size() > 60:
		log_l.pop_front()
	if not mine:
		fresh_n += 1
	if game.ui.kind == "chat":
		game.ui.chat_fill()
	else:
		game.ui.mini_chat()
	game.ui.gate.talk_fill()
	game.pad.queue_redraw()


func _gone(i: String) -> void:
	if not others.has(i):
		return
	var o: Dictionary = others[i]
	for k in ["man", "car", "tag"]:
		if o[k] != null and is_instance_valid(o[k]):
			o[k].queue_free()
	others.erase(i)


# ============ الظهور ============

func _look(o: Dictionary) -> Dictionary:
	return game.look_of(fix_wear(o["w"]))


func _body(o: Dictionary, m: int) -> void:
	var key: String = "%d%s%s" % [1 if m == 1 else 0, str(o["w"]), str(o["c"]) if m == 1 else ""]
	if key == o["key"]:
		return
	o["key"] = key
	o["ex"] = []
	for k in ["man", "car"]:
		if o[k] != null:
			o[k].queue_free()
			o[k] = null
	if m == 1 and not o["c"].is_empty():
		var n := AnimatableBody3D.new()
		n.sync_to_physics = false
		n.collision_layer = 2
		n.collision_mask = 0
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var d: Dictionary = Cars.DATA[o["c"]["k"]]
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(float(d["w"]) * 1.9, float(d["top"]) * 0.82, float(d["l"]) * 1.95)
		cs.shape = b
		cs.position.y = float(d["top"]) * 0.55
		n.add_child(cs)
		var mo: Node3D = game.cars.make_player(o["c"], _look(o), 1)
		n.add_child(mo)
		n.set_meta("mo", mo)
		add_child(n)
		o["car"] = n
	else:
		var a := Man.new()
		a.lite = true
		a.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(a)
		a.sync = false
		a.setup(_look(o), 1)
		a.ready_up()
		a.fixed_lod = -1
		o["la"] = ""
		o["man"] = a
	if o["tag"] == null:
		var t := Label3D.new()
		t.font = game.pad.font
		t.font_size = 44
		t.outline_size = 12
		t.pixel_size = 0.0036
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.outline_modulate = Color(0, 0, 0, 0.7)
		t.visibility_range_end = 38.0
		t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		t.width = 700.0
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		o["tag"] = t


func _move(dt: float) -> void:
	# كل ما تكثر السيارات الي تدخّن قريب مني يخف دخان كل وحدة، حتى الجهاز ما يثقل
	var smoky: int = 0
	for o in others.values():
		if o["car"] != null and o["car"].visible and float(o.get("e", 1.0)) < 0.5 and o["at"].distance_to(game.here()) < 90.0:
			smoky += 1
	for i in others.keys():
		var o: Dictionary = others[i]
		if clock - float(o["seen"]) > 9.0:
			_gone(i)
			continue
		var l: Array = o["q"]
		if l.is_empty():
			continue
		# نعرضه متأخر شوي حتى دايماً عدنا نقطة قبل ونقطة بعد
		var t: float = clock - float(o["off"]) - LATE
		while l.size() > 2 and float(l[1]["t"]) < t:
			l.pop_front()
		var a: Dictionary = l[0]
		var b: Dictionary = l[1] if l.size() > 1 else a
		var span: float = float(b["t"]) - float(a["t"])
		var k: float = clampf((t - float(a["t"])) / span, 0.0, 1.25) if span > 0.001 else 1.0
		if span > 1.2:
			k = clampf(1.0 - (float(b["t"]) - t) / 0.3, 0.0, 1.0)
		if a["p"].distance_to(b["p"]) > 40.0:
			k = 1.0
		var m: int = b["m"] if k > 0.5 else a["m"]
		var p: Vector3 = a["p"].lerp(b["p"], k)
		var far: bool = p.distance_to(game.here()) > 230.0 or m == 3 or bool(o["no"])
		var was: Vector3 = o["at"]
		o["at"] = p
		if far:
			for z in ["man", "car", "tag"]:
				if o[z] != null:
					o[z].visible = false
			continue
		if o["w"].is_empty():
			continue
		_body(o, m)
		var v: float = lerpf(a["v"], b["v"], minf(k, 1.0))
		var top: float = 1.95
		if o["car"] != null:
			var c: Node3D = o["car"]
			c.visible = true
			o["v"] = v
			c.global_transform = Transform3D(Basis((a["q"] as Quaternion).slerp(b["q"], minf(k, 1.0))), p)
			o["spin"] = fposmod(float(o["spin"]) + v * dt / 0.36, TAU)
			var tilt: float = Cars.roll(c.get_meta("mo"), o["spin"], clampf(lerpf(a["s"], b["s"], minf(k, 1.0)) * 1.6, -1.0, 1.0), v, true)
			if c.get_meta("mo").has_meta("two"):
				c.get_meta("mo").rotation.z = tilt
			Cars.lights(c.get_meta("mo"), 2.2 if game.world.night > 0.25 else 0.0, 0.0)
			top = float(Cars.DATA[o["c"]["k"]]["top"]) + 0.35
			var en: float = float(o.get("e", 1.0))
			if en < 0.5 and p.distance_to(game.here()) < 90.0:
				var mo: Node3D = c.get_meta("mo")
				o["ht"] = game.hood_puff(float(o.get("ht", 0.0)) - dt, en, o["c"]["k"], c.global_transform, c.global_basis.z * v, mo.get_meta("hull").position.y if mo.has_meta("hull") else 0.0, maxf(1.0, smoky / 3.0))
		elif o["man"] != null:
			var h: Man = o["man"]
			h.visible = true
			h.global_position = p
			h.yaw = lerp_angle(float(a["y"]), float(b["y"]), minf(k, 1.0))
			h.rotation.y = h.yaw
			var act: String = str(b["a"])
			if m == 4:
				var w: String = "swim_m" if was.distance_to(p) > dt * 0.3 else "tread_m"
				h.act_on = ""
				o["la"] = ""
				if h.lock != w:
					h.lock = w
					h.clip = ""
					h._play(w, 0.35)
				h.state("walk")
			elif str(h.act_on).begins_with("hurt") and v < 1.0 and h.ouch_t >= 0.0:
				h.vel = 0.0
			elif act != "" and (act in Data.ACT_NET or Data.ACTS.any(func(z: Array) -> bool: return z[0] == act)):
				h.vel = 0.0
				# الحركة الي تخلص مرة وحدة ما تنعاد لحد ما يرسل غيرها
				if h.act_on != act and (str(o.get("la", "")) != act or bool(h.moves.get(act, {}).get("loop", true))):
					h.lunge = Vector3.ZERO
					h.hit_was = 0.0
					h.act(act)
					if act == "sit_m":
						_bench_for(h, p)
				o["la"] = act
				h.act_step(false)
			else:
				o["la"] = ""
				if h.act_on != "" or h.lock != "":
					h.act_stop()
				h.vel = clampf(v, 0.0, 9.0)
				h.gait = 2 if v > 4.6 else (1 if v > 2.3 else 0)
				h.state("walk" if v > 0.12 else "stop")
		var g: Label3D = o["tag"]
		g.visible = bool(game.S["set"].get("tags", true)) or o["say"] > 0.0
		g.global_position = p + Vector3(0, top, 0)
		o["say"] = maxf(0.0, float(o["say"]) - dt)
		var x: String = o["n"] if o["n"] != "" else "لاعب"
		if o["say"] > 0.0:
			x = str(o["bub"]) + "\n" + x
		if g.text != x:
			g.text = x


# دعمة ويه سيارة لاعب ثاني: كل جهاز يحسب سيارته هو، بنفس الوزنين، فالاثنين يتأثرون
func physics(_dt: float) -> void:
	for o in others.values():
		var r: Node3D = o["car"]
		if r == null or not r.visible or o["c"].is_empty():
			continue
		var k: String = o["c"]["k"]
		var h: Vector2 = Crash.half(k)
		var v: Vector3 = r.global_basis.z * float(o.get("v", 0.0))
		for c in game.fleet:
			if c.global_position.distance_to(r.global_position) > 9.0 or absf(c.global_position.y - r.global_position.y) > 1.6:
				continue
			if not c in o.get("ex", []):
				o["ex"] = o.get("ex", []).filter(func(z: Variant) -> bool: return is_instance_valid(z)) + [c]
				c.add_collision_exception_with(r)
			var hc: Vector2 = Crash.half(c.kind)
			var g: Array = Crash.gap(r.global_transform, h, c.global_transform, hc)
			if float(g[0]) > 0.02:
				continue
			c.wake()
			var at: Vector3 = Crash.touch(c.global_transform, hc, r.global_transform, h, 0.5)
			var hit: float = Crash.push(c, at, g[1], v, 1650.0 if k == "suv" else 1430.0)
			# ما يبقون داخلين ببعض
			var out: float = clampf(-float(g[0]) * 5.0, 0.0, 2.0)
			var vn: float = (c.linear_velocity - v).dot(g[1])
			if vn < out:
				c.linear_velocity += g[1] * (out - vn) * 0.5
			if hit > 1.0:
				c.hit = maxf(c.hit, hit * 0.55)
		var me: Man = game.me
		if absf(float(o.get("v", 0.0))) > 5.5 and game.mode == "walk" and me.mode == "walk" and not game.swim_on:
			var l: Vector3 = r.global_transform.affine_inverse() * me.global_position
			if absf(l.y) < 0.8 and absf(l.x) < h.x + 0.3 and absf(l.z) < h.y + 0.35:
				me.knock(v * 0.85)
				game.hurt(v.length() * 1.6)
				game.snd.hit("bump", 0.9)


# نقاط الخريطة: اللاعبين الباقين
func spots() -> Array:
	var l: Array = []
	for o in others.values():
		if not o["q"].is_empty() and not o["no"]:
			l.append(o["at"])
	return l


# لاعب گاعد على هالكرسي؟
func sits_at(p: Vector3) -> bool:
	for o in others.values():
		if o["man"] != null and is_instance_valid(o["man"]) and o["man"].global_position.distance_to(p) < 0.62:
			return true
	return false


# أقرب لاعب گدامي
func near_front(p: Vector3, f: Vector3, r: float) -> String:
	var b: String = ""
	for i in others:
		var o: Dictionary = others[i]
		if o["man"] == null or not is_instance_valid(o["man"]) or o["no"]:
			continue
		var d: Vector3 = (o["man"].global_position - p) * Vector3(1, 0, 1)
		if d.length() < r and d.normalized().dot(f) > 0.45:
			r = d.length()
			b = i
	return b


func strike(i: String, k: float, f: Vector3) -> void:
	cast("h", {"to": i, "k": k, "f": [snappedf(f.x, 0.01), snappedf(f.z, 0.01)]})
	var o: Dictionary = others[i]
	if o["man"] != null and is_instance_valid(o["man"]):
		o["man"].ouch(f, 1.0)


# گاعد على مسطبة عندي هم: نفس الكرسي ونفس الارتفاع
func _bench_for(h: Man, p: Vector3) -> void:
	for q in game.seats_l:
		if Vector2(q[0].x - p.x, q[0].z - p.z).length() < 0.75:
			h.bench_to = p
			h.bench_y = h.yaw
			h.bench_h = float(q[1])
			h.bench_on = true
			return


func to(i: String, ev: String, d: Dictionary) -> void:
	d["to"] = i
	cast(ev, d)


# أقرب لاعب يمي بأي اتجاه
func near_any(p: Vector3, r: float) -> String:
	var b: String = ""
	for i in others:
		var o: Dictionary = others[i]
		if o["man"] == null or not is_instance_valid(o["man"]) or not o["man"].visible or o["no"] or o["w"].is_empty():
			continue
		var d: float = o["man"].global_position.distance_to(p)
		if d < r:
			r = d
			b = i
	return b


# دعوة سلام أو رقص: طلب، وبعدها جواب
func invite(i: String, a: String) -> void:
	var o: Dictionary = others[i]
	# هو يرقص هسه: ندخل وياه مباشرة
	if a != "shake" and str(o["man"].act_on).begins_with("dn_"):
		_face(o["man"].global_position)
		game.me.act(o["man"].act_on)
		game.me.ap.seek(o["man"].ap.current_animation_position, true)
		return
	o["inv"] = clock
	to(i, "d", {"a": a, "st": "ask"})
	game.ui.toast("دزيت لـ %s: %s" % [o["n"], "سلام" if a == "shake" else "ارقصوا سوا"])


func _asked(i: String, a: String, st: String) -> void:
	var o: Dictionary = others[i]
	if not (a == "shake" or Data.ACTS.any(func(z: Array) -> bool: return z[0] == a)):
		return
	if st == "ask":
		if clock - float(o.get("ia", -9.0)) < 3.0:
			return
		o["ia"] = clock
		inv = {"i": i, "a": a, "till": clock + 10.0}
		game.ui.toast("%s يريد %s. اضغط «وافق»" % [o["n"], "يسلم عليك" if a == "shake" else "ترقصون سوا"])
	elif st == "yes" and clock - float(o.get("inv", -99.0)) < 14.0:
		o["inv"] = -99.0
		_together(i, a, true)


# وافق على الدعوة
func yes() -> void:
	if inv.is_empty() or not others.has(inv["i"]):
		inv = {}
		return
	var i: String = inv["i"]
	var a: String = inv["a"]
	inv = {}
	if a == "friend":
		game.ui.pals.yes(i)
		return
	to(i, "d", {"a": a, "st": "yes"})
	_together(i, a, false)


func _face(p: Vector3) -> void:
	var d: Vector3 = p - game.me.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		game.me.yaw = atan2(d.x, d.z)
		game.me.rotation.y = game.me.yaw


# go: الي دز الدعوة هو الي يقرب
func _together(i: String, a: String, go: bool) -> void:
	var m: Man = others[i]["man"]
	if m == null or game.mode != "walk" or game.me.mode != "walk" or game.swim_on or m.global_position.distance_to(game.me.global_position) > 5.0:
		return
	if go:
		var d: Vector3 = (game.me.global_position - m.global_position) * Vector3(1, 0, 1)
		d = d.normalized() if d.length() > 0.1 else m.global_basis.z
		var p: Vector3 = m.global_position + d * (1.12 if a == "shake" else 1.55)
		game.me.global_position = Vector3(p.x, game.me.global_position.y, p.z)
	_face(m.global_position)
	game.me.act(("shake1" if go else "shake2") if a == "shake" else a)
