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
var last_x: String = ""
var last_k: Dictionary = {}
# شگد ساكت من آخر رسالة
var quiet: float = 0.0
var rx_t: float = 0.0
var left: Dictionary = {}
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
	# وصلة جديدة: نطلب الدخول فوراً، ما ننتظر دور النبضة القديمة
	ref = 0
	beat = 0.0
	rx_t = clock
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
	# انقطاع خفيف: نرجع بسرعة، والباقين يبقون لحد 9 ثواني حتى ما يختفون ويرجعون
	wait_t = minf(45.0, 0.8 * pow(1.9, tries)) * randf_range(0.8, 1.2)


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
	_apart(dt)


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
		rx_t = clock
		_rx(ws.get_packet().get_string_from_utf8())
	if ws == null:
		return
	# الوصلة ميتة وما گالت (تبدل من واي فاي للشريحة): ماكو جواب للنبضة، نوصل من جديد
	if clock - rx_t > 21.0:
		_drop()
		return
	beat -= dt
	if joined and beat <= 0.0:
		beat = 9.0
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
					beat = 9.0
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
	var m: int = {"walk": 0, "enter": 0, "faint": 0, "drive": 1, "leave": 1, "boat": 2, "room": 3, "pass": 5}.get(game.mode, 0)
	if game.swim_on:
		m = 4
	# بمشهد: ما أبين لغيري لحد ما يخلص
	if game.tale.film_on():
		m = 3
	var v: float = game.me.vel
	var y: float = game.me.yaw
	var q := Quaternion.IDENTITY
	var s: float = 0.0
	if m == 1:
		v = game.car.v
		q = game.car.global_basis.get_rotation_quaternion()
		s = game.car.steer
	return [m, snappedf(h.x, 0.01), snappedf(h.y, 0.01), snappedf(h.z, 0.01), snappedf(y, 0.01), snappedf(v, 0.1), snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001), snappedf(q.w, 0.001), snappedf(s, 0.01), "shake_w" if game.me.wait_hand else game.me.act_on]


func _send(dt: float) -> void:
	var oc: Node3D = game.ride.own()
	var cd: Dictionary = oc.get_meta("card") if oc != null else {}
	var L: String = game.look_key() + str(cd.get("c", "")) + str(cd.get("k", "")) + str(cd.get("m", "")) + me_name() + str(game.S["lvl"])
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
	var same: bool = s == last_p and str(_extra(int(s[0]))) == last_x
	last_x = str(_extra(int(s[0])))
	send_t = 3.0 if others.is_empty() else 0.16
	still = still + 0.16 if same else 0.0
	# الزحمة والناس تنرسل ويه المكان، حتى ما تزيد الرسائل
	var npc: bool = game.flock.due(0.16)
	# واگف: نبضة كل ثانيتين. وأول ما يتحرك ترسل فوراً، وقبلها مكانه الي چان بيه حتى يبدي بنعومة
	if still > 0.6 and quiet < 2.0 and not others.is_empty() and not npc:
		quiet += 0.16
		return
	if quiet > 0.3 and not same and not last_k.is_empty():
		last_k["t"] = snappedf(clock - 0.16, 0.01)
		cast("p", last_k.duplicate())
	quiet = 0.0
	last_p = s
	var pk: Dictionary = {"s": s, "t": snappedf(clock, 0.01)}
	# حالة السيارة بس إذا تدخّن. النسخ القديمة ما تتأثر بيها
	var en: float = game.hood_e if int(s[0]) == 1 and game.mode == "drive" else 1.0
	if en < 0.5:
		pk["e"] = 0.0 if en <= 0.004 else maxf(0.01, snappedf(en, 0.01))
	pk.merge(_extra(int(s[0])))
	last_k = pk.duplicate()
	if npc:
		pk["n"] = game.flock.pack()
	cast("p", pk)


