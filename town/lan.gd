extends RefCounted
# اللعب المحلي: نفس الواي فاي أو هوتسبوت واحد منهم، بدون إنترنت.
# كل جهاز يعرّف نفسه، ويلگى الباقين، ويرسلهم مباشرة. وإذا جهازين ما يوصلون لبعض، الي بالنص يوصل بينهم

const PORT := 47811
const MARK := "AK1"
const LIVE := 5.0
# الرسايل المهمة تنرسل ثلاث مرات، والمكرر ينشال
const SURE := ["w", "m", "x", "f", "d", "h", "t", "b", "q", "v", "gh", "gd"]
var id: String = ""
var ver: int = 0
# وصلت رسالة: ev, d
var hear: Callable = Callable()
var note: Callable = Callable()
var udp: PacketPeerUDP = null
var peers: Dictionary = {}
# آخر مرة سمعنا كل لاعب من الشبكة القريبة
var at: Dictionary = {}
var seen: Dictionary = {}
var now: float = 0.0
var seq: int = 0
var hi_t: float = 0.0
var scan_t: float = 0.0
var scan: Array = []
var open_t: float = 0.0
var again: Array = []
var mine: Array = []
var told: bool = false
var bind_ip: String = "*"


func stop() -> void:
	if udp != null:
		udp.close()
		udp = null
	peers.clear()
	at.clear()
	seen.clear()
	again.clear()
	scan.clear()
	mine = []
	hi_t = 0.0
	open_t = 0.0


