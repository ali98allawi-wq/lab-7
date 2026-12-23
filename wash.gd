extends Node
# الغسل: توقف بالبقعة، تشغّل المكينة، ماي، رغوة تايت، ماي، وتطلع تلمع

const Buf = preload("res://meshbuf.gd")
const Cars = preload("res://cars.gd")
const Rope = preload("res://rope.gd")
const BLUE := Color("1c6fb8")
const PINK := Color("cf5790")
const PRICE := 5
const N := 8
const STEPS := ["", "خذ صوندة الماي الزرقة", "رش السيارة بالماي من كل الجهات", "رجّع الماي وخذ صوندة التايت الوردية", "رش الرغوة على كل السيارة", "ارجع خذ صوندة الماي", "اشطف الرغوة بالماي"]

var game: Variant = null
var place: Dictionary = {}
# 0 ماكو، 1 ينتظر الصوندة، 2 ماي، 3 ينتظر التايت، 4 رغوة، 5 ينتظر الماي، 6 شطف
var step: int = 0
var hold: String = ""
var spraying: bool = false
var part: Array = []
var foam: Array = []
var jet: Dictionary = {}
var hose: Rope
var gun: Node3D
var puddle: MeshInstance3D
var puddle_mat: StandardMaterial3D
var wet: float = 0.0
var foam_t: float = 0.0
var foam_car: Node3D
var near: Dictionary = {}
var car_ref: Node3D
var spot: Vector2 = Vector2.ZERO


func setup() -> void:
	for p in game.city.places:
		if p["ty"] == "wash":
			place = p
	spot = Vector2(place["x"], place["z"])
	hose = make_hose()
	gun = make_gun()
	gun.visible = false
	game.add_child(gun)
	# بقعة الماي على الأرض
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	puddle_mat = StandardMaterial3D.new()
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_mat.albedo_texture = game.shops._dot()
	puddle_mat.albedo_color = Color(0.35, 0.62, 0.72, 0.0)
	puddle_mat.roughness = 0.1
	puddle_mat.metallic_specular = 0.8
	pm.material = puddle_mat
	puddle = MeshInstance3D.new()
	puddle.mesh = pm
	puddle.visible = false
	game.add_child(puddle)
	_reset_part()


func make_hose() -> Rope:
	var r := Rope.new()
	r.setup(34, 0.034, BLUE, false)
	r.floor_y = 0.13
	r.visible = false
	game.add_child(r)
	return r


# مسدس الرش: ماسورة ومقبض وفوهة
func make_gun() -> Node3D:
	var root := Node3D.new()
	var o := Buf.new()
	o.box(0, -0.035, 0.36, 0.07, 0.07, 0.72, "26363c")
	o.box(0, -0.16, 0.1, 0.06, 0.15, 0.09, "15191c")
	o.box(0, -0.12, 0.32, 0.05, 0.09, 0.07, "15191c")
	o.box(0, -0.055, 0.7, 0.11, 0.11, 0.1, "ffc93c")
	var m := MeshInstance3D.new()
	m.mesh = o.mesh(game.mat)
	root.add_child(m)
	return root


func _reset_part() -> void:
	part = []
	for i in N:
		part.append(0.0)


func active() -> bool:
	return step > 0


# نص المهمة الحالية
func text() -> String:
	if step <= 0:
		return ""
	var t: String = STEPS[step]
	if step == 2 or step == 4 or step == 6:
		t += "  %d%%" % roundi(_done() * 100.0)
	return t


func _done() -> float:
	var s: float = 0.0
	for x in part:
		s += x
	return s / N


func _car() -> Vector2:
	return Vector2(game.car_x, game.car_z)