# غير المكان: أضوية السيارة وقفلها، مكانها إذا واگفة، مقعدي، والبلم
func _extra(m: int) -> Dictionary:
	var o: Dictionary = {}
	var c: Node3D = game.ride.own()
	if c != null:
		var l: int = (1 if c.sig < 0 else 0) | (2 if c.sig > 0 else 0) | (4 if c.haz else 0) | (16 if m == 1 and (c.brake > 0.05 and c.v > -0.5 or c.hand) else 0) | (32 if c.dead else 0) | (64 if c.wave > 0.0 else 0) | (128 if game.ride.shut(c) else 0)
		if game.lamp_on and game.world.night > 0.25 and m == 1:
			l |= 8
		if l > 0:
			o["l"] = l
		if m == 1 and c.at_seat >= 0:
			o["st"] = c.at_seat
		if m != 1:
			var p: Vector3 = c.global_position
			if p.distance_to(game.here()) < 230.0:
				var q: Quaternion = c.global_basis.get_rotation_quaternion()
				o["k"] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(q.x, 0.001), snappedf(q.y, 0.001), snappedf(q.z, 0.001), snappedf(q.w, 0.001)]
	if m == 0:
		var gs: Array = game.guns.state()
		if not gs.is_empty():
			o["g"] = gs
	if m == 5:
		o["r"] = [game.ride.pas_i, game.ride.pas_s]
	if m == 2 and game.boat != null:
		o["b"] = [game.boats.find(game.boat), snappedf(game.boat_h, 0.01), snappedf(game.boat_v, 0.1)]
	return o


