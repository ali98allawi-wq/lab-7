extends Node
# اللعب سوا على نفس الشبكة (واي فاي أو هوتسبوت)، بدون إنترنت وبدون سيرفر

const Cars = preload("res://cars.gd")
const Version = preload("res://version.gd")
const PORT := 45454
const FIND := 45455
const MAX_PLAYERS := 6
const HELLO := "MAZAD?"

signal changed

# off, host, search, joining, client
var state: String = "off"
var note: String = ""
var game: Variant = null
var players: Dictionary = {}
var rooms: Dictionary = {}
var udp: PacketPeerUDP
var scan: Array = []
var scan_t: float = 0.0
var send_t: float = 0.0
var sky_t: float = 0.0
var join_t: float = 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(_on_joined)
	multiplayer.connection_failed.connect(func() -> void:
		leave("ما كدرنا ندخل الغرفة"))
	multiplayer.server_disconnected.connect(func() -> void:
		leave("صاحب الغرفة طلع"))


func online() -> bool:
	return state == "host" or state == "client"


func _go(s: String, t: String) -> void:
	state = s
	note = t
	changed.emit()


# عناوين الشبكة المحلية، بدون شبكة الشريحة
func addresses() -> Array:
	var out: Array = []
	for q in IP.get_local_interfaces():
		var nm: String = str(q["name"])
		if nm.begins_with("rmnet") or nm.begins_with("ccmni") or nm.begins_with("tun") or nm.begins_with("lo") or nm.begins_with("docker"):
			continue
		for a in q["addresses"]:
			var ip: String = str(a)
			if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
				out.append(ip)
	return out


# ============ الغرفة ============

func host() -> void:
	leave("")
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		_go("off", "ما كدرنا نفتح غرفة، سد اللعبة وافتحها")
		return
	multiplayer.multiplayer_peer = peer
	udp = PacketPeerUDP.new()
	udp.bind(FIND)
	_go("host", "غرفتك مفتوحة")


func search() -> void:
	leave("")
	rooms = {}
	udp = PacketPeerUDP.new()
	udp.bind(0)
	scan = []
	scan_t = 0.0
	_go("search", "ندوّر على غرف...")


func join(ip: String) -> void:
	_close_udp()
	var peer := ENetMultiplayerPeer.new()
	if not ip.is_valid_ip_address() or peer.create_client(ip, PORT) != OK:
		_go("off", "العنوان مو صحيح")
		return
	multiplayer.multiplayer_peer = peer
	join_t = 8.0
	_go("joining", "ندخل الغرفة...")


func leave(why: String) -> void:
	_close_udp()
	for id in players.keys():
		_drop(id)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_go("off", why)


func _close_udp() -> void:
	if udp != null:
		udp.close()
		udp = null


func _on_joined() -> void:
	_go("client", "دخلت الغرفة")
	game.toast("دخلت الغرفة، صاحبك يظهر على الخريطة")


func _on_peer(id: int) -> void:
	_who.rpc_id(id, _card())


func _on_left(id: int) -> void:
	if players.has(id):
		game.toast(players[id]["n"] + " طلع من الغرفة")
	_drop(id)
	changed.emit()


func _drop(id: int) -> void:
	if not players.has(id):
		return
	for k in ["me", "car"]:
		if is_instance_valid(players[id][k]):
			players[id][k].queue_free()
	players.erase(id)


# ============ بطاقة اللاعب ============

func _card() -> Dictionary:
	var c: Dictionary = game.my_car()
	return {"n": game.pname, "look": game.menus.look(), "car": {"k": c["k"], "c": c["c"], "p": c["p"], "d": c["d"], "m": c["m"]}}


func push_card() -> void:
	if online():
		_who.rpc(_card())


func _hex(v: Variant, def: String) -> String:
	var s: String = str(v)
	return s if Color.html_is_valid(s) else def


@rpc("any_peer", "call_remote", "reliable")
func _who(d: Dictionary) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	# الي يوصل من الشبكة ننظفه قبل ما نستخدمه
	var l: Variant = d.get("look", {})
	var c: Variant = d.get("car", {})
	if not (l is Dictionary) or not (c is Dictionary):
		return
	var look: Dictionary = {"g": "f" if str(l.get("g", "m")) == "f" else "m", "shirt": _hex(l.get("shirt"), "e8432e"), "pants": _hex(l.get("pants"), "2c3a42"), "skin": _hex(l.get("skin"), "d99a68"), "style": str(l.get("style", "short")), "hc": _hex(l.get("hc"), "231815")}
	var car: Dictionary = game.trade.fix({"k": str(c.get("k", "hatch")), "c": _hex(c.get("c"), "ffb11f"), "p": clampf(float(c.get("p", 1.0)), 0.0, 1.0), "d": clampf(float(c.get("d", 1.0)), 0.0, 1.0), "m": c.get("m", {})})
	var old: Dictionary = players.get(id, {})
	var is_new: bool = old.is_empty()
	var q: Dictionary = {"n": str(d.get("n", "لاعب")).substr(0, 14), "s": PackedFloat32Array(), "age": 0.0, "walk": 0.0, "spin": 0.0}
	if not is_new:
		q["s"] = old["s"]
		_drop(id)
	var me: Node3D = game.cars.person(look)
	var cn: Node3D = game.cars.make_player(car, look)
	for k in 2:
		var tag := Label3D.new()
		tag.text = q["n"]
		tag.font = game.font
		tag.font_size = 60
		tag.outline_size = 18
		tag.outline_modulate = Color(0.05, 0.35, 0.36, 0.95)
		tag.modulate = Color("ffe49a")
		tag.pixel_size = 0.007
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position = Vector3(0, 2.3 if k == 0 else 2.9, 0)
		tag.visibility_range_end = 120.0
		if k == 0:
			me.add_child(tag)
		else:
			cn.add_child(tag)
	me.visible = false
	cn.visible = false
	game.add_child(me)
	game.add_child(cn)
	q["me"] = me
	q["car"] = cn
	q["snap"] = true
	players[id] = q
	if is_new:
		game.toast(q["n"] + " دخل يلعب وياك")
	changed.emit()


