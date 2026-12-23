extends Node
# المحلات من جوّه: ديكور، أبواب، بائعين، زباين، ومؤشرات. ينبني المحل القريب بس

const Buf = preload("res://meshbuf.gd")
const Cars = preload("res://cars.gd")
const People = preload("res://people.gd")
const Talk = preload("res://talk.gd")
const C := 140.0
const COLS := ["e8432e", "1f7fd1", "ffb11f", "1fa56b", "8a4fd0", "f4f1e8", "e08aa8", "0c8f92"]
# حسب الجودة: مدى البناء، عدد الزباين، تفاصيل زيادة، سيارات المعرض
const LV := [
	{"r": 58.0, "n": 2, "fine": false, "lot": 8},
	{"r": 82.0, "n": 4, "fine": true, "lot": 12},
	{"r": 108.0, "n": 7, "fine": true, "lot": 18},
]

var game: Variant = null
var cur: Dictionary = {}
var near: Dictionary = {}
var inside: bool = false
var chk: float = 0.0
var tm: float = 0.0
var kits: Dictionary = {}
var todo: Array = []
var bt: Dictionary = {}
var chat_t: float = 4.0
# لاعب أقدم يدير ناس هذا المحل ونحن نعرض الي عنده
var mirror: bool = false
var boss: int = 0
var queue: Array = []
var seen: Dictionary = {}


func lv() -> Dictionary:
	return LV[game.quality]


# ============ إدارة ============

func update(dt: float) -> void:
	tm += dt
	chk -= dt
	if chk <= 0.0:
		chk = 0.4
		_choose()
	if cur.is_empty():
		near = {}
		inside = false
		return
	# الناس والسيارات ينحطون واحد واحد حتى ما تتقطع اللعبة
	for k in 2:
		if not todo.is_empty():
			var job: Callable = todo.pop_front()
			job.call()
	_doors(dt)
	if mirror == game.crowd.i_rule(cur["p"]["id"]):
		_repeople()
	if mirror:
		_marks()
		for men in bt:
			if bt[men]["me"] and game.turn.is_empty():
				next_client(men)
		return
	for n in cur["npcs"].duplicate():
		_npc(n, dt)
	_marks()
	_chatter(dt)
	if cur["p"]["ty"] == "barber":
		_turns(dt)
	var lamp: OmniLight3D = cur["lamp"]
	lamp.visible = game.quality > 0 and game.dark > 0.05 and game.gfx_safe < 1
	# من برّه تبين الإضاءة قوية، ومن جوّه نخففها لأن المحل كله مضوي
	lamp.light_energy = lerpf(lamp.light_energy, game.dark * (1.8 if inside else 7.5), minf(1.0, dt * 4.0))


func _choose() -> void:
	var p: Vector2 = game.pos2()
	var best: Dictionary = {}
	var bd: float = lv()["r"]
	for q in game.city.places:
		if not q.has("in"):
			continue
		var d: float = p.distance_to(Vector2(q["x"], q["z"]))
		if q["ty"] == "show":
			d = maxf(0.0, d - 18.0)
		if d < bd:
			bd = d
			best = q
	if best.is_empty():
		if not cur.is_empty():
			var far: float = p.distance_to(Vector2(cur["p"]["x"], cur["p"]["z"]))
			if far > float(lv()["r"]) + 35.0:
				clear()
		return
	if cur.is_empty():
		build(best)
	elif cur["p"]["id"] != best["id"]:
		# بين محلين متجاورين نبقى على الحالي لحد ما نقرب زين من الثاني
		var mine: float = p.distance_to(Vector2(cur["p"]["x"], cur["p"]["z"])) - (18.0 if cur["p"]["ty"] == "show" else 0.0)
		if mine > bd + 10.0 or mine > float(lv()["r"]):
			build(best)


func clear() -> void:
	if cur.is_empty():
		return
	for n in cur["npcs"]:
		if not n.has("from") and is_instance_valid(n["g"]):
			n["g"].queue_free()
	mirror = false
	for q in cur["lot"]:
		if is_instance_valid(q.get("node")):
			q["node"].queue_free()
	cur["node"].visible = false
	game.city.props[cur["key"]] = cur["base"].duplicate()
	todo = []
	queue = []
	cur = {}
	near = {}
	inside = false


# يبني ديكور المحل مرة وحدة وقت التحميل ويبقى مخفي
func prep(p: Dictionary) -> void:
	var node := Node3D.new()
	game.add_child(node)
	var r: Rect2 = p["in"]
	var key: int = int(p["i"]) * 100 + int(p["j"])
	cur = {"p": p, "node": node, "key": key, "npcs": [], "marks": [], "seats": [], "spots": [], "open": 0.0, "x": p["x"], "z0": r.position.y, "z1": r.end.y, "w": r.size.x, "o": Buf.new(), "gl": Buf.new(), "lot": [], "chairs": [], "wait": []}
	match p["ty"]:
		"food":
			_food()
		"clothes":
			_clothes()
		"market":
			_market()
		"barber":
			_barber()
		"auction":
			_auction()
		"hotel":
			_hotel()
		"show":
			_show()
		"home":
			_home()
		"fix":
			_fix()
		"paint":
			_paint()
		"tune":
			_tune()
	_front(p)
	var mi := MeshInstance3D.new()
	mi.mesh = cur["o"].mesh(game.mat)
	node.add_child(mi)
	var gb: Buf = cur["gl"]
	if gb.v.size() > 0:
		var gm := MeshInstance3D.new()
		gm.mesh = gb.mesh(game.cars._glass(0))
		node.add_child(gm)
	for m in cur["marks"]:
		_mark_node(m)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(cur["x"], 4.4, (float(cur["z0"]) + float(cur["z1"])) / 2.0)
	lamp.omni_range = float(cur["w"]) * 0.8
	lamp.omni_attenuation = 0.8
	lamp.light_color = Color("ffe2b0")
	lamp.visible = false
	node.add_child(lamp)
	cur["lamp"] = lamp
	cur.erase("o")
	cur.erase("gl")
	cur["base"] = game.city.props.get(key, []).duplicate()
	node.visible = false
	kits[p["id"]] = cur
	cur = {}


func build(p: Dictionary) -> void:
	clear()
	cur = kits[p["id"]]
	cur["npcs"] = []
	cur["lot"] = []
	cur["open"] = 0.0
	cur.erase("seller")
	for l in ["seats", "wait"]:
		for s in cur[l]:
			s["by"] = null
	cur["node"].visible = true
	todo = []
	if p["ty"] == "show":
		_lot()
	mirror = not game.crowd.i_rule(p["id"])
	boss = game.crowd.boss_of(p["id"])
	bt = {}
	if mirror:
		adopt()
	else:
		todo.append(_people)


func _doors(dt: float) -> void:
	var d: Dictionary = cur["p"]["door"]
	var at := Vector2(d["x"], d["z"])
	var want: float = 0.0
	var reach: float = 15.0 if cur.has("shut") else 6.0
	if game.pos2().distance_to(at) < reach:
		want = 1.0
	for id in game.net.players:
		if game.net.where(id).distance_to(at) < reach:
			want = 1.0
	if cur.has("glass_doors"):
		for n in cur["npcs"]:
			if Vector2(n["x"], n["z"]).distance_to(at) < 3.5:
				want = 1.0
	var was: float = cur["open"]
	cur["open"] = move_toward(was, want, dt * (0.55 if cur.has("shut") else 1.8))
	if was <= 0.001 and want > 0.5:
		game.sounds.hit("shutter" if cur.has("shut") else "slide")
	if cur.has("shut"):
		cur["shut"].scale.y = 1.0 - 0.93 * cur["open"]
	else:
		var k: float = cur["open"] * float(d["w"]) * 0.46
		cur["glass_doors"][0].position.x = -k
		cur["glass_doors"][1].position.x = k
	var r: Rect2 = cur["p"]["in"]
	var now: bool = r.has_point(game.pos2())
	if now and not inside:
		_greet()
	elif inside and not now and cur.has("seller"):
		tell(cur["seller"], Talk.BYE, "wave")
	inside = now


# تبدّل المدير: نفرغ الناس ونعبيهم من جديد أو ناخذهم من المدير
func _repeople() -> void:
	mirror = not game.crowd.i_rule(cur["p"]["id"])
	boss = game.crowd.boss_of(cur["p"]["id"])
	if not mirror or not cur["npcs"].is_empty():
		for n in cur["npcs"]:
			if not n.has("from") and is_instance_valid(n["g"]):
				n["g"].queue_free()
	cur["npcs"] = []
	cur.erase("seller")
	for l in ["seats", "wait"]:
		for s in cur[l]:
			if str(s["by"]) != "me":
				s["by"] = null
	for q in cur["lot"]:
		q.erase("seller")
	todo = []
	if mirror:
		bt = {}
		adopt()
	else:
		todo.append(_people)


# ناس المدير يصيرون ناس محلنا: البايع والحلاق وصاحب السيارة
func adopt() -> void:
	if cur.is_empty():
		return
	boss = game.crowd.boss_of(cur["p"]["id"])
	var gs: Dictionary = game.crowd.guests.get(boss, {})
	if gs.is_empty() or int(gs["shop"]) != game.city.place_no(cur["p"]["id"]):
		return
	cur["npcs"] = []
	for u in gs["l"]:
		var n: Dictionary = gs["l"][u]
		var ro: String = n["role"]
		if ro == "job":
			continue
		cur["npcs"].append(n)
		if ro == "seller" or ro == "bar1":
			cur["seller"] = n
		if ro.begins_with("bar"):
			var men: bool = ro == "bar1"
			if not bt.has(men):
				bt[men] = {"men": men, "chair": _list("chairs", men)[0], "by": n, "client": {}, "left": 8.0, "me": false, "coming": true, "line": []}
			bt[men]["by"] = n
		elif ro.begins_with("own"):
			var i: int = ro.substr(3).to_int()
			for q in cur["lot"]:
				if q["i"] == i:
					q["seller"] = n


func chairs_from(m: int, f: int) -> void:
	for men in bt:
		bt[men]["coming"] = (m if men else f) != multiplayer.get_unique_id()


# منو دوره بالكرسي: 0 فارغ، -1 مشغول، وإلا رقم اللاعب الي دوره
func chair_flag(men: bool) -> int:
	var st: Dictionary = bt.get(men, {})
	if st.is_empty() or not st["client"].is_empty() or st["coming"]:
		return -1
	if st["line"].is_empty():
		return 0
	return -1 if int(st["line"][0]) == 0 else int(st["line"][0])


func my_turn(men: bool) -> bool:
	var st: Dictionary = bt[men]
	if not st["client"].is_empty() or st["coming"]:
		return false
	return mirror or (not st["line"].is_empty() and int(st["line"][0]) == 0)


const QUIET := true


