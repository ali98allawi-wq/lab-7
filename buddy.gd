extends Node
# اللعب سوا: الركوب ويه صاحبك، وسحب سيارته بالحبل

const Cars = preload("res://cars.gd")
const Rope = preload("res://rope.gd")
# الي يسحب: السيارات وراس التريلة. والي ينسحب: السيارات والماطورات، بدون الشاحنات والبايسكل
const NO_PULL := ["bike", "scooter", "chopper", "tour", "race", "tipper"]
const NO_DRAG := ["bike", "tipper", "semi"]
const LONG := 3.6

var game: Variant = null
# مقاعد كل سيارة: رقم السايق، وبيه رقم المقعد ومنو كاعد
var tables: Dictionary = {}
# "" ماشي، ask يطلب، go يروح للباب، in يصعد، sit كاعد، out ينزل
var st: String = ""
var drv: int = 0
var seat: int = 0
var t: float = 0.0
var at: Vector2 = Vector2.ZERO
var bk: Dictionary = {}
var last_kind: String = ""
# الحبال: المسحوبة ومنو يسحبها
var ropes: Dictionary = {}
var lines: Dictionary = {}
var offer: Dictionary = {}
var hint: MeshInstance3D
var hint_mat: StandardMaterial3D


func setup() -> void:
	hint = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.025
	cm.bottom_radius = 0.025
	cm.height = 1.0
	cm.radial_segments = 6
	cm.rings = 1
	hint_mat = StandardMaterial3D.new()
	hint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hint_mat.albedo_color = Color("ffc93c")
	cm.material = hint_mat
	hint.mesh = cm
	hint.visible = false
	game.add_child(hint)


func me() -> int:
	# بين ما ينقطع عالم وينفتح غيره ماكو رقم
	var p: MultiplayerPeer = multiplayer.multiplayer_peer
	if p == null or p.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return 1
	return multiplayer.get_unique_id()


# ============ الركوب سوا ============

func on() -> bool:
	return st == "in" or st == "sit" or st == "out"


func car_node() -> Node3D:
	if drv == -1:
		return game.rides.cab
	return game.net.players[drv]["car"]


func car_s() -> PackedFloat32Array:
	if drv == -1:
		return PackedFloat32Array([0, 0, 0, 0, game.rides.cv])
	return game.net.players[drv]["s"]


func speed() -> float:
	if drv == -1:
		return game.rides.cv if on() else 0.0
	return car_s()[4] if on() and game.net.players.has(drv) and car_s().size() >= 16 else 0.0


# منو وياه هذا اللاعب: [السايق، المقعد] أو فارغ
# السايق موجود؟ -1 يعني تكسي مأجّره
func live() -> bool:
	return game.rides.cab != null if drv == -1 else game.net.players.has(drv)


func kind() -> String:
	return "taxi" if drv == -1 else game.net.players[drv]["kind"]


# زبون التكسي: أقرب باب من الأبواب الي ورا
func board_cab() -> void:
	if st != "" or game.rides.cab == null:
		return
	drv = -1
	var cn: Node3D = game.rides.cab
	var l: Array = cn.get_meta("seats")
	var best: float = 1000.0
	for i in l.size():
		if i == 0 and l.size() > 1:
			continue
		var d: float = _stand(cn, i).distance_to(Vector2(game.me_x, game.me_z))
		if d < best:
			best = d
			seat = i
	st = "go"
	t = 0.0
	_walk_there()


func ride_of(id: int) -> Array:
	for d in tables:
		for k in tables[d]:
			if tables[d][k] == id:
				return [d, k]
	return []


func seats_left(id: int) -> Array:
	var out: Array = []
	if not game.net.players.has(id):
		return out
	var q: Dictionary = game.net.players[id]
	var l: Array = q["car"].get_meta("seats", [])
	for i in l.size():
		if not tables.get(id, {}).has(i) and not (q.get("npc", false) and l[i].back):
			out.append(i)
	return out