# عناوين الشبكة القريبة، بدون شبكة الشريحة
static func addresses() -> Array:
	var out: Array = []
	for q in IP.get_local_interfaces():
		var nm: String = str(q["name"])
		if ["rmnet", "ccmni", "pdp", "tun", "ppp", "lo", "docker", "v4-", "clat"].any(func(z: String) -> bool: return nm.begins_with(z)):
			continue
		for a in q["addresses"]:
			var ip: String = str(a)
			if ip.is_valid_ip_address() and (ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172.")):
				out.append(ip)
	return out


func near() -> bool:
	return udp != null and not mine.is_empty()


func fresh(i: String) -> bool:
	return now - float(at.get(i, -99.0)) < 2.0


func count() -> int:
	return at.keys().filter(func(i: String) -> bool: return now - float(at[i]) < 9.0).size()


func _put(ip: String, d: Dictionary) -> void:
	udp.set_dest_address(ip, PORT)
	udp.put_packet((MARK + JSON.stringify(d)).to_utf8_buffer())


func _hi() -> Dictionary:
	var h: Array = []
	var a: Array = []
	for i in peers:
		h.append(i)
		a.append([i, peers[i]["ip"]])
	return {"k": "hi", "i": id, "n": ver, "h": h, "a": a}


func cast(ev: String, d: Dictionary) -> void:
	if udp == null or peers.is_empty():
		return
	seq += 1
	var m: Dictionary = {"i": id, "q": seq, "e": ev, "d": d}
	for i in peers:
		_put(peers[i]["ip"], m)
	if ev in SURE:
		again.append([now + 0.09, m])
		again.append([now + 0.26, m])


func step(dt: float) -> void:
	now += dt
	if udp == null:
		open_t -= dt
		if open_t > 0.0:
			return
		open_t = 4.0
		udp = PacketPeerUDP.new()
		if udp.bind(PORT, bind_ip) != OK:
			udp = null
			return
		udp.set_broadcast_enabled(true)
		hi_t = 0.0
		scan_t = 0.5
	var n: int = 0
	while udp.get_available_packet_count() > 0 and n < 400:
		var b: PackedByteArray = udp.get_packet()
		var ip: String = udp.get_packet_ip()
		n += 1
		if b.size() > 3 and b.size() < 6000:
			_got(b, ip)
	while not again.is_empty() and float(again[0][0]) <= now:
		var q: Array = again.pop_front()
		for i in peers:
			_put(peers[i]["ip"], q[1])
	for i in peers.keys():
		if now - float(peers[i]["t"]) > LIVE:
			peers.erase(i)
	hi_t -= dt
	if hi_t <= 0.0:
		hi_t = 1.0
		mine = addresses() if bind_ip == "*" else [bind_ip]
		var m: Dictionary = _hi()
		if bind_ip == "*":
			for a in mine:
				_put(a.substr(0, a.rfind(".")) + ".255", m)
			if not mine.is_empty():
				_put("255.255.255.255", m)
		for i in peers:
			_put(peers[i]["ip"], m)
	# بعض الأجهزة ما تستلم النداء العام، فنطرق العناوين وحدة وحدة
	scan_t -= dt
	if peers.is_empty() and scan.is_empty() and scan_t <= 0.0 and bind_ip == "*":
		scan_t = 12.0
		for a in mine:
			for k in range(1, 255):
				var x: String = a.substr(0, a.rfind(".") + 1) + str(k)
				if not x in mine:
					scan.append(x)
	if not scan.is_empty():
		var h: Dictionary = _hi()
		for k in mini(8, scan.size()):
			_put(scan.pop_back(), h)
		if not peers.is_empty():
			scan.clear()


static func _is_id(v: Variant) -> bool:
	return v is String and v.length() == 10 and v.is_valid_hex_number()


func _got(b: PackedByteArray, ip: String) -> void:
	if b.slice(0, 3).get_string_from_ascii() != MARK:
		return
	var m: Variant = JSON.parse_string(b.slice(3).get_string_from_utf8())
	if not (m is Dictionary) or not _is_id(m.get("i")) or m["i"] == id:
		return
	var i: String = m["i"]
	if str(m.get("k", "")) == "hi":
		var v: Variant = m.get("n")
		if not (v is float or v is int) or int(v) != ver:
			if not told and note.is_valid():
				told = true
				note.call("ver", int(v) if v is float or v is int else 0)
			return
		if not peers.has(i) and peers.size() >= 14:
			return
		var is_new: bool = not peers.has(i)
		var h: Dictionary = {}
		if m.get("h") is Array:
			for z in m["h"].slice(0, 16):
				if _is_id(z):
					h[z] = true
		peers[i] = {"ip": ip, "t": now, "h": h}
		if is_new:
			_put(ip, _hi())
			if note.is_valid():
				note.call("new", 0)
		if m.get("a") is Array:
			for z in m["a"].slice(0, 16):
				if z is Array and z.size() == 2 and _is_id(z[0]) and z[0] != id and not peers.has(z[0]) and str(z[1]).is_valid_ip_address() and _local(str(z[1])):
					_put(str(z[1]), _hi())
		return
	if not (m.get("d") is Dictionary) or not (m.get("e") is String) or not (m.get("q") is float):
		return
	# ما نقبل إلا من جهاز عرّف نفسه بنفس نسختنا
	var from: bool = false
	for z in peers:
		if peers[z]["ip"] == ip:
			from = true
	if not from:
		return
	var s: int = int(m["q"])
	var w: Array = seen.get(i, [0, {}])
	if s <= int(w[0]) - 60 or w[1].has(s):
		return
	w[1][s] = true
	w[0] = maxi(int(w[0]), s)
	if w[1].size() > 130:
		for z in w[1].keys():
			if int(z) < int(w[0]) - 60:
				w[1].erase(z)
	seen[i] = w
	at[i] = now
	# منو ما يسمعه من ربعنا؟ نوصّله إحنا
	if int(m.get("r", 0)) == 0:
		var f: Dictionary = {"i": i, "q": s, "e": m["e"], "d": m["d"], "r": 1}
		for z in peers:
			if z != i and not peers[z]["h"].has(i):
				_put(peers[z]["ip"], f)
	var d: Dictionary = m["d"]
	d["i"] = i
	if hear.is_valid():
		hear.call(str(m["e"]), d)


static func _local(ip: String) -> bool:
	return ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172.") or ip.begins_with("127.")