func _greet() -> void:
	game.visit(cur["p"]["id"])
	if cur.has("shut") and not game.in_car and cur["p"]["ty"] != "home" and cur.has("seller"):
		tell(cur["seller"], [Talk.BRING], "wave")
		return
	if cur.has("seller"):
		var id: String = cur["p"]["id"]
		var ago: float = tm - float(seen.get(id, -9999.0))
		seen[id] = tm
		tell(cur["seller"], Talk.AGAIN if ago < 240.0 else Talk.SELL.get(cur["p"]["ty"], Talk.HELLO), "wave")


# كلام فوق الراس مع حركة
func say(n: Dictionary, t: String, act: String = "", heard: bool = false) -> void:
	if not is_instance_valid(n.get("lbl")):
		return
	if not heard:
		game.crowd.npc_said(n, t, act)
	n["lbl"].text = t
	n["lbl"].visible = true
	n["say"] = 3.2
	if act != "":
		n["act"] = act
		n["act_t"] = 2.4
	n["face"] = true
	if n["g"].is_inside_tree():
		game.sounds.hum(fem_of(n), Vector2(n["x"], n["z"]).distance_to(game.pos2()), t, n["n"])


static func fem_of(n: Dictionary) -> bool:
	return n["look"]["g"] == "f"


# يحچي ويه اللاعب بصيغته
func tell(n: Dictionary, list: Array, act: String = "") -> void:
	say(n, Talk.one(list, fem_of(n), game.gender == "f", game.pname), act)


# سوالف الناس بينهم: واحد يحچي والثاني يجاوبه بصيغته واسمه
func _chatter(dt: float) -> void:
	for q in queue.duplicate():
		q["t"] -= dt
		if q["t"] <= 0.0:
			queue.erase(q)
			if is_instance_valid(q["a"]["g"]) and is_instance_valid(q["b"]["g"]):
				say(q["a"], Talk.fill(q["s"], fem_of(q["a"]), fem_of(q["b"]), q["b"]["n"]), "" if q["a"].has("sit") else ["talk", "talk", "raise"].pick_random())
	# الناس العاديين ما يسولفون وحدهم، بس يجاوبون الي يحچي وياهم
	if not QUIET:
		chat_t -= dt
	if QUIET or chat_t > 0.0 or not queue.is_empty():
		return
	chat_t = randf_range(5.0, 11.0)
	var me: Vector2 = game.pos2()
	var l: Array = cur["npcs"].duplicate()
	l.shuffle()
	for a in l:
		if a["say"] > 0.0 or a["path"].size() > 0 or Vector2(a["x"], a["z"]).distance_to(me) > 20.0:
			continue
		for b in l:
			if b != a and b["path"].size() == 0 and b["say"] <= 0.0 and Vector2(a["x"] - b["x"], a["z"] - b["z"]).length() < 2.9:
				var s: Array = (Talk.DEAL if a.get("deal", false) else Talk.CHATS).pick_random()
				for i in s.size():
					queue.append({"t": i * 3.4, "a": a if i % 2 == 0 else b, "b": b if i % 2 == 0 else a, "s": s[i]})
				return


# أقرب شخص يجاوب اللاعب
func nearest(at: Vector2, r: float) -> Dictionary:
	var best: Dictionary = {}
	for n in cur.get("npcs", []):
		var d: float = Vector2(n["x"], n["z"]).distance_to(at) - (1.5 if cur.get("seller") == n else 0.0)
		if d < r:
			r = d
			best = n
	return best


# لاعب يسلّم: القريبين يردون عليه
func hello(at: Vector2, from: String, fem: bool) -> void:
	if cur.is_empty():
		return
	var k: int = 0
	for n in cur["npcs"]:
		if k < 3 and Vector2(n["x"], n["z"]).distance_to(at) < 9.0:
			say(n, Talk.one(Talk.BACK, fem_of(n), fem, from), "wave")
			k += 1


func _marks() -> void:
	near = {}
	var p: Vector2 = game.pos2()
	for m in cur["marks"]:
		var n: Node3D = m["node"]
		# دائرة المصعد تبين بس للي حاجز غرفة
		if m["act"] == "hotel_up":
			n.visible = game.hotel.mine() > 0
			if not n.visible:
				continue
		n.get_child(1).position.y = 2.1 + sin(tm * 3.0) * 0.14
		n.get_child(1).rotation.y = tm * 1.5
		var car_only: bool = m.get("car", false)
		if car_only != game.in_car:
			continue
		if p.distance_to(Vector2(m["x"], m["z"])) < float(m.get("r", 1.7)):
			near = m
	for q in cur["lot"]:
		if not game.in_car and near.is_empty() and not q["sold"] and p.distance_to(Vector2(q["x"], q["z"])) < 3.7:
			near = {"act": "lot", "t": "مواصفات وسعر " + game.trade.title(q["c"]), "x": q["x"], "z": q["z"], "q": q}


func _mark_node(m: Dictionary) -> void:
	var n := Node3D.new()
	n.position = Vector3(m["x"], 0.16, m["z"])
	var r: float = 2.6 if m.get("car", false) else 0.62
	var o := Buf.new()
	for i in 24:
		var a: float = TAU * i / 24.0
		var b: float = TAU * (i + 1) / 24.0
		o.quad(Vector3(sin(a) * r, 0.02, cos(a) * r), Vector3(sin(b) * r, 0.02, cos(b) * r), Vector3(sin(b) * r * 0.8, 0.02, cos(b) * r * 0.8), Vector3(sin(a) * r * 0.8, 0.02, cos(a) * r * 0.8), Color.WHITE)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.albedo_color = Color("ffc93c")
	am.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	ring.mesh = o.mesh(am)
	n.add_child(ring)
	var t := Buf.new()
	t.cyl(0, 0, 0, 0.0001, 0.2, 0.34, 4, "ffffff")
	var tip := MeshInstance3D.new()
	tip.mesh = t.mesh(am)
	tip.position.y = 2.1
	n.add_child(tip)
	cur["node"].add_child(n)
	m["node"] = n


func _mark(x: float, z: float, act: String, t: String, car: bool = false, r: float = 1.7) -> void:
	cur["marks"].append({"x": x, "z": z, "act": act, "t": t, "car": car, "r": r})


# ============ الواجهة والأبواب ============

func _front(p: Dictionary) -> void:
	var d: Dictionary = p["door"]
	var dw: float = d["w"]
	var z: float = d["z"]
	var x: float = d["x"]
	var h: float = d["h"]
	var gl: Buf = cur["gl"]
	if ["fix", "tune", "paint", "home"].has(p["ty"]):
		var s := Buf.new()
		for q in 13:
			s.box(0, -h + q * h / 13.0, 0, dw, h / 13.0 - 0.03, 0.14 if q % 2 == 0 else 0.09, "aab4b8" if q % 2 == 0 else "97a2a6")
		s.box(0, -h, 0.04, dw, 0.22, 0.2, "e8432e")
		var m := MeshInstance3D.new()
		m.mesh = s.mesh(game.mat)
		m.position = Vector3(x, h, z)
		cur["node"].add_child(m)
		cur["shut"] = m
		cur["o"].box(x, h - 0.1, z - 0.35, dw + 0.4, 0.7, 0.7, "6d777b")
		return
	var w: float = float(cur["w"]) / 2.0 + 0.2
	for s2 in [-1.0, 1.0]:
		gl.quad(Vector3(x + s2 * dw / 2.0, 0.55, z), Vector3(x + s2 * w, 0.55, z), Vector3(x + s2 * w, h, z), Vector3(x + s2 * dw / 2.0, h, z), Color.WHITE)
	var out: Array = []
	for s3 in [-1.0, 1.0]:
		var f := Buf.new()
		var cx: float = x + s3 * dw / 4.0
		for e in [-1.0, 1.0]:
			f.box(cx + e * (dw / 4.0 - 0.06), 0.1, z, 0.12, h - 0.2, 0.1, "33505a")
		f.box(cx, 0.1, z, dw / 2.0, 0.14, 0.1, "33505a")
		f.box(cx, h - 0.24, z, dw / 2.0, 0.14, 0.1, "33505a")
		f.box(cx - s3 * (dw / 4.0 - 0.25), 1.0, z + 0.08, 0.05, 0.7, 0.06, "ffc93c")
		var root := Node3D.new()
		var fm := MeshInstance3D.new()
		fm.mesh = f.mesh(game.mat)
		root.add_child(fm)
		var g := Buf.new()
		g.quad(Vector3(cx - dw / 4.0, 0.2, z), Vector3(cx + dw / 4.0, 0.2, z), Vector3(cx + dw / 4.0, h - 0.2, z), Vector3(cx - dw / 4.0, h - 0.2, z), Color.WHITE)
		var gm := MeshInstance3D.new()
		gm.mesh = g.mesh(game.cars._glass(0))
		root.add_child(gm)
		cur["node"].add_child(root)
		out.append(root)
	cur["glass_doors"] = out


# ============ قطع الأثاث ============

func _prop(x: float, z: float, w: float, d: float) -> void:
	game.city.add_prop(cur["p"]["i"], cur["p"]["j"], x - w / 2.0, z - d / 2.0, x + w / 2.0, z + d / 2.0)


func _text(t: String, pos: Vector3, sz: float, col: Color, ry: float = 0.0) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = game.font
	l.font_size = 64
	l.pixel_size = sz / 64.0
	l.outline_size = 0
	l.modulate = col
	l.double_sided = false
	l.position = pos
	l.rotation.y = ry
	cur["node"].add_child(l)


func _lamp(x: float, z: float, y: float, hex: String = "fff3c4") -> void:
	var o: Buf = cur["o"]
	o.box(x, y + 0.3, z, 0.04, 1.2, 0.04, "33505a")
	o.cyl(x, y, z, 0.42, 0.12, 0.32, 10, "e8a13a")
	var g := Color(hex)
	o.quad_uv(Vector3(x - 0.3, y + 0.02, z + 0.3), Vector3(x + 0.3, y + 0.02, z + 0.3), Vector3(x + 0.3, y + 0.02, z - 0.3), Vector3(x - 0.3, y + 0.02, z - 0.3), g, Buf.GLOW)


func _strip(x: float, y: float, z: float, w: float, d: float, hex: String) -> void:
	var o: Buf = cur["o"]
	o.box(x, y, z, w, 0.08, d, "dfe9ea")
	o.quad_uv(Vector3(x - w / 2, y - 0.01, z + d / 2), Vector3(x + w / 2, y - 0.01, z + d / 2), Vector3(x + w / 2, y - 0.01, z - d / 2), Vector3(x - w / 2, y - 0.01, z - d / 2), Color(hex), Buf.GLOW)