# أقرب صاحب نگدر نركب وياه
func find() -> Dictionary:
	if st != "" or game.in_car or game.me_pose != "" or not game.me_path.is_empty() or not game.ent.is_empty() or game.wash.hold != "" or game.shops.inside or game.hotel.in_room():
		return {}
	var p := Vector2(game.me_x, game.me_z)
	var best: Dictionary = {}
	var bd: float = 1000.0
	for id in game.net.players:
		var s: PackedFloat32Array = game.net.players[id]["s"]
		if s.size() < 16 or s[3] < 0.5 or absf(s[4]) > 1.2 or not ride_of(id).is_empty():
			continue
		var d: float = p.distance_to(Vector2(s[6], s[7]))
		if d > 2.6 + float(Cars.DATA[game.net.players[id]["kind"]]["l"]) or d > bd or seats_left(id).is_empty():
			continue
		bd = d
		best = {"id": id, "d": d}
	return best


# زر الصعود والنزول. يرجع true إذا إحنا الي تصرفنا
func press() -> bool:
	if st == "sit" and drv == -1:
		game.rides.ask_out()
		return true
	if st == "sit":
		if absf(speed()) > 3.0:
			game.toast("خلي صاحبك يوگف أول")
			return true
		st = "out"
		t = 0.0
		return true
	if st == "ask" or st == "go":
		quit()
		game.me_path = []
		return true
	if st != "":
		return true
	var f: Dictionary = find()
	if f.is_empty() or f["d"] > Vector2(game.me_x - game.car_x, game.me_z - game.car_z).length():
		return false
	# أقرب مقعد فارغ إلي
	drv = f["id"]
	var cn: Node3D = car_node()
	var best: float = 1000.0
	for i in seats_left(drv):
		var q: Vector2 = _stand(cn, i)
		var d: float = q.distance_to(Vector2(game.me_x, game.me_z))
		if d < best:
			best = d
			seat = i
	st = "ask"
	t = 0.0
	_ask.rpc_id(drv, seat)
	return true


# مكان الوگفة يم باب المقعد
func _stand(cn: Node3D, i: int) -> Vector2:
	var q: Node3D = cn.get_meta("seats")[i]
	var h: float = cn.rotation.y
	var x: float = q.stand.x
	var z: float = q.stand.y
	return Vector2(cn.position.x + cos(h) * x + sin(h) * z, cn.position.z - sin(h) * x + cos(h) * z)


@rpc("any_peer", "call_remote", "reliable")
func _ask(i: int) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not game.net.players.has(id):
		return
	var l: Array = game.car_node.get_meta("seats", [])
	var mine: Dictionary = tables.get(me(), {})
	var near: bool = game.net.where(id).distance_to(Vector2(game.car_x, game.car_z)) < 12.0
	if i < 0 or i >= l.size() or mine.has(i) or not ride_of(id).is_empty() or absf(game.v) > 1.5 or not game.in_car or on() or not near or (l[i].back and game.jobs.uses_back()):
		_no.rpc_id(id)
		return
	mine[i] = id
	tables[me()] = mine
	_send_table()
	game.toast(game.net.players[id]["n"] + (" تركب وياك" if game.net.players[id]["fem"] else " يركب وياك"))


@rpc("any_peer", "call_remote", "reliable")
func _no() -> void:
	if st == "ask" and multiplayer.get_remote_sender_id() == drv:
		st = ""
		game.toast("المقعد مو فارغ، أو السيارة تتحرك")


@rpc("any_peer", "call_remote", "reliable")
func _bye() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	var mine: Dictionary = tables.get(me(), {})
	for k in mine.keys():
		if mine[k] == id:
			mine.erase(k)
	_send_table()


func _send_table() -> void:
	if not game.net.online():
		return
	_table.rpc(_flat())


func _flat() -> PackedInt32Array:
	var a := PackedInt32Array()
	var mine: Dictionary = tables.get(me(), {})
	for k in mine:
		a.append_array(PackedInt32Array([k, mine[k]]))
	return a


