extends RefCounted
# حساب أقصر طريق للوجهة

const City = preload("res://city.gd")
const C := 140.0

var city: City
var target: Dictionary = {}
var dist: Dictionary = {}
var seeds: Dictionary = {}
var path: Array = []
var length: float = 0.0


func _init(c: City) -> void:
	city = c


func snap_road(x: float, z: float) -> Dictionary:
	var i: int = clampi(roundi(x / C), 0, City.NX)
	var j: int = clampi(roundi(z / C), 0, City.NZ)
	var a: int = clampi(floori(x / C), 0, City.NX - 1)
	var b: int = clampi(floori(z / C), 0, City.NZ - 1)
	var vert: bool = absf(x - i * C) <= absf(z - j * C)
	if not vert and not city.is_open(a, j, a + 1, j):
		vert = true
	# بنص النهر ماكو شارع: على الجسر نبقى بيه، وبالماي نروح لأقرب ضفة
	if vert and not city.is_open(i, b, i, b + 1):
		if city.is_open(a, j, a + 1, j) and absf(z - j * C) < 12.0:
			vert = false
		else:
			i = City.RI if x < (City.RI + City.RW * 0.5) * C else City.RI + City.RW
	if vert:
		return {"p": Vector2(i * C, clampf(z, 0, City.WZ)), "e": [Vector2i(i, b), Vector2i(i, b + 1)]}
	return {"p": Vector2(clampf(x, 0, City.WX), j * C), "e": [Vector2i(a, j), Vector2i(a + 1, j)]}


func set_place(p: Dictionary) -> void:
	var i: int = p["i"]
	var j: int = p["j"]
	target = {"id": p["id"], "n": p["n"], "p": Vector2(p["x"], p["z"]), "r": Vector2(p["x"], p["rz"]), "e": [Vector2i(i, j + 1), Vector2i(i + 1, j + 1)], "i": i, "j": j}
	_field()


func set_point(x: float, z: float) -> void:
	var s: Dictionary = snap_road(x, z)
	target = {"id": "", "n": "النقطة المحددة", "p": s["p"], "r": s["p"], "e": s["e"], "i": -1, "j": -1}
	_field()


func clear() -> void:
	target = {}
	dist = {}
	path = []
	length = 0.0


func _field() -> void:
	dist = {}
	seeds = {}
	var queue: Array = []
	for e in target["e"]:
		var d: float = absf(target["r"].x - e.x * C) + absf(target["r"].y - e.y * C)
		dist[e] = d
		seeds[e] = d
		queue.append(e)
	while not queue.is_empty():
		var n: Vector2i = queue.pop_front()
		for d in City.D4:
			var m: Vector2i = n + d
			if not city.is_open(n.x, n.y, m.x, m.y):
				continue
			var nd: float = dist[n] + C
			if nd < dist.get(m, 1e9) - 0.01:
				dist[m] = nd
				queue.append(m)


# يرجع true إذا وصلنا
func update(pos: Vector2) -> bool:
	path = []
	length = 0.0
	if target.is_empty():
		return false
	var goal: Vector2 = target["p"]
	if pos.distance_to(goal) < 9.0:
		return true
	var pts: Array = [pos]
	var in_lot: bool = target["i"] >= 0 and absf(pos.x - goal.x) < 59.0 and pos.y > target["r"].y - 132.0 and pos.y < target["r"].y + 9.0
	var s: Dictionary = snap_road(pos.x, pos.y)
	var same: bool = s["e"][0] == target["e"][0] and s["e"][1] == target["e"][1]
	var rp: Vector2 = target["r"]
	if not in_lot and not (same and pos.distance_to(rp) < 45.0):
		if not same:
			var n: Vector2i = s["e"][0]
			var best: float = 1e9
			for e in s["e"]:
				var d: float = s["p"].distance_to(Vector2(e.x * C, e.y * C)) + dist.get(e, 1e9)
				if d < best:
					best = d
					n = e
			if pos.distance_to(s["p"]) > 13.0:
				pts.append(s["p"])
			if pos.distance_to(Vector2(n.x * C, n.y * C)) > 15.0:
				pts.append(Vector2(n.x * C, n.y * C))
			var last: int = -1
			for q in 60:
				if seeds.has(n) and seeds[n] <= dist[n] + 0.1:
					break
				var bk: int = -1
				var bs: float = 1e9
				for k in 4:
					var m: Vector2i = n + City.D4[k]
					if not city.is_open(n.x, n.y, m.x, m.y):
						continue
					var w: float = dist.get(m, 1e9) - (0.5 if k == last else 0.0)
					if w < bs:
						bs = w
						bk = k
				if bk < 0:
					break
				n = n + City.D4[bk]
				if bk == last:
					pts.pop_back()
				last = bk
				pts.append(Vector2(n.x * C, n.y * C))
		pts.append(rp)
	pts.append(goal)
	for p in pts:
		if path.is_empty() or path[-1].distance_to(p) > 1.0:
			path.append(p)
	for k in range(1, path.size()):
		length += path[k].distance_to(path[k - 1])
	return false


# نقطة واتجاه على بعد d من بداية الطريق
func along(d: float) -> Array:
	for k in range(1, path.size()):
		var a: Vector2 = path[k - 1]
		var b: Vector2 = path[k]
		var l: float = a.distance_to(b)
		if d <= l:
			var q: Vector2 = a.lerp(b, d / maxf(l, 0.01))
			return [q, atan2(b.x - a.x, b.y - a.y)]
		d -= l
	return []