func _who() -> void:
	var oc: Node3D = game.ride.own()
	var c: Dictionary = oc.get_meta("card") if oc != null else {}
	var w: Dictionary = game.S["wear"]
	if str(game.S["pid"]) == "":
		game.S["pid"] = Crypto.new().generate_random_bytes(6).hex_encode()
	cast("w", {"t": snappedf(game.now_s(), 0.01), "sv": 1 if game.synced else 0, "pid": game.S["pid"], "u": 1 if game.acc.on() else 0, "n": me_name().substr(0, 18), "l": int(game.S["lvl"]), "tt": str(game.S["title"]), "w": w, "c": {"k": c["k"], "c": c["c"], "m": c["m"]} if not c.is_empty() else {}})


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
		left[i] = clock
		_gone(i)
		return
	# طلع من اللعبة: رسايله المتأخرة ما ترجعه
	if clock - float(left.get(i, -99.0)) < 2.5:
		return
	if not others.has(i):
		if others.size() >= MAX:
			return
		others[i] = {"n": "", "l_": 1, "w": {}, "c": {}, "q": [], "off": INF, "seen": clock, "man": null, "car": null, "m": -1, "tag": null, "say": 0.0, "key": "", "spin": 0.0, "at": Vector3.ZERO, "msg": -9.0, "eye": 0, "pid": "", "u": false, "no": false, "ask": clock - 2.0, "pk": [], "bo": [], "l": 0, "st": -1, "kc": "", "boat": null}
		# لاعب جديد: نعرّفه بنفسنا
		full_t = minf(full_t, randf_range(0.1, 0.6))
	var o: Dictionary = others[i]
	o["seen"] = clock
	match ev:
		"w":
			# ماكو سيرفر (هوتسبوت): ناخذ الساعة من لاعب عنده ساعة السيرفر، أو من الي رقمه أصغر
			var ts: float = num(d.get("t", 0.0), 0.0, 9.0e9)
			if ts > 1.7e9 and not game.synced and (int(num(d.get("sv", 0), 0, 1)) == 1 or i < id):
				game.set_clock(ts - Time.get_unix_time_from_system())
			o["n"] = clean(str(d.get("n", "")), 18)
			o["l_"] = int(num(d.get("l", 1), 1.0, 999.0))
			o["ttl"] = str(d.get("tt", "")) if str(d.get("tt", "")) in ["الوفي", "صديق الظل"] else ""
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
			var l0: int = int(o.get("l", 0))
			o["l"] = int(num(d.get("l", 0), 0.0, 1023.0))
			if int(o["l"]) & 64 and not l0 & 64 and o["car"] != null and o["car"].global_position.distance_to(game.here()) < 30.0:
				game.snd.beep(int(o["l"]) & 128 != 0, 0.5)
			o["st"] = int(num(d.get("st", -1), -1.0, 6.0)) if d.has("st") else -1
			var kz: Variant = d.get("k")
			o["pk"] = []
			if kz is Array and kz.size() == 7:
				var kq := Quaternion(num(kz[3], -1, 1), num(kz[4], -1, 1), num(kz[5], -1, 1), num(kz[6], -1, 1))
				o["pk"] = [Vector3(num(kz[0], -1500, 1500), num(kz[1], -60, 400), num(kz[2], -1500, 1500)), kq.normalized() if kq.length() > 0.5 else Quaternion.IDENTITY]
			var rz: Variant = d.get("r")
			if rz is Array and rz.size() == 2:
				o["ro"] = str(rz[0]).substr(0, 10)
				o["rs"] = int(num(rz[1], -1.0, 6.0))
			var bz: Variant = d.get("b")
			o["bo"] = [int(num(bz[0], -1.0, 50.0)), num(bz[1], -100.0, 100.0), num(bz[2], -10.0, 20.0)] if bz is Array and bz.size() == 3 else []
			var t: float = num(d.get("t"), 0.0, 1e7)
			var off: float = clock - t
			# فرق الساعتين: نمشي ويه أسرع وصول
			if absf(off - float(o["off"])) > 3.0 or o["off"] == INF:
				o["off"] = off
				o["q"].clear()
			else:
				o["off"] = minf(float(o["off"]) + 0.002, off)
				# شگد تتأخر الرسائل عن أسرعهن: يصعد فوراً وينزل على مهله
				o["jit"] = maxf(float(o.get("jit", 0.0)) * 0.985, minf(off - float(o["off"]), 1.0))
			if d.has("n"):
				game.flock.hear(i, d["n"], t)
			var q := Quaternion(num(s[6], -1, 1), num(s[7], -1, 1), num(s[8], -1, 1), num(s[9], -1, 1))
			o["q"].append({"t": t, "m": int(num(s[0], 0, 5)), "p": Vector3(num(s[1], -1500, 1500), num(s[2], -60, 400), num(s[3], -1500, 1500)), "y": num(s[4], -100, 100), "v": num(s[5], -60, 120), "q": q.normalized() if q.length() > 0.5 else Quaternion.IDENTITY, "s": num(s[10], -1, 1), "a": str(s[11]), "g": game.Gun.fix(d.get("g"))})
			# وصلت بغير ترتيبها: ترجع لمكانها، والمكررة تنشال
			var ql: Array = o["q"]
			o["cn"] = int(o.get("cn", 0)) + 1
			ql[-1]["n"] = o["cn"]
			var qi: int = ql.size() - 1
			while qi > 0 and float(ql[qi - 1]["t"]) >= t:
				qi -= 1
			if qi < ql.size() - 1:
				var ne: Dictionary = ql.pop_back()
				if float(ql[qi]["t"]) != t:
					ql.insert(qi, ne)
			if ql.size() > 18:
				ql.pop_front()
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
		"g":
			game.guns.heard(i, o, d)
		"gh":
			if str(d.get("to", "")) == id:
				game.guns.shot(i, o, d)
		"gd":
			if str(d.get("to", "")) == id and clock - float(o.get("gdt", -99.0)) > 5.0 and not o["no"]:
				o["gdt"] = clock
				game.ui.toast("وگّعت %s" % (o["n"] if o["n"] != "" else "لاعب"))
		"h":
			# ضربة: بس إذا الضارب قريب مني فعلاً، ومرة بالثانية
			if str(d.get("to", "")) == id and not o["no"] and clock - float(o.get("hit", -9.0)) > 0.75 and d.get("f") is Array and d["f"].size() == 2:
				var fr := Vector3(num(d["f"][0], -1, 1), 0, num(d["f"][1], -1, 1))
				var far: float = o["at"].distance_to(game.here())
				if far < (3.2 if num(d.get("k"), 0, 9) < 4.0 else 45.0):
					o["hit"] = clock
					game.got_hit(num(d.get("k"), 0.0, 6.0), fr.normalized())
		"a":
			game.voice.hear(i, d)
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
	# السيارة: يسوقها، أو واگفة يمه
	var kc: String = str(o["w"]) + str(o["c"]) if (m == 1 or not o["pk"].is_empty()) and not o["c"].is_empty() else ""
	if kc != o["kc"] and (kc != "" or m != 1):
		o["kc"] = kc
		o["ex"] = []
		o["sd"] = -1
		if o["car"] != null:
			o["car"].queue_free()
			o["car"] = null
		if kc != "":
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
			mo.set_meta("kind", o["c"]["k"])
			n.add_child(mo)
			n.set_meta("mo", mo)
			add_child(n)
			o["car"] = n
	var key: String = str(o["w"])
	if m != 1 and key != o["key"]:
		o["key"] = key
		if o["man"] != null:
			o["man"].queue_free()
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
		o["tag"] = Tag.new()
		o["tag"].setup(game.pad.font)
		add_child(o["tag"])