func _plant(x: float, z: float) -> void:
	var o: Buf = cur["o"]
	o.cyl(x, 0.12, z, 0.26, 0.36, 0.55, 8, "c4625a")
	for i in 7:
		var a: float = TAU * i / 7.0
		o.tri(Vector3(x, 0.6, z), Vector3(x + sin(a) * 0.55, 1.5, z + cos(a) * 0.55), Vector3(x + sin(a + 0.5) * 0.3, 1.0, z + cos(a + 0.5) * 0.3), Color("1fa56b" if i % 2 == 0 else "0b7a5c"))
	_prop(x, z, 0.8, 0.8)


func _chair(x: float, z: float, h: float, hex: String) -> void:
	var o: Buf = cur["o"]
	var f := Vector2(sin(h), cos(h))
	o.box(x, 0.42, z, 0.52, 0.09, 0.52, hex)
	o.box(x, 0.12, z, 0.1, 0.32, 0.1, "33505a")
	o.box(x, 0.12, z, 0.44, 0.05, 0.44, "33505a")
	o.box(x - f.x * 0.25, 0.5, z - f.y * 0.25, 0.52 if absf(f.y) > 0.5 else 0.08, 0.62, 0.08 if absf(f.y) > 0.5 else 0.52, hex)


func _counter(x: float, z: float, w: float, d: float, hex: String, top: String) -> void:
	var o: Buf = cur["o"]
	o.box(x, 0.12, z, w, 0.95, d, hex)
	o.box(x, 1.07, z, w + 0.2, 0.08, d + 0.2, top)
	for i in int(w / 1.6):
		o.box(x - w / 2.0 + 0.8 + i * 1.6, 0.3, z + d / 2.0 + 0.02, 1.2, 0.6, 0.04, top)
	_prop(x, z, w + 0.2, d + 0.2)


func _frame(x: float, y: float, z: float, w: float, h: float, side: String, c1: String, c2: String) -> void:
	var o: Buf = cur["o"]
	if side == "back":
		o.box(x, y, z, w, h, 0.08, "8a5430")
		o.box(x, y + 0.1, z + 0.04, w - 0.2, h - 0.2, 0.05, c1)
		o.box(x - w * 0.15, y + h * 0.3, z + 0.07, w * 0.35, h * 0.35, 0.03, c2)
	else:
		var s: float = 1.0 if side == "left" else -1.0
		o.box(x, y, z, 0.08, h, w, "8a5430")
		o.box(x + s * 0.04, y + 0.1, z, 0.05, h - 0.2, w - 0.2, c1)
		o.box(x + s * 0.07, y + h * 0.3, z - w * 0.15, 0.03, h * 0.35, w * 0.35, c2)


# ============ المطعم ============

func _food() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	# المطبخ المفتوح والكاونتر
	_counter(x + 5, z0 + 5, 16, 1.0, "8a3a26", "f0e2c8")
	o.box(x + 5, 0.12, z0 + 0.8, 18, 1.0, 1.1, "9fb2b8")
	o.box(x + 5, 1.12, z0 + 0.8, 18, 0.06, 1.1, "dfe9ea")
	for i in 3:
		o.box(x + i * 5.0, 1.18, z0 + 0.8, 3.2, 0.14, 0.8, "26363c")
		for q in 5:
			o.box(x - 1.1 + i * 5.0 + q * 0.55, 1.33, z0 + 0.8, 0.14, 0.1, 0.7, "8a4a26" if i != 1 else "c98a4a")
	o.box(x + 5, 3.4, z0 + 0.9, 17, 0.9, 1.6, "b9c6ca")
	for i in 8:
		o.box(x - 3 + i * 2.2, 2.3, z0 + 0.35, 1.8, 0.06, 0.4, "8a5430")
		o.cyl(x - 3.4 + i * 2.2, 2.36, z0 + 0.35, 0.13, 0.11, 0.4, 7, COLS[i % 8])
		o.cyl(x - 2.9 + i * 2.2, 2.36, z0 + 0.35, 0.1, 0.13, 0.3, 7, "f0e2c8")
	_prop(x + 5, z0 + 0.8, 18, 1.2)
	# حوض السمك المسكوف
	o.box(x - 15.5, 0.12, z0 + 1.6, 7, 0.9, 1.8, "0b6b6b")
	cur["gl"].box(x - 15.5, 1.02, z0 + 1.6, 6.8, 1.5, 1.6, "ffffff")
	o.box(x - 15.5, 1.05, z0 + 1.6, 6.6, 0.1, 1.4, "e3c794")
	for i in 6:
		var fx: float = x - 18.0 + i * 1.0
		o.dome(fx, 1.45 + (i % 3) * 0.3, z0 + 1.5 + (i % 2) * 0.3, 0.16, 6, 4, "e8a13a" if i % 2 == 0 else "dfe9ea", true)
		o.tri(Vector3(fx - 0.12, 1.45 + (i % 3) * 0.3, z0 + 1.5), Vector3(fx - 0.4, 1.6 + (i % 3) * 0.3, z0 + 1.5), Vector3(fx - 0.4, 1.3 + (i % 3) * 0.3, z0 + 1.5), Color("e8a13a"))
	_prop(x - 15.5, z0 + 1.6, 7, 1.8)
	_text("قائمة الطعام", Vector3(x + 5, 4.7, z0 + 1.0), 0.62, Color("ffc93c"))
	# الطاولات
	var n: int = 0
	for r in 2:
		for q in [-16.0, -9.0, 9.0, 16.0]:
			var tx: float = x + q
			var tz: float = z0 + 11.5 + r * 6.2
			o.cyl(tx, 0.12, tz, 0.12, 0.12, 0.65, 6, "33505a")
			o.box(tx, 0.77, tz, 1.9, 0.08, 1.2, "8a5430")
			o.box(tx, 0.85, tz, 0.5, 0.012, 1.24, "e8432e")
			_prop(tx, tz, 1.9, 1.2)
			for s in [-1.0, 1.0]:
				for e in [-0.48, 0.48]:
					var h: float = 0.0 if s < 0.0 else PI
					_chair(tx + e, tz + s * 1.0, h, "b5452c")
					cur["seats"].append({"x": tx + e, "z": tz + s * 1.0, "h": h, "tx": tx + e, "tz": tz + s * 0.35, "by": null})
			o.cyl(tx + 0.1, 0.86, tz, 0.05, 0.04, 0.16, 6, "ffffff")
			_lamp(tx, tz, 3.4)
			n += 1
	for s in [-1.0, 1.0]:
		_plant(x + s * (w - 1.0), z1 - 1.2)
		_plant(x + s * 4.4, z1 - 1.0)
	_frame(x - w + 0.1, 2.0, z0 + 9, 3.4, 1.9, "left", "1f7fd1", "ffc93c")
	_frame(x - w + 0.1, 2.0, z0 + 15, 3.4, 1.9, "left", "e3c794", "1fa56b")
	_frame(x + w - 0.1, 2.0, z0 + 12, 3.4, 1.9, "right", "c4625a", "f0e2c8")
	cur["who"] = [x + 5, z0 + 3.6, 0.0, "m", "أبو كباب"]
	_mark(x + 5, z0 + 7.0, "food", "شوف قائمة الأكل")


# ============ الملابس ============

func _clothes() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	# ستاندات قمصان
	for r in 2:
		for q in [-13.0, -6.5, 6.5, 13.0]:
			var tx: float = x + q
			var tz: float = z0 + 9.0 + r * 6.0
			o.box(tx, 1.62, tz, 3.6, 0.06, 0.06, "dfe9ea")
			for s in [-1.75, 1.75]:
				o.box(tx + s, 0.12, tz, 0.07, 1.5, 0.07, "dfe9ea")
				o.box(tx + s, 0.12, tz, 0.07, 0.06, 0.9, "dfe9ea")
			for i in 11:
				var c: String = COLS[(i + r * 3 + int(absf(q))) % 8]
				o.box(tx - 1.5 + i * 0.3, 0.78, tz, 0.07, 0.8, 0.62, c)
			_prop(tx, tz, 3.7, 0.9)
	# رفوف مطوية ومرايا على الجدران
	for s in [-1.0, 1.0]:
		var sx: float = x + s * (w - 0.45)
		for k in 3:
			o.box(sx, 0.7 + k * 0.75, z0 + 9.5, 0.8, 0.06, 9.0, "c9a58a")
			for i in 9:
				for e in 3:
					o.box(sx, 0.76 + k * 0.75 + e * 0.1, z0 + 5.5 + i * 1.0, 0.6, 0.09, 0.7, COLS[(i + k * 2 + e) % 8])
		_prop(sx, z0 + 9.5, 0.9, 9.0)
		o.box(x + s * (w - 0.06), 0.4, z0 + 17.5, 0.06, 2.6, 3.0, "bfe6ee")
		o.box(x + s * (w - 0.04), 0.3, z0 + 17.5, 0.05, 2.8, 3.2, "ffc93c")
		# غرف القياس
		for i in 2:
			var fx: float = x + s * (6.5 + i * 3.4)
			o.box(fx - 1.6, 0.12, z0 + 1.0, 0.1, 2.7, 1.9, "e8c9d4")
			o.box(fx + 1.6, 0.12, z0 + 1.0, 0.1, 2.7, 1.9, "e8c9d4")
			for c2 in 7:
				o.box(fx - 1.35 + c2 * 0.45, 0.25, z0 + 1.95 + (c2 % 2) * 0.08, 0.42, 2.4, 0.06, "a63d73")
			_prop(fx, z0 + 1.0, 3.3, 2.0)
	# ستاند نظارات
	o.box(x + 4.2, 0.12, z0 + 6.4, 0.9, 1.9, 0.5, "ffffff")
	for k in 4:
		for i in 2:
			o.box(x + 4.0 + i * 0.42, 0.75 + k * 0.32, z0 + 6.67, 0.16, 0.1, 0.03, ["10151a", "e0b43a", "e8432e", "3a2a1a"][k])
			o.box(x + 4.2 + i * 0.42 - 0.02, 0.75 + k * 0.32, z0 + 6.67, 0.12, 0.1, 0.03, ["10151a", "e0b43a", "e8432e", "3a2a1a"][k])
	_prop(x + 4.2, z0 + 6.4, 1.0, 0.7)
	# مانيكانات الواجهة
	for i in 6:
		var mx: float = x + [-17.0, -12.0, -7.0, 7.0, 12.0, 17.0][i]
		o.cyl(mx, 0.12, z1 - 1.4, 0.6, 0.6, 0.12, 12, "ffffff")
		o.box(mx, 0.24, z1 - 1.4, 0.34, 0.85, 0.24, "2c3a42")
		o.box(mx, 1.05, z1 - 1.4, 0.48, 0.62, 0.28, COLS[i])
		o.dome(mx, 1.85, z1 - 1.4, 0.17, 8, 6, "f4f1e8", true)
		_prop(mx, z1 - 1.4, 1.0, 1.0)
	_counter(x, z0 + 3.4, 5.0, 0.9, "a63d73", "ffffff")
	o.box(x + 1.5, 1.15, z0 + 3.4, 0.6, 0.4, 0.4, "26363c")
	_text("ألبس على ذوقك", Vector3(x, 4.2, z0 + 0.35), 0.8, Color("a63d73"))
	for q in [-13.0, -5.0, 5.0, 13.0]:
		_strip(x + q, 5.6, z0 + 11, 0.5, 14, "fff7e0")
	cur["spots"] = [[x - 13, z0 + 11.2, PI], [x + 6.5, z0 + 11.2, PI], [x + 13, z0 + 17.2, PI], [x - 6.5, z0 + 17.2, PI], [x - w + 2.2, z0 + 17.5, -PI / 2]]
	cur["who"] = [x, z0 + 2.3, 0.0, "f", "ست نور"]
	_mark(x, z0 + 5.4, "clothes", "شوف الملابس")


