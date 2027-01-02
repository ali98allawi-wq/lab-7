extends Node3D
# الأسلحة: النموذج وقطعه، الرمي والتعبئة، وأثر الطلقة على كل شي. الي يرمي هو الي يحسب الإصابة،
# والباقين يشوفون نفس اللهب والخط والغبار بنفس المكان

const Man = preload("res://man.gd")
const FILE := "res://data/guns.bin"
const SND := "res://data/gsnd.bin"
const ORDER := ["g17", "ak47", "ak74"]
# الاسم، المخزن، بين طلقة وطلقة، الضرر، المدى، التشتت، التعبئة، السعر، المستوى، سعر 30 طلقة، ارتداد
const G := {
	"g17": {"n": "صقر 9", "t": "مسدس", "mag": 15, "gap": 0.19, "dmg": 14.0, "far": 70.0, "sp": 0.012, "load": 1.55, "cost": 85, "lvl": 5, "am": 1, "up": 0.011, "two": false},
	"ak47": {"n": "كلاشن 47", "t": "بندقية", "mag": 30, "gap": 0.105, "dmg": 20.0, "far": 130.0, "sp": 0.020, "load": 2.2, "cost": 260, "lvl": 10, "am": 2, "up": 0.0125, "two": true},
	"ak74": {"n": "كلاشن 74", "t": "بندقية", "mag": 30, "gap": 0.092, "dmg": 16.0, "far": 140.0, "sp": 0.015, "load": 2.1, "cost": 340, "lvl": 12, "am": 2, "up": 0.0085, "two": true},
}
# لون القبضة أو الخشب: [الاسم، اللون، خشب؟، سعر]
const SKIN := {
	"g17": [["أسود", "17181b", 0, 0], ["بيج", "a38a63", 0, 25], ["زيتي", "4a5138", 0, 25]],
	"ak47": [["خشب غامق", "5e2f17", 1, 0], ["خشب فاتح", "a2662f", 1, 30], ["أسود", "1c1d20", 0, 45]],
	"ak74": [["خشب برتقالي", "9a4e1e", 1, 0], ["خمري", "3f2029", 0, 35], ["أسود", "1c1d20", 0, 45], ["بني", "5b3a22", 0, 35]],
}
# تعديل الكلاشن 74: المفتاح، الاسم، الخيارات [اسم، سعر، شنو يفيد]
const KIT := [
	["s", "الناظور", [["بدون", 0, ""], ["نقطة حمرا", 60, "تشتت أقل"], ["ناظور مكبر", 110, "يقرّب أكثر"]]],
	["h", "المقدمة", [["خشب", 0, ""], ["سكة معدن", 45, "ارتداد أقل"]]],
	["g", "القبضة", [["عادية", 0, ""], ["مسكة قوية", 35, "ارتداد أقل"]]],
	["b", "الأخمص", [["خشب", 0, ""], ["معدن", 40, "تعبئة أسرع"], ["مفتوح", 55, "ارتداد أقل"]]],
]
const SHOPS := [30, 43, 51]
const HOLES := 36
const CODE := "shader_type spatial;
render_mode cull_back;
instance uniform vec3 fur : source_color = vec3(0.1);
instance uniform float wood = 0.0;
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { lp = VERTEX; }
void fragment() {
	float k = COLOR.a;
	vec3 c = COLOR.rgb;
	float m = 0.0;
	float r = 0.55;
	if (k > 0.9) { m = 0.62; r = 0.40; c *= 1.5; }
	else if (k > 0.65) {
		c *= fur;
		if (wood > 0.5) {
			float g = ns(vec2(lp.z * 9.0, lp.y * 150.0 + ns(lp.zy * 14.0) * 5.0));
			c *= 0.62 + 0.62 * g;
			r = 0.38;
		} else { r = 0.62; }
	}
	else if (k > 0.4) { c *= mix(vec3(0.030), fur * 0.55, 0.35); r = 0.55; }
	else if (k > 0.12) { r = 0.66; }
	else { m = 0.3; r = 0.06; }
	ALBEDO = c;
	METALLIC = m;
	ROUGHNESS = r;
	SPECULAR = 0.5;
}"
static var J: Dictionary = {}
static var dat: PackedByteArray
static var ms: Dictionary = {}
static var mat: ShaderMaterial = null
var game: Node = null
var aim_on: bool = false
var hot: float = 0.0
var cool: float = 0.0
var bloom: float = 0.0
var dry: bool = false
var said: float = -9.0
var out: Array = []
var out_t: float = 0.0
var inq: Array = []
var ply: Dictionary = {}
var mark_t: float = 0.0
var down: bool = false
var calm_t: float = 0.0


# ============ النموذج ============

static func _read() -> void:
	if not J.is_empty():
		return
	var b: PackedByteArray = FileAccess.get_file_as_bytes(FILE)
	b = b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	var n: int = b.decode_u32(0)
	J = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	dat = b.slice(4 + n)
	var s := Shader.new()
	s.code = CODE
	mat = ShaderMaterial.new()
	mat.shader = s


static func _mesh(k: String, p: String) -> Mesh:
	var id: String = k + p
	if ms.has(id):
		return ms[id]
	_read()
	var q: Dictionary = J[k][p]
	var o: int = int(q["o"])
	var nv: int = int(q["nv"])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = dat.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_NORMAL] = dat.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	var c := PackedColorArray()
	c.resize(nv)
	for i in nv:
		c[i] = Color(dat[o + i * 4] / 255.0, dat[o + i * 4 + 1] / 255.0, dat[o + i * 4 + 2] / 255.0, dat[o + i * 4 + 3] / 255.0)
	a[Mesh.ARRAY_COLOR] = c
	o += nv * 4
	a[Mesh.ARRAY_INDEX] = dat.slice(o, o + int(q["ni"]) * 4).to_int32_array()
	# البعيد أخف
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(25.0, 60.0, [])
	var m: ArrayMesh = im.get_mesh()
	m.surface_set_material(0, mat)
	ms[id] = m
	return m