func update(dt: float) -> void:
	near = {}
	var me: Vector2 = game.pos2()
	var d: float = me.distance_to(spot)
	if d > 70.0:
		if step > 0:
			stop()
		wet = maxf(0.0, wet - dt * 0.02)
		_puddle()
		return
	var ready: bool = _car().distance_to(spot) < 4.5
	var x: float = place["x"]
	var z: float = place["z"]
	var mach := Vector2(x + 10.0, z - 0.6)
	var water := Vector2(x + 12.6, z - 0.6)
	var tide := Vector2(x + 15.0, z - 0.6)
	if step == 0:
		if game.in_car:
			if ready and absf(game.v) < 1.0:
				near = {"act": "hint", "t": "انزل وشغّل مكينة الغسل"}
		elif me.distance_to(mach) < 2.4:
			near = {"act": "wash_go", "t": "شغّل المكينة، %s" % game.money(PRICE)}
	elif not game.in_car:
		if (step == 1 or step == 5) and me.distance_to(water) < 2.2:
			near = {"act": "wash_water", "t": "خذ صوندة الماي"}
		elif step == 3 and me.distance_to(tide) < 2.2:
			near = {"act": "wash_tide", "t": "خذ صوندة التايت"}
	if step > 0 and (not ready or game.in_car):
		stop()
		game.toast("وقف الغسل، السيارة تحركت")
	_spray(dt)
	_hose_draw(water if hold == "water" else tide, dt)
	_puddle()


func act(a: String) -> void:
	match a:
		"wash_go":
			if _car().distance_to(spot) > 4.5:
				game.toast("وقّف سيارتك جوّه خطوط الغسل أول")
				return
			if game.my_car()["d"] >= 0.97:
				game.toast("سيارتك نظيفة وتلمع")
				return
			if not game.pay(PRICE):
				return
			game.visit("wash")
			game.sounds.hit("pour")
			car_ref = game.car_node
			step = 1
			_reset_part()
		"wash_water":
			_take("water")
			step = 2 if step == 1 else 6
			_reset_part()
		"wash_tide":
			_take("foam")
			step = 4
			_reset_part()
		"hint":
			game.toast("المكينة الزرقة على يمين السقيفة")


func _take(k: String) -> void:
	hold = k
	game.sounds.hit("click", 0.7)
	hose.reset()
	hose.tone(BLUE if k == "water" else PINK)
	game.me_pose = "hold"
	if jet.has("p") and is_instance_valid(jet["p"]):
		jet["p"].queue_free()
	jet = {"p": game.shops.fx(k, Vector3.ZERO, Color(0.82, 0.94, 1.0, 0.75) if k == "water" else Color(1, 1, 1, 0.95), 0.0)}
	jet["p"].emitting = false


func _drop() -> void:
	hold = ""
	spraying = false
	hose.reset()
	gun.visible = false
	game.me_pose = ""
	if jet.has("p") and is_instance_valid(jet["p"]):
		jet["p"].queue_free()
	jet = {}


func stop() -> void:
	_drop()
	step = 0
	end_foam(foam)
	if not foam.is_empty():
		game.net.foam([])
	foam = []


func _spray(dt: float) -> void:
	var on: bool = spraying and hold != "" and not game.in_car
	if hold == "":
		return
	var me: Vector2 = game.pos2()
	var car: Vector2 = _car()
	var to: Vector2 = car - me
	var p: CPUParticles3D = jet["p"]
	if on and to.length() < _reach() + 1.0 and game.joy.length() < 0.2:
		# اللاعب يدير وجهه للسيارة وحده
		game.me_h = lerp_angle(game.me_h, atan2(to.x, to.y), minf(1.0, dt * 6.0))
	var h: float = game.me_h
	p.position = _at(0.03, 1.27, 1.1)
	p.rotation = Vector3(0, h, 0)
	p.emitting = on
	if not on:
		return
	wet = minf(1.0, wet + dt * 0.05)
	var aim: float = absf(wrapf(atan2(to.x, to.y) - h, -PI, PI))
	if to.length() > _reach() or aim > 0.75:
		return
	# الجهة الي واگف بيها اللاعب حول السيارة
	var a: float = wrapf(atan2(-to.x, -to.y) - game.car_h, 0.0, TAU)
	var s: float = a / TAU * N
	for i in N:
		var q: float = absf(wrapf(s - i - 0.5, -N / 2.0, N / 2.0))
		if q < 1.15:
			part[i] = minf(1.0, part[i] + dt * (0.95 if q < 0.65 else 0.55))
	if step == 4 or step == 6:
		_foam_show()
	if _done() >= 0.93:
		_next()


