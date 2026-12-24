extends Node
# العوالم: لعب سوا على نفس الشبكة (واي فاي أو هوتسبوت). أول واحد يدخل العالم يفتحه، والباقين يلتحقون بيه

const Cars = preload("res://cars.gd")
const Version = preload("res://version.gd")
const People = preload("res://people.gd")
const POSES := ["", "sit", "eat", "hold", "d0", "d1", "d2", "d3", "d4", "d5", "i0", "i1", "i2", "i3", "i4", "i5", "i6", "i7", "down", "j0", "j1"]
const ACTS := ["wave", "raise", "talk", "clap"]
const PORT := 45454
const FIND := 45455
const MAX_PLAYERS := 6
const HELLO := "MAZAD?"

signal changed

# off, host, search, find, joining, client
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
# العالم الحالي
var wid: String = ""
var wname: String = ""
var find_t: float = 0.0
var alone_t: float = 12.0
var my_id: int = 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(_on_joined)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_host_gone)


func _failed() -> void:
	# إذا داخل عالم نفتحه عدنا، وإذا بالقائمة نرجع
	if wid != "" and not game.world.is_empty():
		host()
	else:
		leave("ما كدرنا ندخل. تأكدوا إنكم على نفس الشبكة")


# الي فاتح العالم طلع: أصغر رقم يفتحه مكانه والباقين يدورون عليه
func _host_gone() -> void:
	var small: int = my_id
	for id in players:
		if id != 1:
			small = mini(small, id)
	var first: bool = small == my_id
	_cut()
	if game.mode != "play" or wid == "":
		_go("off", "انقطع الاتصال")
		return
	game.toast("صاحبك طلع، والمدينة مكمّلة")
	if first:
		host()
	else:
		_seek(8.0)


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


# ============ العالم ============

# يدخل عالم محفوظ: إذا أحد فاتحه نلتحق، وإلا نفتحه إحنا
func enter(id: String, nm: String) -> void:
	_cut()
	wid = id
	wname = nm
	_seek(3.2)


func _seek(sec: float) -> void:
	_cut()
	rooms = {}
	udp = PacketPeerUDP.new()
	udp.bind(0)
	scan = []
	scan_t = 0.0
	find_t = sec
	_go("find", "ندخل عالم %s..." % wname)


func host() -> void:
	_cut()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) == OK:
		multiplayer.multiplayer_peer = peer
		udp = PacketPeerUDP.new()
		udp.bind(FIND)
	alone_t = randf_range(10.0, 16.0)
	_go("host", "العالم مفتوح")
	game.world_open()


func search() -> void:
	_cut()
	wid = ""
	rooms = {}
	udp = PacketPeerUDP.new()
	udp.bind(0)
	scan = []
	scan_t = 0.0
	_go("search", "ندوّر على عوالم قريبة...")


func join(ip: String) -> void:
	_cut()
	var peer := ENetMultiplayerPeer.new()
	if not ip.is_valid_ip_address() or peer.create_client(ip, PORT) != OK:
		_go("off", "العنوان مو صحيح")
		return
	multiplayer.multiplayer_peer = peer
	join_t = 8.0
	_go("joining", "ندخل العالم...")


# يقطع الاتصال ويبقى اسم العالم
func _cut() -> void:
	game.buddy.clear()
	_close_udp()
	for id in players.keys():
		_drop(id)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func leave(why: String) -> void:
	_cut()
	wid = ""
	wname = ""
	_go("off", why)


func _close_udp() -> void:
	if udp != null:
		udp.close()
		udp = null


func _on_joined() -> void:
	my_id = multiplayer.get_unique_id()
	_go("client", "دخلت العالم")