# q: {"c": رقم اللون، "s","h","g","b": التعديلات}
static func build(k: String, q: Dictionary) -> Node3D:
	_read()
	var n := Node3D.new()
	var sk: Array = SKIN[k][clampi(int(q.get("c", 0)), 0, SKIN[k].size() - 1)]
	for p in J[k]:
		if p.length() > 4 and p[-1].is_valid_int():
			var z: String = p[0] if not p.begins_with("stock") else "b"
			if p.begins_with("sight"):
				z = "s"
			if int(q.get(z, 0)) != int(p[-1]):
				continue
		var m := MeshInstance3D.new()
		m.name = p
		m.mesh = _mesh(k, p)
		m.visibility_range_end = 70.0
		m.set_instance_shader_parameter("fur", Color(str(sk[1])))
		m.set_instance_shader_parameter("wood", float(sk[2]))
		n.add_child(m)
	# الكلاشن 47 ياخذ نفس نواظير الـ74: جسمهم واحد، بس ظهره أنزل 13 ملم
	var si: int = int(q.get("s", 0))
	if k == "ak47" and si > 0 and J["ak74"].has("sight%d" % si):
		var m := MeshInstance3D.new()
		m.name = "sight%d" % si
		m.mesh = _mesh("ak74", m.name)
		m.position.y = -0.013
		m.visibility_range_end = 70.0
		m.set_instance_shader_parameter("fur", Color("1c1d20"))
		n.add_child(m)
	n.set_meta("muz", {"g17": Vector3(0, 0.048, 0.175), "ak47": Vector3(0, 0.069, 0.64), "ak74": Vector3(0, 0.085, 0.67)}[k])
	n.set_meta("k", k)
	return n


# ============ حمل السلاح ============

func setup() -> void:
	_sounds()
	_fx_make()


func signs() -> void:
	for i in SHOPS:
		_sign(i)


func _sign(i: int) -> void:
	var s: Dictionary = game.world.J["spot"][i]
	var p := Vector3(s["p"][0], 1.2, s["p"][1])
	game.world.stream(p, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var f := Vector3(sin(float(s["yaw"])), 0, cos(float(s["yaw"])))
	var h: Dictionary = game.me._ray(p, p - f * 14.0, 1)
	game.world.board(i, (p.distance_to(h["position"]) if not h.is_empty() else 4.5) - 1.35, "سلاح الرافدين", "WEAPONS  &  AMMO", "2a2320", "c8892a")


func mine(k: String) -> Dictionary:
	return game.S["guns"].get(k, {})


func on() -> bool:
	return G.has(game.held_k)


# يطلعه أو يضمه
func take(k: String) -> void:
	aim_on = false
	hot = 0.0
	if game.stones.hand != null:
		game.stones.hold("")
	if k == "" or not G.has(k) or mine(k).is_empty():
		game.held_k = ""
		game.me.gun_hold("", null, false)
		game.me.gun_aim = false
		game.pad.queue_redraw()
		return
	if safe() != "":
		_say(safe())
	game.held_k = k
	game.me.gun_hold(k, build(k, mine(k)), G[k]["two"])
	game.pad.queue_redraw()


# مناطق بدون سلاح
func safe(at: Vector3 = Vector3.INF) -> String:
	var p: Vector3 = game.here() if at == Vector3.INF else at
	for s in game.world.J["spot"]:
		if s["k"] in ["clinic", "cars"] and Vector2(s["p"][0] - p.x, s["p"][1] - p.z).length() < (32.0 if s["k"] == "clinic" else 48.0):
			return "ممنوع الرمي يم العيادة" if s["k"] == "clinic" else "ممنوع الرمي يم معارض السيارات"
	return ""


func _say(t: String) -> void:
	if game.t - said > 2.5:
		said = game.t
		game.ui.toast(t, true)


func able() -> bool:
	return game.mode == "walk" and game.me.mode == "walk" and not game.swim_on and not game.lad_on and not game.ui.busy() and game.me.act_on == "" and not down and game.tale.film_on() == false


func load_gun() -> void:
	var k: String = game.held_k
	if not on() or game.me.rel_t >= 0.0 or not able():
		return
	var q: Dictionary = mine(k)
	var need: int = int(G[k]["mag"]) - int(q["n"])
	if need <= 0:
		return
	var have: int = int(game.S["ammo"].get(k, 0))
	if have <= 0:
		_say("خلص عتادك. اشتري من محل السلاح")
		return
	var l: float = float(G[k]["load"]) * (0.88 if int(q.get("b", 0)) == 1 else 1.0)
	game.me.gun_load(l)
	hear("re_r" if G[k]["two"] else "re_p", game.here(), 0.8)
	get_tree().create_timer(l * 0.86).timeout.connect(func() -> void:
		if game.held_k == k and not down:
			var t: int = mini(int(G[k]["mag"]) - int(q["n"]), int(game.S["ammo"].get(k, 0)))
			q["n"] = int(q["n"]) + t
			game.S["ammo"][k] = int(game.S["ammo"].get(k, 0)) - t
			game.pad.queue_redraw())


# جوّه السكوب: الكاميرا بعين اللاعب، وجسمه ينخفي بشاشته هو بس
var sc: bool = false


func _scope(v: bool) -> void:
	if v == sc:
		return
	sc = v
	game.me.visible = not v
	game.pad.queue_redraw()


# هدية لكل اللاعبين مرة وحدة: كلاشن 47 ويه السكوب، بدون مهمات ولا مستوى
func gift() -> void:
	game.S["akg"] = 1
	give("ak47", 120)
	var q: Dictionary = mine("ak47")
	var own: Array = q.get("own", [])
	for z in ["s1", "s2"]:
		if not z in own:
			own.append(z)
	q["own"] = own
	q["s"] = 2
	if not "ak47" in game.S["sl"]:
		game.S["sl"][4] = "ak47"
	game.pad.slots_on = true
	game.save()
	game.ui.toast("وصلك كلاشن 47 ويه سكوب. تلگاه بمربعات الاختصار")


func step(dt: float) -> void:
	if int(game.S.get("akg", 0)) == 0 and game.S["made"] and able():
		gift()
	_scope(on() and aim_on and int(mine(game.held_k).get("s", 0)) == 2 and game.me.gun_aim and game.me.aim_w > 0.85 and game.me.rel_t < 0.0 and able())
	_fx_step(dt)
	_net_step(dt)
	mark_t = maxf(0.0, mark_t - dt)
	calm_t = maxf(0.0, calm_t - dt)
	cool = maxf(0.0, cool - dt)
	hot = maxf(0.0, hot - dt)
	bloom = maxf(0.0, bloom - dt * 2.6)
	var me: Man = game.me
	if not on():
		return
	if game.mode == "drive" or game.mode == "enter" or game.mode == "pass" or game.swim_on or down or game.mode == "boat" or game.mode == "room":
		take("")
		return
	var fire: bool = game.pad.held.has("hit") and able()
	if not game.pad.held.has("hit"):
		dry = false
	if fire:
		hot = 1.4
	me.gun_aim = (aim_on or hot > 0.0) and able()
	if me.gun_aim:
		var c: Camera3D = game.cam
		var a: Vector3 = _look_at()
		var from: Vector3 = me.global_position + Vector3(0, 1.40, 0)
		var d: Vector3 = a - from
		if d.length() < 1.2:
			d = -c.global_basis.z
		me.aim_y = atan2(d.x, d.z)
		me.aim_p = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.1, 1.1)
		game.pad.queue_redraw()
	if fire and cool <= 0.0 and me.rel_t < 0.0 and me.aim_w > 0.82 and absf(angle_difference(me.aim_r + me.yaw, me.aim_y)) < 0.25:
		_shoot()