# السيارات الطويلة تنرش من مسافة أبعد عن مركزها
func _reach() -> float:
	return 3.4 + float(Cars.DATA[game.my_car()["k"]]["l"])


func _next() -> void:
	game.sounds.hit("click", 1.4)
	if step == 2:
		_drop()
		step = 3
	elif step == 4:
		_drop()
		step = 5
	elif step == 6:
		stop()
		wet = 1.0
		var c: Dictionary = game.my_car()
		c["d"] = 1.0
		game.add_xp(10.0)
		game.tasks.did("wash")
		game._make_car()
		game.sounds.hit("level")
		game.act_me("clap", "صارت تلمع!")
		game.toast("خلص الغسل، السيارة نظيفة 100%")
		game.shops.fx("steam", Vector3(game.car_x, 0.8, game.car_z), Color("dff6ff"), 0.8)


# الرغوة جزء من سطح السيارة نفسها: تمشي على شكلها وتسيل بالشطف
func make_foam(n: Node3D, kind: String) -> Array:
	var out: Array = []
	var cd: Dictionary = Cars.DATA[kind]
	var man: Variant = n.get_meta("driver") if n.has_meta("driver") else null
	var todo: Array = [n]
	while not todo.is_empty():
		var q: Node = todo.pop_back()
		if q == man:
			continue
		todo.append_array(q.get_children())
		if not (q is MeshInstance3D) or q.mesh == null:
			continue
		for i in q.mesh.get_surface_count():
			var m: Material = q.get_active_material(i)
			if m is ShaderMaterial and (m.shader == game.cars.car_sh or m.shader == game.cars.glass_sh) and not out.has(m):
				out.append(m)
	for m in out:
		m.set_shader_parameter("foam_z", Vector3(float(cd["w"]) + 0.1, float(cd["top"]) + 0.1, float(cd["l"]) + 0.1))
	return out


func set_foam(l: Array, vals: Array, n: Node3D) -> void:
	var v := PackedFloat32Array()
	for i in N:
		v.append(clampf(float(vals[i]), 0.0, 1.0) if i < vals.size() else 0.0)
	var at: Vector3 = n.global_position if n.is_inside_tree() else n.position
	for m in l:
		m.set_shader_parameter("foam_on", 1.0)
		m.set_shader_parameter("foam", v)
		m.set_shader_parameter("foam_at", at)
		m.set_shader_parameter("foam_h", Vector2(sin(n.rotation.y), cos(n.rotation.y)))


static func end_foam(l: Array) -> void:
	for m in l:
		m.set_shader_parameter("foam_on", 0.0)


func _foam_show() -> void:
	if foam.is_empty() or foam_car != game.car_node:
		foam_car = game.car_node
		foam = make_foam(game.car_node, game.my_car()["k"])
	var vals: Array = []
	for i in N:
		vals.append(part[i] if step == 4 else 1.0 - part[i])
	set_foam(foam, vals, game.car_node)
	foam_t -= get_process_delta_time()
	if foam_t <= 0.0:
		foam_t = 0.3
		game.net.foam(vals)


# نقطة بالنسبة للاعب: x يمينه ويساره، y ارتفاع، z كدامه
func _at(x: float, y: float, z: float) -> Vector3:
	var h: float = game.me_h
	var o: Vector3 = game.me_node.position
	return o + Vector3(cos(h) * x + sin(h) * z, y, -sin(h) * x + cos(h) * z)