# ============ الحركة ============

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pos(a: PackedFloat32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if a.size() != 9 or not players.has(id):
		return
	for x in a:
		if not is_finite(x):
			return
	players[id]["s"] = a
	players[id]["age"] = 0.0


@rpc("any_peer", "call_remote", "reliable")
func _horn() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if players.has(id) and where(id).distance_to(game.pos2()) < 90.0:
		game.sounds.hit("horn", 0.9)


func horn() -> void:
	if online():
		_horn.rpc()


@rpc("authority", "call_remote", "reliable")
func _sky(h: float, w: int) -> void:
	game.hour = fposmod(h, 24.0)
	game.weather = clampi(w, 0, game.WEATHER.size() - 1)


func where(id: int) -> Vector2:
	var s: PackedFloat32Array = players[id]["s"]
	if s.size() < 9:
		return Vector2(-9999, -9999)
	return Vector2(s[0], s[1])


# مواقع سيارات الباقين حتى نصطدم بيها
func car_spots() -> Array:
	var out: Array = []
	for id in players:
		var n: Node3D = players[id]["car"]
		if n.visible:
			out.append(Vector2(n.position.x, n.position.z))
	return out


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	if udp != null:
		_find(dt)
	if state == "joining":
		join_t -= dt
		if join_t <= 0.0:
			leave("ما كدرنا ندخل. تأكدوا إنكم على نفس الشبكة")
	if not online():
		return
	send_t -= dt
	if send_t <= 0.0 and not players.is_empty():
		send_t = 0.08
		var p: Vector2 = game.pos2()
		_pos.rpc(PackedFloat32Array([p.x, p.y, game.heading(), 1.0 if game.in_car else 0.0, game.v, game.steer, game.car_x, game.car_z, game.car_h]))
	if state == "host":
		sky_t -= dt
		if sky_t <= 0.0 and not players.is_empty():
			sky_t = 2.0
			_sky.rpc(game.hour, game.weather)
	for id in players:
		_move(players[id], dt)


func _move(q: Dictionary, dt: float) -> void:
	var s: PackedFloat32Array = q["s"]
	if s.size() < 9:
		return
	q["age"] = float(q["age"]) + dt
	var me: Node3D = q["me"]
	var cn: Node3D = q["car"]
	var inside: bool = s[3] > 0.5
	cn.visible = true
	me.visible = not inside
	cn.get_meta("driver").visible = inside
	var k: float = 1.0 if q["snap"] else 1.0 - exp(-10.0 * dt)
	q["snap"] = false
	var ahead: float = s[4] * minf(q["age"], 0.3) if inside else 0.0
	var goal := Vector3(s[6] + sin(s[8]) * ahead, 0, s[7] + cos(s[8]) * ahead)
	if cn.position.distance_to(goal) > 25.0:
		cn.position = goal
	cn.position = cn.position.lerp(goal, k)
	cn.rotation.y = lerp_angle(cn.rotation.y, s[8], k)
	q["spin"] = float(q["spin"]) + (s[4] * dt / float(cn.get_meta("r")) if inside else 0.0)
	var wheels: Array = cn.get_meta("wheels")
	for i in wheels.size():
		wheels[i][1].rotation.x = q["spin"]
		if i < 2:
			wheels[i][0].rotation.y = -s[5] * 0.45
	if inside:
		return
	var g2 := Vector3(s[0], 0.02, s[1])
	if me.position.distance_to(g2) > 25.0:
		me.position = g2
	var step: float = me.position.distance_to(g2) * k
	me.position = me.position.lerp(g2, k)
	me.rotation.y = lerp_angle(me.rotation.y, s[2], k)
	q["walk"] = float(q["walk"]) + step * 2.1
	Cars.walk(me, q["walk"], 0.75 if step > 0.004 else 0.0)


# ============ البحث عن غرف ============

func _find(dt: float) -> void:
	while udp.get_available_packet_count() > 0:
		var txt: String = udp.get_packet().get_string_from_utf8()
		var ip: String = udp.get_packet_ip()
		var port: int = udp.get_packet_port()
		if state == "host" and txt == HELLO:
			udp.set_dest_address(ip, port)
			udp.put_packet(JSON.stringify({"mazad": Version.BUILD, "n": game.pname, "c": players.size() + 1}).to_utf8_buffer())
		elif state == "search":
			var m: Variant = JSON.parse_string(txt)
			if m is Dictionary and m.has("mazad"):
				var known: bool = rooms.has(ip) and rooms[ip]["c"] == int(m.get("c", 1))
				rooms[ip] = {"n": str(m.get("n", "غرفة")).substr(0, 14), "c": int(m.get("c", 1)), "b": int(m["mazad"])}
				if not known:
					changed.emit()
	if state != "search":
		return
	# نسأل كل جهاز بالشبكة، شوية بكل إطار
	scan_t -= dt
	if scan.is_empty() and scan_t <= 0.0:
		scan_t = 2.5
		for a in addresses():
			var base: String = a.substr(0, a.rfind(".") + 1)
			for i in range(1, 255):
				scan.append(base + str(i))
	for i in mini(24, scan.size()):
		udp.set_dest_address(scan.pop_back(), FIND)
		udp.put_packet(HELLO.to_utf8_buffer())
