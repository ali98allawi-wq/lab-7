extends Node3D
# تجربة الشارع الواحد: السيارة والكاميرا والشخص والشارع

const World = preload("res://world.gd")
const Car = preload("res://car.gd")
const Man = preload("res://man.gd")
const Pad = preload("res://pad.gd")
const Cars = preload("res://cars.gd")
const Sounds = preload("res://sounds.gd")
const LOOK := {"g": "m", "av": "m5", "cover": "none", "hair": "fade", "beard": "none", "mus": "none", "glass": "none"}

var world: World
var cars: Cars
var me: Man
var fleet: Array = []
var car: Car = null
var pad: Pad
var cam: Camera3D
var snd: Sounds
var mode: String = "walk"
# الكاميرا
var cy: float = 0.0
var cp: float = -0.13
var piv := Vector3.ZERO
var piv_v := Vector3.ZERO
var dist: float = 3.1
var fov: float = 52.0
var shake: float = 0.0
var idle_look: float = 9.0
var side: float = 0.45
var roll: float = 0.0
var lift: float = 0.0
var t: float = 0.0
var step_n: int = 0
# الفحص يسوق من هنا
var bot: Dictionary = {}
var fps_t: float = 0.0
var low_n: int = 0
var gpu_ms: float = 0.0
var slow_t: float = 0.0


func _ready() -> void:
	randomize()
	# بدون قفل على 30: يرسم شگد ما يگدر لحد 60
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
	Engine.max_fps = 60
	var hpx: float = float(DisplayServer.window_get_size().y)
	get_viewport().scaling_3d_scale = clampf(1080.0 / maxf(hpx, 1.0), 0.55, 1.0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	world = World.new()
	add_child(world)
	var t0: int = Time.get_ticks_msec()
	world.build()
	print("INFO world ms ", Time.get_ticks_msec() - t0)
	var mk := MultiMesh.new()
	mk.transform_format = MultiMesh.TRANSFORM_3D
	mk.use_colors = true
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = load("res://tex/skid.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.roughness = 0.9
	sm.uv1_scale = Vector3(1, 0.5, 1)
	pm.material = sm
	mk.mesh = pm
	mk.instance_count = Car.MARKS
	for i in Car.MARKS:
		mk.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -5, 0)))
	mk.custom_aabb = AABB(Vector3(-90, -1, -230), Vector3(180, 6, 460))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = mk
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mm)
	_smoke_up()
	var vm := StandardMaterial3D.new()
	vm.vertex_color_use_as_albedo = true
	vm.vertex_color_is_srgb = true
	vm.roughness = 0.8
	cars = Cars.new(vm)
	cars.sky(Color("2f66a8"), Color("b9c9d6"))
	for q in [["royal", "e6e8ea", Vector3(5.9, 0.05, 20.0), 0.0], ["sport", "a5121c", Vector3(-6.0, 0.05, 34.0), PI], ["sedan", "24435f", Vector3(-6.2, 0.05, -30.0), PI], ["suv", "39424a", Vector3(6.2, 0.05, -62.0), 0.0]]:
		var c: Car = Car.new()
		add_child(c)
		c.setup(cars, q[0], q[1], LOOK.duplicate(), mk)
		c.puffs = _puff
		c.global_transform = Transform3D(Basis(Vector3.UP, q[3]), q[2])
		c.reset_physics_interpolation()
		fleet.append(c)
	# سيارتين تمشي وحدها: وحدة على كيفها ووحدة بسرعة الشارع
	for q in [["sedan", "c9ced2", Vector3(-3.3, 0.05, 40.0), 0.0, 14.0, 84.0, 5.0, true], ["suv", "5a1016", Vector3(3.3, 0.05, -30.0), PI, -118.0, -18.0, 14.0, false]]:
		var c: Car = Car.new()
		add_child(c)
		c.setup(cars, q[0], q[1], LOOK.duplicate(), mk)
		c.global_transform = Transform3D(Basis(Vector3.UP, q[3]), q[2])
		c.reset_physics_interpolation()
		c.npc = true
		fleet.append(c)
		npcs.append({"c": c, "z0": q[4], "z1": q[5], "top": q[6], "soft": q[7], "dir": 1.0 if q[3] == 0.0 else -1.0, "turn": false, "hold": 0.0, "stuck": 0.0})
	me = Man.new()
	me.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(me)
	me.setup(LOOK.duplicate(), 0)
	me.ready_up()
	me.foot_sh.scale = Vector3.ONE * 0.6
	me.global_position = Vector3(9.8, 0.15, 14.0)
	me.leap.connect(func() -> void: snd.hit("jump", 1.0))
	me.landing.connect(func(v: float) -> void:
		shake = maxf(shake, clampf(v * 0.03, 0.0, 0.35))
		snd.hit("land", 1.0))
	piv = me.global_position + Vector3(0, 1.5, 0)
	cam = Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.near = 0.08
	cam.far = 900.0
	add_child(cam)
	snd = Sounds.new()
	add_child(snd)
	snd.setup()
	var cl := CanvasLayer.new()
	add_child(cl)
	pad = Pad.new()
	pad.font = load("res://font.ttf")
	cl.add_child(pad)
	pad.tap.connect(_tap)