# المكتبة ترمي رسائل المواقع لما الجهاز يثكل، فتوگف السيارات ثانية. نمنعها
func _steady(id: int) -> void:
	var m: MultiplayerPeer = multiplayer.multiplayer_peer
	if m is ENetMultiplayerPeer:
		var p: ENetPacketPeer = m.get_peer(id)
		if p != null:
			p.throttle_configure(1000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func _on_peer(id: int) -> void:
	if state == "host" or id == 1:
		_steady(id)
	if state == "host":
		_world.rpc_id(id, game.world_info())
	_who.rpc_id(id, _card())
	game.buddy.hello(id)


# صاحب العالم يدز معلوماته للي يدخل
@rpc("authority", "call_remote", "reliable")
func _world(d: Dictionary) -> void:
	if int(d.get("b", 0)) != Version.BUILD:
		var play: bool = game.mode == "play"
		leave("نسخة اللعبة تختلف عن صاحبك، حدّثوا اللعبة")
		if play:
			game.toast("نسخة اللعبة تختلف عن صاحبك، حدّثوا اللعبة")
		return
	wid = str(d.get("id", "")).substr(0, 16)
	wname = str(d.get("name", "عالم")).substr(0, 18)
	game.world_joined(d)
	changed.emit()


func _on_left(id: int) -> void:
	if players.has(id):
		game.toast(players[id]["n"] + (" طلعت من المدينة" if players[id]["fem"] else " طلع من المدينة"))
	_drop(id)
	changed.emit()


func _drop(id: int, keep: bool = false) -> void:
	if not players.has(id):
		return
	if not keep:
		game.music.gone(id, players[id])
		game.buddy.left(id)
	if is_instance_valid(players[id].get("hose")):
		players[id]["hose"].queue_free()
	for k in ["me", "car", "jet", "ghost"]:
		if is_instance_valid(players[id].get(k)):
			players[id][k].queue_free()
	players.erase(id)


# ============ بطاقة اللاعب ============

func _card() -> Dictionary:
	var c: Dictionary = game.my_car()
	if game.rides.shown():
		# راكب تكسي: الباقين يشوفون التكسي وسايقه مكان سيارتي
		c = game.rides.card["car"]
		return {"n": game.pname, "id": game.pid, "lvl": game.level, "b": Version.BUILD, "look": game.menus.look(), "car": {"k": c["k"], "c": c["c"], "p": c["p"], "d": c["d"], "m": c["m"]}, "drv": game.rides.card["drv"]}
	return {"n": game.pname, "id": game.pid, "lvl": game.level, "b": Version.BUILD, "look": game.menus.look(), "car": {"k": c["k"], "c": c["c"], "p": c["p"], "d": c["d"], "m": c["m"]}, "job": game.jobs.sign_of(), "load": game.jobs.crate, "pas": game.jobs.rider()}


func push_card() -> void:
	if online():
		_who.rpc(_card())


func _tag(t: String, y: float) -> Label3D:
	var l: Label3D = game.make_tag(t, y, Color("ffe49a"), 0.007, 120.0)
	return game.bubbles.name_tag(l)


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
	var look: Dictionary = People.clean(l)
	var car: Dictionary = game.trade.fix({"k": str(c.get("k", "sedan")), "c": _hex(c.get("c"), "ffb11f"), "p": clampf(float(c.get("p", 1.0)), 0.0, 1.0), "d": clampf(float(c.get("d", 1.0)), 0.0, 1.0), "m": c.get("m", {})})
	var sg: String = str(d.get("job", ""))
	car["job"] = sg if sg == "taxi" or sg == "box" else ""
	car["load"] = clampi(int(d.get("load", 0)), 0, 9999)
	var pas: Variant = d.get("pas", {})
	if pas is Dictionary and not pas.is_empty():
		car["pas"] = People.clean(pas)
	var old: Dictionary = players.get(id, {})
	var is_new: bool = old.is_empty()
	var q: Dictionary = {"n": str(d.get("n", "لاعب")).substr(0, 14), "s": PackedFloat32Array(), "age": 0.0, "walk": 0.0, "spin": 0.0}
	if not is_new:
		q["s"] = old["s"]
		for k in ["song", "mp"]:
			if old.has(k):
				q[k] = old[k]
		# راح يأجر تكسي: سيارته الواگفة تبقى مكانها، وتنشال لما يرجع إلها
		if is_instance_valid(old.get("ghost")):
			q["ghost"] = old["ghost"]
			q["gk"] = old["gk"]
		if d.has("drv"):
			if not q.has("ghost") and not old.get("cab", false) and old["car"].visible:
				q["ghost"] = old["car"]
				q["gk"] = old["kind"]
				old["car"] = null
		elif q.has("ghost"):
			q["ghost"].queue_free()
			q.erase("ghost")
		old.erase("ghost")
		_drop(id, true)
	q["cab"] = d.has("drv")
	q["lvl"] = clampi(int(d.get("lvl", 1)), 1, 9999)
	var me: Node3D = game.cars.person(look)
	var dl: Variant = d.get("drv", {})
	var cn: Node3D = game.cars.make_player(car, People.clean(dl) if dl is Dictionary and not dl.is_empty() else look)
	me.add_child(_tag(q["n"], 2.05))
	# السيارة بدون اسم. الي جوّاها اسمه فوگ راسه هو (net._move)
	var say_me: Label3D = game.bubbles.track(game.make_tag("", 2.2, Color.WHITE, 0.0075, 60.0))
	var say_car: Label3D = game.bubbles.track(game.make_tag("", 2.6, Color.WHITE, 0.0075, 60.0))
	me.add_child(say_me)
	cn.add_child(say_car)
	for x in me.get_children() + cn.get_children():
		if x is Label3D and x.has_meta("nm"):
			x.set_meta("lvl", q["lvl"])
	q["bub"] = [say_me, say_car]
	q["say"] = 0.0
	q["act"] = ""
	q["act_t"] = 0.0
	q["t"] = randf() * 9.0
	q["fem"] = look["g"] == "f"
	q["kind"] = car["k"]
	# مكان راكب التكسي أو صندوق الماطور مو إلنا
	q["npc"] = car["job"] == "taxi" or (car["job"] == "box" and Cars.TWO.has(car["k"]))
	me.visible = false
	cn.visible = false
	game.add_child(me)
	game.add_child(cn)
	q["me"] = me
	q["car"] = cn
	q["snap"] = true
	players[id] = q
	if is_new:
		game.toast(q["n"] + (" دخلت المدينة" if q["fem"] else " دخل المدينة"))
		game.music.tell(id)
	game.member(str(d.get("id", "")).substr(0, 16), q["n"], clampi(int(d.get("lvl", 1)), 1, 9999))
	changed.emit()


# ============ الحركة ============

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pos(a: PackedFloat32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if a.size() != 23 or not players.has(id):
		return
	for x in a:
		if not is_finite(x):
			return
	players[id]["s"] = a
	players[id]["age"] = 0.0


# عمود ضوا انضرب
func post(i: int, h: float, sp: float) -> void:
	if online() and not players.is_empty():
		_post.rpc(i, h, sp)


@rpc("any_peer", "call_remote", "reliable")
func _post(i: int, h: float, sp: float) -> void:
	if players.has(multiplayer.get_remote_sender_id()) and is_finite(h) and is_finite(sp):
		game.posts.hit_from_net(i, h, clampf(sp, 0.0, 90.0))


@rpc("any_peer", "call_remote", "reliable")
func _horn() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if players.has(id) and where(id).distance_to(game.pos2()) < 90.0:
		game.sounds.hit("horn", 0.9)


# سلام أو كلام ينشاف فوق راس اللاعب عند الكل
func say(act: String, t: String) -> void:
	if online():
		_say.rpc(ACTS.find(act), t)


@rpc("any_peer", "call_remote", "reliable")
func _say(a: int, t: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var q: Dictionary = players[id]
	for l in q["bub"]:
		if is_instance_valid(l):
			l.text = t.substr(0, 60)
	q["say"] = 3.2
	game.sounds.hum(q["fem"], where(id).distance_to(game.pos2()), t, q["n"])
	if a >= 0 and a < ACTS.size():
		q["act"] = ACTS[a]
		q["act_t"] = 2.4


# رسالة مكتوبة: تظهر فوق راسه وبسجل الدردشة عند الكل
func chat(t: String) -> void:
	if online():
		_chat.rpc(t)


@rpc("any_peer", "call_remote", "reliable")
func _chat(raw: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	var t: String = raw.substr(0, 80).replace("\n", " ").strip_edges()
	if not players.has(id) or t == "":
		return
	var q: Dictionary = players[id]
	for l in q["bub"]:
		if is_instance_valid(l):
			l.text = t
	q["say"] = 6.0
	q["act"] = "talk"
	q["act_t"] = 2.0
	game.sounds.hum(q["fem"], where(id).distance_to(game.pos2()), t, q["n"])
	game.chat_log(q["n"], t)


func lot_sold(i: int) -> void:
	if online():
		_lot.rpc(i)


@rpc("any_peer", "call_remote", "reliable")
func _lot(i: int) -> void:
	if i >= 0 and i < 18:
		game.trade.sold(i)


func new_day(sd: int) -> void:
	if state == "host":
		_day.rpc(sd)


@rpc("authority", "call_remote", "reliable")
func _day(sd: int) -> void:
	game.trade.new_day(absi(sd))


# رغوة الغسل على سيارتي يشوفها الكل: ثمان جهات، وقائمة فارغة تشيلها
func foam(v: Array) -> void:
	if online() and not players.is_empty():
		_foam.rpc(PackedFloat32Array(v))


@rpc("any_peer", "call_remote", "reliable")
func _foam(v: PackedFloat32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not players.has(id) or v.size() > 8:
		return
	var q: Dictionary = players[id]
	if v.size() < 8:
		game.wash.end_foam(q.get("foam", []))
		q["foam"] = []
		return
	if q.get("foam", []).is_empty() or q.get("foam_car") != q["car"]:
		q["foam_car"] = q["car"]
		q["foam"] = game.wash.make_foam(q["car"], q["kind"])
	game.wash.set_foam(q["foam"], Array(v), q["car"])


func horn() -> void:
	if online():
		_horn.rpc()


@rpc("authority", "call_remote", "reliable")
func _sky(h: float, w: int, dn: int) -> void:
	game.days = maxi(0, dn)
	game.hour = fposmod(h, 24.0)
	game.weather = clampi(w, 0, game.WEATHER.size() - 1)


func where(id: int) -> Vector2:
	var s: PackedFloat32Array = players[id]["s"]
	if s.size() < 16:
		return Vector2(-9999, -9999)
	return Vector2(s[0], s[1])


# سيارة هذا اللاعب وين واگفة
func car_at(id: int) -> Vector2:
	var s: PackedFloat32Array = players[id]["s"]
	if s.size() < 16:
		return Vector2(-9999, -9999)
	return Vector2(s[6], s[7])


# المحل الي يم هذا اللاعب
func shop_of(id: int) -> int:
	var s: PackedFloat32Array = players[id]["s"]
	return int(s[11]) if s.size() >= 16 else 0


# سيارة لاعب ثاني كدوائر حتى نصطدم بيها على قد حجمها
func car_boxes() -> Array:
	var out: Array = []
	for id in players:
		var n: Node3D = players[id]["car"]
		if n.visible:
			var d: Dictionary = Cars.DATA[players[id]["kind"]]
			out.append([n.position.x, n.position.z, n.rotation.y, d["l"], d["w"], float(players[id]["s"][4]) if players[id]["s"].size() > 4 and players[id]["s"][3] > 0.5 else 0.0, players[id]["kind"]])
		var gh: Variant = players[id].get("ghost")
		if is_instance_valid(gh):
			var e: Dictionary = Cars.DATA[players[id]["gk"]]
			out.append([gh.position.x, gh.position.z, gh.rotation.y, e["l"], e["w"]])
	return out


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
			_failed()
	elif state == "find":
		find_t -= dt
		if find_t <= 0.0:
			host()
	if not online():
		return
	send_t -= dt
	if send_t <= 0.0 and not players.is_empty():
		send_t = 0.08
		var p: Vector2 = game.pos2()
		var ps: PackedFloat32Array = PackedFloat32Array([p.x, p.y, game.heading(), 1.0 if game.in_car else 0.0, game.v, game.steer, game.car_x, game.car_z, game.car_h, float(maxi(0, POSES.find(game.pose_now()))), (0.0 if game.wash.hold == "" else (1.0 if game.wash.hold == "water" else 2.0) * (1.0 if game.wash.spraying else -1.0)), float(0 if game.shops.cur.is_empty() else game.city.place_no(game.shops.cur["p"]["id"])), game.door_k, game.seat_k, game.brake_k, game.pas_door, game.lift, game.stand, game.me_node.beat if game.me_pose.begins_with("d") else 0.0, game.rides.code(), game.me_abs(), game.lamp(), game.car_gy])
		if game.rides.on_boat():
			ps[4] = game.rides.bv
		elif game.rides.shown():
			var cb: Array = game.rides.cab_state()
			ps[3] = 0.0
			ps[4] = cb[0]
			ps[5] = cb[1]
			ps[6] = cb[2]
			ps[7] = cb[3]
			ps[8] = cb[4]
			ps[16] = 0.0
			ps[17] = 0.0
		_pos.rpc(ps)
	if state == "host":
		sky_t -= dt
		if not players.is_empty():
			alone_t = 12.0
		else:
			alone_t -= dt
		if sky_t <= 0.0 and not players.is_empty():
			sky_t = 2.0
			_sky.rpc(game.hour, game.weather, game.days)
	for id in players:
		players[id]["id"] = id
		_move(players[id], dt)


func _move(q: Dictionary, dt: float) -> void:
	var s: PackedFloat32Array = q["s"]
	if s.size() < 16:
		return
	q["age"] = float(q["age"]) + dt
	var me: Node3D = q["me"]
	var cn: Node3D = q["car"]
	var ride_c: int = int(s[19]) if s.size() > 19 else 0
	# زبون تكسي: السيارة بسايقها، واللاعب يصعد ورا
	var taxi: bool = ride_c >= 10 and q["kind"] == "taxi"
	var inside: bool = s[3] > 0.5 or taxi
	cn.visible = true
	var hung: bool = game.buddy.is_towed(q["id"])
	var ride: Array = game.buddy.ride_of(q["id"])
	me.visible = not inside or taxi
	cn.get_meta("driver").visible = inside
	var k: float = 1.0 if q["snap"] else 1.0 - exp(-10.0 * dt)
	q["snap"] = false
	var ahead: float = s[4] * minf(q["age"], 0.3) if inside or hung else 0.0
	var goal := Vector3(s[6] + sin(s[8]) * ahead, (s[22] if s.size() > 22 else 0.0), s[7] + cos(s[8]) * ahead)
	if cn.position.distance_to(goal) > 25.0:
		cn.position = goal
	cn.position = cn.position.lerp(goal, k)
	cn.rotation.y = lerp_angle(cn.rotation.y, s[8], k)
	q["spin"] = float(q["spin"]) + (s[4] * dt / float(cn.get_meta("r")) if inside or hung else 0.0)
	cn.rotation.z = lerpf(cn.rotation.z, Cars.roll(cn, q["spin"], s[5], s[4], inside or hung), k)
	Cars.stunt(cn, lerpf(float(q.get("lift", 0.0)), s[16], k), lerpf(float(q.get("stand", 0.0)), s[17], k))
	q["lift"] = lerpf(float(q.get("lift", 0.0)), s[16], k)
	q["stand"] = lerpf(float(q.get("stand", 0.0)), s[17], k)
	Cars.sway(cn, (s[4] - float(q.get("pv", s[4]))) / maxf(dt, 0.001), s[4] * s[5] * 0.5, dt)
	q["pv"] = s[4]
	Cars.lights(cn, s[21] if inside else 0.0, s[14] if inside else 0.0)
	var dn: String = Cars.door_name(cn, true)
	for q0 in cn.get_meta("doors", {}):
		Cars.door(cn, q0, 0.0)
	if dn != "":
		var pd: String = Cars.door_name(cn, false)
		var own: float = s[12] if ride.is_empty() and not taxi else 0.0
		Cars.door(cn, dn, maxf(own, s[15] if pd == dn else 0.0))
		if pd != "" and pd != dn:
			Cars.door(cn, pd, s[15])
	q["t"] = float(q["t"]) + dt
	if q["say"] > 0.0:
		q["say"] = float(q["say"]) - dt
		if q["say"] <= 0.0:
			for l in q["bub"]:
				l.text = ""
	_jet(q, 0 if inside else maxi(0, int(s[10])), s)
	game.wash.friend_hose(q, 0 if inside or not ride.is_empty() else absi(int(s[10])), s, dt)
	if inside and not taxi:
		return
	var ps: String = POSES[clampi(int(s[9]), 0, POSES.size() - 1)]
	# مسدس الرش بيد صاحبك
	if ps == "hold" and not is_instance_valid(q.get("gun")):
		q["gun"] = game.wash.make_gun()
		q["gun"].position = Vector3(0.03, 1.27, 0.34)
		me.add_child(q["gun"])
	elif ps != "hold" and is_instance_valid(q.get("gun")):
		q["gun"].queue_free()
		q["gun"] = null
	var g2 := Vector3(s[0], s[20] if ps != "sit" and ps != "eat" else game.sit_y(s[0], s[1]), s[1])
	if me.position.distance_to(g2) > 25.0:
		me.position = g2
	# راكب ويه واحد: مكانه يجي من مقعده
	if not ride.is_empty() and (s[13] > 0.0 or float(game.buddy.bk.get(q["id"], 0.0)) > 0.01):
		q["on"] = true
		return
	if taxi:
		var tq: Node3D = cn.get_meta("seats")[clampi(ride_c - 10, 0, cn.get_meta("seats").size() - 1)]
		Cars.door(cn, tq.door, maxf(s[12], Cars.door_goal(cn, tq.door)))
		q["tk"] = lerpf(float(q.get("tk", 0.0)), s[13], minf(1.0, dt * 14.0)) if s[13] > 0.0 else 0.0
		if s[13] > 0.0:
			q["on"] = true
			if s[13] >= 1.0 and q["tk"] > 0.97:
				me.seat_in(tq)
			else:
				me.board(tq, q["tk"], g2, s[2])
			return
	# يصعد أو ينزل من سيارته
	var in_k: float = clampf(s[13], 0.0, 1.0)
	if in_k > 0.0 and ride.is_empty() and not taxi:
		q["bk"] = lerpf(float(q.get("bk", 0.0)), in_k, minf(1.0, dt * 14.0))
		me.board(cn.get_meta("driver"), q["bk"], g2, s[2])
		q["on"] = true
		return
	if q.get("on", false):
		q["on"] = false
		q["bk"] = 0.0
		me.off_board()
		me.position = g2
	var step: float = Vector2(me.position.x - g2.x, me.position.z - g2.z).length() * k
	me.position = me.position.lerp(g2, k)
	me.rotation.y = lerp_angle(me.rotation.y, s[2], k)
	q["walk"] = float(q["walk"]) + step * 2.1
	if ps.begins_with("j") and not str(q.get("ps", "")).begins_with("j"):
		me.hop(ps == "j1")
	q["ps"] = ps
	if ride_c > 0 and ride_c < 10:
		Cars.pose(me, "sit", q["t"])
	elif ps == "down" or me.rag != null:
		# طايح: نفس الوگعة، وبعدها يگوم
		Cars.pose(me, "down" if ps == "down" else "idle", q["t"])
	elif step > 0.012:
		Cars.walk(me, q["walk"], 0.75, ps == "hold")
	elif q["act_t"] > 0.0:
		q["act_t"] = float(q["act_t"]) - dt
		Cars.pose(me, q["act"], q["t"])
	elif ps.begins_with("i"):
		me.dance_on(6 + int(ps.substr(1)))
	elif ps.begins_with("d"):
		me.dance_on(int(ps.substr(1)))
		# نفس الدگة عند الكل
		var off: float = s[18] + float(q["age"]) - me.beat
		me.beat += off if absf(off) > 0.5 else off * minf(1.0, dt * 3.0)
	else:
		Cars.pose(me, ps if ps != "" else "idle", q["t"])


# ماي الصوندة عند الباقين
func _jet(q: Dictionary, kind: int, s: PackedFloat32Array) -> void:
	if q.get("jk", 0) != kind:
		q["jk"] = kind
		if is_instance_valid(q.get("jet")):
			q["jet"].queue_free()
		q["jet"] = null
		if kind > 0:
			q["jet"] = game.shops.fx("water" if kind == 1 else "foam", Vector3.ZERO, Color(0.82, 0.94, 1.0, 0.75) if kind == 1 else Color.WHITE, 0.0)
	if is_instance_valid(q.get("jet")):
		q["jet"].position = Vector3(s[0] + sin(s[2]) * 1.1, 1.38 + s[20], s[1] + cos(s[2]) * 1.1)
		q["jet"].rotation.y = s[2]


# ============ البحث عن عوالم ============

func _find(dt: float) -> void:
	while udp != null and udp.get_available_packet_count() > 0:
		var txt: String = udp.get_packet().get_string_from_utf8()
		var ip: String = udp.get_packet_ip()
		var port: int = udp.get_packet_port()
		if txt == HELLO:
			if state == "host":
				udp.set_dest_address(ip, port)
				udp.put_packet(JSON.stringify({"mazad": Version.BUILD, "n": game.pname, "c": players.size() + 1, "w": wid, "wn": wname, "p": game.pid}).to_utf8_buffer())
			continue
		if txt.length() > 600:
			continue
		var m: Variant = JSON.parse_string(txt)
		if not (m is Dictionary) or not m.has("mazad"):
			continue
		# المدينة مليانة: ما نحاول ندخلها، نلعب وحدنا
		if state != "search" and int(m.get("c", 1)) >= MAX_PLAYERS:
			continue
		var q: Dictionary = {"n": str(m.get("n", "لاعب")).substr(0, 14), "c": int(m.get("c", 1)), "b": int(m["mazad"]), "w": str(m.get("w", "")).substr(0, 16), "wn": str(m.get("wn", "عالم")).substr(0, 18)}
		if state == "search":
			var known: bool = rooms.has(ip) and rooms[ip]["c"] == q["c"]
			rooms[ip] = q
			if not known:
				changed.emit()
		elif q["w"] == wid and q["b"] == Version.BUILD and str(m.get("p", "")) != game.pid:
			if state == "find":
				join(ip)
				return
			# اثنين فاتحين نفس العالم: الأقل ناس يلتحق بالثاني
			if state == "host" and players.is_empty() and (q["c"] > 1 or str(m.get("p", "")) < game.pid):
				join(ip)
				return
	if udp == null:
		return
	if state == "host":
		if alone_t > 0.0 or not players.is_empty():
			return
		alone_t = randf_range(12.0, 18.0)
		_fill_scan()
	# نسأل كل جهاز بالشبكة، شوية بكل إطار
	if state != "host":
		scan_t -= dt
		if scan.is_empty() and scan_t <= 0.0:
			scan_t = 1.2
			_fill_scan()
	for i in mini(24 if state != "host" else 254, scan.size()):
		udp.set_dest_address(scan.pop_back(), FIND)
		udp.put_packet(HELLO.to_utf8_buffer())


func _fill_scan() -> void:
	scan = []
	for a in addresses():
		var base: String = a.substr(0, a.rfind(".") + 1)
		for i in range(1, 255):
			scan.append(base + str(i))
