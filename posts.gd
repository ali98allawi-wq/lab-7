extends Node3D
# أعمدة الضوا والأسلاك: ضربة قوية توگع العمود بالشارع، والخفيفة تهزه. يختفي بعد 20 ثانية ويرجع

const City = preload("res://city.gd")
const LIE := 20.0
const LEN := 6.4

var game: Variant = null
var city: City
# مربع 10 متر -> أرقام الأعمدة
var cell: Dictionary = {}
# الأسلاك: مربع -> [كل وصلة]، ومجسمها
var spans: Dictionary = {}
var wires: Dictionary = {}
var of: Dictionary = {}
# الطايحين: رقم -> {n, a زاوية, w سرعتها, d اتجاه, t, end, wob}
var down: Dictionary = {}
var shake: Dictionary = {}
var mat: StandardMaterial3D


func setup() -> void:
	city = game.city
	for i in city.lamps.size() / 4:
		var k: int = _cell(city.lamps[i * 4], city.lamps[i * 4 + 2])
		if not cell.has(k):
			cell[k] = []
		cell[k].append(i)
	mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("15191c")
	for l in city.d["lines"]:
		for j in range(1, l.size()):
			var a: int = int(l[j - 1])
			var b: int = int(l[j])
			var p: Vector3 = _base(a)
			var key: int = floori(p.x / City.CH) * 64 + floori(p.z / City.CH)
			if not spans.has(key):
				spans[key] = []
			spans[key].append([a, b])
			for q in [a, b]:
				if not of.has(q):
					of[q] = []
				if not of[q].has(key):
					of[q].append(key)
	for key in spans:
		_wire(key)


func _cell(x: float, z: float) -> int:
	return floori(x / 10.0) * 10000 + floori(z / 10.0)


func _base(i: int) -> Vector3:
	return Vector3(city.lamps[i * 4], city.lamps[i * 4 + 1], city.lamps[i * 4 + 2])


# أسلاك المربع: كل وصلة سلكين مرتخيات، بدون الأعمدة الطايحة
func _wire(key: int) -> void:
	var v := PackedVector3Array()
	var c0: Vector3 = Vector3.ZERO
	for s in spans[key]:
		if down.has(s[0]) or down.has(s[1]):
			continue
		if c0 == Vector3.ZERO:
			c0 = _base(s[0])
		# السلك ما يتقاطع: نختار الطرف الأقرب
		var f: float = 1.0
		if city.lamp_top(s[0], 1.0).distance_to(city.lamp_top(s[1], 1.0)) > city.lamp_top(s[0], 1.0).distance_to(city.lamp_top(s[1], -1.0)):
			f = -1.0
		for m in [1.0, -1.0]:
			var a: Vector3 = city.lamp_top(s[0], m)
			var b: Vector3 = city.lamp_top(s[1], m * f)
			var sag: float = minf(0.9, a.distance_to(b) * 0.022)
			var last: Vector3 = a
			for k in range(1, 7):
				var t: float = k / 6.0
				var p: Vector3 = a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
				v.append(last)
				v.append(p)
				last = p
	if not wires.has(key):
		var n := MeshInstance3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		city.detail_nodes.append(n)
		wires[key] = n
	if v.is_empty():
		wires[key].mesh = null
		return
	var a2: Array = []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v
	var m2 := ArrayMesh.new()
	m2.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a2)
	m2.surface_set_material(0, mat)
	wires[key].mesh = m2


# أقرب عمود واگف من النقطة
func near(x: float, z: float, r: float) -> int:
	var best: int = -1
	var cx: int = floori(x / 10.0)
	var cz: int = floori(z / 10.0)
	for a in range(cx - 1, cx + 2):
		for b in range(cz - 1, cz + 2):
			for i in cell.get(a * 10000 + b, []):
				if down.has(i):
					continue
				var d: float = Vector2(city.lamps[i * 4] - x, city.lamps[i * 4 + 2] - z).length()
				if d < r:
					r = d
					best = i
	return best


func _show(i: int, on: bool) -> void:
	var q: Array = city.lamp_at[i]
	var t := Transform3D(Basis(Vector3.UP, city.lamps[i * 4 + 3]), _base(i))
	if not on:
		t = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _base(i) - Vector3(0, 30, 0))
	for m in q[0]:
		m.multimesh.set_instance_transform(q[1], t)


func _solid(i: int, on: bool) -> void:
	var p: Vector3 = _base(i)
	var k: int = _cell(p.x, p.z)
	if on:
		city.pole(p.x, p.z, 0.16)
	elif city.poles.has(k):
		for q in city.poles[k]:
			if absf(q.x - p.x) < 0.05 and absf(q.y - p.z) < 0.05:
				city.poles[k].erase(q)
				break


# سيارة ضربت شي قريب: إذا عمود، يوگع أو يهتز. يرجع true إذا وگع
func strike(x: float, z: float, dir: Vector2, sp: float) -> bool:
	var i: int = near(x, z, 2.2)
	if i < 0:
		return false
	if sp < 7.5:
		if sp > 1.5:
			rock(i, dir, sp)
			game.net.post(i, atan2(dir.x, dir.y), sp)
		return false
	fell(i, atan2(dir.x, dir.y), sp)
	game.net.post(i, atan2(dir.x, dir.y), sp)
	return true