# دخان التايرات: 90 نفخة تنعاد، كل وحدة تكبر وتخف
const PUFFS := 90
var sm_mm: MultiMesh
var sm_p: Array = []
var sm_i: int = 0
var sm_t: float = 0.0


func _smoke_up() -> void:
	sm_mm = MultiMesh.new()
	sm_mm.transform_format = MultiMesh.TRANSFORM_3D
	sm_mm.use_colors = true
	var qm := QuadMesh.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;\nuniform sampler2D tex : filter_linear_mipmap;\nvoid vertex() { float s = length(MODEL_MATRIX[0].xyz); float a = COLOR.r * 6.28; vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), MODEL_MATRIX[3]); VERTEX.xy = p; }\nvoid fragment() { ALBEDO = vec3(0.62, 0.62, 0.63); ALPHA = texture(tex, UV).a * COLOR.a; }"
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://tex/puff.png"))
	qm.material = m
	sm_mm.mesh = qm
	sm_mm.instance_count = PUFFS
	sm_mm.custom_aabb = AABB(Vector3(-90, -1, -230), Vector3(180, 12, 460))
	for i in PUFFS:
		sm_p.append([Vector3(0, -9, 0), Vector3.ZERO, 9.0, 1.0, randf()])
		sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
		sm_mm.set_instance_color(i, Color(0, 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = sm_mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(n)


func _puff(at: Vector3, v: Vector3, slip: float) -> void:
	if t - sm_t < 0.022:
		return
	sm_t = t
	sm_p[sm_i] = [at + Vector3(randf_range(-0.1, 0.1), 0.10, randf_range(-0.1, 0.1)), v * 0.10 + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.8), randf_range(-0.4, 0.4)), 0.0, clampf(slip / 14.0, 0.3, 1.0), randf()]
	sm_i = (sm_i + 1) % PUFFS


func _smoke(dt: float) -> void:
	for i in PUFFS:
		var q: Array = sm_p[i]
		if q[2] > 1.5:
			continue
		q[2] += dt
		q[0] += q[1] * dt
		q[1] *= 1.0 - dt * 1.4
		var k: float = q[2] / 1.5
		if k >= 1.0:
			sm_mm.set_instance_color(i, Color(0, 0, 0, 0))
			sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -9, 0)))
			continue
		sm_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + 1.9 * sqrt(k))), q[0]))
		sm_mm.set_instance_color(i, Color(q[4], 0, 0, 0.42 * q[3] * smoothstep(0.0, 0.10, k) * pow(1.0 - k, 1.4)))


func _tap(k: String) -> void:
	match k:
		"jump":
			if mode == "walk" and me.mode == "walk" and not me.fly:
				if not me.try_climb():
					me.jump()
		"run":
			pad.run_lock = not pad.run_lock
		"ride":
			enter()
		"exit":
			leave()
		"back":
			if mode == "drive":
				car.flip()
			elif mode == "walk":
				me.reset()
				me.global_position = Vector3(9.8, 0.15, 14.0)


