extends Node3D
# الملاحة: شبكة الشوارع، أقصر طريق، وأسهم على الأرض

var game: Node = null
var pts: Array = []
var edges: Array = []
var adj: Array = []
# الهدف: مكان واسم وأيقونة. فاضي يعني ماكو
var goal: Dictionary = {}
var path := PackedVector3Array()
var redo: float = 0.0
var arrows: MultiMesh
var total: float = 0.0


func setup(j: Dictionary) -> void:
	for q in j["n"]:
		pts.append(Vector3(q[0], q[1], q[2]))
		adj.append([])
	for i in j["e"].size():
		var e: Dictionary = j["e"][i]
		var l := PackedVector3Array()
		for q in e["p"]:
			l.append(Vector3(q[0], q[1], q[2]))
		var len2: float = 0.0
		for k in range(1, l.size()):
			len2 += l[k].distance_to(l[k - 1])
		edges.append({"a": int(e["a"]), "b": int(e["b"]), "hw": float(e["hw"]), "k": str(e["k"]), "p": l, "len": len2})
		adj[int(e["a"])].append(i)
		adj[int(e["b"])].append(i)
	arrows = MultiMesh.new()
	arrows.transform_format = MultiMesh.TRANSFORM_3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var v: Array = [Vector3(0, 0, 0.75), Vector3(0, 0, 0.15), Vector3(0.85 * s, 0, -0.75), Vector3(0.85 * s, 0, -0.15)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v[i])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffc233")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color.a = 0.85
	st.set_material(m)
	arrows.mesh = st.commit()
	arrows.instance_count = 12
	arrows.visible_instance_count = 0
	arrows.custom_aabb = AABB(Vector3(-1000, -10, -1100), Vector3(2000, 200, 2000))
	var n := MultiMeshInstance3D.new()
	n.multimesh = arrows
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)