# وين تأشر نقطة النص
func _look_at() -> Vector3:
	var c: Camera3D = game.cam
	var f: Vector3 = -c.global_basis.z
	var a: Vector3 = c.global_position + f * (c.global_position.distance_to(game.me.global_position + Vector3(0, 1.4, 0)) + 0.3)
	var h: Dictionary = _ray(a, a + f * 160.0)
	return h["position"] if not h.is_empty() else a + f * 160.0


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 15))


# أقرب إنسان على خط الطلقة: [مسافة، نوع، من، راس؟، نقطة]
func _body(a: Vector3, b: Vector3) -> Array:
	var best: Array = []
	var l: float = a.distance_to(b)
	var d: Vector3 = (b - a) / maxf(l, 0.01)
	var P: Array = game.stones._people()
	for z in game.tale.foes():
		P.append([z.global_position, "foe", z])
	for q in P:
		var o: Vector3 = q[0]
		if (o - a).dot(d) < -1.0 or (o - a).dot(d) > l + 1.0:
			continue
		var r: PackedVector3Array = Geometry3D.get_closest_points_between_segments(a, b, o + Vector3(0, 0.15, 0), o + Vector3(0, 1.62, 0))
		var g: float = r[0].distance_to(r[1])
		var hd: bool = r[1].y - o.y > 1.42
		if g < (0.17 if hd else 0.27):
			var t: float = a.distance_to(r[0]) - 0.2
			if t < l and (best.is_empty() or t < float(best[0])):
				best = [t, q[1], q[2], hd, a + d * t]
	return best


# مادة المكان: 0 جدار، 1 شارع ورصيف، 2 زرع وتراب، 3 رمل، 4 حديد، 5 ماي، 6 إنسان
func surf(h: Dictionary) -> int:
	var o: Object = h.get("collider")
	if o != null and (o.has_meta("car") or o is CollisionObject3D and o.collision_layer & 10 != 0):
		return 4
	if (h["normal"] as Vector3).y < 0.6:
		return 0
	var c: Color = ground(h["position"])
	if c.g > c.r * 1.03 and c.g > c.b * 1.12:
		return 2
	if c.r > 0.55 and c.r > c.b * 1.18:
		return 3
	return 1


static var mapi: Image = null


# لون الگاع من صورة المدينة نفسها
func ground(p: Vector3) -> Color:
	if mapi == null:
		mapi = game.ui_map().get_image()
		if mapi.is_compressed():
			mapi.decompress()
	var M: Array = game.world.J["map"]
	var u: float = (p.x - float(M[0])) / float(M[2])
	var v: float = (p.z - float(M[1])) / float(M[2])
	if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
		return Color("c9b48a")
	return mapi.get_pixel(int(u * mapi.get_width()), int(v * mapi.get_height()))


func _shoot() -> void:
	var k: String = game.held_k
	var g: Dictionary = G[k]
	var q: Dictionary = mine(k)
	var z: String = safe()
	if z != "":
		_say(z)
		cool = 0.4
		return
	if int(q["n"]) <= 0:
		if not dry:
			dry = true
			hear("dry", game.here(), 0.7)
			load_gun()
		return
	q["n"] = int(q["n"]) - 1
	cool = float(g["gap"])
	var steady: float = 1.0 - 0.18 * float(int(q.get("h", 0)) > 0) - 0.18 * float(int(q.get("g", 0)) > 0) - 0.2 * float(int(q.get("b", 0)) == 2)
	var sp: float = float(g["sp"]) * (0.35 + bloom * 1.3 + 0.35 * smoothstep(0.5, 3.0, game.me.vel)) * (0.45 if aim_on else 1.0) * (0.7 if int(q.get("s", 0)) > 0 else 1.0)
	bloom = minf(1.0, bloom + 0.22)
	var c: Camera3D = game.cam
	var f: Vector3 = -c.global_basis.z
	var rr: float = sqrt(randf()) * sp
	var ra: float = randf() * TAU
	f = (f + c.global_basis.x * cos(ra) * rr + c.global_basis.y * sin(ra) * rr).normalized()
	var me: Man = game.me
	var a: Vector3 = c.global_position + f * (c.global_position.distance_to(me.global_position + Vector3(0, 1.4, 0)) + 0.3)
	var b: Vector3 = a + f * float(g["far"])
	var r: Array = _trace(a, b)
	# شي بين السلاح والهدف: الطلقة تضربه هو
	var s0: Vector3 = me.global_position + Vector3(0, 1.42, 0)
	var r2: Array = _trace(s0, (r[0] as Vector3).lerp(s0, 0.02))
	if r2[1] >= 0 and (r2[0] as Vector3).distance_to(r[0]) > 0.5:
		r = r2
	me.kick = 1.0
	var up: float = float(g["up"]) * steady * (0.3 if sc else 0.8 if aim_on else 1.0)
	game.cp += up
	game.cy += randf_range(-0.45, 0.45) * up
	game.shake = maxf(game.shake, 0.05 if not g["two"] else 0.07)
	game.idle_look = 0.0
	_show(k, me, r[0], r[1], r[2], true)
	out.append([snappedf(r[0].x, 0.01), snappedf(r[0].y, 0.01), snappedf(r[0].z, 0.01), r[1], snappedf(r[2].x, 0.1), snappedf(r[2].y, 0.1), snappedf(r[2].z, 0.1)])
	if not r[3].is_empty():
		var w: Array = r[3]
		var dm: float = float(g["dmg"]) * (1.9 if w[3] else 1.0) * lerpf(1.0, 0.65, clampf(float(w[0]) / float(g["far"]), 0.0, 1.0))
		mark_t = 0.18
		var fl: Vector3 = (f * Vector3(1, 0, 1)).normalized()
		if w[1] == "folk":
			game.life.struck(w[2], fl, 2.0 if w[3] or int(w[2].get("shot", 0)) >= 1 else 1.0)
			w[2]["shot"] = int(w[2].get("shot", 0)) + 1
		elif w[1] == "net":
			game.net.cast("gh", {"to": w[2], "k": snappedf(dm, 0.1), "f": [snappedf(fl.x, 0.01), snappedf(fl.z, 0.01)]})
		elif w[1] == "foe":
			game.tale.foe_hit(w[2], dm, fl)
	game.life.scare(game.here(), 38.0)
	game.pad.queue_redraw()