# الاسم فوگ الراس: صغير، ويمه دائرة المستوى. الصديق أخضر
class Tag extends Node3D:
	var nm: Label3D
	var lv: Label3D
	var ri: Sprite3D
	var bub: Label3D
	var fn: Font
	static var tx: Texture2D
	const PX := 0.0030

	func setup(f: Font) -> void:
		fn = f
		# ينحط بمكانه كل فريم. التنعيم مال الفيزياء كان يخليه يتأخر ورا الراس
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		nm = _lab(30, 9)
		lv = _lab(22, 0)
		bub = _lab(30, 10)
		bub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		bub.width = 620.0
		bub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bub.offset = Vector2(0, 30)
		if tx == null:
			var im := Image.create(96, 96, true, Image.FORMAT_RGBA8)
			for y in 96:
				for x in 96:
					var d: float = Vector2(x - 47.5, y - 47.5).length()
					var a: float = clampf(46.0 - d, 0.0, 1.0)
					var k: float = clampf(d - 38.0, 0.0, 1.0)
					im.set_pixel(x, y, Color(1, 1, 1, a) if k >= 1.0 else Color(0.09, 0.11, 0.14, 0.92 * a).lerp(Color(1, 1, 1, a), k))
			im.generate_mipmaps()
			tx = ImageTexture.create_from_image(im)
		ri = Sprite3D.new()
		ri.texture = tx
		ri.pixel_size = PX * 0.42
		ri.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ri.visibility_range_end = 34.0
		ri.shaded = false
		ri.render_priority = 1
		add_child(ri)
		lv.render_priority = 3
		lv.outline_render_priority = 2

	func _lab(z: int, o: int) -> Label3D:
		var t := Label3D.new()
		t.font = fn
		t.font_size = z
		t.outline_size = o
		t.pixel_size = PX
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.outline_modulate = Color(0, 0, 0, 0.7)
		t.visibility_range_end = 34.0
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		return t

	func put(n: String, l: int, friend: bool, says: String) -> void:
		var c: Color = Color("4be08a") if friend else Color.WHITE
		if nm.text != n or lv.text != str(l):
			nm.text = n
			lv.text = str(l)
			# الدائرة على يمين الاسم، والاثنين متوسطين
			var w: float = fn.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			var x: float = (w + 8.0) / 2.0
			nm.offset = Vector2(-22.0, 0)
			lv.offset = Vector2(x, 0)
			ri.offset = Vector2(x, 0) / 0.42
		if nm.modulate != c:
			nm.modulate = c
			ri.modulate = c if friend else Color("ffc93c")
		if bub.text != says:
			bub.text = says
		bub.visible = says != ""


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
		# نعرضه متأخر شوي حتى دايماً عدنا نقطة قبل ونقطة بعد. نت زين تأخير قليل، ونت تعبان يزيد وحده
		var need: float = float(o["off"]) + clampf(0.20 + float(o.get("jit", 0.0)) * 1.1, 0.24, 0.85)
		var td: float = float(o.get("td", need))
		# يتغير بهدوء: يبطي أو يسرع عُشر، وما ينط
		td = need if absf(need - td) > 1.5 else move_toward(td, need, dt * (0.10 if need > td else 0.05))
		o["td"] = td
		var t: float = clock - td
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
		var p: Vector3 = a["p"].lerp(b["p"], minf(k, 1.0))
		var ride_ab: bool = int(a["m"]) == 1 and int(b["m"]) == 1
		if span > 0.001 and span <= 1.2 and k < 1.0 and ride_ab and a["p"].distance_to(b["p"]) < 40.0:
			# السيارة ما تمشي بخطوط مستقيمة: منحني يمر بالنقطتين ويه اتجاه وسرعة كل وحدة
			var va: Vector3 = Basis(a["q"]).z * float(a["v"]) * span
			var vb: Vector3 = Basis(b["q"]).z * float(b["v"]) * span
			var k2: float = k * k
			var k3: float = k2 * k
			p = a["p"] * (2.0 * k3 - 3.0 * k2 + 1.0) + va * (k3 - 2.0 * k2 + k) + b["p"] * (3.0 * k2 - 2.0 * k3) + vb * (k3 - k2)
		# الرسالة تأخرت: يكمل بنفس اتجاهه وسرعته شوي بدل ما يوگف
		var over: float = t - float(b["t"])
		var ahead: bool = over > 0.0 and absf(float(b["v"])) > 0.5 and span <= 1.2
		if ahead:
			var dir: Vector3 = Basis(b["q"]).z if int(b["m"]) == 1 else Vector3(sin(float(b["y"])), 0, cos(float(b["y"])))
			# يبطي بالتدريج لحد ما يوگف إذا انقطع
			var far_t: float = 0.7 if ride_ab else 0.4
			var s_t: float = minf(over, far_t)
			p = b["p"] + dir * float(b["v"]) * (s_t - s_t * s_t / (2.0 * far_t) * 0.5)
		# من توصل الرسالة المتأخرة يرجع لمكانه الصح بنعومة، مو بنطة
		var fix: Vector3 = o.get("fix", Vector3.ZERO)
		if bool(o.get("ahead", false)) and not ahead or int(o.get("bn", -1)) != int(b.get("n", 0)) and bool(o.get("ahead", false)):
			var df: Vector3 = o["raw"] + (p - o["raw"]).normalized() * minf(p.distance_to(o["raw"]), absf(float(b["v"])) * dt) - p
			fix = fix + df if df.length() < 12.0 else Vector3.ZERO
		o["raw"] = p
		o["ahead"] = ahead
		o["bn"] = int(b.get("n", 0))
		fix *= exp(-dt * 4.0)
		o["fix"] = fix
		p += fix
		var far: bool = p.distance_to(game.here()) > 230.0 or m == 3 or bool(o["no"]) or game.tale.film_on()
		var was: Vector3 = o["at"]
		o["at"] = p
		if far:
			for z in ["man", "car", "tag"]:
				if o[z] != null:
					o[z].visible = false
			o["m"] = m
			continue
		if o["w"].is_empty():
			continue
		_body(o, m)
		o["m"] = m
		_boat(o, m, p)
		var v: float = lerpf(a["v"], b["v"], minf(k, 1.0))
		var top: float = 1.95
		if o["car"] != null:
			var pc: Node3D = o["car"]
			pc.visible = true
			_signs(o, pc.get_meta("mo"), dt)
			pc.get_meta("mo").get_meta("driver").visible = m == 1
			if m != 1:
				o["v"] = 0.0
				if not o["pk"].is_empty():
					pc.global_transform = Transform3D(Basis(o["pk"][1]), o["pk"][0])
		if o["man"] != null:
			o["man"].visible = m != 1
		if m == 1 and o["car"] != null:
			var c: Node3D = o["car"]
			o["v"] = v
			c.global_transform = Transform3D(Basis((a["q"] as Quaternion).slerp(b["q"], minf(k, 1.0))), p)
			o["spin"] = fposmod(float(o["spin"]) + v * dt / 0.36, TAU)
			var tilt: float = Cars.roll(c.get_meta("mo"), o["spin"], clampf(lerpf(a["s"], b["s"], minf(k, 1.0)) * 1.6, -1.0, 1.0), v, true)
			if c.get_meta("mo").has_meta("two"):
				c.get_meta("mo").rotation.z = tilt
			top = float(Cars.DATA[o["c"]["k"]]["top"]) + 0.35
			var en: float = float(o.get("e", 1.0))
			if en < 0.5 and p.distance_to(game.here()) < 90.0:
				var mo: Node3D = c.get_meta("mo")
				o["ht"] = game.hood_puff(float(o.get("ht", 0.0)) - dt, en, o["c"]["k"], c.global_transform, c.global_basis.z * v, mo.get_meta("hull").position.y if mo.has_meta("hull") else 0.0, maxf(1.0, smoky / 3.0), c)
		elif o["man"] != null:
			var h: Man = o["man"]
			h.visible = true
			h.global_position = p
			h.yaw = lerp_angle(float(a["y"]), float(b["y"]), minf(k, 1.0))
			h.rotation.y = h.yaw
			var act: String = str(b["a"])
			game.guns.dress(o, h, a, b if m == 0 else {}, k)
			var sn: Node3D = game.ride.seat_node(str(o.get("ro", "")), int(o.get("rs", -1))) if m == 5 else null
			if sn != null:
				if h.act_on != "" or h.lock != "":
					h.act_stop()
				h.vel = 0.0
				h.seat_in(sn)
				o["sat"] = true
				p = h.global_position
				o["at"] = p
				top = 1.15
			elif o.get("sat", false):
				o["sat"] = false
				h.off_board()
				h.foot_sh.visible = true
				h.state("stop")
			elif m == 5:
				h.visible = false
			elif m == 2:
				# گاعد بالبلم وماسك الدفة
				if h.act_on != "sit_m":
					h.act("sit_m")
				if o["boat"] != null:
					h.global_transform = o["boat"].global_transform * Transform3D(Basis(), game.SEAT)
					h.reach_at = o["boat"].global_transform * game.TILLER
					h.reach_w = 1.0
				o["la"] = ""
				top = 1.5
			elif m == 4:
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
			elif act == "shake_w":
				h.vel = 0.0
				if not h.wait_hand:
					h.offer()
				h.wait_t = 0.0
				o["la"] = "shake1"
				h.act_step(false)
			elif act != "" and (act in Data.ACT_NET or Data.ACTS.any(func(z: Array) -> bool: return z[0] == act)):
				h.vel = 0.0
				# الحركة الي تخلص مرة وحدة ما تنعاد لحد ما يرسل غيرها
				h.wait_hand = false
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
		var g: Tag = o["tag"]
		g.visible = bool(game.S["set"].get("tags", true)) or o["say"] > 0.0
		# لازگ بالراس نفسه: يركض، يگعد، يوگع، والاسم وياه
		var hm: Man = o["man"]
		if m != 1 and hm != null and hm.visible and hm.sk != null:
			var hp: Vector3 = hm.sk.global_transform * hm.sk.get_bone_global_pose(Man.HEAD).origin
			if hp.distance_to(p) < 2.6:
				g.global_position = hp + Vector3(0, 0.42, 0)
			else:
				g.global_position = p + Vector3(0, top, 0)
		else:
			g.global_position = p + Vector3(0, top, 0)
		o["say"] = maxf(0.0, float(o["say"]) - dt)
		g.put((o["n"] if o["n"] != "" else "لاعب") + (("  ·  " + str(o["ttl"])) if str(o.get("ttl", "")) != "" else ""), int(o["l_"]) if o.has("l_") else 1, game.ui.pals.has("friends", o["pid"]), str(o["bub"]) if o["say"] > 0.0 else "")