# ============ السوبرماركت ============

func _market() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	var step: float = 0.42 if lv()["fine"] else 0.85
	for q in [-15.0, -8.0, 8.0, 15.0]:
		var tx: float = x + q
		o.box(tx, 0.12, z0 + 12, 0.12, 2.0, 11, "8fa3a8")
		for k in 4:
			o.box(tx, 0.3 + k * 0.5, z0 + 12, 1.3, 0.05, 11, "dfe9ea")
			for s in [-1.0, 1.0]:
				var zz: float = z0 + 6.8
				var i: int = 0
				while zz < z0 + 17.2:
					var hh: float = 0.22 + ((i * 7 + k * 3) % 4) * 0.05
					o.box(tx + s * 0.38, 0.35 + k * 0.5, zz, 0.4, hh, step * 0.72, COLS[(i / 3 + k * 2 + int(q)) % 8 if (i / 3 + k * 2 + int(q)) >= 0 else 0])
					zz += step
					i += 1
		_prop(tx, z0 + 12, 1.4, 11)
		_text(["مواد غذائية", "منظفات", "حلويات", "معلبات"][[-15.0, -8.0, 8.0, 15.0].find(q)], Vector3(tx, 3.2, z0 + 17.7), 0.42, Color("1f8a55"))
	# ثلاجات بالخلف
	for i in 7:
		var fx: float = x - 18.0 + i * 6.0
		if absf(fx - x) < 3.0:
			continue
		o.box(fx, 0.12, z0 + 0.7, 5.6, 2.9, 1.0, "eef4f5")
		o.box(fx, 0.4, z0 + 1.0, 5.2, 2.4, 0.5, "26404a")
		for k in 4:
			o.box(fx, 0.5 + k * 0.58, z0 + 1.1, 5.2, 0.04, 0.5, "b9c6ca")
			for e in 11:
				o.cyl(fx - 2.3 + e * 0.46, 0.54 + k * 0.58, z0 + 1.15, 0.09, 0.07, 0.36, 6, ["4fc3f7", "e8432e", "ffffff", "1fa56b"][(k + i) % 4])
		cur["gl"].quad(Vector3(fx - 2.7, 0.4, z0 + 1.42), Vector3(fx + 2.7, 0.4, z0 + 1.42), Vector3(fx + 2.7, 2.9, z0 + 1.42), Vector3(fx - 2.7, 2.9, z0 + 1.42), Color.WHITE)
		_prop(fx, z0 + 0.8, 5.6, 1.3)
	# فواكه
	for i in 5:
		var gx: float = x - w + 2.0 + i * 2.0
		o.box(gx, 0.5, z1 - 2.0, 1.7, 0.4, 1.3, "8a5430")
		o.box(gx, 0.12, z1 - 2.0, 1.4, 0.4, 1.0, "6b4024")
		for a in 4:
			for e in 3:
				o.dome(gx - 0.6 + a * 0.4, 0.98, z1 - 2.4 + e * 0.4, 0.17, 6, 4, ["e8432e", "ffb11f", "1fa56b", "8a4fd0", "f0d23c"][i], true)
	_prop(x - w + 6.0, z1 - 2.0, 10, 1.4)
	_counter(x + 14, z1 - 3.6, 5.0, 1.0, "1f8a55", "ffffff")
	o.box(x + 13, 1.15, z1 - 3.6, 0.6, 0.45, 0.45, "26363c")
	for q in [-15.0, -5.0, 5.0, 15.0]:
		_strip(x + q, 5.8, z0 + 12, 0.6, 18, "f4fbff")
	cur["spots"] = [[x - 11.5, z0 + 9, -PI / 2], [x + 11.5, z0 + 12, PI / 2], [x + 5, z0 + 15, PI / 2], [x - 5, z0 + 3.4, PI], [x - 11.5, z0 + 15, PI / 2], [x + 11.5, z0 + 3.4, PI]]
	cur["who"] = [x + 14, z1 - 4.8, 0.0, "m", "أبو حسن"]
	_mark(x + 14, z1 - 1.9, "market", "تسوّق")
	_mark(x, z0 + 4.2, "market", "تسوّق من الثلاجات")


# ============ الحلاق ============

func _barber() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	# قاطع بين الرجالي والنسائي
	o.box(x, 0.12, z0 + 6.5, 0.2, 3.6, 13, "e8dcc8")
	for i in 6:
		o.box(x, 0.4, z0 + 1.2 + i * 2.1, 0.26, 3.0, 0.12, "ffc93c")
	_prop(x, z0 + 6.5, 0.4, 13)
	for s in [-1.0, 1.0]:
		var men: bool = s > 0.0
		var main: String = "20292e" if men else "c76b8f"
		var wall: String = "3b4a50" if men else "f6dfe7"
		o.box(x + s * w / 2.0, 0.12, z0 + 0.05, w - 0.3, 5.4, 0.1, wall)
		for i in 3:
			var cx: float = x + s * (4.0 + i * 5.0)
			var cz: float = z0 + 3.2
			# مراية ورف وأدوات
			o.box(cx, 1.15, z0 + 0.14, 2.2, 2.1, 0.08, "ffc93c")
			o.box(cx, 1.25, z0 + 0.2, 2.0, 1.9, 0.06, "bfe6ee")
			o.box(cx, 0.95, z0 + 0.45, 2.6, 0.08, 0.6, main)
			for k in 5:
				o.cyl(cx - 1.0 + k * 0.42, 1.03, z0 + 0.45, 0.07, 0.05, 0.26 + (k % 2) * 0.1, 6, COLS[(k + i) % 8])
			_strip(cx, 3.5, z0 + 0.35, 2.2, 0.16, "fff7e0")
			# كرسي الحلاقة
			o.cyl(cx, 0.12, cz, 0.45, 0.4, 0.08, 14, "dfe9ea")
			o.cyl(cx, 0.2, cz, 0.12, 0.12, 0.24, 8, "dfe9ea")
			o.box(cx, 0.42, cz, 0.66, 0.14, 0.62, main)
			o.box(cx, 0.56, cz + 0.32, 0.62, 0.72, 0.12, main)
			o.box(cx, 1.28, cz + 0.36, 0.36, 0.2, 0.1, main)
			for e in [-0.38, 0.38]:
				o.box(cx + e, 0.7, cz, 0.09, 0.07, 0.55, "dfe9ea")
			o.box(cx, 0.24, cz - 0.55, 0.5, 0.06, 0.3, "dfe9ea")
			_prop(cx, cz, 0.7, 0.7)
			cur["chairs"].append({"x": cx, "z": cz, "h": PI, "men": men})
		# كراسي الانتظار
		for i in 4:
			var bx: float = x + s * (6.0 + i * 1.5)
			_chair(bx, z1 - 2.2, PI, "8a5430" if men else "d98aa8")
			cur["wait"].append({"x": bx, "z": z1 - 2.2, "h": PI, "men": men, "by": null})
		_prop(x + s * 8.2, z1 - 2.1, 6.0, 0.7)
		o.box(x + s * 13.6, 0.12, z1 - 2.2, 1.6, 0.45, 1.0, "8a5430")
		o.box(x + s * 13.6, 0.58, z1 - 2.2, 0.6, 0.04, 0.8, "e8432e")
		_plant(x + s * (w - 0.9), z1 - 1.0)
		_text("رجالي" if men else "نسائي", Vector3(x + s * 9.0, 4.35, z0 + 0.2), 0.75, Color("ffc93c") if men else Color("a63d73"))
		_frame(x + s * (w - 0.1), 1.9, z0 + 10, 2.6, 1.8, "right" if men else "left", main, "f0c9a0")
		_mark(x + s * 9.0, z0 + 9.2, "barber_m" if men else "barber_f", "احلق" if men else "قسم النساء: قصي شعرك")
	cur["who"] = [x + 5.0, z0 + 3.9, PI, "m", "علي العراقي"]


# ============ المزاد ============

func _auction() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var w: float = float(cur["w"]) / 2.0
	# المسرح
	o.box(x, 0.12, z0 + 5.5, 24, 0.5, 10, "7a2a20")
	o.box(x, 0.62, z0 + 5.5, 23.4, 0.04, 9.4, "a8323e")
	o.cyl(x, 0.64, z0 + 5.5, 3.9, 3.7, 0.22, 28, "ffc93c")
	o.cyl(x, 0.86, z0 + 5.5, 3.5, 3.5, 0.03, 28, "fff3d0")
	_prop(x, z0 + 5.5, 24, 10)
	for i in 14:
		o.box(x - 13 + i * 2.0, 0.6, z0 + 0.35, 1.7, 6.4, 0.25 + (i % 2) * 0.12, "a8323e" if i % 2 == 0 else "8a2430")
	o.box(x, 0.15, z0 + 20.0, 3.0, 0.02, 19.0, "a8323e")
	_text("مزاد السيارات", Vector3(x, 5.6, z0 + 0.95), 1.2, Color("ffc93c"))
	# منصة الدلّال
	o.box(x + 8.5, 0.62, z0 + 8.2, 1.7, 1.15, 0.8, "8a5430")
	o.box(x + 8.5, 1.77, z0 + 8.2, 1.9, 0.1, 1.0, "ffc93c")
	for r in 3:
		for q in 8:
			var sx: float = x + (q - 3.5) * 2.1 + (1.8 if q > 3 else -1.8)
			var sz: float = z0 + 14.0 + r * 2.6
			_chair(sx, sz, PI, "a8323e")
			cur["seats"].append({"x": sx, "z": sz, "h": PI, "by": null})
	for s in [-1.0, 1.0]:
		_prop(x + s * 5.0, z0 + 16.6, 7.4, 6.2)
		for i in 3:
			_frame(x + s * (w - 0.1), 2.2, z0 + 8 + i * 7.0, 4.2, 2.4, "left" if s < 0.0 else "right", COLS[i + 1], "f0e2c8")
		o.box(x + s * 15, 0.12, z0 + 3, 0.4, 5.5, 0.4, "26363c")
		_strip(x + s * 15, 5.6, z0 + 3.4, 1.6, 0.6, "fff3c4")
	for q in [-20.0, -7.0, 7.0, 20.0]:
		_strip(x + q, 7.7, z0 + 18, 0.6, 16, "fff3c4")
	cur["who"] = [x + 8.5, z0 + 7.3, 0.0, "m", "الدلّال أبو سجاد"]
	cur["stage"] = Vector3(x, 0.89, z0 + 5.5)
	_mark(x, z0 + 12.0, "auction", "شارك بالمزاد")