@rpc("any_peer", "call_remote", "reliable")
func _table(a: PackedInt32Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if a.size() > 6 or a.size() % 2 != 0:
		return
	var d: Dictionary = {}
	for i in range(0, a.size(), 2):
		if a[i] >= 0 and a[i] < 3:
			d[a[i]] = a[i + 1]
	tables[id] = d
	if drv != id or st == "":
		return
	var have: bool = d.get(seat, 0) == me()
	if have and st == "ask":
		st = "go"
		t = 0.0
		_walk_there()
	elif not have and st != "ask":
		_fall()


# واحد دخل العالم: يعرف منو كاعد وين ومنو مسحوب
func hello(id: int) -> void:
	if not tables.get(me(), {}).is_empty():
		_table.rpc_id(id, _flat())
	if ropes.has(me()):
		_rope.rpc_id(id, me(), ropes[me()], true)


func _walk_there() -> void:
	var cn: Node3D = car_node()
	var to: Vector2 = _stand(cn, seat)
	var d: Dictionary = Cars.DATA[kind()]
	game.me_path = []
	var c := Vector2(cn.position.x, cn.position.z)
	var h: float = cn.rotation.y
	var side := Vector2(cos(h), -sin(h))
	var front := Vector2(sin(h), cos(h))
	var rel := Vector2(game.me_x, game.me_z) - c
	var sx: float = signf((to - c).dot(side))
	if rel.dot(side) * sx < 0.4:
		var ez: float = (float(d["l"]) + 0.8) * (1.0 if rel.dot(front) >= 0.0 else -1.0)
		for e in [-float(d["side"]) * sx, float(d["side"]) * sx]:
			var w: Vector2 = c + side * e + front * ez
			game.me_path.append([w.x, w.y])
	game.me_path.append([to.x, to.y])
	at = to
	game.me_after = func() -> void:
		if st == "go":
			st = "in"
			t = 0.0


# يعوف المقعد
func quit() -> void:
	if st != "" and game.net.players.has(drv):
		_bye.rpc_id(drv)
	_reset()


func _reset() -> void:
	st = ""
	drv = 0
	game.seat_k = 0.0
	game.door_k = 0.0
	if is_instance_valid(game.me_node):
		game.me_node.off_board()


# السايق طلع أو بدّل سيارته: الراكب يوگف بمكانه
func _fall() -> void:
	if on():
		var h: float = game.heading()
		game.me_x += cos(h) * 2.2
		game.me_z -= sin(h) * 2.2
		var q: Vector3 = game._hit(game.me_x, game.me_z, 0.4, 1)
		game.me_x += q.x
		game.me_z += q.y
		game.me_h = h
	elif st == "go":
		game.me_path = []
		game.me_after = Callable()
	_reset()


# صاحبي يصعد أو ينزل: السيارة تنتظره
func held() -> bool:
	for k in tables.get(me(), {}):
		var id: int = tables[me()][k]
		if game.net.players.has(id):
			var s: PackedFloat32Array = game.net.players[id]["s"]
			if s.size() >= 16 and ((s[13] > 0.0 and s[13] < 1.0) or s[12] > 0.0):
				return true
	return false


func left(id: int) -> void:
	tables.erase(id)
	var mine: Dictionary = tables.get(me(), {})
	var cut: bool = false
	for k in mine.keys():
		if mine[k] == id:
			mine.erase(k)
			cut = true
	if cut:
		_send_table()
	if drv == id and st != "":
		_fall()
	for b in ropes.keys():
		if b == id or ropes[b] == id:
			_untie(b)


# انقطع الاتصال كله
func clear() -> void:
	if st != "":
		_fall()
	tables = {}
	for b in ropes.keys():
		_untie(b)


# سيارتي تبدلت: الي وياي ينزلون والحبل ينفك
func fit() -> void:
	var k: String = game.my_car()["k"]
	if k == last_kind:
		return
	last_kind = k
	if not tables.get(me(), {}).is_empty():
		tables[me()] = {}
		_send_table()
	for b in ropes.keys():
		if b == me() or ropes[b] == me():
			_tie_all(b, ropes[b], false)


# مراحل الراكب. true إذا الحركة عندنا
func step(dt: float) -> bool:
	if st == "":
		return false
	if not live():
		_fall()
		return false
	t += dt
	if st == "ask":
		if t > 3.0:
			quit()
		return false
	var cn: Node3D = car_node()
	var l: Array = cn.get_meta("seats", [])
	if seat >= l.size():
		quit()
		return false
	if st == "go":
		if absf(car_s()[4]) > 1.5 or t > 15.0 or at.distance_to(_stand(cn, seat)) > 0.8:
			game.me_path = []
			game.me_after = Callable()
			quit()
			game.toast("السيارة تحركت")
		return false
	var q: Node3D = l[seat]
	var g: Dictionary = Cars.times(q)
	at = _stand(cn, seat)
	game.v = 0.0
	game.me_v = 0.0
	match st:
		"in":
			var to: float = atan2(cn.position.x - game.me_x, cn.position.z - game.me_z)
			if game.seat_k <= 0.0:
				game.me_h = lerp_angle(game.me_h, to if q.door != "" else cn.rotation.y, minf(1.0, dt * 9.0))
			game.me_node.grab = q.door != "" and t > 0.15 and t < 0.4
			if q.door != "" and t > 0.35 and game.door_k == 0.0 and t < g["a"]:
				game.door_k = 1.0
				game.sounds.hit("door", 1.25)
			game.seat_k = clampf((t - float(g["a"])) / float(g["d"]), 0.0, 1.0)
			if game.seat_k >= 1.0:
				st = "sit"
				if q.door != "":
					game.door_k = 0.0
					game.sounds.hit("door")
		"sit":
			game.seat_k = 1.0
		"out":
			if q.door != "" and game.door_k == 0.0 and t < 0.2:
				game.door_k = 1.0
				game.sounds.hit("door", 1.25)
			var o0: float = 0.45 if q.door != "" else 0.1
			game.seat_k = clampf(1.0 - (t - o0) / float(g["d"]), 0.0, 1.0)
			if game.seat_k <= 0.0:
				var past: float = t - o0 - float(g["d"])
				game.me_h = lerp_angle(game.me_h, atan2(cn.position.x - at.x, cn.position.z - at.y), minf(1.0, dt * 9.0))
				game.me_node.grab = q.door != "" and past < 0.5
				if q.door != "" and past > 0.25 and game.door_k > 0.0:
					game.door_k = 0.0
					game.sounds.hit("door")
				if past > (0.7 if q.door != "" else 0.05):
					game.me_x = at.x
					game.me_z = at.y
					quit()
					return true
			else:
				game.me_h = cn.rotation.y
	if st == "sit":
		game.me_x = cn.position.x
		game.me_z = cn.position.z
		game.me_h = cn.rotation.y
	else:
		game.me_x = at.x
		game.me_z = at.y
	return true


# نحط الركاب بمقاعدهم بعد ما كل السيارات تاخذ مكانها، ونحرك أبوابهم
func place(dt: float) -> void:
	var rch: Dictionary = {}
	for d in tables:
		var mine: bool = d == me()
		if not mine and not game.net.players.has(d):
			continue
		var cn: Node3D = game.car_node if mine else game.net.players[d]["car"]
		var l: Array = cn.get_meta("seats", [])
		for k in tables[d]:
			var id: int = tables[d][k]
			if k >= l.size():
				continue
			var q: Node3D = l[k]
			var man: Node3D = null
			var sk: float = 0.0
			var dk: float = 0.0
			var h: float = 0.0
			if id == me():
				if not on():
					continue
				man = game.me_node
				sk = game.seat_k
				dk = game.door_k
				h = game.me_h
			elif game.net.players.has(id):
				var s: PackedFloat32Array = game.net.players[id]["s"]
				if s.size() < 16:
					continue
				man = game.net.players[id]["me"]
				dk = s[12]
				h = s[2]
				if s[13] <= 0.0:
					bk[id] = 0.0
					if dk <= 0.0:
						continue
				bk[id] = move_toward(lerpf(float(bk.get(id, 0.0)), s[13], minf(1.0, dt * 14.0)), s[13], dt * 0.2)
				sk = bk[id]
			else:
				continue
			if q.door != "":
				Cars.door(cn, q.door, maxf(dk, Cars.door_goal(cn, q.door)))
			if sk >= 0.999:
				man.seat_in(q)
			elif sk > 0.0:
				var sp: Vector2 = _stand(cn, k)
				man.board(q, sk, Vector3(sp.x, game.foot_y(sp, ""), sp.y), h)
			if q.door != "":
				rch[man] = [cn, q.door]
	if drv == -1 and on() and live():
		var tn: Node3D = game.rides.cab
		var tq: Node3D = tn.get_meta("seats")[seat]
		Cars.door(tn, tq.door, maxf(game.door_k, Cars.door_goal(tn, tq.door)))
		if game.seat_k >= 0.999:
			game.me_node.seat_in(tq)
		elif game.seat_k > 0.0:
			var tp: Vector2 = _stand(tn, seat)
			game.me_node.board(tq, game.seat_k, Vector3(tp.x, game.foot_y(tp, ""), tp.y), game.me_h)
		rch[game.me_node] = [tn, tq.door]
	# أبواب سيارات الباقين، والإيد الي عليها
	for id in game.net.players:
		var o: Dictionary = game.net.players[id]
		var c2: Node3D = o["car"]
		Cars.door_step(c2, dt)
		var s2: PackedFloat32Array = o["s"]
		if s2.size() < 16:
			continue
		var hn: Vector3 = Cars.hand_on(c2, Cars.door_name(c2, true))
		c2.get_meta("driver").reach = hn if s2[3] > 0.5 else Vector3.INF
		if not rch.has(o["me"]):
			o["me"].reach = hn if s2[3] < 0.5 and s2[13] < 0.12 and s2[12] > 0.0 else Vector3.INF
	for m2 in rch:
		m2.reach = Cars.hand_on(rch[m2][0], rch[m2][1])


# ============ الحبل ============

static func can(puller: String, towed: String) -> bool:
	return not NO_PULL.has(puller) and not NO_DRAG.has(towed)


func towed() -> bool:
	return ropes.has(me())


func pulling() -> bool:
	return ropes.values().has(me())


func is_towed(id: int) -> bool:
	return ropes.has(id)


# طرف السيارة الي يتربط بيه الحبل: قدّام للمسحوبة وورا للساحبة
func hook(id: int, front: bool) -> Vector3:
	var n: Node3D = game.car_node if id == me() else game.net.players[id]["car"]
	var k: String = game.my_car()["k"] if id == me() else game.net.players[id]["kind"]
	var d: Dictionary = Cars.DATA[k]
	var z: float = float(d.get("off", 0.0)) + (float(d["l"]) - 0.12) * (1.0 if front else -1.0)
	var y: float = 0.42
	if Cars.TWO.has(k):
		y = 0.62
		z = float(d["l"]) * 0.78
	elif k == "semi":
		y = 0.85
	return n.position + Vector3(sin(n.rotation.y) * z, y, cos(n.rotation.y) * z)


func _kind(id: int) -> String:
	return game.my_car()["k"] if id == me() else game.net.players[id]["kind"]


func _fits(a: int, b: int) -> bool:
	if not can(_kind(a), _kind(b)) or ropes.has(b) or ropes.has(a) or ropes.values().has(a) or ropes.values().has(b):
		return false
	var ra: Vector3 = hook(a, false)
	var fb: Vector3 = hook(b, true)
	if ra.distance_to(fb) > 4.2:
		return false
	var na: Node3D = game.car_node if a == me() else game.net.players[a]["car"]
	var nb: Node3D = game.car_node if b == me() else game.net.players[b]["car"]
	var to: Vector3 = (na.position - nb.position)
	to.y = 0.0
	to = to.normalized()
	return to.dot(Vector3(sin(na.rotation.y), 0, cos(na.rotation.y))) > 0.7 and to.dot(Vector3(sin(nb.rotation.y), 0, cos(nb.rotation.y))) > 0.6


# يندور كل شوية: أكو سيارتين واگفات صح ويگدرون يرتبطون؟
func look() -> void:
	offer = {}
	if game.mode != "play" or on() or not game.net.online():
		return
	for b in ropes:
		if b == me() or ropes[b] == me():
			offer = {"a": ropes[b], "b": b, "tied": true}
			return
	if absf(game.v) > 1.5:
		return
	if not game.in_car and Vector2(game.me_x - game.car_x, game.me_z - game.car_z).length() > 9.0:
		return
	for id in game.net.players:
		var s: PackedFloat32Array = game.net.players[id]["s"]
		if s.size() < 16 or absf(s[4]) > 1.5:
			continue
		if game.in_car and _fits(me(), id):
			offer = {"a": me(), "b": id, "tied": false}
			return
		if s[3] > 0.5 and _fits(id, me()):
			offer = {"a": id, "b": me(), "tied": false}
			return


func button() -> String:
	if offer.is_empty():
		return ""
	return "افلت الحبل" if offer["tied"] else "اربط الحبل"


func tap() -> void:
	look()
	if offer.is_empty():
		return
	var on_now: bool = not offer["tied"]
	game.sounds.hit("click", 0.6)
	_tie_all(offer["b"], offer["a"], on_now)
	var other: int = offer["a"] if offer["b"] == me() else offer["b"]
	var nm: String = game.net.players[other]["n"] if game.net.players.has(other) else "صاحبك"
	if on_now:
		game.toast("انربط الحبل، %s يسحبك" % nm if offer["b"] == me() else "انربط الحبل، اسحب على كيفك")
	else:
		game.toast("انفك الحبل")
	look()


func _tie_all(b: int, a: int, yes: bool) -> void:
	if game.net.online():
		_rope.rpc(b, a, yes)
	if yes:
		ropes[b] = a
	else:
		_untie(b)


@rpc("any_peer", "call_remote", "reliable")
func _rope(b: int, a: int, yes: bool) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if id != a and id != b or a == b:
		return
	if not yes:
		if ropes.get(b, 0) == a:
			_untie(b)
			if me() == a or me() == b:
				game.toast("انفك الحبل")
		return
	if (a != me() and not game.net.players.has(a)) or (b != me() and not game.net.players.has(b)) or not can(_kind(a), _kind(b)):
		return
	ropes[b] = a
	if me() == a or me() == b:
		game.sounds.hit("click", 0.6)
		game.toast("انربط الحبل، اسحب على كيفك" if me() == a else "انربط الحبل، %s يسحبك" % game.net.players[a]["n"])


func _untie(b: int) -> void:
	ropes.erase(b)
	if lines.has(b):
		lines[b].queue_free()
		lines.erase(b)


# فيزياء السيارة المسحوبة. تتنادى من السياقة قبل ما تتحرك. ترجع اتجاه الستيرن
func drag(dt: float) -> float:
	var a: int = ropes[me()]
	if not game.net.players.has(a):
		return 0.0
	var ra: Vector3 = hook(a, false)
	var f: Vector3 = hook(me(), true)
	var d := Vector2(ra.x - f.x, ra.z - f.z)
	var l: float = d.length()
	if l > LONG + 7.0:
		_tie_all(me(), a, false)
		game.toast("انقطع الحبل")
		return 0.0
	var dir: Vector2 = d / maxf(l, 0.01)
	var fw := Vector2(sin(game.car_h), cos(game.car_h))
	var s: PackedFloat32Array = game.net.players[a]["s"]
	var av: Vector2 = Vector2(sin(s[8]), cos(s[8])) * s[4]
	var along: float = fw.dot(dir)
	var more: float = l - LONG
	if more > 0.0:
		# الحبل نابض قوي ويخمد فرق السرعة
		var pull: float = clampf(more * 26.0 + maxf(0.0, av.dot(dir) - game.v * along) * 5.0, 0.0, 26.0)
		game.v += pull * along * dt
		if more > 0.9:
			game.car_x += dir.x * (more - 0.9) * minf(1.0, dt * 9.0)
			game.car_z += dir.y * (more - 0.9) * minf(1.0, dt * 9.0)
	elif more < -LONG * 0.35 and game.v > 0.0:
		# قربت من الساحبة: بريك حتى ما تضربها
		game.v = maxf(0.0, game.v - (11.0 + 9.0 * (-more - LONG * 0.35)) * dt)
	if l < 0.8:
		return 0.0
	return clampf(-wrapf(atan2(dir.x, dir.y) - game.car_h, -PI, PI) * 1.7, -1.0, 1.0)


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	for b in ropes.keys():
		var a: int = ropes[b]
		if (a != me() and not game.net.players.has(a)) or (b != me() and not game.net.players.has(b)):
			_untie(b)
			continue
		if not lines.has(b):
			var r: Node3D = Rope.new()
			r.setup(20, 0.032, Color("e2b04a"), true)
			game.add_child(r)
			r.length = LONG
			var ends: Array = []
			for i in 2:
				var m := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.035
				tm.outer_radius = 0.075
				tm.rings = 12
				tm.ring_segments = 6
				var sm := StandardMaterial3D.new()
				sm.albedo_color = Color("5b646b")
				sm.metallic = 0.6
				sm.roughness = 0.35
				tm.material = sm
				m.mesh = tm
				m.top_level = true
				r.add_child(m)
				ends.append(m)
			r.set_meta("ends", ends)
			lines[b] = r
		var ln: Node3D = lines[b]
		var p0: Vector3 = hook(a, false)
		var p1: Vector3 = hook(b, true)
		ln.length = LONG
		ln.pull(p0, p1, dt)
		ln.get_meta("ends")[0].position = p0
		ln.get_meta("ends")[1].position = p1
	# خط التنبيه قبل الربط
	var show: bool = not offer.is_empty() and not offer["tied"] and game.dialog == null and (offer["a"] == me() or game.net.players.has(offer["a"])) and (offer["b"] == me() or game.net.players.has(offer["b"]))
	hint.visible = show
	if show:
		var x0: Vector3 = hook(offer["a"], false)
		var x1: Vector3 = hook(offer["b"], true)
		var e: Vector3 = x1 - x0
		var y: Vector3 = e.normalized() if e.length() > 0.05 else Vector3.UP
		var x: Vector3 = y.cross(Vector3.UP)
		x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
		hint.transform = Transform3D(Basis(x, y * maxf(e.length(), 0.05), x.cross(y)), (x0 + x1) / 2.0)
		hint_mat.albedo_color.a = 0.55 + 0.4 * sin(game.tm * 6.0)


# ============ السطحة ============

# سيارتي خلص بانزينها وواگف: أقرب محطة وسعر التوصيل
func rescue() -> Dictionary:
	var c: Dictionary = game.my_car()
	if not game.in_car or c["f"] > 0.0 or absf(game.v) > 1.0 or towed() or game.hotel.busy:
		return {}
	var best: Dictionary = {}
	var bd: float = 1000000.0
	for p in game.city.places:
		if p["ty"] == "fuel":
			var d: float = Vector2(game.car_x - p["x"], game.car_z - p["z"]).length()
			if d < bd:
				bd = d
				best = p
	if best.is_empty() or bd < 10.0:
		return {}
	return {"p": best, "cost": 10 + ceili(bd / 50.0)}


func call_truck() -> void:
	var r: Dictionary = rescue()
	if r.is_empty():
		return
	if game.cash < int(r["cost"]):
		game.toast("رصيدك ما يكفي للسطحة. خلي صاحبك يسحبك بالحبل")
		return
	if not game.pay(int(r["cost"])):
		return
	var p: Dictionary = r["p"]
	game.hotel._fade("السطحة توصّلك إلى %s" % p["n"], func() -> void:
		game.car_x = p["x"]
		game.car_z = p["z"]
		game.car_h = 0.0
		game.cam_h = 0.0
		game.v = 0.0
		game.slip = 0.0
		game.hour = minf(game.hour + 0.25, 23.98)
		game.toast("وصلت المحطة، عبّي بانزين"))