# لاعبين ما يدخلون ببعض: الي يقرب هواي ينزاح شوي. السلاح المرفوع يحتاج مسافة أكثر
func _apart(dt: float) -> void:
	var me: Man = game.me
	if game.mode != "walk" or me.mode != "walk" or me.act_on != "" or me.lock != "" or game.swim_on or me.fly or game.tale.film_on():
		return
	for i in others:
		var o: Dictionary = others[i]
		var h: Man = o["man"]
		if int(o["m"]) != 0 or h == null or not h.visible:
			continue
		var d: Vector3 = me.global_position - h.global_position
		if absf(d.y) > 1.2:
			continue
		d.y = 0.0
		var l: float = d.length()
		var r: float = 0.52
		if me.gun_aim and l > 0.01 and me.fwd().dot(-d / l) > 0.6 or h.gun_aim and l > 0.01 and h.fwd().dot(d / l) > 0.6:
			r = 1.05
		if l >= r:
			continue
		var n: Vector3 = d / l if l > 0.02 else (Vector3.RIGHT if id < str(i) else Vector3.LEFT)
		var s: float = (r - l) * (1.0 - exp(-dt * 14.0))
		if me._ray(me.global_position + Vector3(0, 0.6, 0), me.global_position + Vector3(0, 0.6, 0) + n * (s + 0.25), 1).is_empty():
			me.global_position += n * s