# الطلقة من a إلى b: [نقطة، مادة (ناقص واحد: بالهوا)، اتجاه السطح، الإنسان]
func _trace(a: Vector3, b: Vector3) -> Array:
	var h: Dictionary = _ray(a, b)
	var p: Vector3 = h["position"] if not h.is_empty() else b
	var m: int = surf(h) if not h.is_empty() else -1
	var n: Vector3 = h["normal"] if not h.is_empty() else Vector3.UP
	var sea: float = game.World.SEA
	if a.y > sea and p.y < sea - 0.04:
		p = a.lerp(b, (a.y - sea) / maxf(a.y - b.y, 0.001))
		m = 5
		n = Vector3.UP
	var w: Array = _body(a, p)
	if not w.is_empty():
		return [w[4], 6, (a - b).normalized(), w]
	return [p, m, n, []]


# ============ أثر الطلقة ============

var fl_n: MeshInstance3D
var fl_l: OmniLight3D
var fl_t: float = 0.0
var tr_l: Array = []
var pf_l: Dictionary = {}
var ho_l: Array = []
var ho_i: int = 0
var ca_l: Array = []
var ca_i: int = 0
var ho_m: StandardMaterial3D


func _soft(n: int, f: Callable) -> ImageTexture:
	var i := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			i.set_pixel(x, y, f.call((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _fx_make() -> void:
	var glow: ImageTexture = _soft(64, func(x: float, y: float) -> Color:
		var r: float = sqrt(x * x + y * y)
		var a: float = atan2(y, x)
		var s: float = clampf(1.0 - r / (0.45 + 0.5 * pow(absf(cos(a * 2.5 + 0.4)), 6.0)), 0.0, 1.0)
		return Color(1.0, 0.72 + 0.28 * s, 0.30 + 0.6 * s * s, pow(s, 1.4)))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = glow
	m.albedo_color = Color(1.6, 1.5, 1.3)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.albedo_color = Color(1.0, 0.82, 0.45, 0.55)
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 6:
		var n := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.34, 0.34)
		qm.material = m
		n.mesh = qm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.012, 0.012, 1.0)
		bm.material = tm
		t.mesh = bm
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.visible = false
		add_child(t)
		tr_l.append({"f": n, "t": t, "ft": 0.0, "tt": 0.0, "a": Vector3.ZERO, "b": Vector3.ZERO, "l": 1.0})
	fl_l = OmniLight3D.new()
	fl_l.light_color = Color("ffbf6a")
	fl_l.omni_range = 7.0
	fl_l.shadow_enabled = false
	fl_l.visible = false
	add_child(fl_l)
	# الغبار، الكسر، الشرار، رذاذ الماي، والدم الخفيف
	var puff: ImageTexture = _soft(64, func(x: float, y: float) -> Color:
		var r: float = sqrt(x * x + y * y)
		var w: float = 0.82 + 0.18 * sin(x * 9.0 + 1.0) * cos(y * 8.0)
		return Color(1, 1, 1, clampf(pow(clampf(1.0 - r, 0.0, 1.0), 1.3) * w, 0.0, 1.0)))
	for q in [["puff", 10], ["chip", 10], ["spark", 5], ["drop", 5], ["blood", 5]]:
		pf_l[q[0]] = {"i": 0, "l": []}
		for i in q[1]:
			var c := CPUParticles3D.new()
			c.one_shot = true
			c.emitting = false
			c.explosiveness = 0.95
			c.local_coords = false
			c.visibility_range_end = 90.0
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mt := StandardMaterial3D.new()
			mt.vertex_color_use_as_albedo = true
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if q[0] == "spark" else BaseMaterial3D.SHADING_MODE_PER_VERTEX
			var g := Gradient.new()
			g.set_color(0, Color.WHITE)
			g.set_color(1, Color(1, 1, 1, 0))
			c.color_ramp = g
			if q[0] in ["puff", "blood"]:
				mt.albedo_texture = puff
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
				mt.billboard_keep_scale = true
				var qm := QuadMesh.new()
				qm.size = Vector2.ONE
				qm.material = mt
				c.mesh = qm
				var cu := Curve.new()
				cu.add_point(Vector2(0, 0.35))
				cu.add_point(Vector2(1, 1.0))
				c.scale_amount_curve = cu
			else:
				var bm := BoxMesh.new()
				bm.size = Vector3(0.022, 0.018, 0.026) if q[0] == "chip" else (Vector3(0.007, 0.007, 0.10) if q[0] == "spark" else Vector3(0.018, 0.018, 0.05))
				bm.material = mt
				c.mesh = bm
				if q[0] != "chip":
					c.particle_flag_align_y = false
			match q[0]:
				"puff":
					c.amount = 7
					c.lifetime = 0.85
					c.spread = 34.0
					c.gravity = Vector3(0, 0.35, 0)
					c.damping_min = 3.0
					c.damping_max = 5.0
					c.initial_velocity_min = 0.6
					c.initial_velocity_max = 2.2
					c.scale_amount_min = 0.22
					c.scale_amount_max = 0.55
				"chip":
					c.amount = 7
					c.lifetime = 0.8
					c.spread = 46.0
					c.gravity = Vector3(0, -9.8, 0)
					c.initial_velocity_min = 1.6
					c.initial_velocity_max = 4.2
					c.scale_amount_min = 0.5
					c.scale_amount_max = 1.4
				"spark":
					c.amount = 12
					c.lifetime = 0.28
					c.spread = 52.0
					c.gravity = Vector3(0, -9.8, 0)
					c.initial_velocity_min = 3.0
					c.initial_velocity_max = 8.0
				"drop":
					c.amount = 14
					c.lifetime = 0.7
					c.spread = 22.0
					c.gravity = Vector3(0, -9.8, 0)
					c.initial_velocity_min = 2.0
					c.initial_velocity_max = 4.6
				"blood":
					c.amount = 6
					c.lifetime = 0.32
					c.spread = 30.0
					c.gravity = Vector3(0, -3.0, 0)
					c.initial_velocity_min = 0.5
					c.initial_velocity_max = 1.7
					c.scale_amount_min = 0.05
					c.scale_amount_max = 0.14
			add_child(c)
			pf_l[q[0]]["l"].append(c)
	# ثقب الطلقة
	ho_m = StandardMaterial3D.new()
	ho_m.albedo_texture = _soft(64, func(x: float, y: float) -> Color:
		var r: float = sqrt(x * x + y * y)
		var a: float = atan2(y, x)
		var e: float = 0.62 + 0.16 * sin(a * 5.0 + 0.7) + 0.10 * sin(a * 9.0)
		if r < 0.24:
			return Color(0.02, 0.02, 0.02, 1.0)
		if r < e:
			var z: float = smoothstep(0.24, e, r)
			return Color(0.62, 0.60, 0.57, 0.85 * (1.0 - z)).lerp(Color(0.12, 0.12, 0.12, 0.8), 1.0 - smoothstep(0.24, 0.40, r))
		return Color(0.3, 0.3, 0.3, 0.0))
	ho_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ho_m.roughness = 1.0
	for i in HOLES:
		ho_l.append({"n": null, "t": 0.0})
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0045
	cm.bottom_radius = 0.005
	cm.height = 0.032
	cm.radial_segments = 6
	var br := StandardMaterial3D.new()
	br.albedo_color = Color("c79a3e")
	br.metallic = 0.8
	br.roughness = 0.35
	cm.material = br
	for i in 12:
		var n := MeshInstance3D.new()
		n.mesh = cm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		ca_l.append({"n": n, "t": 0.0, "v": Vector3.ZERO, "w": Vector3.ZERO, "y": 0.0, "b": 0})


func _puff(k: String, p: Vector3, n: Vector3, c: Color) -> void:
	var q: Dictionary = pf_l[k]
	var e: CPUParticles3D = q["l"][q["i"]]
	q["i"] = (int(q["i"]) + 1) % q["l"].size()
	e.global_position = p + n * 0.03
	e.direction = n
	e.color = c
	e.restart()


# طلقة وحدة كاملة: لهب، خط، صوت، وأثرها. m: الي رماها
func _show(k: String, m: Man, to: Vector3, s: int, n: Vector3, own: bool) -> void:
	var from: Vector3 = m.muzzle() if m != null else _from
	var far: float = to.distance_to(game.cam.global_position)
	var q: Dictionary = tr_l.pop_front()
	tr_l.append(q)
	var f: Node3D = q["f"]
	f.global_position = from + (to - from).normalized() * 0.06
	f.scale = Vector3.ONE * randf_range(0.8, 1.25) * (0.8 if k == "g17" else 1.0)
	f.visible = true
	q["ft"] = 0.045
	q["a"] = from
	q["b"] = to
	q["l"] = from.distance_to(to)
	q["tt"] = 0.0 if float(q["l"]) > 4.0 else 9.0
	if from.distance_to(game.cam.global_position) < 30.0:
		fl_l.global_position = from + Vector3(0, 0.1, 0)
		fl_l.light_energy = 2.2
		fl_l.visible = true
		fl_t = 0.05
		if m != null:
			_case(m, k)
	hear(k, from, 1.0, own)
	if s < 0 or far > 110.0:
		return
	match s:
		0, 1:
			var c: Color = Color("b9ada0") if s == 0 else ground(to).lerp(Color("8f8f8f"), 0.5)
			_puff("puff", to, n, Color(c, 0.75))
			_puff("chip", to, n, c.darkened(0.25))
			_hole(to, n, null)
			hear("im_wall", to, 0.55)
		2:
			_puff("puff", to, n, Color(0.42, 0.34, 0.22, 0.75))
			_puff("chip", to, n, Color("4a5a2c"))
			hear("im_soil", to, 0.6)
		3:
			_puff("puff", to, n, Color(0.80, 0.70, 0.50, 0.85))
			_puff("chip", to, n, Color("cbb684"))
			hear("im_soil", to, 0.6)
		4:
			_puff("spark", to, n, Color(1.0, 0.80, 0.42))
			hear("im_car", to, 0.65)
			var h: Dictionary = _ray(to + n * 0.2, to - n * 0.2)
			if not h.is_empty():
				_hole(h["position"], h["normal"], h["collider"] as Node3D)
		5:
			_puff("drop", to, Vector3.UP, Color(0.86, 0.94, 1.0, 0.8))
			_puff("puff", to, Vector3.UP, Color(0.85, 0.93, 1.0, 0.5))
			hear("im_water", to, 0.6)
		6:
			_puff("blood", to, n, Color(0.45, 0.02, 0.02, 0.6))
			hear("im_body", to, 0.9)


# طلقة من مكان مو من إنسان (من شباك سيارة)
func show_from(k: String, from: Vector3, to: Vector3, s: int, n: Vector3) -> void:
	_from = from
	_show(k, null, to, s, n, false)


var _from := Vector3.ZERO


func _hole(p: Vector3, n: Vector3, on_n: Node3D) -> void:
	var q: Dictionary = ho_l[ho_i]
	ho_i = (ho_i + 1) % HOLES
	if q["n"] != null and is_instance_valid(q["n"]):
		q["n"].queue_free()
	var m := MeshInstance3D.new()
	var w := QuadMesh.new()
	w.size = Vector2.ONE * randf_range(0.085, 0.12) * (0.6 if on_n != null else 1.0)
	w.material = ho_m
	m.mesh = w
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	(on_n if on_n != null else self).add_child(m)
	var u: Vector3 = Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT
	m.global_transform = Transform3D(Basis.looking_at(-n, u) * Basis(Vector3.BACK, randf() * TAU), p + n * 0.006)
	q["n"] = m
	q["t"] = 20.0


func _case(m: Man, k: String) -> void:
	if m.gun_n == null:
		return
	var q: Dictionary = ca_l[ca_i]
	ca_i = (ca_i + 1) % ca_l.size()
	var t: Transform3D = m.gun_n.global_transform
	q["n"].global_transform = Transform3D(t.basis * Basis(Vector3.RIGHT, PI / 2.0), t * (Vector3(-0.02, 0.05, 0.03) if k == "g17" else Vector3(-0.03, 0.09, 0.12)))
	q["n"].visible = true
	q["v"] = -t.basis.x * randf_range(1.5, 2.4) + Vector3(0, randf_range(1.2, 2.0), 0) - t.basis.z * randf_range(0.0, 0.6)
	q["w"] = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
	q["y"] = m.ground + 0.006
	q["t"] = 4.0
	q["b"] = 0


func _fx_step(dt: float) -> void:
	if fl_l.visible:
		fl_t -= dt
		if fl_t <= 0.0:
			fl_l.visible = false
	for q in tr_l:
		if q["f"].visible:
			q["ft"] -= dt
			if q["ft"] <= 0.0:
				q["f"].visible = false
		if q["tt"] < 1.0:
			# خط ضوء يمشي بسرعة الطلقة
			var u: float = q["tt"]
			q["tt"] = u + dt * 320.0 / float(q["l"])
			var a: Vector3 = (q["a"] as Vector3).lerp(q["b"], u)
			var b: Vector3 = (q["a"] as Vector3).lerp(q["b"], minf(1.0, u + 5.0 / float(q["l"])))
			var l: float = a.distance_to(b)
			q["t"].visible = l > 0.1
			if l > 0.1:
				var d: Vector3 = (b - a) / l
				q["t"].global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, l)), (a + b) * 0.5)
		else:
			q["t"].visible = false
	for q in ho_l:
		if q["n"] != null:
			q["t"] -= dt
			if not is_instance_valid(q["n"]):
				q["n"] = null
			elif q["t"] <= 0.0:
				q["n"].queue_free()
				q["n"] = null
	for q in ca_l:
		if q["t"] <= 0.0:
			continue
		q["t"] -= dt
		var n: Node3D = q["n"]
		if q["t"] <= 0.0:
			n.visible = false
			continue
		if q["b"] < 3:
			q["v"].y -= 9.8 * dt
			n.global_position += q["v"] * dt
			n.rotation += q["w"] * dt
			if n.global_position.y < float(q["y"]) and q["v"].y < 0.0:
				n.global_position.y = q["y"]
				q["b"] += 1
				q["v"] = q["v"] * Vector3(0.5, -0.35, 0.5)
				q["w"] *= 0.5
				if q["b"] == 1:
					hear("casing", n.global_position, 0.25)
				if q["b"] == 3:
					n.rotation = Vector3(PI / 2.0, n.rotation.y, 0)


