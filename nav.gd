extends RefCounted
# حساب أقصر طريق للوجهة على شبكة الشوارع

const City = preload("res://city.gd")

var city: City
var target: Dictionary = {}
var dist: Dictionary = {}
var path: Array = []
# ارتفاع كل نقطة بالطريق (نفس ترتيب path)
var high: Array = []
var length: float = 0.0


func _init(c: City) -> void:
	city = c


# أقرب نقطة بنص شارع
func snap_road(x: float, z: float) -> Dictionary:
	var q: Dictionary = city.near_edge(Vector2(x, z), true, 900.0)
	if q.is_empty():
		return {"p": Vector2(x, z), "e": 0, "s": 0.0, "f": Vector2(0, 1)}
	return q


func set_place(p: Dictionary) -> void:
	var s: Dictionary = snap_road(p["x"], p["rz"])
	target = {"id": p["id"], "n": p["n"], "p": Vector2(p["x"], p["z"]), "r": s["p"], "e": s["e"], "s": s["s"], "lot": p}
	_field()


func set_point(x: float, z: float) -> void:
	var q: Dictionary = city.near_edge(Vector2(x, z), false, 900.0)
	var s: Dictionary = q if not q.is_empty() else snap_road(x, z)
	target = {"id": "", "n": "النقطة المحددة", "p": s["p"], "r": s["p"], "e": s["e"], "s": s["s"]}
	_field()


func clear() -> void:
	target = {}
	dist = {}
	path = []
	high = []
	length = 0.0


# المسافة من كل تقاطع إلى الهدف (دايكسترا)
func _field() -> void:
	dist = {}
	var e: Dictionary = city.edges[target["e"]]
	var open: Dictionary = {}
	open[e["a"]] = float(target["s"])
	open[e["b"]] = minf(float(open.get(e["b"], 1e9)), float(e["l"]) - float(target["s"]))
	while not open.is_empty():
		var n: int = -1
		var bd: float = 1e18
		for k in open:
			if open[k] < bd:
				bd = open[k]
				n = k
		open.erase(n)
		dist[n] = bd
		for q in city.adj[n]:
			var g: Dictionary = city.edges[q[0]]
			var m: int = g["b"] if q[1] == 1 else g["a"]
			if dist.has(m):
				continue
			# الترابي أبطأ، فنفضل المبلط
			var nd: float = bd + float(g["l"]) * (1.7 if g["c"] == 0 else 1.0)
			if nd < float(open.get(m, 1e18)):
				open[m] = nd


# نقاط الشارع من مسافة لمسافة
func _run(i: int, s0: float, s1: float) -> void:
	var e: Dictionary = city.edges[i]
	var l: PackedFloat32Array = e["s"]
	var o: Array = city.on_edge(i, s0)
	_add(o[0], o[2])
	var n: int = l.size()
	if s1 >= s0:
		for k in n:
			if l[k] > s0 + 1.0 and l[k] < s1 - 1.0:
				_add(Vector2(e["p"][k].x, e["p"][k].z), e["p"][k].y)
	else:
		for k in range(n - 1, -1, -1):
			if l[k] < s0 - 1.0 and l[k] > s1 + 1.0:
				_add(Vector2(e["p"][k].x, e["p"][k].z), e["p"][k].y)
	o = city.on_edge(i, s1)
	_add(o[0], o[2])


func _add(p: Vector2, y: float) -> void:
	if path.is_empty() or path[-1].distance_to(p) > 1.0:
		path.append(p)
		high.append(y)


# يرجع true إذا وصلنا
func update(pos: Vector2) -> bool:
	path = []
	high = []
	length = 0.0
	if target.is_empty():
		return false
	var goal: Vector2 = target["p"]
	if pos.distance_to(goal) < 9.0:
		return true
	_add(pos, city.floor_y(pos.x, pos.y))
	var rp: Vector2 = target["r"]
	var lot: bool = target.has("lot") and absf(pos.x - goal.x) < 52.0 and pos.y > float(target["lot"]["b"]) + 20.0 and pos.y < rp.y + 9.0
	if not lot:
		var s: Dictionary = city.near_edge(pos, false, 900.0)
		if not s.is_empty() and pos.distance_to(rp) > 12.0:
			if s["e"] == target["e"]:
				_run(s["e"], s["s"], target["s"])
			else:
				var e: Dictionary = city.edges[s["e"]]
				var da: float = float(s["s"]) + float(dist.get(e["a"], 1e9))
				var db: float = float(e["l"]) - float(s["s"]) + float(dist.get(e["b"], 1e9))
				var n: int = e["a"] if da < db else e["b"]
				_run(s["e"], s["s"], 0.0 if da < db else float(e["l"]))
				for q in 400:
					var te: Dictionary = city.edges[target["e"]]
					var best: float = 1e18
					var pick: Array = []
					if n == te["a"] and float(target["s"]) <= float(dist[n]) + 0.5:
						_run(target["e"], 0.0, target["s"])
						break
					if n == te["b"] and float(te["l"]) - float(target["s"]) <= float(dist[n]) + 0.5:
						_run(target["e"], te["l"], target["s"])
						break
					for a in city.adj[n]:
						var g: Dictionary = city.edges[a[0]]
						var m: int = g["b"] if a[1] == 1 else g["a"]
						var w: float = float(dist.get(m, 1e18)) + float(g["l"]) * (1.7 if g["c"] == 0 else 1.0)
						if w < best:
							best = w
							pick = [a, m]
					if pick.is_empty():
						break
					var ed: Dictionary = city.edges[pick[0][0]]
					if pick[0][1] == 1:
						_run(pick[0][0], 0.0, ed["l"])
					else:
						_run(pick[0][0], ed["l"], 0.0)
					n = pick[1]
		_add(rp, city.floor_y(rp.x, rp.y))
	_add(goal, city.floor_y(goal.x, goal.y))
	for k in range(1, path.size()):
		length += path[k].distance_to(path[k - 1])
	return false


# نقطة واتجاه وارتفاع على بعد d من بداية الطريق
func along(d: float) -> Array:
	for k in range(1, path.size()):
		var a: Vector2 = path[k - 1]
		var b: Vector2 = path[k]
		var l: float = a.distance_to(b)
		if d <= l:
			var t: float = d / maxf(l, 0.01)
			return [a.lerp(b, t), atan2(b.x - a.x, b.y - a.y), lerpf(high[k - 1], high[k], t)]
		d -= l
	return []