func near_car() -> Car:
	var best: Car = null
	var bd: float = 3.6
	for c in fleet:
		var d: float = c.global_position.distance_to(me.global_position)
		if not c.npc and d < bd and c.linear_velocity.length() < 1.0:
			bd = d
			best = c
	return best


func enter() -> void:
	var c: Car = near_car()
	if c == null or mode != "walk" or me.mode != "walk" or me.fly or me.jp >= 0.0:
		return
	car = c
	mode = "enter"
	# من جهة الراكب: يصعد من بابه وبعدها يتحول لمكان السايق
	var lp: Vector3 = c.global_transform.affine_inverse() * me.global_position
	far_side = lp.x < 0.0 and _door_n(true) != ""
	shift_t = -1.0
	me.stop_t = -1.0
	me.land_t = -1.0
	me.lock = ""
	c.wake()
	pad.clear()


func leave() -> void:
	if mode != "drive" or absf(car.v) > 2.5:
		return
	mode = "leave"
	far_side = false
	car.on = false
	pad.clear()
	me.visible = true
	me.ride_start("exit_m")
	_seat(0.0)


func _gy(p: Vector3) -> float:
	var h: Dictionary = me._ray(p + Vector3(0, 1.0, 0), p - Vector3(0, 3, 0), 1)
	return h["position"].y if not h.is_empty() else 0.0


var npcs: Array = []
var traffic: bool = true
var far_side: bool = false
var shift_t: float = -1.0
const KNOCK := 5.5


func _door_n(right: bool) -> String:
	var ds: Dictionary = car.model.get_meta("doors", {})
	for k in (["Door_FR", "Door_R"] if right else ["Door_FL", "Door_L"]):
		if ds.has(k):
			return k
	return ""


# يمشي بخطه، يخفف من يشوف شي گدامه، ويلف بنهاية طريقه
func _traffic(dt: float) -> void:
	if not traffic:
		return
	for q in npcs:
		var c: Car = q["c"]
		var p: Vector3 = c.global_position
		if absf(p.z - me.global_position.z) > 170.0 and c.freeze:
			continue
		c.wake()
		c.on = true
		var dir: float = q["dir"]
		var rest: float = ((float(q["z1"]) if dir > 0.0 else float(q["z0"])) - p.z) * dir
		if rest < 0.0:
			q["dir"] = -dir
			dir = -dir
			q["turn"] = true
		var f: Vector3 = c.global_transform.basis.z
		var go := Vector2(-3.3 * dir - p.x, dir * (6.5 + absf(c.v) * 0.55))
		var err: float = angle_difference(atan2(f.x, f.z), atan2(go.x, go.y))
		if q["turn"] and absf(err) < 0.25:
			q["turn"] = false
		c.steer_in = clampf(-err * 2.6, -1.0, 1.0)
		var want: float = float(q["top"])
		if q["turn"] or absf(err) > 0.5:
			want = 3.4
		else:
			want = minf(want, sqrt(11.5 + 5.0 * maxf(0.0, rest)))
		# شي گدامه: سيارة أو غرض
		var ln: float = float(Cars.DATA[c.kind]["l"])
		var see: float = 5.0 + c.v * c.v / 9.0
		var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		for x in [-0.8, 0.0, 0.8]:
			var a: Vector3 = c.global_transform * Vector3(x, 0.65, ln * 0.9)
			var r: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + f * see, 3, [c.get_rid()]))
			if not r.is_empty():
				want = minf(want, sqrt(maxf(0.0, (a.distance_to(r["position"]) - 2.2) * 6.0)))
		var l: Vector3 = c.global_transform.affine_inverse() * me.global_position
		if mode == "walk" and l.z > 0.0 and absf(l.x) < 1.9 and absf(l.y) < 0.6:
			if me.mode != "walk" and l.z < 16.0:
				want = 0.0
			elif q["soft"] and l.z < ln + 7.0:
				want = minf(want, 1.7)
		if q["hold"] > 0.0:
			q["hold"] -= dt
			want = 0.0
		c.gas = 0.0
		c.brake = 0.0
		c.hand = false
		if want < 0.2 and c.v < 1.0:
			c.hand = true
		elif c.v < want:
			c.gas = clampf((want - c.v) * 0.35, 0.05, 0.55)
		elif c.v > want + 0.5 and c.v > 0.9:
			c.brake = clampf((c.v - want) * 0.22, 0.08, 1.0)