# ============ الأصوات ============

func _sounds() -> void:
	var b: PackedByteArray = FileAccess.get_file_as_bytes(SND)
	if b.size() < 8:
		return
	var n: int = b.decode_u32(0)
	var d: Dictionary = JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8())
	for k in d:
		var s: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(b.slice(4 + n + int(d[k][0]), 4 + n + int(d[k][0]) + int(d[k][1])))
		var gun: bool = G.has(k.get_slice("_", 0))
		var dim: bool = k.ends_with("_f")
		var l: Array = []
		for i in (3 if gun else 2):
			var p := AudioStreamPlayer3D.new()
			p.stream = s
			p.bus = "fx"
			p.max_polyphony = 4
			# البعيد يوصل لبعيد وصوته مكتوم أصلاً، فما يحتاج فلتر
			p.unit_size = 60.0 if dim else (14.0 if gun else 5.0)
			p.max_distance = 420.0 if dim else (170.0 if gun else 60.0)
			p.attenuation_filter_cutoff_hz = 20500.0 if dim else 5000.0
			add_child(p)
			l.append(p)
		ply[k] = [l, 0]


# الطلقة: القريبة حادة وبثلاث نسخ، والبعيدة مكتومة وبيها صدى وتوصل متأخرة مثل الحقيقة
const NEAR_M := 30.0
const FAR_M := 95.0