# أقرب نقطة على الشبكة: [ضلع، رقم النقطة، المسافة، المكان]
func snap(p: Vector3) -> Array:
	var best: Array = [0, 0, INF, Vector3.ZERO]
	for i in edges.size():
		var l: PackedVector3Array = edges[i]["p"]
		for k in range(1, l.size()):
			var a: Vector3 = l[k - 1]
			var d: Vector3 = l[k] - a
			var u: float = clampf((p - a).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
			var q: Vector3 = a + d * u
			var g: float = Vector2(q.x - p.x, q.z - p.z).length()
			if g < best[2]:
				best = [i, k, g, q]
	return best


# مكان على حافة أقرب شارع واتجاه السير بيه
func curb(p: Vector3) -> Array:
	var s: Array = snap(p)
	var e: Dictionary = edges[s[0]]
	var l: PackedVector3Array = e["p"]
	var k: int = clampi(s[1], 2, maxi(2, l.size() - 2))
	var d: Vector3 = (l[k] - l[k - 1]).normalized()
	var at: Vector3 = s[3]
	if s[1] < 2 or s[1] > l.size() - 2:
		at = l[k]
	var r: Vector3 = d.cross(Vector3.UP)
	var sd: float = 1.0 if (p - at).dot(r) >= 0.0 else -1.0
	var f: Vector3 = d * sd
	return [at + r * sd * (float(e["hw"]) - 1.45) + Vector3(0, 0.05, 0), atan2(f.x, f.z)]


func find(a: Vector3, b: Vector3) -> PackedVector3Array:
	var s: Array = snap(a)
	var g: Array = snap(b)
	var out := PackedVector3Array()
	if s[0] == g[0]:
		var l: PackedVector3Array = edges[s[0]]["p"]
		out.append(s[3])
		if s[1] < g[1]:
			for i in range(s[1], g[1]):
				out.append(l[i])
		else:
			for i in range(s[1] - 1, g[1] - 1, -1):
				out.append(l[i])
		out.append(g[3])
		return out
	var cost: Dictionary = {}
	var from: Dictionary = {}
	var open: Array = []
	var es: Dictionary = edges[s[0]]
	for q in [[es["a"], 0], [es["b"], 1]]:
		cost[q[0]] = _part(es["p"], s[1], s[3], q[1])
		from[q[0]] = [-1, s[0]]
		open.append(q[0])
	var eg: Dictionary = edges[g[0]]
	var ends: Dictionary = {eg["a"]: _part(eg["p"], g[1], g[3], 0), eg["b"]: _part(eg["p"], g[1], g[3], 1)}
	var best: float = INF
	var last: int = -1
	while not open.is_empty():
		var n: int = open[0]
		for q in open:
			if cost[q] < cost[n]:
				n = q
		open.erase(n)
		if cost[n] >= best:
			break
		if ends.has(n) and cost[n] + ends[n] < best:
			best = cost[n] + ends[n]
			last = n
		for i in adj[n]:
			var e: Dictionary = edges[i]
			var o: int = e["b"] if e["a"] == n else e["a"]
			var c: float = cost[n] + float(e["len"]) * (1.0 if float(e["hw"]) > 7.0 else 1.18)
			if not cost.has(o) or c < cost[o]:
				cost[o] = c
				from[o] = [n, i]
				if not open.has(o):
					open.append(o)
	if last < 0:
		return PackedVector3Array([a, b])
	var chain: Array = []
	var c2: int = last
	while c2 >= 0:
		chain.push_front([c2, from[c2][1]])
		c2 = from[c2][0]
	out.append(s[3])
	# من مكاننا لأول تقاطع
	var fl: PackedVector3Array = es["p"]
	if chain[0][0] == es["a"]:
		for i in range(s[1] - 1, -1, -1):
			out.append(fl[i])
	else:
		for i in range(s[1], fl.size()):
			out.append(fl[i])
	for i in range(1, chain.size()):
		var e: Dictionary = edges[chain[i][1]]
		var l: PackedVector3Array = e["p"]
		if e["a"] == chain[i - 1][0]:
			for k in l.size():
				out.append(l[k])
		else:
			for k in range(l.size() - 1, -1, -1):
				out.append(l[k])
	var gl: PackedVector3Array = eg["p"]
	if last == eg["a"]:
		for i in range(0, g[1]):
			out.append(gl[i])
	else:
		for i in range(gl.size() - 1, g[1] - 1, -1):
			out.append(gl[i])
	out.append(g[3])
	return out


func _part(l: PackedVector3Array, k: int, at: Vector3, end: int) -> float:
	var d: float = 0.0
	if end == 0:
		d = at.distance_to(l[k - 1])
		for i in range(k - 1, 0, -1):
			d += l[i].distance_to(l[i - 1])
	else:
		d = at.distance_to(l[k])
		for i in range(k + 1, l.size()):
			d += l[i].distance_to(l[i - 1])
	return d


func go(p: Vector3, nm: String, ic: String) -> void:
	goal = {"p": p, "n": nm, "i": ic}
	redo = 0.0


func stop() -> void:
	goal = {}
	path = PackedVector3Array()
	arrows.visible_instance_count = 0
	total = 0.0


func step(dt: float) -> void:
	if goal.is_empty():
		return
	var me: Vector3 = game.here()
	redo -= dt
	if redo <= 0.0:
		redo = 1.0
		path = find(me, goal["p"])
		total = 0.0
		for i in range(1, path.size()):
			total += path[i].distance_to(path[i - 1])
	var d: float = Vector2(goal["p"].x - me.x, goal["p"].z - me.z).length()
	if d < 9.0 and not goal.get("keep", false):
		game.ui.toast("وصلت: " + str(goal["n"]))
		stop()
		return
	# أسهم على الشارع لگدام
	var n: int = 0
	var gap: float = 9.0
	var run: float = fposmod(-game.t * 3.0, gap)
	var at: float = 5.0 + gap - run
	var s: float = 0.0
	for i in range(1, path.size()):
		var a: Vector3 = path[i - 1]
		var l: float = a.distance_to(path[i])
		while at < s + l and n < 12:
			var u: float = (at - s) / maxf(l, 0.001)
			var p: Vector3 = a.lerp(path[i], u) + Vector3(0, 0.10, 0)
			var f: Vector3 = (path[i] - a).normalized()
			if f.length() > 0.5:
				arrows.set_instance_transform(n, Transform3D(Basis.looking_at(-f, Vector3.UP), p))
				n += 1
			at += gap
		s += l
		if n >= 12:
			break
	arrows.visible_instance_count = n


# مسافة مكبرة للعرض، مثل ما طلب صاحب اللعبة
func far_text(m: float) -> String:
	var k: float = m * 0.02
	return "%.1f كم" % k if k < 10.0 else "%d كم" % int(k)