# أضوية سيارة اللاعب: إشارات، رباعي، بريك، ومصابيح
func _signs(o: Dictionary, mo: Node3D, dt: float) -> void:
	var l: int = int(o["l"])
	o["bt"] = float(o.get("bt", 0.0)) + dt if l & 71 else 0.0
	var fast: bool = l & 64 != 0
	var lit: bool = l & 71 != 0 and fposmod(float(o["bt"]), 0.46 if fast else 0.72) < (0.25 if fast else 0.38)
	Cars.turns(mo, 1.0 if lit and l & 69 else 0.0, 1.0 if lit and l & 70 else 0.0)
	Cars.lights(mo, 2.2 if l & 8 else 0.0, 1.0 if l & 16 else 0.0)
	if int(o.get("sd", -1)) != int(o["st"]):
		o["sd"] = int(o["st"])
		Cars.sit_driver(mo, o["sd"])


# البلم الي راكبه اللاعب هو نفسه بلم المدينة عندي: يتحرك وياه ويبقى وين ما عافه
func _boat(o: Dictionary, m: int, p: Vector3) -> void:
	var b: Array = o["bo"]
	if m != 2 or b.is_empty() or int(b[0]) < 0 or int(b[0]) >= game.boats.size() or game.boats[b[0]] == game.boat:
		o["boat"] = null
		return
	var n: Node3D = game.boats[b[0]]
	if o["boat"] != n:
		o["boat"] = n
		o["bh"] = float(b[1])
	o["bh"] = lerp_angle(float(o["bh"]), float(b[1]), 0.18)
	n.global_position = Vector3(p.x, game.World.SEA, p.z)
	game._afloat(n, float(o["bh"]), -clampf(float(b[2]) * 0.016, -0.05, 0.13), 0.0)
	game._hulls()