func hear(k: String, at: Vector3, loud: float, own: bool = false) -> void:
	if G.has(k):
		var d: float = 0.0 if own else at.distance_to(game.cam.global_position)
		var u: float = smoothstep(NEAR_M, FAR_M, d)
		var late: float = d / 343.0
		if u < 0.97:
			_sound(k + ["", "_2", "_3"][randi() % 3], at, loud * (1.0 - u), own, late)
		if u > 0.03 and ply.has(k + "_f"):
			_sound(k + "_f", at, loud * u, own, late)
		return
	_sound(k, at, loud, own, 0.0)


func _sound(k: String, at: Vector3, loud: float, own: bool, late: float) -> void:
	if not ply.has(k):
		k = k.get_slice("_", 0) if G.has(k.get_slice("_", 0)) else "im_wall"
		if not ply.has(k):
			return
	if late > 0.03:
		await get_tree().create_timer(late).timeout
	var q: Array = ply[k]
	var p: AudioStreamPlayer3D = q[0][q[1]]
	q[1] = (int(q[1]) + 1) % q[0].size()
	p.global_position = at
	p.volume_db = linear_to_db(maxf(loud, 0.001)) - (3.0 if own else 0.0)
	p.pitch_scale = randf_range(0.97, 1.03)
	p.play()


# ============ ويه اللاعبين ============

# حالة سلاحي بنبضة المكان: النوع، يصوّب، وين، التعبئة، والشكل
func state() -> Array:
	if not on() or game.mode != "walk":
		return []
	var me: Man = game.me
	var q: Dictionary = mine(game.held_k)
	return [ORDER.find(game.held_k), 1 if me.gun_aim else 0, snappedf(me.aim_y, 0.03) if me.gun_aim else 0.0, snappedf(me.aim_p, 0.03) if me.gun_aim else 0.0, 1 if me.rel_t >= 0.0 else 0, int(q.get("c", 0)), int(q.get("s", 0)) + int(q.get("h", 0)) * 4 + int(q.get("g", 0)) * 8 + int(q.get("b", 0)) * 16]


# حالة سلاح لاعب ثاني على شخصيته
func dress(o: Dictionary, h: Man, a: Dictionary, b: Dictionary, k: float) -> void:
	var g: Array = b.get("g", [])
	if g.is_empty():
		if h.gun_k != "":
			h.gun_hold("", null, false)
			h.gun_aim = false
			h.strafe = false
			o["gk"] = ""
		return
	var id: String = str([g[0], g[5], g[6]])
	if str(o.get("gk", "")) != id or h.gun_n == null:
		o["gk"] = id
		var z: String = ORDER[g[0]]
		h.gun_hold(z, build(z, {"c": g[5], "s": g[6] & 3, "h": g[6] >> 2 & 1, "g": g[6] >> 3 & 1, "b": g[6] >> 4 & 3}), G[z]["two"])
	h.gun_aim = int(g[1]) == 1
	h.strafe = h.gun_aim
	if h.gun_aim:
		var a0: Array = a.get("g", [])
		h.aim_y = lerp_angle(float(a0[2]), float(g[2]), minf(k, 1.0)) if a0.size() == 7 and int(a0[1]) == 1 else float(g[2])
		h.aim_p = lerpf(float(a0[3]), float(g[3]), minf(k, 1.0)) if a0.size() == 7 and int(a0[1]) == 1 else float(g[3])
	if int(g[4]) == 1 and not o.get("grl", false):
		h.gun_load(float(G[h.gun_k]["load"]))
		if h.global_position.distance_to(game.here()) < 30.0:
			hear("re_r" if h.gun_two else "re_p", h.global_position, 0.6)
	o["grl"] = int(g[4]) == 1