# سيارة تمشي وضربت الشخص. على كيفها تدفعه بس، والسريعة توگعه
func _struck(dt: float) -> void:
	if me.mode != "walk":
		return
	for c in fleet:
		var v: Vector3 = c.linear_velocity
		if c.freeze or v.length() < KNOCK:
			continue
		var iv: Transform3D = c.global_transform.affine_inverse()
		var l: Vector3 = iv * me.global_position
		var lv: Vector3 = iv.basis * v
		var d: Dictionary = Cars.DATA[c.kind]
		if absf(l.y) < 0.6 and absf(l.x) < float(d["w"]) + 0.30 and absf(l.z - float(d.get("off", 0.0))) < float(d["l"]) + 0.32 + absf(lv.z) * dt and Vector2(l.x, l.z).dot(Vector2(lv.x, lv.z)) > 0.0:
			me.knock(v * 0.85)
			for q in npcs:
				if q["c"] == c:
					q["hold"] = 4.0
			snd.hit("bump", 0.9)
			return


# مكان حوض السايق وهو كاعد
func _hip(right: bool = false) -> Vector3:
	var drv: Node3D = car.model.get_meta("driver")
	var at: Vector3 = drv.get_parent().global_transform * (drv.position - me.Human_seat() * drv.scale.x)
	if right:
		at = car.global_transform * ((car.global_transform.affine_inverse() * at) * Vector3(-1, 1, 1))
	return at


func _door(k: float) -> void:
	var n: String = _door_n(far_side)
	var ds: Dictionary = car.model.get_meta("doors")
	if not ds.has(n):
		return
	var d: Array = ds[n]
	if k > 0.02 and d[2] <= 0.02:
		snd.hit("door_open")
	elif k <= 0.02 and d[2] > 0.02:
		snd.hit("door_close")
	d[2] = k
	d[3] = k
	d[0].quaternion = Quaternion(d[4], d[1] * k) * d[5]


# يمشي لحد الباب، ويلف حوالين السيارة إذا جاي من الجهة الثانية
func _approach(dt: float) -> bool:
	var d: Dictionary = Cars.DATA[car.kind]
	var iv: Transform3D = car.global_transform.affine_inverse()
	var p: Vector3 = iv * me.global_position
	var seat: Vector3 = iv * _hip()
	var w: float = float(d["w"]) + 0.45
	var l: float = float(d["l"]) + 0.65
	if far_side:
		# نفس الحساب بس معكوس
		p.x = -p.x
	var go := Vector3(seat.x + 1.70, 0, seat.z + 0.12)
	var last: bool = true
	if p.x < w - 0.05:
		last = false
		var sz: float = 1.0 if p.z > float(d.get("off", 0.0)) else -1.0
		if absf(p.z) < l - 0.1:
			go = Vector3(minf(p.x, -w) if p.x < 0.0 else w + 0.2, 0, sz * l)
			if p.x > 0.0:
				go.z = p.z
		else:
			go = Vector3(w + 0.5, 0, sz * l)
	if far_side:
		go.x = -go.x
	var to: Vector3 = (car.global_transform * go - me.global_position) * Vector3(1, 0, 1)
	if last and to.length() < 0.75:
		return true
	me.vel = lerpf(me.vel, 2.9, minf(1.0, dt * 6.0))
	me.yaw = lerp_angle(me.yaw, atan2(to.x, to.z), minf(1.0, dt * 11.0))
	me.rotation.y = me.yaw
	me.global_position += to.normalized() * minf(to.length(), me.vel * dt)
	me.global_position.y = lerpf(me.global_position.y, _gy(me.global_position), minf(1.0, dt * 14.0))
	me.state("walk")
	return false