# ============ الفندق ============

func _hotel() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	# سجادة من الباب للكاشير
	o.box(x, 0.155, z0 + 14.0, 3.0, 0.012, 16.0, "8a2430")
	for s in [-1.0, 1.0]:
		o.box(x + s * 1.4, 0.165, z0 + 14.0, 0.1, 0.012, 16.0, "e0b43a")
	# الاستقبال: ميز طويل ورف المفاتيح
	_counter(x, z0 + 4.2, 9.0, 1.0, "6b4024", "f0e2c8")
	o.box(x, 0.2, z0 + 4.74, 8.6, 0.1, 0.05, "e0b43a")
	o.box(x, 0.12, z0 + 0.25, 9.6, 4.6, 0.2, "5a3820")
	for i in 5:
		o.box(x - 3.8 + i * 1.9, 0.3, z0 + 0.38, 0.06, 4.2, 0.06, "e0b43a")
	o.box(x, 1.3, z0 + 0.5, 4.6, 1.3, 0.3, "3d2614")
	for i in 8:
		for k in 2:
			o.box(x - 1.96 + i * 0.56, 1.38 + k * 0.6, z0 + 0.6, 0.46, 0.5, 0.14, "7a4a2b")
			o.box(x - 1.96 + i * 0.56, 1.5 + k * 0.6, z0 + 0.69, 0.07, 0.18, 0.03, "e0b43a")
	o.box(x - 2.2, 1.15, z0 + 4.2, 0.7, 0.45, 0.06, "20292e")
	o.box(x - 2.2, 1.15, z0 + 4.45, 0.6, 0.03, 0.2, "33505a")
	o.dome(x + 1.6, 1.15, z0 + 4.45, 0.09, 10, 4, "e0b43a")
	o.box(x + 3.2, 1.15, z0 + 4.3, 0.45, 0.04, 0.32, "ffffff")
	o.cyl(x + 3.9, 1.15, z0 + 4.2, 0.1, 0.14, 0.28, 8, "c4625a")
	o.dome(x + 3.9, 1.55, z0 + 4.2, 0.2, 8, 5, "e8432e", true)
	_text("الاستقبال", Vector3(x, 3.4, z0 + 0.42), 0.62, Color("ffc93c"))
	# المصاعد على اليمين
	o.box(x + 14, 0.12, z0 + 0.3, 8.4, 4.4, 0.3, "d8c6a2")
	for s in [-1.0, 1.0]:
		var ex: float = x + 14.0 + s * 2.0
		o.box(ex, 0.12, z0 + 0.5, 2.5, 2.9, 0.12, "e0b43a")
		for e in [-0.52, 0.52]:
			o.box(ex + e, 0.16, z0 + 0.58, 1.0, 2.6, 0.08, "b9c6ca")
			o.box(ex + e, 0.16, z0 + 0.63, 0.7, 2.4, 0.03, "d6dfe2")
		o.box(ex, 0.16, z0 + 0.64, 0.03, 2.6, 0.04, "4b555b")
		o.box(ex, 3.1, z0 + 0.58, 0.8, 0.26, 0.06, "20292e")
		o.tri(Vector3(ex - 0.1, 3.16, z0 + 0.66), Vector3(ex + 0.1, 3.16, z0 + 0.66), Vector3(ex, 3.32, z0 + 0.66), Color("ffc93c"))
	o.box(x + 14, 1.2, z0 + 0.5, 0.22, 0.36, 0.06, "20292e")
	o.box(x + 14, 1.32, z0 + 0.55, 0.1, 0.1, 0.03, "ffc93c")
	_text("المصاعد", Vector3(x + 14, 3.75, z0 + 0.52), 0.46, Color("8a5a1e"))
	_prop(x + 14, z0 + 0.4, 8.4, 0.7)
	# عربة الجناط
	o.box(x + 9.4, 0.3, z0 + 1.6, 1.5, 0.08, 0.8, "8a2430")
	for s in [-1.0, 1.0]:
		o.bar(Vector3(x + 9.4 + s * 0.7, 0.3, z0 + 1.6), Vector3(x + 9.4 + s * 0.7, 1.9, z0 + 1.6), 0.06, "e0b43a")
	o.box(x + 9.4, 1.88, z0 + 1.6, 1.46, 0.06, 0.06, "e0b43a")
	o.box(x + 9.1, 0.38, z0 + 1.6, 0.6, 0.45, 0.4, "2f4f7a")
	o.box(x + 9.7, 0.38, z0 + 1.6, 0.42, 0.62, 0.36, "7a3b2e")
	_prop(x + 9.4, z0 + 1.6, 1.6, 0.9)
	# جلسات الانتظار
	for s in [-1.0, 1.0]:
		var gx: float = x + s * 13.5
		var gz: float = z0 + 14.5
		o.box(gx, 0.155, gz, 7.0, 0.015, 6.0, "2f4f5a")
		o.box(gx, 0.165, gz, 6.5, 0.015, 5.5, "e9dcc0")
		o.box(gx, 0.45, gz, 1.8, 0.07, 1.0, "6b4024")
		for e in [[-0.8, -0.4], [0.8, -0.4], [-0.8, 0.4], [0.8, 0.4]]:
			o.box(gx + e[0], 0.12, gz + e[1], 0.07, 0.34, 0.07, "e0b43a")
		o.cyl(gx, 0.52, gz, 0.12, 0.09, 0.2, 8, "ffffff")
		o.dome(gx, 0.86, gz, 0.2, 8, 5, "e08aa8", true)
		_prop(gx, gz, 1.8, 1.0)
		for r in [-1.0, 1.0]:
			var sz: float = gz + r * 2.0
			o.box(gx, 0.12, sz, 3.2, 0.36, 0.85, "7a3b2e")
			o.box(gx, 0.48, sz + r * 0.36, 3.2, 0.55, 0.22, "8a4636")
			for e in [-1.6, 1.6]:
				o.box(gx + e, 0.12, sz, 0.22, 0.62, 0.9, "6b3024")
			for e in [-0.8, 0.0, 0.8]:
				cur["seats"].append({"x": gx + e, "z": sz - r * 0.02, "h": PI if r > 0.0 else 0.0, "by": null})
			_prop(gx, sz + r * 0.2, 3.4, 0.6)
		_plant(gx + s * 4.6, z0 + 9.5)
		_plant(gx + s * 4.6, z1 - 1.4)
		_plant(x + s * 5.6, z0 + 1.4)
		# أعمدة
		for r in 2:
			var cz: float = z0 + 9.0 + r * 9.5
			o.cyl(x + s * 7.0, 0.12, cz, 0.42, 0.38, 5.9, 14, "f6ecd8")
			o.cyl(x + s * 7.0, 0.12, cz, 0.6, 0.55, 0.35, 14, "e0b43a")
			o.cyl(x + s * 7.0, 5.6, cz, 0.42, 0.62, 0.4, 14, "e0b43a")
			_prop(x + s * 7.0, cz, 0.9, 0.9)
		_frame(x + s * (w - 0.1), 1.9, z0 + 8, 3.6, 2.1, "left" if s < 0.0 else "right", ["1f8a9c", "c9863a"][0 if s < 0.0 else 1], "f0e2c8")
		_frame(x + s * (w - 0.1), 1.9, z0 + 17, 3.6, 2.1, "left" if s < 0.0 else "right", ["7a3b2e", "2f4f7a"][0 if s < 0.0 else 1], "ffd58a")
		# ثريات
		o.box(gx, 4.6, gz, 0.05, 1.5, 0.05, "e0b43a")
		for i in 10:
			var a: float = TAU * i / 10.0
			o.bar(Vector3(gx, 4.6, gz), Vector3(gx + sin(a) * 0.8, 4.5, gz + cos(a) * 0.8), 0.04, "e0b43a")
			o.dome(gx + sin(a) * 0.8, 4.62, gz + cos(a) * 0.8, 0.1, 6, 4, "fff3c4", true)
	for i in 3:
		_strip(x, 5.9, z0 + 6.0 + i * 6.5, 4.0, 0.4, "fff3d0")
	# ساعات العالم ورا الكاشير
	for i in 3:
		var cx: float = x + 2.9 + i * 0.75
		o.box(cx, 2.2, z0 + 0.42, 0.56, 0.56, 0.06, "e0b43a")
		o.box(cx, 2.25, z0 + 0.46, 0.46, 0.46, 0.05, "ffffff")
		o.box(cx, 2.47, z0 + 0.52, 0.03, 0.18, 0.02, "20292e")
		o.box(cx + 0.06, 2.47, z0 + 0.52, 0.14, 0.03, 0.02, "20292e")
	cur["spots"] = [[x + 2.4, z0 + 6.4, PI], [x - 2.6, z0 + 6.4, PI], [x + 11.5, z0 + 6.6, PI], [x + 16.5, z0 + 7.0, PI], [x - 16.0, z0 + 8.2, PI]]
	cur["who"] = [x, z0 + 3.1, 0.0, "m", "أبو نبيل"]
	_mark(x, z0 + 6.6, "hotel", "احجز غرفة")
	_mark(x + 14.0, z0 + 2.9, "hotel_up", "اصعد لغرفتك", false, 0.85)


# ============ المعرض وكراجه ============