# إذا الخرطوم راح يمر من تحت السيارة يلف من يم نهايتها
func _around(a: Vector2, b: Vector2, box_c: Array) -> Array:
	var c := Vector2(box_c[0], box_c[1])
	var h: float = box_c[2]
	var side := Vector2(cos(h), -sin(h))
	var front := Vector2(sin(h), cos(h))
	var p := Vector2((a - c).dot(side), (a - c).dot(front))
	var q := Vector2((b - c).dot(side), (b - c).dot(front))
	var bw: float = float(box_c[4]) + 0.2
	var bl: float = float(box_c[3]) + 0.3
	var box := Rect2(-bw, -bl, bw * 2.0, bl * 2.0)
	var hit: bool = false
	for i in 21:
		if box.has_point(p.lerp(q, i / 20.0)):
			hit = true
			break
	if not hit:
		return []
	var e: float = (bl + 0.5) * (1.0 if p.y + q.y > 0.0 else -1.0)
	var out: Array = []
	for m in [Vector2((bw + 0.5) * (1.0 if p.x > 0.0 else -1.0), e), Vector2((bw + 0.5) * (1.0 if q.x > 0.0 else -1.0), e)]:
		var w: Vector2 = c + side * m.x + front * m.y
		out.append(Vector3(w.x, 0.2, w.y))
	return out


# الصوندة: معلقة بالحامل، تنزل للگاع، تلف حول السيارة وتوصل لمسدس الرش. الطول ينسحب من البكرة حسب الحاجة
func _run_hose(r: Rope, from: Vector2, me: Vector3, h: float, grip: Vector3, car: Array, dt: float) -> void:
	var top := Vector3(from.x, 1.95, from.y - 1.15)
	var foot := Vector3(from.x, 0.17, from.y - 0.35)
	var back := Vector3(me.x - sin(h) * 0.5, 0.17, me.z - cos(h) * 0.5)
	var way: Array = [top, foot]
	way.append_array(_around(Vector2(foot.x, foot.z), Vector2(back.x, back.z), car))
	way.append(back)
	way.append(grip)
	var need: float = 1.4
	for i in way.size() - 1:
		need += way[i].distance_to(way[i + 1])
	var b: Array = car.duplicate()
	b[3] = float(b[3]) + 0.05
	b[4] = float(b[4]) + 0.05
	r.boxes = [b]
	if r.pts.size() != r.n:
		r.lay(way)
		r.length = need
	r.length = lerpf(r.length, need, minf(1.0, dt * 4.0))
	r.pull(top, grip, dt)


func _hose_draw(from: Vector2, dt: float) -> void:
	gun.visible = hold != ""
	if hold == "":
		return
	gun.position = _at(0.03, 1.27, 0.34)
	gun.rotation.y = game.me_h
	var cd: Dictionary = Cars.DATA[game.my_car()["k"]]
	_run_hose(hose, from, game.me_node.position, game.me_h, _at(0.03, 1.15, 0.36), [game.car_x, game.car_z, game.car_h, cd["l"], cd["w"]], dt)


# صوندة صاحبك تبين عندك هم. 1 ماي، 2 تايت
func friend_hose(q: Dictionary, kind: int, s: PackedFloat32Array, dt: float) -> void:
	if kind == 0:
		if is_instance_valid(q.get("hose")):
			q["hose"].queue_free()
			q["hose"] = null
		return
	var me: Vector3 = q["me"].position
	if Vector2(me.x, me.z).distance_to(spot) > 40.0 or not q["me"].visible:
		return
	if not is_instance_valid(q.get("hose")):
		q["hose"] = make_hose()
		q["hk"] = 0
	if q["hk"] != kind:
		q["hk"] = kind
		q["hose"].reset()
		q["hose"].tone(BLUE if kind == 1 else PINK)
	var h: float = q["me"].rotation.y
	var g: Vector3 = me + Vector3(cos(h) * 0.03 + sin(h) * 0.36, 1.15, -sin(h) * 0.03 + cos(h) * 0.36)
	var cd: Dictionary = Cars.DATA[q["kind"]]
	_run_hose(q["hose"], Vector2(float(place["x"]) + (12.6 if kind == 1 else 15.0), float(place["z"]) - 0.6), me, h, g, [s[6], s[7], s[8], cd["l"], cd["w"]], dt)


func _puddle() -> void:
	puddle.visible = wet > 0.02
	if puddle.visible:
		puddle.position = Vector3(spot.x, 0.19, spot.y)
		var s: float = 6.0 + wet * 9.0
		puddle.scale = Vector3(s, 1, s * 1.1)
		puddle_mat.albedo_color.a = 0.75 * wet