func _seat(dt: float) -> void:
	if mode == "enter" and me.ride_on == "":
		if not _approach(dt):
			return
		me.ride_start("enterr_m" if far_side else "enter_m")
	var drv: Node3D = car.model.get_meta("driver")
	var f: Vector3 = car.global_transform.basis.z
	if shift_t >= 0.0:
		_shift(dt, drv, atan2(f.x, f.z))
		return
	var hp: Vector3 = _hip(far_side)
	var gy: float = _gy(car.global_transform * Vector3((float(Cars.DATA[car.kind]["side"]) + 0.2) * (-1.0 if far_side else 1.0), 0.3, float(Cars.DATA[car.kind]["seat"][2])))
	var k: float = me.ride_step(dt, hp, atan2(f.x, f.z), drv.scale.x, gy)
	_door(me.ride_door())
	var dn: String = _door_n(far_side)
	var ds: Dictionary = car.model.get_meta("doors")
	if ds.has(dn):
		me.hand_at = ds[dn][0].global_transform * Vector3(ds[dn][6])
		me.hand_w = me.ride_hand()
		var pw: float = me.ride_pull()
		if pw > me.hand_w:
			me.hand_w = pw
			me.hand_at = ds[dn][0].global_transform * (Vector3(ds[dn][6]) + Vector3(0.30 if far_side else -0.30, -0.08, -0.05))
		me.walls = [_wall(far_side, me.ride_in())]
	if k < 1.0:
		return
	var into: bool = mode == "enter"
	if into and far_side:
		_door(0.0)
		shift_t = 0.0
		me.hand_w = 0.0
		me.lock = ""
		_shift(0.0, drv, atan2(f.x, f.z))
		return
	me.ride_end()
	_door(0.0)
	if into:
		_drive_on()
	else:
		me.rotation = Vector3(0, me.yaw, 0)
		me.global_position.y = _gy(me.global_position)
		mode = "walk"
		pad.driving = false
		car = null
	pad.queue_redraw()


# من كرسي الراكب لكرسي السايق: يرفع نفسه، يعبر فوگ الكونسول، ويگعد
func _wall(right: bool, w: float) -> Array:
	var d: Array = car.model.get_meta("doors")[_door_n(right)]
	return [d[0].global_transform, Vector3(d[6]).x + (0.13 if right else -0.13), 1.0 if right else -1.0, w]


func _shift(dt: float, drv: Node3D, h: float) -> void:
	shift_t = minf(1.0, shift_t + dt / 1.05)
	var k: float = smoothstep(0.08, 0.92, shift_t)
	var up: float = sin(PI * k)
	var hp: Vector3 = _hip(true).lerp(_hip(), k) + Vector3(0, 0.07 * up, 0)
	var b := Basis(Vector3.UP, h - 0.30 * up) * Basis(Vector3.BACK, -0.24 * up) * Basis(Vector3.RIGHT, 0.16 * up)
	me.scale = Vector3.ONE
	me.global_transform = Transform3D(b.scaled(Vector3.ONE * drv.scale.x), hp + b * me.Human_seat() * drv.scale.x)
	me.state("ride")
	me.hold_at = hp
	me.hold_w = 1.0 - smoothstep(0.75, 1.0, shift_t)
	me.bow = 0.34 * up
	me.walls = [_wall(true, 1.0)]
	if _door_n(false) != "":
		me.walls.append(_wall(false, 1.0))
	if shift_t >= 1.0:
		shift_t = -1.0
		far_side = false
		me.ride_end()
		_drive_on()
		pad.queue_redraw()


func _drive_on() -> void:
	me.visible = false
	mode = "drive"
	car.on = true
	car.wake()
	pad.driving = true
	snd.hit("start1")