func _show() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var z1: float = cur["z1"]
	var w: float = float(cur["w"]) / 2.0
	_counter(x, z0 + 4.0, 7.0, 1.1, "1f7fd1", "ffffff")
	o.box(x - 1.5, 1.15, z0 + 4.0, 0.9, 0.55, 0.06, "26363c")
	o.box(x + 2.0, 1.15, z0 + 4.0, 0.5, 0.04, 0.35, "ffffff")
	_text("معارض الحبيبية", Vector3(x, 4.6, z0 + 0.35), 0.95, Color("1f7fd1"))
	for s in [-1.0, 1.0]:
		var px: float = x + s * 14.0
		o.cyl(px, 0.12, z0 + 13, 3.5, 3.4, 0.16, 28, "1f7fd1")
		o.cyl(px, 0.28, z0 + 13, 3.3, 3.3, 0.02, 28, "eef4f5")
		var m: Node3D = game.cars.make(Cars.KINDS[5 if s > 0.0 else 4], "e8432e" if s > 0.0 else "f4f1e8", true)
		m.position = Vector3(px, 0.3, z0 + 13)
		m.rotation.y = 0.6 * s
		cur["node"].add_child(m)
		_prop(px, z0 + 13, 4.4, 4.4)
		# قنفات
		o.box(x + s * 8.0, 0.12, z0 + 2.0, 4.2, 0.5, 1.3, "33505a")
		o.box(x + s * 8.0, 0.62, z0 + 1.5, 4.2, 0.6, 0.35, "33505a")
		cur["seats"].append({"x": x + s * 8.6, "z": z0 + 2.1, "h": 0.0, "by": null})
		cur["seats"].append({"x": x + s * 7.4, "z": z0 + 2.1, "h": 0.0, "by": null})
		_prop(x + s * 8.0, z0 + 1.7, 4.2, 1.0)
		_plant(x + s * (w - 1.0), z0 + 1.0)
		_plant(x + s * 4.6, z1 - 1.0)
		for i in 2:
			_frame(x + s * (w - 0.1), 2.0, z0 + 8 + i * 8.0, 4.4, 2.4, "left" if s < 0.0 else "right", ["8fd9dc", "ffd58a"][i], COLS[i])
	for q in [-15.0, -5.0, 5.0, 15.0]:
		_strip(x + q, 6.7, z0 + 11, 0.6, 16, "f4fbff")
	cur["who"] = [x, z0 + 2.7, 0.0, "m", "أبو ياسر"]
	_mark(x, z0 + 6.2, "show", "شراء وبيع بالمعرض")


# سيارات الكراج بأصحابها
func _lot() -> void:
	var stock: Array = game.trade.lot_cars()
	var slots: Array = cur["p"]["slots"]
	for i in mini(int(lv()["lot"]), slots.size()):
		var c: Dictionary = stock[i]
		var s: Array = slots[i]
		var q2: Dictionary = {"c": c, "x": s[0], "z": s[1], "sold": c.get("sold", false), "i": i, "h": s[2]}
		if not q2["sold"]:
			todo.append(func() -> void:
				var m2: Node3D = game.cars.make(c["k"], game.cars.tone(c), true)
				m2.position = Vector3(s[0], 0.12, s[1])
				m2.rotation.y = s[2]
				cur["node"].add_child(m2)
				q2["node"] = m2)
			_prop(s[0], s[1], 2.4, 4.6)
		cur["lot"].append(q2)


# ============ محلات السيارات ============

func _home() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var w: float = float(cur["w"]) / 2.0
	_tools(x - w + 0.5, z0 + 8)
	o.box(x + w - 1.6, 0.12, z0 + 3.2, 2.4, 0.5, 4.4, "7a4a2b")
	o.box(x + w - 0.7, 0.62, z0 + 3.2, 0.5, 0.6, 4.4, "7a4a2b")
	_prop(x + w - 1.6, z0 + 3.2, 2.4, 4.4)
	o.box(x + w - 1.2, 0.12, z0 + 8.2, 1.4, 1.9, 1.3, "eef4f5")
	o.box(x + w - 1.92, 0.5, z0 + 8.5, 0.05, 1.0, 0.08, "9fb2b8")
	_prop(x + w - 1.2, z0 + 8.2, 1.4, 1.3)
	for i in 4:
		o.box(x - 6 + i * 4.0, 2.4, z0 + 0.4, 3.4, 0.08, 0.6, "8a5430")
		for q in 5:
			o.box(x - 7.3 + i * 4.0 + q * 0.62, 2.48, z0 + 0.4, 0.45, 0.35 + (q % 3) * 0.12, 0.45, COLS[(q + i) % 8])
	_text("كراج حويدر", Vector3(x, 4.4, z0 + 0.3), 0.9, Color("c4625a"))
	var fl: MeshInstance3D = game.city.flags.cloth(3.0, 0.12, 8)
	fl.position = Vector3(x - 11.5, 4.9, z0 + 0.4)
	cur["node"].add_child(fl)
	for q in [-8.0, 8.0]:
		_strip(x + q, 6.1, z0 + 11, 0.5, 14, "fff7e0")
	o.box(x, 0.16, z0 + 11, 5.6, 0.02, 0.2, "ffc93c")
	cur["who"] = [x - 9.5, z0 + 6.0, PI / 2, "m", "حويدر"]
	_mark(x, z0 + 12, "garage", "بدّل سيارتك", true, 4.0)
	_mark(x + 4.5, z0 + 6.0, "garage", "شوف سياراتك")


func _tools(x: float, z: float) -> void:
	var o: Buf = cur["o"]
	o.box(x + 0.5, 0.12, z, 1.2, 0.85, 7.0, "33505a")
	o.box(x + 0.5, 0.97, z, 1.3, 0.09, 7.2, "8a5430")
	_prop(x + 0.5, z, 1.4, 7.2)
	o.box(x - 0.1, 1.4, z, 0.08, 2.0, 7.0, "b9c6ca")
	for i in 11:
		o.box(x, 1.7 + (i % 3) * 0.45, z - 3.1 + i * 0.6, 0.06, 0.5, 0.12, ["e8432e", "dfe9ea", "ffc93c"][i % 3])
		o.box(x, 2.15 + (i % 3) * 0.45, z - 3.1 + i * 0.6, 0.07, 0.12, 0.26, "4b555b")
	o.box(x + 0.6, 1.06, z + 2.2, 0.5, 0.35, 0.8, "e8432e")


func _fix() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var w: float = float(cur["w"]) / 2.0
	for s in [-1.0, 1.0]:
		o.box(x + s * 2.7, 0.12, z0 + 12, 0.5, 3.6, 0.7, "e8a13a")
		o.box(x + s * 2.2, 0.3, z0 + 10.9, 1.1, 0.12, 0.25, "33505a")
		o.box(x + s * 2.2, 0.3, z0 + 13.1, 1.1, 0.12, 0.25, "33505a")
		_prop(x + s * 2.7, z0 + 12, 0.5, 0.7)
	o.box(x, 3.7, z0 + 12, 6.0, 0.22, 0.4, "e8a13a")
	_tools(x - w + 0.5, z0 + 10)
	for i in 5:
		for k in 4:
			o.cyl(x + w - 1.3, 0.12 + k * 0.42, z0 + 3 + i * 1.9, 0.75, 0.75, 0.4, 12, "1b2529")
	_prop(x + w - 1.3, z0 + 6.8, 1.6, 9.4)
	for i in 4:
		o.cyl(x + 7 + i * 1.4, 0.12, z0 + 1.2, 0.5, 0.5, 1.4, 10, ["1f7fd1", "e8432e", "1fa56b", "ffb11f"][i])
	_prop(x + 9.1, z0 + 1.2, 5.6, 1.1)
	# محرك معلگ
	o.box(x - 8, 0.12, z0 + 3.0, 0.2, 3.4, 0.2, "ffb11f")
	o.box(x - 7, 3.4, z0 + 3.0, 2.4, 0.2, 0.2, "ffb11f")
	o.box(x - 6.1, 2.2, z0 + 3.0, 0.05, 1.2, 0.05, "33505a")
	o.box(x - 6.1, 1.3, z0 + 3.0, 1.0, 0.8, 0.8, "7f8d93")
	for i in 4:
		o.box(x - 6.5 + i * 0.26, 2.1, z0 + 3.0, 0.14, 0.2, 0.5, "4b555b")
	_prop(x - 7, z0 + 3, 2.6, 1.0)
	_text("الفيتر حمودي بلايس", Vector3(x, 4.6, z0 + 0.35), 0.8, Color("ffc93c"))
	for i in 9:
		o.box(x - 5 + i * 1.25, 0.16, z0 + 7.2, 0.7, 0.01, 0.4, "1b2529" if i % 2 == 0 else "ffc93c")
	for q in [-9.0, 9.0]:
		_strip(x + q, 6.1, z0 + 11, 0.6, 14, "f4fbff")
	cur["who"] = [x - 6.0, z0 + 11.0, PI / 2, "m", "حمودي"]
	_mark(x, z0 + 12, "fix", "صلّح السيارة", true, 4.0)


func _paint() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var w: float = float(cur["w"]) / 2.0
	# كابينة الصبغ
	for s in [-1.0, 1.0]:
		for i in 5:
			o.box(x + s * 5.4, 0.12, z0 + 6.5 + i * 2.6, 0.14, 4.2, 2.3, "eef4f5" if i % 2 == 0 else "dfe9ea")
			o.quad_uv(Vector3(x + s * 5.3, 1.4, z0 + 5.6 + i * 2.6), Vector3(x + s * 5.3, 1.4, z0 + 7.4 + i * 2.6), Vector3(x + s * 5.3, 3.2, z0 + 7.4 + i * 2.6), Vector3(x + s * 5.3, 3.2, z0 + 5.6 + i * 2.6), Color("f4fbff"), Buf.GLOW)
		_prop(x + s * 5.4, z0 + 11.7, 0.3, 13)
	o.box(x, 0.12, z0 + 5.2, 11, 4.2, 0.14, "eef4f5")
	for i in 3:
		o.box(x - 3.4 + i * 3.4, 0.6, z0 + 5.3, 2.6, 2.6, 0.06, "9fb2b8")
		for q in 6:
			o.box(x - 3.4 + i * 3.4, 0.8 + q * 0.4, z0 + 5.35, 2.4, 0.12, 0.06, "4b555b")
	_prop(x, z0 + 5.2, 11, 0.3)
	# رفوف الأصباغ
	for s in [-1.0, 1.0]:
		for k in 4:
			o.box(x + s * (w - 0.6), 0.5 + k * 0.7, z0 + 9, 0.9, 0.06, 12, "8a5430")
			for i in 14:
				o.cyl(x + s * (w - 0.6), 0.56 + k * 0.7, z0 + 3.6 + i * 0.82, 0.24, 0.24, 0.42, 8, COLS[(i + k * 3) % 8])
		_prop(x + s * (w - 0.6), z0 + 9, 1.0, 12)
	o.cyl(x + 8.5, 0.12, z0 + 2.6, 0.6, 0.6, 1.3, 12, "e8432e")
	o.box(x + 8.5, 1.4, z0 + 2.6, 0.5, 0.4, 0.5, "33505a")
	_prop(x + 8.5, z0 + 2.6, 1.3, 1.3)
	_text("ورشة الصبغ", Vector3(x, 5.1, z0 + 0.35), 0.8, Color("8a4fd0"))
	cur["who"] = [x + 3.9, z0 + 12.0, -PI / 2, "m", "أبو الألوان"]
	_mark(x, z0 + 12, "paint", "اصبغ السيارة", true, 4.0)


