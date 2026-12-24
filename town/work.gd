extends Node3D
# الشغل: توصيل أكل، تكسي، ونقل بضاعة. دائرة استلام وبعدها دائرة تسليم

const Man = preload("res://man.gd")
const KINDS := {
	"food": ["توصيل طلبات", "burger", "خذ الطلب من المطعم ووصله للزبون"],
	"taxi": ["تكسي", "taxi", "اخذ الراكب من الرصيف ووصله لمكانه"],
	"box": ["نقل بضاعة", "box", "حمّل البضاعة من المخزن للمحل"],
}
var game: Node = null
# فاضي = ماكو شغل
var now: Dictionary = {}
var ring: Array = []
var man: Man = null
var again: float = 0.0


func setup() -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nvoid fragment() { ALBEDO = vec3(1.0, 0.62, 0.10) * 1.2; ALPHA = pow(UV.y, 1.6) * 0.6 * (0.8 + 0.2 * sin(TIME * 3.0)); }"
	var cy := CylinderMesh.new()
	cy.top_radius = 2.6
	cy.bottom_radius = 2.6
	cy.height = 2.4
	cy.cap_top = false
	cy.cap_bottom = false
	cy.rings = 0
	cy.radial_segments = 32
	var m := ShaderMaterial.new()
	m.shader = sh
	cy.material = m
	var a := MeshInstance3D.new()
	a.mesh = cy
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.visible = false
	add_child(a)
	ring.append(a)


func busy() -> bool:
	return not now.is_empty()


func _shops(l: Array) -> Array:
	var o: Array = []
	for s in game.world.J["spot"]:
		if s["k"] in l:
			o.append(s)
	return o


# نقطة على حافة شارع بعيدة عن p بين حدين
func _road(p: Vector3, lo: float, hi: float) -> Vector3:
	for i in 60:
		var e: Dictionary = game.nav.edges.pick_random()
		if e["k"] != "st":
			continue
		var l: PackedVector3Array = e["p"]
		var q: Vector3 = l[randi_range(2, maxi(2, l.size() - 3))]
		var d: float = q.distance_to(p)
		if d > lo and d < hi:
			var c: Array = game.nav.curb(q + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
			return c[0]
	return game.home()


func start(k: String) -> void:
	cancel("")
	var at: Vector3 = game.here()
	var p: Vector3
	var nm: String
	if k == "food":
		var s: Dictionary = _shops(["food"]).pick_random()
		p = Vector3(s["p"][0], 0.15, s["p"][1])
		nm = "المطعم"
	elif k == "box":
		var s: Dictionary = _shops(["market"]).pick_random()
		p = Vector3(s["p"][0], 0.15, s["p"][1])
		nm = "المخزن"
	else:
		p = _road(at, 60.0, 260.0)
		nm = "الراكب"
	if k != "taxi":
		# التحميل من جهة الشارع حتى توصله بالسيارة
		var c: Array = game.nav.curb(p)
		p = c[0]
	now = {"k": k, "st": 0, "p": p, "n": nm, "t": 0.0}
	_aim()
	if k == "taxi":
		_rider(p)
	game.ui.toast("%s: روح إلى %s" % [KINDS[k][0], nm])


func _aim() -> void:
	ring[0].visible = true
	ring[0].global_position = now["p"] + Vector3(0, 1.2, 0)
	game.nav.go(now["p"], now["n"], KINDS[now["k"]][1])
	game.nav.goal["keep"] = true


func _rider(p: Vector3) -> void:
	var av: String = ["x1", "x3", "x4", "x5", "x7", "x10", "x12", "x9"].pick_random()
	man = Man.new()
	man.lite = true
	man.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(man)
	var l: Dictionary = game.look()
	l["av"] = av
	l["g"] = "f" if av in game.Data.GIRLS else "m"
	man.setup(l, 1)
	man.ready_up()
	var r: Array = game.nav.curb(p)
	var out: Vector3 = Vector3(cos(r[1]), 0, -sin(r[1]))
	# الرصيف على يمين اتجاه السير
	man.global_position = p - out * 2.6 + Vector3(0, 0.10, 0)
	man.yaw = r[1] + PI / 2.0
	man.rotation.y = man.yaw
	man.state("wave")


func cancel(why: String) -> void:
	if now.is_empty():
		return
	now = {}
	ring[0].visible = false
	game.nav.stop()
	if man != null:
		man.queue_free()
		man = null
	if why != "":
		game.ui.toast(why)


func step(dt: float) -> void:
	if now.is_empty():
		return
	now["t"] += dt
	if game.nav.goal.is_empty():
		_aim()
	var at: Vector3 = game.here()
	var d: float = Vector2(at.x - now["p"].x, at.z - now["p"].z).length()
	if d > 3.4 or game.ui.busy():
		return
	var driving: bool = game.mode == "drive"
	if driving and absf(game.car.v) > 1.2:
		return
	if now["k"] in ["taxi", "box"] and not driving:
		if again < game.t:
			again = game.t + 8.0
			game.ui.toast("تحتاج سيارتك حتى تكمل")
		return
	if not game.mode in ["drive", "walk"]:
		return
	if now["st"] == 0:
		var from: Vector3 = now["p"]
		now["p"] = _road(from, 160.0, 620.0)
		now["m"] = from.distance_to(now["p"])
		now["st"] = 1
		now["t"] = 0.0
		if man != null:
			man.queue_free()
			man = null
			game.snd.hit("door_close", 1.0)
		now["n"] = {"food": "الزبون", "taxi": "مكان الراكب", "box": "المحل"}[now["k"]]
		_aim()
		game.snd.hit("click", 1.0)
		game.ui.toast({"food": "الطلب وياك. وصله وهو حار", "taxi": "الراكب صعد. وصله لمكانه", "box": "البضاعة تحملت. وصلها للمحل"}[now["k"]])
		return
	# وصل: الفلوس حسب المسافة، والسرعة تجيب بخشيش
	var m: float = now["m"]
	var pay: int = int({"food": 22.0, "taxi": 28.0, "box": 34.0}[now["k"]] + m * {"food": 0.085, "taxi": 0.10, "box": 0.12}[now["k"]])
	var tip: int = int(pay * 0.3) if now["t"] < 20.0 + m / 9.0 else 0
	var xp: int = 14 + int(m / 26.0)
	var k: String = now["k"]
	game.S["jobs"] = int(game.S["jobs"]) + 1
	game.ui.count("job", 1)
	cancel("")
	game.earn(pay + tip, xp, "%s%s" % [KINDS[k][0], " وبخشيش" if tip > 0 else ""])
	game.ui.ask("خلص الطلب", "تاخذ طلب ثاني؟", "اي، طلب جديد", func() -> void: start(k))