func _physics_process(dt: float) -> void:
	_traffic(dt)
	if car == null or not car.on:
		return
	# عمود أو حنفية بطريق السيارة: ينكسر قبل ما يوگفها
	for c in fleet:
		if c != car and c.freeze and c.global_position.distance_to(car.global_position) < 6.5 + car.linear_velocity.length() * 0.12:
			c.wake()
	var v: Vector3 = car.linear_velocity
	if v.length() < 6.5:
		return
	var iv: Transform3D = car.global_transform.affine_inverse()
	var d: Dictionary = Cars.DATA[car.kind]
	for p in world.poles:
		if p["free"] > 0.0:
			continue
		var l: Vector3 = iv * Vector3(p["at"].origin)
		var lv: Vector3 = iv.basis * v
		var reach: float = 0.12 + absf(lv.z) / 60.0
		if absf(l.x) < float(d["w"]) + p["r"] + 0.05 + absf(lv.x) / 60.0 and absf(l.z - float(d.get("off", 0.0))) < float(d["l"]) + p["r"] + reach and Vector2(l.x, l.z).dot(Vector2(lv.x, lv.z)) > 0.0:
			world.strike(p, v, car.global_transform * Vector3(clampf(l.x, -0.8, 0.8), 0.75, l.z))
			var k: float = clampf(float(p["kg"]) / car.mass * 1.0, 0.02, 0.14)
			car.apply_central_impulse(-v * car.mass * k)
			car.apply_torque_impulse(Vector3(0, -l.x * signf(lv.z) * car.mass * v.length() * 0.02, 0))
			car.hit = maxf(car.hit, 1.0 + v.length() * k * 1.6)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	t += dt
	world.step(dt)
	idle_look += dt
	if pad.look != Vector2.ZERO:
		cy -= pad.look.x * 0.0052
		cp = clampf(cp - pad.look.y * 0.0040, -1.0, 0.55)
		pad.look = Vector2.ZERO
		idle_look = 0.0
	_keys_pc()
	if mode == "walk":
		var s: Vector2 = bot.get("stick", pad.stick)
		var d: Vector3 = Vector3(-s.x, 0, -s.y).rotated(Vector3.UP, cy)
		var fast: bool = bot.get("fast", pad.run_lock) or (s.length() > 0.97 and s.y < -0.9 and pad.run_lock)
		_struck(dt)
		me.move(d, fast, dt)
		if s.length() < 0.1:
			pad.run_lock = false
		if me.fly or me.jp >= 0.0 or me.mode != "walk":
			step_n = me.steps
		elif me.steps != step_n:
			step_n = me.steps
			snd.hit("%s%d" % ["run" if me.vel > 4.5 else "walk", randi() % 6], randf_range(0.93, 1.07))
		var c: Car = near_car()
		if (c != null) != pad.can_ride:
			pad.can_ride = c != null
			pad.queue_redraw()
	elif mode == "drive":
		var h: Dictionary = pad.held
		car.gas = bot.get("gas", 1.0 if h.has("gas") else 0.0)
		car.brake = bot.get("brake", 1.0 if h.has("brake") else 0.0)
		car.hand = bot.get("hand", h.has("hand"))
		car.steer_in = bot.get("steer", (1.0 if h.has("right") else 0.0) - (1.0 if h.has("left") else 0.0))
		if car.kmh() != pad.speed:
			pad.speed = car.kmh()
			pad.queue_redraw()
	else:
		_seat(dt)
	_smoke(dt)
	_audio()
	_camera(dt)
	fps_t += dt
	if fps_t > 0.5:
		fps_t = 0.0
		var vr: RID = get_viewport().get_viewport_rid()
		gpu_ms = RenderingServer.viewport_get_measured_render_time_gpu(vr)
		pad.info = "FPS %d  |  C %.0f  P %.0f  R %.0f  G %.0f  |  %d%%" % [int(Engine.get_frames_per_second()), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vr), int(get_viewport().scaling_3d_scale * 100.0)]
		pad.queue_redraw()
	# إذا الجهاز تعب: ينزل دقة الرسم شوي بدل ما يقطّع
	if bot.is_empty() and t > 6.0:
		slow_t = slow_t + dt if Engine.get_frames_per_second() < 46.0 and gpu_ms > 15.0 else maxf(0.0, slow_t - dt)
		if slow_t > 3.0 and low_n < 2:
			low_n += 1
			slow_t = 0.0
			get_viewport().scaling_3d_scale *= 0.87


var _pc: bool = false
func _keys_pc() -> void:
	if OS.has_feature("mobile") or not bot.is_empty():
		return
	var s := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if s != Vector2.ZERO or _pc:
		_pc = s != Vector2.ZERO
		pad.stick = s.limit_length(1.0)
		for q in [["gas", s.y < 0.0], ["brake", s.y > 0.0], ["left", s.x < 0.0], ["right", s.x > 0.0]]:
			if q[1]:
				pad.held[q[0]] = true
			else:
				pad.held.erase(q[0])