func _tune() -> void:
	var o: Buf = cur["o"]
	var x: float = cur["x"]
	var z0: float = cur["z0"]
	var w: float = float(cur["w"]) / 2.0
	o.cyl(x, 0.12, z0 + 12, 4.4, 4.3, 0.1, 30, "33505a")
	# نيون على الجدران
	for s in [-1.0, 1.0]:
		for k in 2:
			var c: Color = Color(["2aa8ff", "b04dff"][k])
			var nx: float = x + s * (w - 0.12)
			o.quad_uv(Vector3(nx, 4.6 + k * 0.5, z0 + 1), Vector3(nx, 4.6 + k * 0.5, z0 + 22), Vector3(nx, 4.75 + k * 0.5, z0 + 22), Vector3(nx, 4.75 + k * 0.5, z0 + 1), c, Buf.GLOW)
		# جدار الرنگات
		for k in 2:
			for i in 5:
				var rx: float = x + s * (w - 0.3)
				var rz: float = z0 + 5.0 + i * 2.4
				var ry: float = 1.5 + k * 1.6
				var col: String = ["d9a520", "f1f6f7", "20292e", "b9c6ca", "e8432e"][(i + k) % 5]
				for a in 10:
					var t0: float = TAU * a / 10.0
					var t1: float = TAU * (a + 0.55) / 10.0
					o.tri(Vector3(rx, ry, rz), Vector3(rx, ry + cos(t0) * 0.62, rz + sin(t0) * 0.62), Vector3(rx, ry + cos(t1) * 0.62, rz + sin(t1) * 0.62), Color(col))
				o.box(rx + s * 0.1, ry - 0.7, rz, 0.08, 0.06, 1.2, "4b555b")
	# سبويلرات وتايرات وحش
	for i in 3:
		o.box(x - 5 + i * 5.0, 2.6 + (i % 2) * 0.6, z0 + 0.6, 2.8, 0.08, 0.5, ["e8432e", "20292e", "ffc93c"][i])
		for e in [-1.0, 1.0]:
			o.box(x - 5 + i * 5.0 + e, 2.3 + (i % 2) * 0.6, z0 + 0.5, 0.08, 0.35, 0.3, "9fb2b8")
	for i in 4:
		o.cyl(x - 9 + i * 6.0, 0.12, z0 + 1.6, 1.0, 1.0, 0.8, 14, "14191c")
	_prop(x, z0 + 1.6, 20, 2.0)
	_text("الحجي المحترف", Vector3(x, 4.7, z0 + 0.35), 1.0, Color("2aa8ff"))
	for q in [-8.0, 0.0, 8.0]:
		_strip(x + q, 6.1, z0 + 12, 0.35, 16, "cfe9ff")
	cur["who"] = [x - 6.4, z0 + 12.0, PI / 2, "m", "الحجي"]
	_mark(x, z0 + 12, "tune", "عدّل السيارة", true, 4.0)


# ============ الناس ============

func make_npc(look: Dictionary, nm: String, x: float, z: float, h: float, pose: String) -> Dictionary:
	var g: Node3D = game.cars.person(look)
	game.add_child(g)
	g.position = Vector3(x, 0.12, z)
	g.rotation.y = h
	var tag: Label3D = game.make_tag(nm, 2.12, Color.WHITE, 0.0036, 18.0)
	g.add_child(tag)
	var l: Label3D = game.bubbles.track(game.make_tag("", 2.12, Color("ffe49a"), 0.0046, 26.0))
	l.visible = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 520.0
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	g.add_child(l)
	game.crowd.uid += 1
	return {"uid": game.crowd.uid, "g": g, "look": look, "n": nm, "x": x, "z": z, "h": h, "pose": pose, "home": [x, z, h], "lbl": l, "say": 0.0, "act": "", "act_t": 0.0, "face": false, "path": [], "wait": 0.0, "walk": false, "t": randf() * 9.0, "ph": 0.0}


func _names(fem: bool) -> String:
	return (game.WOMEN if fem else game.MEN).pick_random()


func _rand_npc(x: float, z: float, h: float, pose: String, fem: int = -1) -> Dictionary:
	var f: bool = randf() < 0.4 if fem < 0 else fem == 1
	return make_npc(People.random_look("f" if f else "m"), _names(f), x, z, h, pose)


func _people() -> void:
	var w: Array = cur["who"]
	var lk: Dictionary = People.random_look(w[3])
	var ty: String = cur["p"]["ty"]
	var jb: String = str(People.JOB.get(ty, ""))
	if jb != "" and jb.begins_with(w[3]):
		lk["av"] = jb
	var se: Dictionary = make_npc(lk, w[4], w[0], w[1], w[2], "idle")
	cur["seller"] = se
	se["role"] = "seller"
	cur["npcs"].append(se)
	var n: int = lv()["n"]
	match ty:
		"food":
			for i in n:
				var s: Dictionary = cur["seats"].pick_random()
				if s["by"] == null:
					s["by"] = "x"
					todo.append(func() -> void:
						_seat(_rand_npc(s["x"], s["z"], s["h"], "eat"), s))
			for i in 1 + n / 3:
				var w0: float = i * 5.0
				todo.append(func() -> void:
					_visitor(w0))
		"hotel":
			for i in mini(cur["seats"].size(), n + 1):
				var s3: Dictionary = cur["seats"][(i * 5) % cur["seats"].size()]
				if s3["by"] == null:
					s3["by"] = "x"
					todo.append(func() -> void:
						_seat(_rand_npc(s3["x"], s3["z"], s3["h"], "sit"), s3))
			for i in 1 + n / 2:
				var w2: float = i * 5.0 - 6.0
				todo.append(func() -> void:
					_visitor(w2))
		"clothes", "market":
			for i in mini(n, cur["spots"].size()):
				var w1: float = i * 4.0 - 6.0
				todo.append(func() -> void:
					_visitor(w1))
		"barber":
			_barber_people(n)
		"auction":
			for i in mini(cur["seats"].size(), n * 2 + 2):
				var s2: Dictionary = cur["seats"][(i * 5) % cur["seats"].size()]
				if s2["by"] == null:
					s2["by"] = "x"
					todo.append(func() -> void:
						_seat(_rand_npc(s2["x"], s2["z"], s2["h"], "sit"), s2))
		"show":
			_lot_people(n)
		"fix", "tune", "paint", "home":
			se["pose"] = "work" if ty != "home" else "idle"
			if n > 2:
				cur["npcs"].append(_rand_npc(w[0], w[1] - 3.5, w[2], "talk", 0))


func _seat(n: Dictionary, s: Dictionary) -> void:
	s["by"] = n["n"]
	n["seat"] = s
	n["g"].position.y = game.sit_y(n["x"], n["z"])
	n["sit"] = true
	cur["npcs"].append(n)


# زبون يدخل، يتفرج، ويطلع
func _visitor(delay: float) -> void:
	var x: float = cur["x"] + randf_range(-10, 10)
	var z: float = float(cur["z1"]) + randf_range(12, 18)
	var n: Dictionary = _rand_npc(x, z, PI, "idle")
	n["walk"] = true
	n["wait"] = maxf(0.0, delay)
	n["phase"] = "out"
	if delay < 0.0 and cur["spots"].size() > 0:
		# موجود جوّه من البداية
		var s: Array = _spot(n)
		n["x"] = s[0]
		n["z"] = s[1]
		n["h"] = s[2]
		n["phase"] = "look"
		n["wait"] = randf_range(3, 9)
	cur["npcs"].append(n)


func _list(l: String, men: bool) -> Array:
	var out: Array = []
	for q in cur[l]:
		if q["men"] == men:
			out.append(q)
	return out


# الحلاق: واحد على الكرسي والباقين ينتظرون دورهم
func _barber_people(n: int) -> void:
	bt = {}
	for men in [true, false]:
		var ch: Dictionary = _list("chairs", men)[0]
		var wt: Array = _list("wait", men)
		var se: Dictionary = cur["seller"]
		if men:
			se["x"] = ch["x"]
			se["z"] = float(ch["z"]) + 0.95
			se["h"] = PI
			se["pose"] = "work"
			se["role"] = "bar1"
		else:
			se = make_npc(People.random_look("f"), "ست زينة", ch["x"], float(ch["z"]) + 0.95, PI, "work")
			se["role"] = "bar0"
			cur["npcs"].append(se)
		var st: Dictionary = {"men": men, "chair": ch, "by": se, "client": {}, "left": randf_range(14, 26), "me": false, "coming": true, "line": []}
		bt[men] = st
		todo.append(func() -> void:
			var cu: Dictionary = _rand_npc(ch["x"], ch["z"], PI, "sit", 0 if men else 1)
			_sit(cu, ch)
			cur["npcs"].append(cu)
			st["client"] = cu
			st["coming"] = false)
		for i in clampi(n - 2, 1, 3):
			var s: Dictionary = wt[i + 1]
			s["by"] = "x"
			todo.append(func() -> void:
				_seat(_rand_npc(s["x"], s["z"], s["h"], "sit", 0 if men else 1), s))


func _sit(n: Dictionary, s: Dictionary) -> void:
	n["x"] = s["x"]
	n["z"] = s["z"]
	n["h"] = s["h"]
	n["pose"] = "sit"
	n["sit"] = true
	n["g"].position.y = game.sit_y(n["x"], n["z"])


func _stand(n: Dictionary) -> void:
	n.erase("sit")
	n["pose"] = "idle"
	n["g"].position.y = 0.12


# دور الحلاقة يمشي وحده، وإذا اللاعب ينتظر يصير دوره
func _turns(dt: float) -> void:
	for men in bt:
		var st: Dictionary = bt[men]
		# لاعب بالدور طلع من المحل أو من العالم
		for id in st["line"].duplicate():
			if (int(id) == 0 and game.turn.is_empty()) or int(id) != 0 and (not game.net.players.has(id) or game.net.shop_of(id) != game.city.place_no(cur["p"]["id"])):
				st["line"].erase(id)
				if st["line"].is_empty():
					next_client(men)
		if st["client"].is_empty():
			continue
		st["left"] -= dt
		if st["left"] > 0.0:
			if not inside or randf() > dt * 0.6:
				continue
			game.sounds.hit("snip", randf_range(0.9, 1.15))
			continue
		var cu: Dictionary = st["client"]
		st["client"] = {}
		_stand(cu)
		say(st["by"], Talk.fill("نعيماً {n}، <نورت/نورتي>!", fem_of(st["by"]), fem_of(cu), cu["n"]), "clap")
		_leave(cu)
		if st["line"].is_empty():
			next_client(men)


func _leave(n: Dictionary) -> void:
	var d: Dictionary = cur["p"]["door"]
	n["path"] = [[n["x"] + 1.0, float(n["z"]) + 1.2], [n["x"], float(cur["z0"]) + 9.5], [d["x"] + (1.4 if n["x"] > d["x"] else -1.4), float(d["z"]) - 4.0], [d["x"], d["z"] + 2.5], [d["x"] + randf_range(-14, 14), d["z"] + 16.0]]
	n["after"] = func() -> void:
		cur["npcs"].erase(n)
		n["g"].queue_free()