# بلم بي لاعب ثاني
func sails(b: Node3D) -> bool:
	return others.values().any(func(o: Dictionary) -> bool: return o["boat"] == b)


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
		if o["man"] != null and is_instance_valid(o["man"]) and o["man"].visible and o["man"].global_position.distance_to(p) < 0.62:
			return true
	return false


# أقرب لاعب گدامي
func near_front(p: Vector3, f: Vector3, r: float) -> String:
	var b: String = ""
	for i in others:
		var o: Dictionary = others[i]
		if o["man"] == null or not is_instance_valid(o["man"]) or not o["man"].visible or o["no"]:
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


# الي يرقص على بعد 3 أمتار، أو الي ماد إيده على بعد مترين ونص
func near_act(p: Vector3) -> String:
	var b: String = ""
	var bd: float = 9.0
	for i in others:
		var o: Dictionary = others[i]
		if o["man"] == null or not is_instance_valid(o["man"]) or not o["man"].visible or o["no"]:
			continue
		var h: Man = o["man"]
		var d: float = h.global_position.distance_to(p)
		var r: float = 2.5 if h.wait_hand else (3.0 if str(h.act_on).begins_with("dn_") else 0.0)
		if d < r and d < bd:
			bd = d
			b = i
	return b


# اللاعبين الي يمي، الأقرب أول
func around(r: float) -> Array:
	var l: Array = []
	for i in others:
		var o: Dictionary = others[i]
		if o["no"] or o["w"].is_empty() or o["q"].is_empty() or int(o["m"]) == 3:
			continue
		var d: float = o["at"].distance_to(game.here())
		if d <= r:
			l.append([d, i])
	l.sort()
	return l


# أرقص وياه نفس رقصته بنفس اللحظة
func join_dance(i: String) -> void:
	if not others.has(i) or others[i]["man"] == null:
		return
	var h: Man = others[i]["man"]
	if not str(h.act_on).begins_with("dn_") or game.me.mode != "walk":
		return
	_face(h.global_position)
	game.me.act(h.act_on)
	game.me.ap.seek(h.ap.current_animation_position, true)


# هو ماد إيده: أقرب منه وأسلم عليه
func greet(i: String) -> void:
	if not others.has(i) or others[i]["man"] == null or not others[i]["man"].wait_hand:
		return
	to(i, "d", {"a": "shake", "st": "go"})
	_together(i, "shake", true)


func _asked(i: String, a: String, st: String) -> void:
	if a == "shake" and st == "go" and game.me.wait_hand:
		_together(i, a, false)


# وافق على الدعوة
func yes() -> void:
	if inv.is_empty() or not others.has(inv["i"]):
		inv = {}
		return
	var i: String = inv["i"]
	inv = {}
	game.ui.pals.yes(i)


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
		var p: Vector3 = m.global_position + d * (1.26 if a == "shake" else 1.55) + (Vector3(d.z, 0, -d.x) * 0.03 if a == "shake" else Vector3.ZERO)
		game.me.global_position = Vector3(p.x, game.me.global_position.y, p.z)
	_face(m.global_position)
	game.quest.shook(str(others[i]["pid"]))
	if a == "shake":
		game.me.pal = m
		m.pal = game.me
	if go:
		game.me.act("shake2")
	else:
		# الي ينتظر: إيده ممدودة، يكمل السلام
		game.me.wait_hand = false