func _audio() -> void:
	var run: bool = mode == "drive"
	var rpm: float = 0.0
	if run:
		# گيرات: الصوت يصعد وينزل ويه كل غيار
		var sp: float = absf(car.v)
		var gear: float = 7.5
		while sp > gear and gear < 60.0:
			gear *= 1.55
		var lo: float = gear / 1.55 if gear > 7.6 else 0.0
		rpm = lerpf(0.45, 1.0, (sp - lo) / (gear - lo))
		if car.wheelspin > 1.0:
			rpm = 1.05
	snd.level("engine", (0.24 + 0.34 * car.gas) if run else 0.0, 0.62 + rpm * 0.95)
	snd.level("idle", 0.35 * (1.0 - minf(1.0, absf(car.v) / 4.0)) if run else 0.0, 1.0)
	# صوت التايرات: مرة وحدة لكل زحفة، يعلى ويخفت وياها وما ينعاد
	var sl: float = clampf((car.skid - 3.6) / 9.0, 0.0, 1.0) * smoothstep(6.0, 13.0, absf(car.v)) if run else 0.0
	var sq: AudioStreamPlayer = snd.shots["skid1"]
	if sl > 0.04:
		if sk_off > 0.5:
			sq.pitch_scale = randf_range(0.86, 0.95)
			sq.volume_db = -60.0
			sq.play()
		sk_off = 0.0
	else:
		sk_off += get_process_delta_time()
	sk_v = lerpf(sk_v, sl * 0.30, 0.16)
	sq.volume_db = linear_to_db(maxf(sk_v, 0.0005))
	if sk_v < 0.004 and sk_off > 0.3 and sq.playing:
		sq.stop()
	if car != null and car.hit > 0.0:
		var h: float = car.hit
		car.hit = 0.0
		if h > 0.7:
			shake = maxf(shake, clampf(h * 0.16, 0.12, 1.0))
			if t - _hs > 0.18:
				_hs = t
				snd.hit("crash" if h > 3.2 else "bump", randf_range(0.92, 1.05))


var sk_off: float = 9.0
var sk_v: float = 0.0
var _hs: float = -9.0


var cam_low: float = 0.0