# أول واحد بالانتظار يروح للكرسي، وزبون جديد يدخل ويكعد مكانه
func next_client(men: bool) -> void:
	if cur.is_empty() or not bt.has(men):
		return
	if mirror:
		bt[men]["me"] = false
		bt[men]["coming"] = true
		game.crowd.chair(men, "free")
		return
	var st: Dictionary = bt[men]
	var ch: Dictionary = st["chair"]
	st["me"] = false
	st["line"].erase(0)
	if not st["line"].is_empty() or not st["client"].is_empty() or st["coming"]:
		return
	for n in cur["npcs"]:
		if n.has("seat") and n.get("sit", false) and n["seat"].get("men") == men:
			var s: Dictionary = n["seat"]
			n.erase("seat")
			_stand(n)
			st["coming"] = true
			n["path"] = [[s["x"], float(s["z"]) - 1.6], [ch["x"] + 1.2, float(ch["z"]) + 2.4], [ch["x"] + 1.0, float(ch["z"])]]
			n["after"] = func() -> void:
				_sit(n, ch)
				st["client"] = n
				st["coming"] = false
				st["left"] = randf_range(6, 9) if st["me"] else randf_range(22, 38)
			var d: Dictionary = cur["p"]["door"]
			var nw: Dictionary = _rand_npc(d["x"] + randf_range(-9, 9), d["z"] + 14.0, PI, "idle", 0 if men else 1)
			nw["path"] = [[d["x"], d["z"] + 2.5], [d["x"] + (1.4 if men else -1.4), float(d["z"]) - 4.0], [s["x"], float(s["z"]) - 1.6], [s["x"], s["z"]]]
			nw["after"] = func() -> void:
				_sit(nw, s)
				nw["seat"] = s
				s["by"] = nw["n"]
			cur["npcs"].append(nw)
			return


func _lot_people(n: int) -> void:
	var k: int = 0
	for q in cur["lot"]:
		if k % (3 if n > 4 else 4) == 0 and not q["sold"]:
			var side: float = 1.9
			todo.append(func() -> void:
				var a: Dictionary = make_npc(People.random_look("m"), q["c"]["who"], q["x"] + side, q["z"] + 1.6, 0.0, "raise")
				a["shout"] = true
				q["seller"] = a
				a["role"] = "own%d" % q["i"]
				cur["npcs"].append(a))
		k += 1
	# مجاميع يتفاوضون
	var x: float = cur["x"]
	var z: float = cur["z1"]
	for g in 1 + n / 3:
		var gx: float = x + [-8.0, 8.0, -9.0][g % 3]
		var gz: float = z + 20.0 + g * 14.0
		for i in 3 if n > 2 else 2:
			var an: float = TAU * i / 3.0
			todo.append(func() -> void:
				var m: Dictionary = _rand_npc(gx + sin(an) * 0.95, gz + cos(an) * 0.95, an + PI, "talk", 0)
				m["deal"] = true
				cur["npcs"].append(m))
	for i in n / 2 + 1:
		todo.append(func() -> void:
			var b: Dictionary = _rand_npc(x + randf_range(-6, 6), z + randf_range(14, 50), 0.0, "idle", 0)
			b["roam"] = true
			cur["npcs"].append(b))


func _go(n: Dictionary, tx: float, tz: float, dt: float) -> bool:
	var d := Vector2(tx - n["x"], tz - n["z"])
	var l: float = d.length()
	if l < 0.12:
		return true
	var st: float = minf(l, 1.55 * float(n.get("fast", 1.0)) * dt)
	n["x"] += d.x / l * st
	n["z"] += d.y / l * st
	n["h"] = lerp_angle(n["h"], atan2(d.x, d.y), minf(1.0, dt * 9.0))
	n["ph"] += st * 2.4
	n["moving"] = true
	return false


func _npc(n: Dictionary, dt: float) -> void:
	var g: Node3D = n["g"]
	n["t"] += dt
	n["moving"] = false
	if n["say"] > 0.0:
		n["say"] -= dt
		if n["say"] <= 0.0:
			n["lbl"].visible = false
			n["face"] = false
	var busy: bool = n["act_t"] > 0.0
	if busy:
		n["act_t"] -= dt
	elif n["path"].size() > 0:
		var p: Array = n["path"][0]
		if _go(n, p[0], p[1], dt):
			n["path"].pop_front()
			if n["path"].is_empty() and n.has("after"):
				var cb: Callable = n["after"]
				n.erase("after")
				cb.call()
	elif n["walk"]:
		_visit_step(n, dt)
	elif n.get("roam", false):
		n["wait"] -= dt
		if n["wait"] <= 0.0:
			var q: Dictionary = cur["lot"].pick_random()
			var ax: float = cur["x"] + (-8.0 if q["x"] < cur["x"] else 8.0)
			n["path"] = [[ax, n["z"]], [ax, q["z"] + 3.2], [q["x"], q["z"] + 3.2]]
			n["wait"] = randf_range(5, 12)
	var pp: Vector2 = game.pos2()
	g.position.x = n["x"]
	g.position.z = n["z"]
	var h: float = n["h"]
	if n["face"] and not n.has("sit") and not n["moving"]:
		h = atan2(pp.x - n["x"], pp.y - n["z"])
	g.rotation.y = lerp_angle(g.rotation.y, h, minf(1.0, dt * 7.0))
	if n["moving"]:
		Cars.walk(g, n["ph"], 0.55)
	else:
		Cars.pose(g, n["act"] if busy else n["pose"], n["t"])


# مكان فارغ يتفرج منه، حتى ما يوگفون اثنين فوگ بعض
func _spot(n: Dictionary) -> Array:
	var l: Array = cur["spots"].duplicate()
	for q in cur["npcs"]:
		if q != n and q.has("spot"):
			l.erase(q["spot"])
	var s: Array = l.pick_random() if not l.is_empty() else [cur["x"] + randf_range(-3, 3), float(cur["z1"]) - randf_range(3, 5), PI]
	n["spot"] = s
	return s


func _visit_step(n: Dictionary, dt: float) -> void:
	n["wait"] -= dt
	if n["wait"] > 0.0:
		return
	var d: Dictionary = cur["p"]["door"]
	if n["phase"] == "out":
		var sp: Array = []
		if cur["spots"].size() > 0:
			sp = _spot(n)
		else:
			sp = [cur["x"] + randf_range(2, 8), float(cur["z0"]) + 6.6, PI]
		n["path"] = [[d["x"] + 0.7, d["z"] + 2.5], [d["x"] + 0.7, d["z"] - 2.5], [d["x"] + 0.7, sp[1] + randf_range(-0.4, 0.4)], [sp[0], sp[1]]]
		n["phase"] = "look"
		n["wait"] = randf_range(5, 13)
		n["pose"] = "talk" if randf() < 0.4 else "idle"
		n["end_h"] = sp[2]
		n["after"] = func() -> void:
			n["h"] = n["end_h"]
	else:
		n["path"] = [[d["x"] - 0.7, n["z"]], [d["x"] - 0.7, d["z"] - 2.5], [d["x"] - 0.7, d["z"] + 2.5], [d["x"] + randf_range(-14, 14), d["z"] + randf_range(12, 18)]]
		n["phase"] = "out"
		n.erase("spot")
		n["wait"] = randf_range(3, 9)


# مقعد فارغ
func free_seat(list: String, men: bool = true) -> Dictionary:
	for s in cur.get(list, []):
		if s["by"] == null and (not s.has("men") or s["men"] == men):
			return s
	return {}


# ============ مؤثرات ============

func fx(kind: String, pos: Vector3, col: Color, sec: float) -> CPUParticles3D:
	var q: float = [0.35, 0.7, 1.0][game.quality]
	var p := CPUParticles3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	p.local_coords = false
	var fade := Gradient.new()
	if kind == "spark":
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, 0.12)
		bm.material = m
		p.mesh = bm
		p.amount = maxi(12, int(70 * q))
		p.lifetime = 0.55
		p.direction = Vector3(0, 1, 0)
		p.spread = 75.0
		p.gravity = Vector3(0, -11, 0)
		p.initial_velocity_min = 2.5
		p.initial_velocity_max = 6.5
		p.color = col
	else:
		var qm := QuadMesh.new()
		var big: float = {"steam": 0.9, "water": 0.13, "foam": 0.3}.get(kind, 0.3)
		qm.size = Vector2(big, big)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.albedo_texture = _dot()
		qm.material = m
		p.mesh = qm
		if kind == "steam":
			p.amount = maxi(14, int(60 * q))
			p.lifetime = 1.5
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(1.0, 0.5, 2.1)
			p.direction = Vector3(0, 1, 0)
			p.spread = 50.0
			p.gravity = Vector3(0, 0.6, 0)
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 1.1
			p.scale_amount_min = 0.7
			p.scale_amount_max = 1.7
			fade.colors = PackedColorArray([Color(col, 0.0), Color(col, 0.6), Color(col, 0.0)])
			fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
			p.color_ramp = fade
		else:
			p.amount = maxi(30, int((170 if kind == "water" else 110) * q))
			p.lifetime = 0.6
			p.direction = Vector3(0, 0.12, 1)
			p.spread = 7.0 if kind == "water" else 11.0
			p.gravity = Vector3(0, -7, 0)
			p.initial_velocity_min = 8.0 if kind == "water" else 5.5
			p.initial_velocity_max = 10.0 if kind == "water" else 7.0
			p.color = col
			if kind == "foam":
				# رذاذ أبيض ينفتح ويتكسر مثل رغوة المكينة
				p.lifetime = 0.55
				p.gravity = Vector3(0, -4.5, 0)
				p.amount = maxi(45, int(190 * q))
				p.spread = 8.0
				p.scale_amount_min = 0.5
				p.scale_amount_max = 1.25
				var gr := Curve.new()
				gr.add_point(Vector2(0.0, 0.35))
				gr.add_point(Vector2(1.0, 1.0))
				p.scale_amount_curve = gr
				fade.colors = PackedColorArray([Color(col, 0.95), Color(col, 0.7), Color(col, 0.0)])
				fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
				p.color = Color.WHITE
				p.color_ramp = fade
	p.position = pos
	game.add_child(p)
	p.emitting = true
	if sec > 0.0:
		get_tree().create_timer(sec).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.emitting = false)
		get_tree().create_timer(sec + 2.0).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free())
	return p


var dot_tex: GradientTexture2D


func _dot() -> GradientTexture2D:
	if dot_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		dot_tex = GradientTexture2D.new()
		dot_tex.width = 32
		dot_tex.height = 32
		dot_tex.gradient = g
		dot_tex.fill = GradientTexture2D.FILL_RADIAL
		dot_tex.fill_from = Vector2(0.5, 0.5)
		dot_tex.fill_to = Vector2(1.0, 0.5)
	return dot_tex