static func fix(v: Variant) -> Array:
	if not (v is Array) or v.size() != 7:
		return []
	for x in v:
		if not (x is float or x is int) or is_nan(float(x)):
			return []
	return [clampi(int(v[0]), 0, ORDER.size() - 1), clampi(int(v[1]), 0, 1), clampf(float(v[2]), -7.0, 7.0), clampf(float(v[3]), -1.2, 1.2), clampi(int(v[4]), 0, 1), clampi(int(v[5]), 0, 9), clampi(int(v[6]), 0, 63)]


func _net_step(dt: float) -> void:
	out_t -= dt
	if not out.is_empty() and out_t <= 0.0:
		out_t = 0.26
		if not game.net.others.is_empty():
			game.net.cast("g", {"k": ORDER.find(game.held_k), "p": out.duplicate()})
		out.clear()
	for q in inq.duplicate():
		q["t"] -= dt
		if q["t"] <= 0.0:
			inq.erase(q)
			var o: Dictionary = game.net.others.get(q["i"], {})
			var h: Man = o.get("man")
			if h == null or not is_instance_valid(h) or not h.visible or h.gun_n == null:
				continue
			h.kick = 1.0
			var p: Vector3 = q["p"]
			_show(q["k"], h, p, q["s"], q["n"], false)
			# مرّت يم راسي
			var hd: Vector3 = game.me.global_position + Vector3(0, 1.5, 0)
			var c: Vector3 = Geometry3D.get_closest_point_to_segment(hd, h.muzzle(), p)
			if c.distance_to(hd) < 2.0 and c.distance_to(h.muzzle()) > 5.0 and calm_t <= 0.0:
				hear("whiz", c, 0.8)


# رشقة من لاعب: تنعرض طلقة طلقة بنفس سرعتها
func heard(i: String, o: Dictionary, d: Dictionary) -> void:
	var l: Variant = d.get("p")
	if not (l is Array) or l.is_empty() or l.size() > 6 or o["no"]:
		return
	var k: String = ORDER[clampi(int(game.net.num(d.get("k", 0), 0, 2)), 0, 2)]
	if (o["at"] as Vector3).distance_to(game.here()) > 400.0:
		return
	var nw: int = 0
	for q in inq:
		nw += int(q["i"] == i)
	if nw > 14:
		return
	for x in l.size():
		var v: Variant = l[x]
		if not (v is Array) or v.size() != 7:
			return
		var n := Vector3(game.net.num(v[4], -1, 1), game.net.num(v[5], -1, 1), game.net.num(v[6], -1, 1))
		inq.append({"i": i, "k": k, "t": float(o.get("td", 0.1)) * 0.5 + x * float(G[k]["gap"]), "p": Vector3(game.net.num(v[0], -1600, 1600), game.net.num(v[1], -80, 500), game.net.num(v[2], -1600, 1600)), "s": int(game.net.num(v[3], -1, 6)), "n": n.normalized() if n.length() > 0.3 else Vector3.UP})


# لاعب ضربني بطلقة. نتأكد: ماسك سلاح، قريب، ومو أسرع من سلاحه
func shot(i: String, o: Dictionary, d: Dictionary) -> void:
	if o["no"] or not (d.get("f") is Array) or d["f"].size() != 2 or down:
		return
	var g: Array = o["q"][-1].get("g", []) if not o["q"].is_empty() else []
	if g.is_empty() or (o["at"] as Vector3).distance_to(game.here()) > 160.0:
		return
	var z: Dictionary = G[ORDER[g[0]]]
	o["gb"] = maxf(0.0, float(o.get("gb", 0.0)) - (game.net.clock - float(o.get("gbt", 0.0))) / float(z["gap"]))
	o["gbt"] = game.net.clock
	if float(o["gb"]) > 6.0:
		return
	o["gb"] = float(o["gb"]) + 1.0
	if safe() != "" or safe(o["at"]) != "" or calm_t > 0.0 or game.ui.busy() or game.spot_in >= 0 or game.tale.busy() or game.saga.live or game.mode in ["enter", "leave", "faint", "room", "pass"]:
		return
	hurt(minf(game.net.num(d.get("k", 0), 0, 60), float(z["dmg"]) * 1.95), Vector3(game.net.num(d["f"][0], -1, 1), 0, game.net.num(d["f"][1], -1, 1)), i)


func hurt(k: float, f: Vector3, by: String) -> void:
	if down:
		return
	if game.mode == "drive":
		k *= 0.6
	game.S["hp"] = clampf(float(game.S["hp"]) - k, 0.0, 100.0)
	game.pad.flash = 1.0
	game.shake = maxf(game.shake, 0.22)
	if game.mode == "walk" and game.me.mode == "walk":
		game.me.ouch_t = 0.0
		game.me.ouch_d = f.normalized() * 0.55
	if float(game.S["hp"]) <= 0.0:
		die(f, by)


# وگع: يبقى على الگاع، وبعدها يصحى بالعيادة. ما يخسر غير جزء من العتاد الي يمه
func die(f: Vector3, by: String) -> void:
	if down:
		return
	down = true
	var held: String = game.held_k
	var me: Man = game.me
	if game.mode == "drive":
		game.car.on = false
		game.pad.driving = false
	var was: String = game.mode
	game.mode = "faint"
	game.pad.clear()
	game.jobs.cancel("")
	if by != "":
		game.net.cast("gd", {"to": by})
	if was == "walk" and me.mode == "walk":
		me.gun_aim = false
		var fr: bool = f.length() > 0.1 and me.fwd().dot(f.normalized()) < 0.0
		if f.length() > 0.1:
			me.yaw = atan2(-f.x, -f.z) if fr else atan2(f.x, f.z)
			me.rotation.y = me.yaw
		me.act("die1" if not fr else "die2")
	await get_tree().create_timer(3.4).timeout
	game.ui.dark("أغمي عليك", func() -> void:
		var lost: int = 0
		for k in game.S["ammo"]:
			var l: int = int(int(game.S["ammo"][k]) * 0.25)
			lost += l
			game.S["ammo"][k] = int(game.S["ammo"][k]) - l
		me.act_stop()
		if held != "":
			take("")
		if game.tale.on_die():
			down = false
			return
		var b: Dictionary = game.nearest_spot("clinic", me.global_position)
		game.S["hp"] = 70.0
		game.mode = "walk"
		game.car = null
		game.put_me(Vector3(b["p"][0], 0.2, b["p"][1]), float(b["yaw"]))
		game.spot_skip = game.world.J["spot"].find(b)
		down = false
		calm_t = 6.0
		game.save()
		game.ui.toast("صحيت بالعيادة" + (". ضاع منك %d طلقة" % lost if lost > 0 else "")))