func _camera(dt: float) -> void:
	var at: Vector3
	var want_d: float
	var want_f: float
	var want_side: float = 0.0
	var h: float
	var tilt: float = 0.0
	if mode == "walk" or mode == "enter" and me.ride_on == "":
		# من يوگع الكاميرا تنزل وياه
		var dn: float = 0.0
		if me.mode == "rag":
			dn = 0.75
		elif me.mode == "fall":
			dn = 0.75 * (1.0 - smoothstep(0.55, 0.95, me.fk))
		cam_low = lerpf(cam_low, dn, 1.0 - exp(-dt * 3.0))
		h = 1.46 - cam_low
		at = me.global_position + Vector3(0, h, 0)
		var r: float = smoothstep(3.5, 6.0, me.vel)
		want_d = 3.0 + 0.45 * r
		want_f = 52.0 + 7.0 * r
		want_side = 0.42
		# ورا الشخص شوية شوية وهو يمشي
		if idle_look > 1.0 and me.vel > 0.6 and me.mode == "walk":
			var da: float = angle_difference(cy, me.yaw)
			cy += clampf(da * 1.5, -1.6, 1.6) * dt * smoothstep(3.05, 2.2, absf(da)) * minf(1.0, me.vel / 3.0)
			cp = lerpf(cp, -0.13, dt * 0.8)
	else:
		var d: Dictionary = Cars.DATA[car.kind]
		var ct: Transform3D = car.get_global_transform_interpolated()
		h = float(d["top"]) * 0.78
		at = ct.origin + Vector3(0, h, 0)
		var k: float = smoothstep(4.0, 34.0, absf(car.v))
		want_d = float(d["l"]) + 3.3 + 0.7 * k
		want_f = 56.0 + 14.0 * k
		if mode != "drive":
			var fs: Vector3 = ct.basis.z
			cy = lerp_angle(cy, atan2(fs.x, fs.z) - 0.75, 1.0 - exp(-dt * 3.2))
			want_d -= 0.9
		elif idle_look > 1.2:
			# تتأخر ورا اللفة فتشوف جنب السيارة
			var vel: Vector3 = car.linear_velocity * Vector3(1, 0, 1)
			var f: Vector3 = ct.basis.z
			var goal: float = atan2(f.x, f.z)
			if car.v > 5.0:
				goal = lerp_angle(goal, atan2(vel.x, vel.z), 0.45)
			elif car.v < -2.5:
				goal = goal + PI if car.v < -5.0 else goal
			var da2: float = angle_difference(cy, goal)
			cy += da2 * (1.0 - exp(-dt * lerpf(1.6, 3.6, smoothstep(1.0, 14.0, absf(car.v)))))
			cp = lerpf(cp, -0.155, dt * 2.0)
		tilt = clampf(-car.steer * absf(car.v) * 0.006, -0.03, 0.03)
	# نابض يلحگ الهدف: يتأخر بالانطلاق ويسبق بالبريك
	var w: float = 13.0 if mode != "drive" else 15.0
	if piv.distance_to(at) > 12.0:
		piv = at
		piv_v = Vector3.ZERO
	var tv: Vector3 = car.linear_velocity if mode == "drive" else (me.fwd() * me.vel if me.mode == "walk" else Vector3.ZERO)
	var acc: Vector3 = (at - piv) * w * w + (tv * 0.80 - piv_v) * 2.0 * w
	piv_v += acc * dt
	piv += piv_v * dt
	dist = lerpf(dist, want_d, 1.0 - exp(-dt * 3.5))
	fov = lerpf(fov, want_f, 1.0 - exp(-dt * 3.5))
	side = lerpf(side, want_side, 1.0 - exp(-dt * 4.0))
	roll = lerpf(roll, tilt, 1.0 - exp(-dt * 4.0))
	shake = maxf(0.0, shake - dt * (1.1 + shake * 1.8))
	var b := Basis(Vector3.UP, cy + PI) * Basis(Vector3.RIGHT, maxf(cp - lift, -1.25))
	var o: Vector3 = piv + b.x * side
	var e: Vector3 = o + b.z * dist
	# ما تدخل بالحايط
	var hit: Dictionary = me._ray(piv, e + b.z * 0.25, 1)
	var want_l: float = 0.0
	if not hit.is_empty() and not (hit["collider"] is RigidBody3D):
		var hd: float = piv.distance_to(hit["position"])
		# الحايط لازگ وراه: ندور أقرب زاوية من فوگ ما بيها شي يسد
		if hd < 2.2:
			want_l = 1.0
			for q in [0.3, 0.55, 0.8, 1.0]:
				var b2 := Basis(Vector3.UP, cy + PI) * Basis(Vector3.RIGHT, maxf(cp - q, -1.25))
				if me._ray(piv, piv + b2.x * side + b2.z * (dist + 0.25), 1).is_empty():
					want_l = q
					break
		e = piv.lerp(e, clampf((hd - 0.22) / piv.distance_to(e), 0.10, 1.0))
	lift = lerpf(lift, want_l if want_l > lift or hit.is_empty() else lift, 1.0 - exp(-dt * (7.0 if want_l > lift else 1.0)))
	e.y = maxf(e.y, _low(e) + 0.25)
	var s2: float = shake * shake
	var j := Vector3(sin(t * 47.0) + sin(t * 31.0 + 1.0), sin(t * 53.0 + 2.0) + sin(t * 37.0), 0) * 0.5 * s2
	if mode == "drive":
		# رجفة خفيفة جداً بالسرعة
		var r2: float = smoothstep(14.0, 45.0, absf(car.v)) * 0.010
		j += Vector3(sin(t * 23.0), sin(t * 29.0 + 1.0), 0) * r2
	cam.global_transform = Transform3D(b * Basis(Vector3.FORWARD, roll + j.x * 0.07) * Basis(Vector3.RIGHT, j.y * 0.035), e + b * (j * 0.16))
	cam.fov = fov


func _low(p: Vector3) -> float:
	return 0.15 if absf(p.x) > 8.0 and absf(p.z) > 7.0 else 0.0