func hit_from_net(i: int, h: float, sp: float) -> void:
	if i < 0 or i >= city.lamp_at.size() or down.has(i):
		return
	if sp < 7.5:
		rock(i, Vector2(sin(h), cos(h)), sp)
	else:
		fell(i, h, sp)


func _node(i: int) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = city.lamp_at[i][0][0].multimesh.mesh
	n.add_child(m)
	add_child(n)
	n.position = _base(i)
	m.rotation.y = city.lamps[i * 4 + 3]
	return n


func rock(i: int, dir: Vector2, sp: float) -> void:
	if shake.has(i):
		return
	_show(i, false)
	shake[i] = {"n": _node(i), "d": dir, "t": 0.0, "k": clampf(sp * 0.011, 0.02, 0.09)}


func fell(i: int, h: float, sp: float) -> void:
	if shake.has(i):
		shake[i]["n"].queue_free()
		shake.erase(i)
	var d := Vector2(sin(h), cos(h))
	var b: Vector3 = _base(i)
	_show(i, false)
	_solid(i, false)
	# الگاع بآخر العمود: الطلعة توگفه قبل والنزلة تخليه ينزل أكثر
	var ge: float = city.floor_y(b.x + d.x * LEN, b.z + d.y * LEN, b.y + 1.5)
	down[i] = {"n": _node(i), "d": d, "a": 0.04, "w": clampf(sp * 0.085, 0.6, 2.4), "t": 0.0, "end": clampf(PI / 2.0 - atan2(ge - b.y, LEN) - 0.035, 0.9, 2.0), "wob": 0.0, "b": b}
	for key in of.get(i, []):
		_wire(key)
	if game.pos2().distance_to(Vector2(b.x, b.z)) < 60.0:
		game.sounds.hit("hit", 0.86)


func _pose(q: Dictionary) -> void:
	var d: Vector2 = q["d"]
	q["n"].quaternion = Quaternion(Vector3(d.y, 0, -d.x), q["a"])


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	for i in shake.keys():
		var q: Dictionary = shake[i]
		q["t"] += dt
		var a: float = sin(q["t"] * 17.0) * exp(-float(q["t"]) * 3.2) * float(q["k"])
		var d: Vector2 = q["d"]
		q["n"].quaternion = Quaternion(Vector3(d.y, 0, -d.x), a)
		if q["t"] > 1.5:
			q["n"].queue_free()
			shake.erase(i)
			_show(i, true)
	for i in down.keys():
		var q: Dictionary = down[i]
		q["t"] += dt
		var end: float = q["end"]
		if q["a"] < end or q["w"] != 0.0:
			# عمود يوگع من گاعدته: الجاذبية تسرّعه كل ما مال
			q["w"] += 1.5 * 9.8 / LEN * sin(q["a"]) * dt
			q["a"] += float(q["w"]) * dt
			if q["a"] >= end:
				q["a"] = end
				if q["w"] > 0.7:
					if game.pos2().distance_to(Vector2(q["b"].x, q["b"].z)) < 60.0:
						game.sounds.hit("hit", 1.12)
					q["w"] = -float(q["w"]) * 0.16
				else:
					q["w"] = 0.0
		q["wob"] = maxf(0.0, float(q["wob"]) - dt * 2.5)
		_pose(q)
		if q["wob"] > 0.0:
			q["n"].rotate_object_local(Vector3.UP, sin(q["t"] * 30.0) * 0.05 * float(q["wob"]))
			q["n"].position.y = float(q["b"].y) + absf(sin(q["t"] * 24.0)) * 0.05 * float(q["wob"])
		else:
			q["n"].position.y = q["b"].y
		if q["t"] > LIE - 0.8:
			q["n"].scale = Vector3.ONE * maxf(0.01, (LIE - float(q["t"])) / 0.8)
		if q["t"] > LIE:
			q["n"].queue_free()
			down.erase(i)
			_show(i, true)
			_solid(i, true)
			for key in of.get(i, []):
				_wire(key)


# الي يدوس على العمود الطايح يرتفع شوي، والعمود يهتز
func lift(x: float, z: float, wob: bool = true) -> float:
	for i in down:
		var q: Dictionary = down[i]
		if q["w"] != 0.0 and q["a"] < 1.3:
			continue
		var b := Vector2(q["b"].x, q["b"].z)
		var p := Vector2(x, z)
		if absf(p.x - b.x) + absf(p.y - b.y) > 9.0:
			continue
		var d: float = Geometry2D.get_closest_point_to_segment(p, b + q["d"] * 0.3, b + q["d"] * LEN).distance_to(p)
		if d < 0.34:
			if wob:
				q["wob"] = 1.0
			return 0.17 * (1.0 - smoothstep(0.12, 0.34, d))
	return 0.0