# ============ المحل ============

var sh_i: int = 0
var sh_q: Dictionary = {}


func shop(i: int = 0, keep: bool = false) -> void:
	var pg: RefCounted = game.ui.pg
	var ui: Control = game.ui
	sh_i = posmod(i, ORDER.size())
	var k: String = ORDER[sh_i]
	var g: Dictionary = G[k]
	var q: Dictionary = mine(k)
	if not keep:
		sh_q = q.duplicate() if not q.is_empty() else {"c": 0}
	game.stage_show("gun", {"k": k, "q": sh_q})
	var tint := Color("c8892a")
	var v: VBoxContainer = pg.shell("guns", "سلاح الرافدين", "aim", tint, 0.54)
	var r: HBoxContainer = ui.row(v)
	var a: Button = ui.btn(r, "", func() -> void: shop(sh_i - 1), ui.BOX2, ui.TXT, "right", 56.0)
	a.name = "prev"
	a.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	a.custom_minimum_size.x = 64
	var c: VBoxContainer = ui.col(r, 0)
	ui.lab(c, str(g["n"]), 30, ui.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	ui.lab(c, "%s   عندك %d طلقة" % [g["t"], int(game.S["ammo"].get(k, 0)) + int(q.get("n", 0))], 17, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
	var b: Button = ui.btn(r, "", func() -> void: shop(sh_i + 1), ui.BOX2, ui.TXT, "left", 56.0)
	b.name = "next"
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = 64
	var s: VBoxContainer = ui.scroll(v, 12)
	var st: Array = [["الضرر", float(g["dmg"]) / 24.0, "%d" % int(g["dmg"])], ["السرعة", 0.085 / float(g["gap"]), "%d بالدقيقة" % int(60.0 / float(g["gap"]))], ["الدقة", 1.0 - float(g["sp"]) * 32.0, "%d%%" % int(100.0 - float(g["sp"]) * 1000.0)], ["المدى", float(g["far"]) / 150.0, "%d م" % int(g["far"])]]
	pg.bars(s, st, st)
	if q.is_empty():
		var low: bool = int(game.S["lvl"]) < int(g["lvl"])
		if low:
			ui.lab(s, "ينفتح من المستوى %d" % int(g["lvl"]), 19, ui.RED, HORIZONTAL_ALIGNMENT_CENTER)
		var w: Button = ui.btn(v, "اشتري   %s" % game.Data.cash(int(g["cost"])), func() -> void:
			if game.pay(int(g["cost"])):
				give(k, 30)
				ui.toast("صار عندك %s. تلگاه بمربعات الاختصار" % g["n"])
				shop(sh_i), ui.GREEN, Color.WHITE, "", 58.0, 23)
		w.name = "buy"
		w.disabled = low
		return
	# اللون
	ui.lab(s, "الشكل", 19, ui.SUB)
	var cr: HBoxContainer = ui.row(s, 8)
	for z in SKIN[k].size():
		_pick(cr, SKIN[k][z][0], "c", z, int(SKIN[k][z][3]), q, "c%d" % z)
	if G[k]["two"]:
		for y in KIT if k == "ak74" else KIT.slice(0, 1):
			ui.lab(s, y[1], 19, ui.SUB)
			var kr: HBoxContainer = ui.row(s, 8)
			for z in y[2].size():
				_pick(kr, str(y[2][z][0]), y[0], z, int(y[2][z][1]), q, "%s%d" % [y[0], z])
	var cost: int = _cost(k, q)
	if cost > 0:
		ui.btn(v, "ركّب التعديل   %s" % game.Data.cash(cost), func() -> void:
			if game.pay(cost):
				for z in sh_q:
					if z != "n":
						q[z] = sh_q[z]
						if not q.has("own"):
							q["own"] = []
						var id: String = z + str(sh_q[z])
						if z != "own" and not id in q["own"]:
							q["own"].append(id)
				if game.held_k == k:
					take(k)
				game.save()
				ui.toast("تركّب التعديل")
				shop(sh_i), ui.GREEN, Color.WHITE, "", 54.0, 21).name = "fit"
	elif str(_look(sh_q)) != str(_look(q)):
		ui.btn(v, "ركّب   عندك", func() -> void:
			for z in _look(sh_q):
				q[z] = sh_q[z]
			if game.held_k == k:
				take(k)
			game.save()
			shop(sh_i), ui.GREEN, Color.WHITE, "", 54.0, 21).name = "fit"
	else:
		ui.btn(v, "30 طلقة   %s" % game.Data.cash(int(g["am"])), func() -> void:
			if int(game.S["ammo"].get(k, 0)) >= 300:
				ui.toast("ما تگدر تشيل أكثر من 300 طلقة", true)
			elif game.pay(int(g["am"])):
				game.S["ammo"][k] = int(game.S["ammo"].get(k, 0)) + 30
				game.save()
				shop(sh_i), ui.GREEN, Color.WHITE, "", 54.0, 21).name = "ammo"


func _look(q: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	for z in ["c", "s", "h", "g", "b"]:
		o[z] = int(q.get(z, 0))
	return o


func _cost(k: String, q: Dictionary) -> int:
	var c: int = 0
	var own: Array = q.get("own", [])
	for z in _look(sh_q):
		var i: int = int(sh_q.get(z, 0))
		if i == int(q.get(z, 0)) or i == 0 or z + str(i) in own:
			continue
		if z == "c":
			c += int(SKIN[k][i][3])
		else:
			for y in KIT:
				if y[0] == z:
					c += int(y[2][i][1])
	return c


func _pick(p: Node, t: String, z: String, i: int, cost: int, q: Dictionary, nm: String) -> void:
	var has: bool = i == 0 or z + str(i) in q.get("own", []) or int(q.get(z, 0)) == i
	var b: Button = game.ui.pg.chip(p, t + ("" if has else "\n" + str(game.Data.cash(cost))), int(sh_q.get(z, 0)) == i, func() -> void:
		sh_q[z] = i
		shop(sh_i, true), nm, Color("c8892a"), "", 58.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


# ينطي سلاح (شراء أو هدية قصة) وينحط بأول مربع فارغ
func give(k: String, ammo: int) -> void:
	if mine(k).is_empty():
		game.S["guns"][k] = {"n": int(G[k]["mag"]), "c": 0, "own": []}
		if not k in game.S["sl"]:
			for i in 5:
				if str(game.S["sl"][i]) == "":
					game.S["sl"][i] = k
					break
		game.pad.slots_on = true
	game.S["ammo"][k] = int(game.S["ammo"].get(k, 0)) + ammo
	game.save()
