extends "res://human.gd"
# الشخص: مشي وركض بوزن، القدم على الگاع، وتسلق بمراحل. الحركات الأساسية من human.gd

# الي ينداس عليه: العالم، الأغراض، وسطح السيارة
const GM := 13
const STEP := 0.34
const LOCO := ["walk", "jog", "run"]
var vel: float = 0.0
var yaw: float = 0.0
var yaw_v: float = 0.0
var acc_f: float = 0.0
var vy: float = 0.0
var fly: bool = false
var ground: float = 0.15
var mode: String = "walk"
var roll: float = 0.0
var pitch: float = 0.0
var dip: float = 0.0
var dip_v: float = 0.0
var fo: Array = [0.0, 0.0]
var pel: float = 0.0
var phase0: Dictionary = {}
static var ph_all: Dictionary = {}
var cap: CapsuleShape3D
var cap_f: CapsuleShape3D
# غرض خفيف صعد عليه: يثبت لحد ما ينزل منه
var held: RigidBody3D = null
var egap: float = 0.0
var box_on: bool = false
var landed: float = 0.0
# التسلق
var ck: float = 0.0
var ct: float = 1.0
var ch: float = 0.0
var cn := Vector3.ZERO
var ce := Vector3.ZERO
var cthin: bool = false
var keys: Array = []
var from := Vector3.ZERO


const HQ := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D xt : filter_linear_mipmap_anisotropic;
void vertex() {
	float w = UV.x * 2560.0;
	float a = w < 1024.0 ? 0.0 : (w < 2048.0 ? 1024.0 : 2048.0);
	float z = w < 2048.0 ? 1024.0 : 512.0;
	UV.x = (a + 16.0 + (w - a) / z * (z - 32.0)) / 2560.0;
}
void fragment() {
	vec4 c = texture(tex, UV);
	vec4 x = texture(xt, UV);
	// ماكو مماسات بالمجسم، فنحسبها من الشاشة
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	vec3 px = dFdx(VERTEX); vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
	vec3 a = cross(py, n); vec3 b = cross(n, px);
	vec3 t = a * ux.x + b * uy.x;
	vec3 bt = a * ux.y + b * uy.y;
	float k = inversesqrt(max(max(dot(t, t), dot(bt, bt)), 1e-12));
	vec3 m = vec3(x.rg * 2.0 - 1.0, 0.0);
	m.z = sqrt(max(0.05, 1.0 - dot(m.xy, m.xy)));
	NORMAL = normalize(t * k * m.x * 1.25 - bt * k * m.y * 1.25 + n * m.z);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	float s = clamp(x.b * 5.0, 0.0, 1.0);
	ROUGHNESS = mix(0.88, 0.45, s);
	SPECULAR = mix(0.22, 0.5, s);
}
"
# وگفة الركض المسجلة: وقتها وسرعة الجسم بيها
var stop_t: float = -1.0
var stop_v: Array = []
var stop_l: float = 1.0
# حركة مسجلة مقفولة: ما يغيرها المشي لحد ما تخلص
var lock: String = ""
var cl: Dictionary = {}
var clip_on: bool = false
var poff: float = 0.0
var land_t: float = -1.0
# الصعود والنزول من السيارة: الحركة المسجلة، ومكان يدة الباب
var rides: Dictionary = {}
var moves: Dictionary = {}
var ride_on: String = ""
var push_t: float = 0.0
# درجة المشية من العصا: 0 مشي، 1 هرولة، 2 ركض
var gait: int = 0
# القفزة: jp وقت التهيئة، jk نوعها (0 وگعة، 1 من الوگفة، 2 وهو يركض)، jv سرعة الدفعة، fw وزن وضعية الطيران
var jp: float = -1.0
var jk: int = 0
var jv: float = 3.5
var jl: float = 9.0
var jside: float = 1.0
var fw: float = 0.0
# إيد تمسك شي ثابت بالعالم (مسكة ماطور البلم)
var reach_w: float = 0.0
var reach_at := Vector3.ZERO
# سلم حبل: أربع مسكات بالعالم [يد يمين، يد يسار، رجل يمين، رجل يسار] ووزنها
var rung: Array = []
var rung_w: float = 0.0
# الوگعة: الحركة المسجلة ومكان بدايتها، أو وگعة فيزيائية بعد ضربة سيارة
var fk: float = 0.0
var fy: float = 0.0
var fd := Vector3.ZERO
var snap: Array = []
var sw: float = 0.0
var ride_k: float = 0.0
var hand_w: float = 0.0
var hand_at := Vector3.ZERO
# الحوض بمكانه وهو يعبر بين الكراسي، وميلان ظهره
var hold_w: float = 0.0
var hold_at := Vector3.ZERO
var bow: float = 0.0
# جدران الأبواب: [مكان الباب، أبعد x مسموح، جهة الداخل، الوزن]
var walls: Array = []
var ride_p := Vector3.ZERO
var ride_y: float = 0.0
var ride_low: bool = false


func _walk_clip() -> String:
	return "walk_m" if g == "m" else super._walk_clip()


func Human_seat() -> Vector3:
	return seat_off(g == "f")


func ride_start(k: String) -> void:
	ride_on = k
	ride_k = 0.0
	ride_low = false
	ride_p = global_position
	ride_y = yaw
	stop_t = -1.0
	land_t = -1.0
	vel = 0.0
	lock = k
	_play(k, 0.18 if k != "exit_m" else 0.0)
	ap.seek(0.0, false)


func ride_end() -> void:
	ride_on = ""
	lock = ""
	hand_w = 0.0
	hold_w = 0.0
	bow = 0.0
	walls = []
	scale = Vector3.ONE
	last = Vector3.INF
	yaw_v = 0.0
	dip = 0.0
	dip_v = 0.0


# at: الحوض وهو كاعد بالكرسي، h: اتجاه السيارة، sc: حجم السايق، gy: الگاع
func ride_step(dt: float, at: Vector3, h: float, sc: float, gy: float) -> float:
	var d: Dictionary = rides[ride_on]
	ride_k = minf(1.0, ride_k + dt / float(d["len"]))
	var was: Dictionary = cl
	var wk: float = ck
	cl = d
	ck = ride_k
	var o := Vector3(_arr("hx"), 0, _arr("hz"))
	var hy: float = _arr("hy")
	var yw: float = _arr("yw")
	cl = was
	ck = wk
	var into: bool = ride_on != "exit_m"
	var rt: bool = ride_on == "enterr_m"
	var b: float = smoothstep(float(d["sit"][0]), float(d["sit"][1]), ride_k)
	if not into:
		b = 1.0 - b
	var hs2: float = float(d["hy"][-1 if into else 0])
	var base: float = h - ((-PI / 2.0 if rt else PI / 2.0) if into else 0.0)
	var p: Vector3 = at + Basis(Vector3.UP, base) * o
	var tall: float = clampf((at.y - gy - 0.75) / 0.5, 0.0, 1.0)
	var bh: float = b
	if tall > 0.0:
		bh = lerpf(b, 1.0 - pow(1.0 - b, 2.2) if into else 1.0 - pow(1.0 - b, 2.6), tall)
	p.y = lerpf(gy + hy, at.y + hy - hs2, bh)
	if not into and tall > 0.3 and bh < 0.02 and not ride_low:
		ride_low = true
		dip_v = -1.6 - 1.6 * tall
		landing.emit(3.0 + 2.0 * tall)
	if into and tall > 0.0:
		p.y += sin(PI * clampf(b * 1.1, 0.0, 1.0)) * 0.10 * tall
	var k: float = lerpf(1.0, sc, b)
	var y: float = base + yw
	p.y -= float(was["hip"]) * k
	if into:
		var m: float = smoothstep(0.0, 0.17, ride_k)
		p = ride_p.lerp(p, m)
		y = lerp_angle(ride_y, y, m)
	yaw = wrapf(y, -PI, PI)
	rotation = Vector3(0, yaw, 0)
	scale = Vector3.ONE * k
	global_position = p
	state("stop")
	foot_sh.visible = b < 0.3
	return ride_k


func ride_door() -> float:
	var d: Dictionary = rides[ride_on]
	return smoothstep(float(d["open"][0]), float(d["open"][1]), ride_k) * (1.0 - smoothstep(float(d["close"][0]), float(d["close"][1]), ride_k))


# يسحب الباب من جوّه: وزن الإيد على مسكته الداخلية
func ride_pull() -> float:
	var q: Array = rides[ride_on]["close" if ride_on != "exit_m" else "open"]
	return smoothstep(float(q[0]) - 0.05, float(q[0]), ride_k) * (1.0 - smoothstep(float(q[1]), float(q[1]) + 0.07, ride_k))


func ride_hand() -> float:
	var q: Array = rides[ride_on]["hand"]
	return smoothstep(float(q[0]), float(q[1]), ride_k) * (1.0 - smoothstep(float(q[2]), float(q[3]), ride_k))


func _extra() -> void:
	var h: Dictionary = M3d.head("anim2")
	var b: PackedByteArray = M3d.blob("anim2")
	var bn: Array = M3d.head("hum_m")["bones"]
	var ba := Vector3(bn[0][2], bn[0][3], bn[0][4])
	b = M3d.blob("anim2")
	stop_l = h["stop_m"]["len"]
	stop_v = h["stop_m"]["vz"]
	cl = h["climb_m"]
	pace["run_m"] = float(h["run_m"]["v"])
	pace["jog_m"] = float(h["jog_m"]["v"])
	pace["walk_m"] = float(h["walk_m"]["v"])
	rides = {"enter_m": h["enter_m"], "enterr_m": h["enterr_m"], "exit_m": h["exit_m"]}
	moves = h
	if not lib.has_animation("climb_m"):
		for k in h:
			var q: Dictionary = h[k]
			var n: int = int(q["n"])
			var o: int = int(q["o"])
			var rot: PackedVector4Array = b.slice(o, o + n * bn.size() * 16).to_vector4_array()
			var pos: PackedVector3Array = b.slice(o + n * bn.size() * 16, o + n * bn.size() * 16 + n * 12).to_vector3_array()
			var an := Animation.new()
			var l: float = q["len"]
			an.length = l
			an.loop_mode = Animation.LOOP_LINEAR if q["loop"] else Animation.LOOP_NONE
			for i in bn.size():
				var t: int = an.add_track(Animation.TYPE_ROTATION_3D)
				an.track_set_path(t, NodePath("Sk:" + str(bn[i][0])))
				for f in n:
					var v: Vector4 = rot[f * bn.size() + i]
					an.rotation_track_insert_key(t, l * f / (n - 1), Quaternion(v.x, v.y, v.z, v.w).normalized())
			var pt: int = an.add_track(Animation.TYPE_POSITION_3D)
			an.track_set_path(pt, NodePath("Sk:pelvis"))
			for f in n:
				an.position_track_insert_key(pt, l * f / (n - 1), ba + pos[f] * 0.885)
			if lib.has_animation(k):
				lib.remove_animation(k)
			lib.add_animation(k, an)
	_extra3()
	if fit == null and av.begins_with("av_x") and ResourceLoader.exists("res://data/pp_%s.png" % av.substr(3)):
		if not px_m.has(av):
			var s3 := Shader.new()
			var i0: int = HQ.find("void vertex()")
			var i1: int = HQ.find("void fragment()")
			s3.code = HQ.substr(0, i0) + HQ.substr(i1)
			var m3 := ShaderMaterial.new()
			m3.shader = s3
			m3.set_shader_parameter("tex", load("res://data/pp_%s.png" % av.substr(3)))
			m3.set_shader_parameter("xt", load("res://data/pp_%s_x.png" % av.substr(3)))
			px_m[av] = m3
		mi.material_override = px_m[av]
	if av == "av_m5":
		var sh := Shader.new()
		sh.code = HQ
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tex", load("res://tex/hq_m5.png"))
		m.set_shader_parameter("xt", load("res://tex/hq_m5_x.png"))
		mi.material_override = m


static var px_m: Dictionary = {}
static var got3: bool = false


# الحركات الإضافية: رقص وسباحة وگعدة وسلام
func _extra3() -> void:
	var first: bool = not (got3 and lib.has_animation("swim_m"))
	got3 = true
	for f in ["anim3", "anim4", "anim5"]:
		if M3d.has(f):
			_moves_from(f, first or not lib.has_animation(str(M3d.head(f).keys()[0])))


func _moves_from(file: String, load_it: bool) -> void:
	var h: Dictionary = M3d.head(file)
	for k in h:
		moves[k] = h[k]
	if not load_it:
		return
	var b: PackedByteArray = M3d.blob(file)
	var bn: Array = M3d.head("hum_m")["bones"]
	var ba := Vector3(bn[0][2], bn[0][3], bn[0][4])
	for k in h:
		var q: Dictionary = h[k]
		var n: int = int(q["n"])
		var o: int = int(q["o"])
		var rot: PackedVector4Array = b.slice(o, o + n * bn.size() * 16).to_vector4_array()
		var pos: PackedVector3Array = b.slice(o + n * bn.size() * 16, o + n * bn.size() * 16 + n * 12).to_vector3_array()
		var an := Animation.new()
		var l: float = q["len"]
		an.length = l
		an.loop_mode = Animation.LOOP_LINEAR if q["loop"] else Animation.LOOP_NONE
		for i in bn.size():
			var t: int = an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(t, NodePath("Sk:" + str(bn[i][0])))
			for f in n:
				var v: Vector4 = rot[f * bn.size() + i]
				an.rotation_track_insert_key(t, l * f / (n - 1), Quaternion(v.x, v.y, v.z, v.w).normalized())
		var pt: int = an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(pt, NodePath("Sk:pelvis"))
		for f in n:
			an.position_track_insert_key(pt, l * f / (n - 1), ba + pos[f] * 0.885)
		if lib.has_animation(k):
			lib.remove_animation(k)
		lib.add_animation(k, an)


# حركة يختارها اللاعب: تبقى لحد ما يتحرك، والي تخلص ترجعه للوگفة
var act_on: String = ""
# ماد إيده وينتظر أحد يسلم عليه
var wait_hand: bool = false
var wait_t: float = 0.0
const HAND_AT := 1.45
var lite: bool = false


func act(k: String) -> void:
	if not moves.has(k) or mode != "walk" or fly:
		return
	act_on = k
	wait_hand = false
	vel = 0.0
	stop_t = -1.0
	lock = k
	clip = ""
	_play(k, 0.09 if k.begins_with("box_") and k != "box_m" else (0.05 if k.begins_with("hurt") else 0.3))


# حركة تتنقل (يوگع لورا، يگوم): الشخص نفسه يتحرك وياها
var root0 := Transform3D()
var root_k: String = ""


func act_root(k: String) -> void:
	act(k)
	if act_on == k:
		root_k = k
		root0 = Transform3D(Basis(Vector3.UP, yaw), global_position)


func root_step() -> void:
	if root_k == "" or act_on != root_k or not moves[root_k].has("m"):
		return
	var m: Array = moves[root_k]["m"]
	var f: float = clampf(ap.current_animation_position / ap.current_animation_length, 0.0, 1.0) * (m.size() - 1)
	var i: int = mini(int(f), m.size() - 2)
	var p := Vector2(m[i][0], m[i][1]).lerp(Vector2(m[i + 1][0], m[i + 1][1]), f - i)
	var w: Vector3 = root0 * Vector3(p.x, 0, p.y)
	global_position = Vector3(w.x, global_position.y, w.z)


func act_step(moving: bool) -> void:
	if act_on == "" or fight_on():
		return
	if wait_hand and act_on == "shake1":
		if ap.current_animation_position > HAND_AT:
			ap.seek(HAND_AT, false)
		wait_t += get_process_delta_time()
		if moving or wait_t > 40.0:
			act_stop()
		return
	var up: String = {"sit_f": "up_f", "sit_m": "up_sm"}.get(act_on, "")
	if moving and not act_on.begins_with("die"):
		if up != "":
			act_on = up
			lock = up
			clip = ""
			_play(up, 0.15)
		elif not act_on.begins_with("up_"):
			act_stop()
	# مات: يبقى على الگاع لحد ما يصحى
	if act_on.begins_with("die"):
		if ap.current_animation_position > ap.current_animation_length - 0.05:
			ap.seek(ap.current_animation_length - 0.05, false)
		return
	if act_on != "" and up == "" and not bool(moves[act_on]["loop"]) and ap.current_animation_position > ap.current_animation_length - 0.08:
		act_stop()


# يمد إيده ويوگف
func offer() -> void:
	act("shake1")
	wait_hand = act_on == "shake1"
	wait_t = 0.0


func act_stop() -> void:
	act_on = ""
	wait_hand = false
	lock = ""
	clip = ""
	_play("idle_" + g, 0.35)


func ready_up() -> void:
	_extra()
	cap = CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.43
	cap_f = CapsuleShape3D.new()
	cap_f.radius = 0.26
	cap_f.height = 1.0
	# وين القدم اليسار لگدام بكل حركة، حتى التبديل بين المشي والركض ما يكسر الخطوة
	if ph_all.has(g):
		phase0 = ph_all[g]
	for c in ap.get_animation_list():
		if not _loco(c) or phase0.has(c):
			continue
		var l: float = ap.get_animation(c).length
		var best: float = -9.0
		ap.play(c, 0.0)
		for i in 32:
			ap.seek(l * i / 32.0, true)
			var z: float = sk.get_bone_global_pose(LEG_L + 2).origin.z - sk.get_bone_global_pose(LEG_R + 2).origin.z
			if z > best:
				best = z
				phase0[c] = i / 32.0
	ph_all[g] = phase0
	clip = ""
	_play("idle_" + g, 0.0)


static func _loco(c: String) -> bool:
	return c.begins_with("walk") or c.begins_with("jog") or c.begins_with("run")


func _play(c: String, blend: float = 0.22) -> void:
	if clip == c or (lock != "" and c != lock):
		return
	var o: String = clip
	var p: float = -1.0
	if _loco(o) and _loco(c) and ap.current_animation == o:
		p = fposmod(ap.current_animation_position / ap.current_animation_length - float(phase0.get(o, 0.0)), 1.0)
	clip = c
	ap.play(c, blend)
	if p >= 0.0:
		ap.seek(fposmod(p + float(phase0.get(c, 0.0)), 1.0) * ap.get_animation(c).length, false)
	elif _loco(c):
		ap.seek(float(phase0.get(c, 0.0)) * ap.get_animation(c).length, false)


func fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func _ray(a: Vector3, b: Vector3, mask: int = 7) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))


# to: اتجاه العصا بالعالم وطولها من 0 إلى 1، fast: ركض
func move(to: Vector3, fast: bool, dt: float) -> void:
	if mode == "climb":
		_climb_step(dt)
		return
	if mode == "fall":
		_fall_step(dt)
		return
	if mode == "rag":
		_rag_step()
		return
	if mode != "walk":
		return
	# بعد ما يعبر السياج ياخذ كم خطوة لگدام وحده، فالكاميرا تفتح
	if push_t > 0.0:
		push_t -= dt
		if to.length() < 0.1:
			to = fwd() * 0.8
	var m: float = minf(1.0, to.length())
	var want_v: float = _gait_v(m, fast)
	landed = maxf(0.0, landed - dt)
	if landed > 0.0:
		want_v *= 0.45
	jl += dt
	if jp >= 0.0:
		want_v = minf(want_v, vel)
		jp += dt
		if jp >= float(moves["jump_m"]["up"]):
			jp = -1.0
			_launch(float(moves["jump_m"]["vy"]))
	# بعد النزلة: يكمل الحركة وهو واگف، وإذا يحرك العصا يطلع منها أسرع
	if lock == "jump_m" and jp < 0.0:
		if fly:
			if ap.current_animation_position > float(moves["jump_m"]["down"]) - 0.03:
				ap.seek(float(moves["jump_m"]["down"]) - 0.03, false)
		else:
			want_v *= smoothstep(0.05, 0.25, jl)
			if jl > (0.16 if m > 0.08 else ap.current_animation_length - float(moves["jump_m"]["down"]) - 0.05):
				lock = ""
	if lock.begins_with("leap"):
		var dn: float = float(moves[lock]["down"])
		if fly:
			if ap.current_animation_position > dn - 0.02:
				ap.seek(dn - 0.02, false)
		elif m <= 0.08 or jl > float(moves[lock]["len"]) - dn - 0.03:
			lock = ""
			if m > 0.08:
				# يرجع لدورة الركض من نفس الخطوة
				var rc: String = "run_m" if vel > 4.2 else "jog_m"
				_play(rc, 0.12)
				ap.seek(fposmod(float(phase0[rc]) - 0.15 + (0.0 if jside > 0.0 else 0.5), 1.0) * ap.get_animation(rc).length, false)
	var da: float = 0.0
	strafe = gun_aim and gun_n != null
	if strafe:
		# يصوّب: وجهه على الهدف ورجليه ويه الحركة، وإذا رجع يمشي لورا
		want_v = minf(want_v, 3.0)
		var td: float = -0.35 if gun_two else 0.0
		if m > 0.08:
			go = to.normalized()
			td = angle_difference(aim_y, atan2(to.x, to.z))
			if absf(td) > 1.75:
				td = wrapf(td + PI, -PI, PI)
			td = clampf(td, -0.85, 0.85)
		da = angle_difference(yaw, aim_y + td)
	elif m > 0.08:
		da = angle_difference(yaw, atan2(to.x, to.z))
	# لفة قوية وهو راكض: يخفف أول وبعدها يلف
	var sharp: float = smoothstep(1.2, 2.6, absf(da)) * smoothstep(2.0, 5.0, vel)
	if not strafe:
		want_v *= 1.0 - 0.75 * sharp
	# وگفة من الركض: الحركة المسجلة هي الي تقرر السرعة، وإذا حرّك العصا يكمل
	if stop_t >= 0.0:
		stop_t += dt
		if m > 0.08 or stop_t >= stop_l - 0.12 or fly:
			stop_t = -1.0
			lock = ""
		else:
			want_v = 0.0
	elif m <= 0.08 and vel > 2.2 and vel < 4.1 and not fly and jp < 0.0 and not strafe:
		stop_t = 0.0
		while stop_t < stop_l * 0.6 and float(stop_v[int(stop_t / stop_l * (stop_v.size() - 1))]) > vel:
			stop_t += 0.01
		lock = "stop_m"
		_play("stop_m", 0.12)
		ap.seek(stop_t, false)
	# نزلة قوية: يمتصها بركبه وإيده، وبعد ثلث ثانية يگدر يكمل ركض
	if land_t >= 0.0:
		land_t += dt
		want_v = 0.0
		if land_t > 0.62 or (land_t > 0.34 and m > 0.08) or fly:
			land_t = -1.0
			lock = ""
	var was: float = vel
	var up: float = 7.5 if vel < 2.0 else 5.2
	vel = move_toward(vel, want_v, (up if want_v > vel else (9.0 if want_v < 0.1 else 7.5)) * dt)
	if stop_t >= 0.0:
		vel = lerpf(was, float(stop_v[clampi(int(stop_t / stop_l * (stop_v.size() - 1)), 0, stop_v.size() - 1)]), minf(1.0, dt * 14.0))
	acc_f = lerpf(acc_f, (vel - was) / maxf(dt, 0.001), minf(1.0, dt * 9.0))
	var top: float = lerpf(11.0, 4.6, smoothstep(1.0, 6.0, vel))
	var goal: float = clampf(da * 8.0, -top, top)
	yaw_v = lerpf(yaw_v, goal, minf(1.0, dt * 14.0))
	yaw = wrapf(yaw + yaw_v * dt, -PI, PI)
	rotation.y = yaw
	var p: Vector3 = global_position + (go if strafe else fwd()) * vel * dt
	p = _slide(p)
	# الگاع
	var h: Dictionary = _ray(p + Vector3(0, 0.75, 0), p - Vector3(0, 1.2, 0), GM)
	if not fly and not h.is_empty() and h["collider"].has_meta("car"):
		# واگف على سيارة تمشي: يمشي وياها
		var cv: Vector3 = h["collider"].get_meta("car").linear_velocity
		if cv.length() > 0.2:
			p += cv * dt
			if cv.length() > 7.0:
				global_position = p
				knock(cv)
				return
	if held != null and (not is_instance_valid(held) or held.global_position.distance_to(global_position) > 2.2):
		if is_instance_valid(held):
			held.freeze = false
		held = null
	var gy: float = h["position"].y if not h.is_empty() and h["normal"].y > 0.5 else -INF
	if gy < p.y - 0.30:
		for q in [Vector3(0.17, 0, 0), Vector3(-0.17, 0, 0), Vector3(0, 0, 0.17), Vector3(0, 0, -0.17)]:
			var hq: Dictionary = _ray(p + q + Vector3(0, 0.75, 0), p + q - Vector3(0, 1.2, 0), GM)
			if not hq.is_empty() and hq["normal"].y > 0.5:
				gy = maxf(gy, hq["position"].y)
	if gy == -INF:
		var h2: Dictionary = _ray(p + Vector3(0, 0.75, 0), p - Vector3(0, 30, 0), GM)
		gy = h2["position"].y if not h2.is_empty() else p.y - 40.0
	if fly:
		vy -= 12.5 * dt
		p.y += vy * dt
		air = 1.0 if vy < -4.5 else 0.0
		if p.y <= gy:
			p.y = gy
			fly = false
			air = 0.0
			var hard_v: float = -vy
			jl = 0.0
			if jk == 1:
				ap.seek(float(moves["jump_m"]["down"]), false)
			if jk == 2 and lock.begins_with("leap"):
				ap.seek(float(moves[lock]["down"]), false)
			if hard_v > 4.6:
				land_t = 0.0
				stop_t = -1.0
				lock = "land_m"
				_play("land_m", 0.07)
				ap.seek(0.0, false)
				vel *= 0.3
			else:
				dip_v -= 0.0 if jk > 0 else clampf(hard_v * 0.42, 0.5, 2.6)
			# الي يطفر وهو يركض يكمل بنفس سرعته
			if jk != 2 or hard_v > 4.6:
				landed = 0.30 if hard_v > 4.0 else 0.12
				vel *= 0.55 if hard_v > 4.0 else 0.85
			vy = 0.0
			landing.emit(hard_v)
	elif gy < p.y - 0.42:
		fly = true
		jk = 0
		jp = -1.0
		vy = 0.0
	else:
		p.y = lerpf(p.y, gy, 1.0 - exp(-dt * (16.0 if gy > p.y else 13.0)))
	ground = gy
	global_position = p
	state("walk" if stop_t < 0.0 and land_t < 0.0 and lock != "jump_m" and not lock.begins_with("leap") else "stop")
	if gait == 2 and vel > 5.0 and not fly:
		_trip()


signal landing(v: float)
signal leap


# العصا شوية مشي، أكثر هرولة، للآخر ركض. حدود الرجعة أوطى حتى ما يرجف بين درجتين
func _gait_v(m: float, fast: bool) -> float:
	if m <= 0.08:
		gait = 0
		return 0.0
	if gait < 2 and m > 0.70:
		gait = 2
	elif gait == 2 and m < 0.62:
		gait = 1
	if gait == 0 and m > 0.40:
		gait = 1
	elif gait == 1 and m < 0.33:
		gait = 0
	if fast:
		gait = 2
		return 6.4
	if gait == 2:
		return lerpf(4.7, 6.4, clampf((m - 0.62) / 0.33, 0.0, 1.0))
	if gait == 1:
		return lerpf(2.6, 4.3, clampf((m - 0.33) / 0.37, 0.0, 1.0))
	return lerpf(1.1, 2.0, clampf((m - 0.10) / 0.30, 0.0, 1.0))


# من الوگفة: يوطّي، يدفع بأصابع رجله، يطير. وهو يركض: يطفر من خطوته
func jump() -> void:
	if mode != "walk" or fly or jp >= 0.0 or land_t >= 0.0:
		return
	stop_t = -1.0
	lock = ""
	push_t = 0.0
	if vel < 2.2:
		jk = 1
		jp = 0.0
		lock = "jump_m"
		_play("jump_m", 0.10)
		ap.seek(0.0, false)
		return
	jk = 2
	jside = 1.0 if sk.get_bone_global_pose(LEG_L + 2).origin.z > sk.get_bone_global_pose(LEG_R + 2).origin.z else -1.0
	lock = "leap_m" if jside > 0.0 else "leapr_m"
	_play(lock, 0.09)
	ap.seek(0.0, false)
	_launch(float(moves[lock]["vy"]))


# يعثر بشي واطي وهو يركض بسرعة: لازم الشي جوّه الركبة، والگاع وراه فاضية تكفي وگعته
func _trip() -> void:
	var p: Vector3 = global_position
	var f: Vector3 = fwd()
	var h: Dictionary = _ray(p + Vector3(0, 0.24, 0), p + Vector3(0, 0.24, 0) + f * 0.62, 5)
	if h.is_empty() or h["normal"].dot(f) > -0.45:
		return
	var s: Vector3 = Vector3(f.z, 0, -f.x) * 0.22
	for y in [0.58, 1.2]:
		for q in [s, -s]:
			if not _ray(p + Vector3(0, y, 0) + q, p + Vector3(0, y, 0) + q + f * 3.6, 7).is_empty():
				return
	for d in [1.6, 2.6]:
		var g: Dictionary = _ray(p + f * d + Vector3(0, 0.5, 0), p + f * d - Vector3(0, 0.6, 0), 1)
		if g.is_empty() or absf(g["position"].y - p.y) > 0.20:
			return
	_start_fall("trip_m", yaw, 0.10)
	landing.emit(3.0)


func _start_fall(k: String, y: float, blend: float) -> void:
	mode = "fall"
	fly = false
	jp = -1.0
	jk = 0
	stop_t = -1.0
	land_t = -1.0
	fk = 0.0
	fy = y
	fd = Vector3.ZERO
	vel = 0.0
	yaw_v = 0.0
	dip = 0.0
	dip_v = 0.0
	lock = k
	_play(k, blend)
	ap.seek(0.0, false)


# مكان الجسم من الحركة نفسها، وكل خطوة تمر على فحص الحيطان
func _fall_step(dt: float) -> void:
	var was: Dictionary = cl
	var wk: float = ck
	cl = moves[lock]
	fk = minf(1.0, fk + dt / float(cl["len"]))
	ck = fk
	var at := Vector3(_arr("hx"), 0, _arr("hz"))
	if lock == "trip_m":
		# اندفاعه يعبره للجهة الثانية من الشي الي عثر بيه
		at.z += 0.5 * smoothstep(0.0, 0.26, fk)
	var yw: float = _arr("yw")
	cl = was
	ck = wk
	yaw = wrapf(fy + yw, -PI, PI)
	rotation.y = yaw
	var p: Vector3 = _slide(global_position + Basis(Vector3.UP, fy) * (at - fd), true)
	fd = at
	var h: Dictionary = _ray(p + Vector3(0, 0.6, 0), p - Vector3(0, 1.2, 0), GM)
	if not h.is_empty():
		p.y = lerpf(p.y, h["position"].y, 1.0 - exp(-dt * 12.0))
	ground = p.y
	global_position = p
	sw = maxf(0.0, sw - dt / 0.45)
	state("stop")
	if fk >= 1.0:
		mode = "walk"
		lock = ""
		snap = []
		gait = 0
		last = Vector3.INF


# سيارة ضربته: ينرمي بالفيزياء ويه سرعتها، وبعدها يگوم
func knock(v: Vector3) -> void:
	if mode != "walk" and mode != "fall":
		return
	mode = "rag"
	fly = false
	jp = -1.0
	jk = 0
	stop_t = -1.0
	land_t = -1.0
	vel = 0.0
	yaw_v = 0.0
	dip = 0.0
	dip_v = 0.0
	fw = 0.0
	lock = ""
	snap = []
	sw = 0.0
	Ragdoll.ground = _rag_ground
	wall = _rag_wall
	push = (v * Vector3(1, 0, 1)).limit_length(7.0)
	state("down")


func _rag_ground(q: Vector2, y: float) -> float:
	var h: Dictionary = _ray(Vector3(q.x, y, q.y), Vector3(q.x, y - 7.0, q.y), 1)
	return h["position"].y if not h.is_empty() else ground


func _rag_wall(x: float, z: float, rad: float, _l: int) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = rad
	q.shape = b
	q.collision_mask = 3
	q.transform = Transform3D(Basis(), Vector3(x, ground + 0.45, z))
	var l: Array = get_world_3d().direct_space_state.collide_shape(q, 4)
	var o := Vector3.ZERO
	for i in range(0, l.size(), 2):
		var d: Vector3 = l[i + 1] - l[i]
		d.y = 0.0
		if d.length() > o.length():
			o = d
	return Vector3(o.x, o.z, 0)


func _rag_step() -> void:
	state("down")
	if rag == null:
		return
	# الكاميرا والظل يمشون ويه حوضه
	var c: Vector3 = rag.base + rag.p[0]
	global_position = Vector3(c.x, global_position.y, c.z)


func _fall(dt: float) -> void:
	super._fall(dt)
	if mode == "rag" and rag != null and ((rag.still > 0.45 and rag.tm > 0.9) or rag.tm > 3.0):
		_get_up()


# من وضعية الوگعة مثل ما هي إلى بداية حركة الگومة: ياخذ مكان حوضه واتجاه راسه
func _get_up() -> void:
	var gt: Transform3D = global_transform * sk.transform
	var hip: Transform3D = gt * sk.get_bone_global_pose(PELVIS)
	var hd: Vector3 = gt * sk.get_bone_global_pose(CHEST).origin - hip.origin
	var l: Array = []
	for i in sk.get_bone_count():
		l.append(sk.get_bone_pose_rotation(i))
	drop_rag()
	var gy: float = _rag_ground(Vector2(hip.origin.x, hip.origin.z), global_position.y + 0.8)
	global_position = Vector3(hip.origin.x, gy, hip.origin.z)
	ground = gy
	_start_fall("up_m", atan2(hd.x, hd.z) - float(moves["up_m"]["dir"]), 0.0)
	yaw = wrapf(fy, -PI, PI)
	rotation = Vector3(0, yaw, 0)
	state("stop")
	var iv: Transform3D = (global_transform * Transform3D(Basis(), base_at)).affine_inverse()
	l[PELVIS] = (iv.basis * hip.basis.orthonormalized()).get_rotation_quaternion()
	snap = [l, iv * hip.origin]
	sw = 1.0
	_mix_snap()


func _mix_snap() -> void:
	if snap.is_empty() or sw <= 0.0:
		return
	var k: float = smoothstep(0.0, 1.0, sw)
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(snap[0][i], k))
	var a: Vector3 = sk.get_bone_pose_position(PELVIS).lerp(snap[1], k)
	a.y += 0.07 * sin(PI * k)
	sk.set_bone_pose_position(PELVIS, a)


# زر الرجوع: يطلع من أي وگعة أو حركة
func reset() -> void:
	if rag != null:
		drop_rag()
	mode = "walk"
	box_on = false
	lock = ""
	snap = []
	fly = false
	jp = -1.0
	jk = 0
	stop_t = -1.0
	land_t = -1.0
	vel = 0.0
	last = Vector3.INF
	# وضعية السقوط والهبطة ما تبقى معلگة بالسباحة أو البلم
	vy = 0.0
	fw = 0.0
	air = 0.0
	air_k = 0.0
	dip = 0.0
	dip_v = 0.0
	pel = 0.0
	fo = [0.0, 0.0]
	reach_w = 0.0
	rung = []
	rung_w = 0.0
	state("walk")


func _launch(v: float) -> void:
	jv = v
	vy = v
	fly = true
	leap.emit()


# ما يدخل بأي شي: نطلعه من كل تلامس، ويمشي ويه الحايط بدل ما يلزگ
func _slide(p: Vector3, down: bool = false) -> Vector3:
	var sp: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap_f if down else cap
	var cy: float = 0.60 + cap_f.height / 2.0 if down else STEP + cap.height / 2.0
	q.collision_mask = 7
	q.margin = 0.02
	for k in 4:
		q.transform = Transform3D(Basis(), p + Vector3(0, cy, 0))
		var l: Array = sp.collide_shape(q, 6)
		if l.is_empty():
			break
		var o := Vector3.ZERO
		for i in range(0, l.size(), 2):
			var d: Vector3 = l[i + 1] - l[i]
			d.y = 0.0
			if d.length() > o.length():
				o = d
		if o.length() < 0.001:
			break
		p += o
		var n: Vector3 = o.normalized()
		var into: float = -fwd().dot(n)
		if into > 0.0:
			vel = minf(vel, maxf(0.6, vel * (1.0 - into * 0.35)))
	for r in sp.intersect_shape(q, 4):
		if r["collider"] is RigidBody3D and r["collider"].collision_layer == 4:
			r["collider"].apply_impulse(fwd() * vel * 1.2, Vector3(0, 0.6, 0))
	return p


# يرجع صح إذا لگه حافة يتسلقها گدامه
func try_climb() -> bool:
	if mode != "walk" or fly or jp >= 0.0:
		return false
	var f: Vector3 = fwd()
	var o: Vector3 = global_position
	var hit: Dictionary = {}
	for y in [0.32, 0.48, 0.70, 0.95, 1.5]:
		var h: Dictionary = _ray(o + Vector3(0, y, 0), o + Vector3(0, y, 0) + f * (1.15 + vel * 0.12), GM)
		if not h.is_empty() and absf(h["normal"].y) < (0.93 if h["collider"].has_meta("car") else 0.6) and (hit.is_empty() or h["position"].distance_to(o) < hit["position"].distance_to(o)):
			hit = h
	if hit.is_empty():
		return false
	var n: Vector3 = (hit["normal"] * Vector3(1, 0, 1)).normalized()
	if n.dot(f) > -0.45:
		return false
	var w: Vector3 = hit["position"] * Vector3(1, 0, 1)
	var who: Object = hit["collider"]
	if who.has_meta("car") and who.get_meta("car").linear_velocity.length() > 1.0:
		return false
	if who is RigidBody3D and who.collision_layer == 4 and who.mass < 9.0:
		return false
	# الحافة: أول سطح ينوگف عليه ورا الوجه. بالسيارة السگف أبعد من الباب
	var top: Dictionary = {}
	egap = 0.0
	for d in ([0.05, 0.14, 0.24, 0.36, 0.48, 0.62, 0.78, 0.92, 1.06, 1.2] if who.has_meta("car") else [0.05, 0.14, 0.24, 0.36, 0.48, 0.62, 0.78]):
		var a: Vector3 = w - n * d
		var t: Dictionary = _ray(Vector3(a.x, o.y + 3.25, a.z), Vector3(a.x, o.y + 0.3, a.z), GM)
		if not t.is_empty() and t["normal"].y > (0.90 if who.has_meta("car") else 0.72) and (top.is_empty() or (d < 0.2 and t["position"].y > top["position"].y)):
			top = t
			egap = maxf(0.0, d - 0.14)
		if d > 0.1 and not top.is_empty():
			# حافة ضيقة وراها جامة أو حايط: يكمل يدور على أبعد منها
			var cy2: float = top["position"].y + 0.3
			var e: Vector3 = w - n * egap
			if _ray(Vector3(e.x, cy2, e.z) + n * 0.1, Vector3(e.x, cy2, e.z) - n * 0.5, GM).is_empty():
				break
			top = {}
	if top.is_empty():
		return false
	w -= n * egap
	var ey: float = top["position"].y
	ch = ey - o.y
	if ch < STEP - 0.02 or ch > 3.05:
		return false
	# مجال للجسم فوگ الحافة
	if not _ray(Vector3(w.x, ey + 0.3, w.z) + n * 0.1, Vector3(w.x, ey + 0.3, w.z) - n * 0.5, GM).is_empty():
		return false
	var b: Vector3 = w - n * 0.42
	var t2: Dictionary = _ray(Vector3(b.x, ey + 0.6, b.z), Vector3(b.x, ey - 0.35, b.z), GM)
	cthin = t2.is_empty() or absf(t2["position"].y - ey) > 0.2
	cn = n
	ce = Vector3(w.x, ey, w.z)
	from = o
	ck = 0.0
	mode = "climb"
	stop_t = -1.0
	land_t = -1.0
	lock = ""
	vel = 0.0
	jk = 0
	if who is RigidBody3D and who.collision_layer == 4:
		held = who
		held.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		held.freeze = true
	clip_on = ch > 1.3 and g == "m"
	box_on = ch <= 1.2 and g == "m"
	if box_on:
		lock = "box_m"
		_play("box_m", 0.10)
		ap.seek(0.0, false)
		return true
	if clip_on:
		ct = cl["len"]
		lock = "climb_m"
		_play("climb_m", 0.10)
		ap.seek(0.0, false)
	else:
		_make_keys()
	return true


# الجدول: الوقت، ارتفاع الجسم عن الحافة، بعده عن الوجه، ميلان، نزول الحوض،
# يد يمين، يد يسار، رجل يمين (ارتفاع، بعد، وزن)، رجل يسار (نفسها)
func _make_keys() -> void:
	var h: float = ch
	if h <= 1.3:
		ct = 0.95 if h > 0.8 else 0.75
		keys = [
			[0.00, -h, -0.50, 0.05, 0.0, 0.0, 0.0, -h + 0.09, -0.5, 0.0, -h + 0.09, -0.5, 0.0],
			[0.22, -h, -0.42, 0.45, 0.10, 0.9, 0.9, -h + 0.09, -0.45, 0.6, -h + 0.09, -0.50, 0.8],
			[0.45, -h * 0.55, -0.24, 0.75, 0.16, 1.0, 1.0, 0.12, 0.02, 0.9, -h * 0.55 + 0.05, -0.42, 0.7],
			[0.68, -0.05, 0.06, 0.70, 0.40, 0.5, 0.7, 0.09, 0.12, 1.0, 0.12, 0.05, 0.9],
			[0.84, 0.0, 0.18, 0.30, 0.22, 0.0, 0.0, 0.09, 0.16, 0.9, 0.09, 0.30, 0.9],
			[1.00, 0.0, 0.34, 0.03, 0.0, 0.0, 0.0, 0.09, 0.3, 0.0, 0.09, 0.42, 0.0]]
		return
	ct = 1.30 + 0.24 * h
	var y1: float = maxf(-h, -1.96)
	var r1: float = minf(-h + 0.70, -0.9)
	keys = [
		[0.00, -h, -0.52, 0.04, 0.0, 0.0, 0.0, -h + 0.09, -0.5, 0.0, -h + 0.09, -0.5, 0.0],
		[0.11, -h + 0.02, -0.46, 0.10, 0.09, 0.35, 0.0, r1 - 0.10, -0.11, 0.9, -h + 0.09, -0.50, 0.9],
		[0.25, lerpf(-h, y1, 0.75), -0.36, -0.02, 0.0, 1.0, 0.45, r1, -0.10, 1.0, -h + 0.32, -0.42, 0.5],
		[0.37, y1, -0.33, 0.0, 0.0, 1.0, 1.0, y1 + 0.52, -0.10, 0.9, y1 + 0.14, -0.13, 0.9],
		[0.47, y1 + 0.04, -0.34, 0.05, 0.0, 1.0, 1.0, y1 + 0.62, -0.10, 1.0, y1 + 0.20, -0.12, 1.0],
		[0.62, -1.12, -0.30, 0.18, 0.0, 1.0, 1.0, -0.72, -0.11, 1.0, -1.00, -0.12, 1.0],
		[0.74, -0.58, -0.16, 0.95, 0.0, 1.0, 1.0, 0.02, -0.02, 0.9, -0.62, -0.20, 0.8],
		[0.84, -0.12, 0.03, 0.95, 0.34, 0.7, 1.0, 0.09, 0.10, 1.0, -0.02, -0.04, 0.9],
		[0.92, 0.0, 0.14, 0.50, 0.34, 0.0, 0.2, 0.09, 0.12, 1.0, 0.09, 0.26, 1.0],
		[1.00, 0.0, 0.30, 0.04, 0.0, 0.0, 0.0, 0.09, 0.26, 0.0, 0.09, 0.40, 0.0]]
	if cthin:
		# حافة رفيعة: يعبر القدم الثانية ويهبط للجهة الثانية وهو موطي
		keys[8] = [0.92, -0.16, 0.24, 0.45, 0.26, 0.6, 0.8, 0.09, 0.02, 0.9, -0.12, 0.30, 0.6]
		keys[9] = [1.00, -0.45, 0.48, 0.15, 0.08, 0.0, 0.2, -0.25, 0.34, 0.0, -0.38, 0.50, 0.0]


func _key(c: int) -> float:
	var i: int = 0
	while i < keys.size() - 2 and ck > float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var p: Array = keys[maxi(0, i - 1)]
	var n: Array = keys[mini(keys.size() - 1, i + 2)]
	var l: float = float(b[0]) - float(a[0])
	var k: float = clampf((ck - float(a[0])) / l, 0.0, 1.0)
	# منحنى يمر على كل المراحل بدون وگفات
	var ta: float = 0.0 if i == 0 else (float(b[c]) - float(p[c])) / (float(b[0]) - float(p[0])) * l
	var tb: float = 0.0 if i == keys.size() - 2 else (float(n[c]) - float(a[c])) / (float(n[0]) - float(a[0])) * l
	var k2: float = k * k
	var k3: float = k2 * k
	return (2.0 * k3 - 3.0 * k2 + 1.0) * float(a[c]) + (k3 - 2.0 * k2 + k) * ta * 0.75 + (3.0 * k2 - 2.0 * k3) * float(b[c]) + (k3 - k2) * tb * 0.75


func _arr(k: String) -> float:
	var a: Array = cl[k]
	var x: float = clampf(ck, 0.0, 1.0) * (a.size() - 1)
	var i: int = mini(int(x), a.size() - 2)
	return lerpf(float(a[i]), float(a[i + 1]), x - i)


# التسلق المسجل: ارتفاع الحوض محسوب من الحافة، والحايط الأعلى أو الأنصى ينضاف بالقفزة
func _clip_step(dt: float) -> void:
	ck += dt / ct
	state("stop")
	var hip: float = cl["hip"]
	var pel: float = _arr("py") - (ch - float(cl["edge"])) * (1.0 - _arr("up"))
	var y: float = lerpf(lerpf(pel - hip, -ch, _arr("w0")), 0.0, _arr("w1"))
	poff = pel - hip - y
	var z: float = _arr("pz") + (0.34 * smoothstep(0.86, 1.0, ck) if cthin else 0.12 * smoothstep(0.86, 1.0, ck))
	z -= egap * (1.0 - _arr("up"))
	var goal: Vector3 = ce - cn * z + Vector3(0, y, 0)
	yaw = lerp_angle(yaw, atan2(-cn.x, -cn.z), minf(1.0, dt * 14.0))
	rotation.y = yaw
	global_position = from.lerp(goal, smoothstep(0.0, 0.12, ck)) if ck < 0.12 else goal
	if ck >= 1.0:
		mode = "walk"
		jk = 0
		lock = ""
		yaw_v = 0.0
		last = Vector3.INF
		# يكمل وگفته من الكرفصة بنابض، مو بقفزة
		dip = poff
		dip_v = 0.6
		poff = 0.0
		fly = cthin
		vy = -0.6
		vel = 2.2 if cthin else 0.4
		push_t = 1.05 if cthin else 0.0


# طلعة على شي واطي: قدمه تنحط فوگه بالضبط شگد ما چان ارتفاعه
func _box_step(dt: float) -> void:
	var was: Dictionary = cl
	cl = moves["box_m"]
	ck = minf(1.0, ck + dt / float(cl["len"]))
	state("stop")
	var d0: float = clampf((from - ce).dot(cn), 0.0, 1.6)
	var z: float = lerpf(-d0, 0.46, _arr("z"))
	box_s = _arr("s")
	box_w = _arr("fw")
	cl = was
	var sd: Vector3 = Vector3.UP.cross(cn)
	yaw = lerp_angle(yaw, atan2(-cn.x, -cn.z), minf(1.0, dt * 12.0))
	rotation.y = yaw
	global_position = Vector3(ce.x, 0, ce.z) + sd * (from - ce).dot(sd) - cn * z + Vector3(0, ce.y - ch * (1.0 - box_s), 0)
	if ck >= 1.0:
		mode = "walk"
		box_on = false
		lock = ""
		yaw_v = 0.0
		last = Vector3.INF
		fly = cthin
		vy = 0.0
		vel = 1.8 if cthin else 0.5
		push_t = 0.7 if cthin else 0.0


var box_s: float = 0.0
var box_w: float = 0.0


func _climb_step(dt: float) -> void:
	if box_on:
		_box_step(dt)
		return
	if clip_on:
		_clip_step(dt)
		return
	ck += dt / ct
	state("idle")
	if ck >= 1.0:
		var p: Vector3 = ce - cn * float(keys[-1][2]) + Vector3(0, float(keys[-1][1]), 0)
		global_position = p
		mode = "walk"
		yaw_v = 0.0
		if cthin:
			fly = true
			vy = -1.2
			vel = 1.4
		else:
			vel = 0.8
		ck = 1.0
		return
	var ty: float = atan2(-cn.x, -cn.z)
	yaw = lerp_angle(yaw, ty, minf(1.0, dt * 12.0))
	rotation.y = yaw
	var goal: Vector3 = ce - cn * _key(2) + Vector3(0, _key(1), 0)
	# أول شوي يقرب من مكانه الحالي للحايط
	global_position = from.lerp(goal, smoothstep(0.0, 0.10, ck)) if ck < 0.10 else goal


# كل التعديلات فوگ الحركة المسجلة: الميلان، القدم على الگاع، الهبطة، والتسلق
func _climb_pose() -> void:
	if gun_n != null:
		gun_n.visible = mode == "walk" and ride_on == "" and (want == "walk" or want == "stop") and act_on == "" and not lock.begins_with("swim") and not lock.begins_with("tread") and reach_w <= 0.0
	if lite and mode == "walk":
		# الناس واللاعبين الثانين: الضربة والبوكس والرمي تشتغل وتخلص عدهم هم
		var d2: float = minf(acc if acc > 0.0 else 0.016, 0.12)
		_punch_pose(d2)
		_toss_pose(d2)
		_ouch_pose(d2)
		_gun_pose(d2)
		_tied_pose()
		return
	var dt: float = minf(acc if acc > 0.0 else 0.016, 0.05)
	if ride_on != "":
		sk.rotation = Vector3.ZERO
		if hold_w > 0.0:
			var pl: Vector3 = global_transform.affine_inverse() * hold_at - sk.position
			sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS).lerp(pl, hold_w))
			_twist(SPINE, Quaternion(Vector3.RIGHT, bow), 1.0)
			_twist(HEAD, Quaternion(Vector3.RIGHT, -bow * 0.5), 1.0)
		if hand_w > 0.01:
			var hp: Vector3 = global_transform.affine_inverse() * hand_at
			var ha: int = ARM_R if ride_on == "enterr_m" else ARM_L
			_ik(ha, hp, hp + Vector3(-0.5 if ha == ARM_R else 0.5, -0.8, -0.3), hand_w, false)
			_grip(ha, 0.7 * hand_w, 0.8 * hand_w, 0.3 * hand_w)
		for w in walls:
			_keep_in(w)
		return
	if mode == "fall" or mode == "rag":
		sk.rotation = Vector3.ZERO
		roll = 0.0
		pitch = 0.0
		_mix_snap()
		return
	if mode == "climb" and clip_on:
		sk.rotation = Vector3.ZERO
		sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) + Vector3(0, poff, 0))
		var hw2: float = smoothstep(0.30, 0.36, ck) * (1.0 - smoothstep(0.60, 0.68, ck))
		_grip(ARM_L, 0.9 * hw2, 0.9 * hw2, 0.3 * hw2)
		_grip(ARM_R, 0.9 * hw2, 0.9 * hw2, 0.3 * hw2)
		if egap > 0.05 and hw2 > 0.01:
			# الحافة أبعد من الوجه: الإيد تمتد لها
			var ig: Transform3D = global_transform.affine_inverse()
			for q in [[ARM_L, 1.0], [ARM_R, -1.0]]:
				var hp2: Vector3 = ig * (ce + Vector3(0, 0.03, 0)) + Vector3(0.21 * float(q[1]), 0, 0)
				_ik(q[0], hp2, hp2 + Vector3(0.5 * float(q[1]), -0.7, -0.4), hw2, false)
		return
	if mode == "climb" and box_on:
		sk.rotation = Vector3.ZERO
		var fr: Vector3 = sk.get_bone_global_pose(LEG_R + 2).origin + sk.position + Vector3(0, (ch - float(moves["box_m"]["h0"])) * (1.0 - box_s) * box_w, 0)
		if box_w > 0.01 and box_s < 0.99:
			_ik(LEG_R, fr, fr + Vector3(-0.08, 0.5, 1.4), 1.0, true)
		return
	if mode == "climb":
		_climb_ik()
		sk.rotation = Vector3.ZERO
		return
	if want != "walk" and want != "stop":
		fw = 0.0
		sk.rotation = Vector3.ZERO
		return
	# ميلان الجسم ويه اللفة والانطلاق والوگفة
	roll = lerpf(roll, clampf(-yaw_v * vel * 0.016, -0.20, 0.20), minf(1.0, dt * 8.0))
	pitch = lerpf(pitch, clampf(acc_f * 0.020, -0.12, 0.13), minf(1.0, dt * 7.0))
	sk.rotation = Vector3(pitch, 0, roll)
	_twist(SPINE, Quaternion(Vector3.UP, clampf(yaw_v * 0.05, -0.22, 0.22)), 1.0)
	_twist(HEAD, Quaternion(Vector3.UP, clampf(yaw_v * 0.10, -0.45, 0.45)) * Quaternion(Vector3.RIGHT, -pitch * 0.6), 1.0)
	# نابض الهبطة
	dip_v += (-dip * 150.0 - dip_v * 19.0) * dt
	dip = clampf(dip + dip_v * dt, -0.52, 0.05)
	fw = move_toward(fw, 1.0 if fly else 0.0, dt * (8.0 if fly else 6.0))
	if fly:
		fo = [0.0, 0.0]
		pel = lerpf(pel, 0.0, minf(1.0, dt * 8.0))
		sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) + Vector3(0, dip + pel, 0))
		if jk == 0:
			_fly_pose(fw)
		_gun_pose(dt)
		return
	if rung.size() == 4 and rung_w > 0.0:
		var iv: Transform3D = global_transform.affine_inverse()
		_twist(SPINE, Quaternion(Vector3.RIGHT, 0.10 * rung_w), 1.0)
		_twist(HEAD, Quaternion(Vector3.RIGHT, -0.28 * rung_w), 1.0)
		for i in 2:
			var sx: float = -1.0 if i == 0 else 1.0
			var h: Vector3 = iv * (rung[i] as Vector3)
			_ik(ARM_R if i == 0 else ARM_L, h, h + Vector3(0.7 * sx, -0.7, -0.4), rung_w, false)
			_grip(ARM_R if i == 0 else ARM_L, 0.9 * rung_w, 1.0 * rung_w, 0.5 * rung_w)
			var f: Vector3 = iv * (rung[i + 2] as Vector3)
			_ik(LEG_R if i == 0 else LEG_L, f, f + Vector3(0.45 * sx, 0.6, 1.2), rung_w, true)
		return
	if reach_w > 0.0:
		var rp: Vector3 = global_transform.affine_inverse() * reach_at
		_ik(ARM_R, rp, rp + Vector3(-0.8, -0.3, -0.5), reach_w, false)
		_grip(ARM_R, 0.8 * reach_w, 0.9 * reach_w, 0.4 * reach_w)
		return
	_ground_pose(dt)
	_punch_pose(dt)
	_toss_pose(dt)
	_ouch_pose(dt)
	_gun_pose(dt)
	if fw > 0.0 and jk == 0:
		_fly_pose(fw)


# أبعد نقطة من الإيد عن حد الباب: الرسغ وأطراف الأصابع (موجب = طالعة)
func _out(w: Array, arm: int) -> float:
	var t: Transform3D = global_transform * Transform3D(Basis(), sk.position) * sk.get_bone_global_pose(arm + 2)
	var dv: Transform3D = Transform3D(w[0]).affine_inverse()
	var m: float = -9.0
	for r in [0.0, 0.10, 0.20]:
		var q: Vector3 = dv * (t * Vector3(r if arm == ARM_L else -r, 0, 0))
		m = maxf(m, (float(w[1]) - q.x) * float(w[2]))
	return m


# الإيد ما تطلع من الباب: إذا عبرت سمكه ترجع لجوّه
func _keep_in(w: Array) -> void:
	if float(w[3]) < 0.01:
		return
	for arm in [ARM_L, ARM_R]:
		# مرتين: زاوية الإيد تتغير شوية بعد أول سحبة
		for i in 2:
			var deep: float = _out(w, arm)
			if deep <= 0.0:
				break
			var g0: Vector3 = global_transform * (sk.position + sk.get_bone_global_pose(arm + 2).origin)
			var q: Vector3 = Transform3D(w[0]).affine_inverse() * g0
			q.x += (deep + 0.01) * float(w[2])
			var tl: Vector3 = global_transform.affine_inverse() * (Transform3D(w[0]) * q)
			_ik(arm, tl, tl + Vector3(-0.35 if arm == ARM_R else 0.35, -0.6, -0.5), float(w[3]), false)


# كم طالعة إيده برّه الباب (للفحص)
func poke(w: Array) -> float:
	return maxf(_out(w, ARM_L), _out(w, ARM_R))


func head_y() -> float:
	return (global_transform * (sk.position + sk.get_bone_global_pose(HEAD).origin)).y


func ride_in() -> float:
	var d: Dictionary = rides[ride_on]
	if ride_on == "exit_m":
		return 1.0 - smoothstep(float(d["open"][0]), float(d["open"][1]), ride_k)
	return smoothstep(float(d["sit"][0]) + 0.06, float(d["sit"][1]), ride_k)


func _ground_pose(dt: float) -> void:
	var ft: Array = []
	var rot: Array = []
	var low: float = 0.0
	for i in 2:
		var leg: int = LEG_L if i == 0 else LEG_R
		var t: Transform3D = sk.transform * sk.get_bone_global_pose(leg + 2)
		ft.append(t.origin)
		rot.append(sk.get_bone_global_pose(leg + 2).basis.orthonormalized())
		var w: Vector3 = global_transform * t.origin
		var h: Dictionary = _ray(Vector3(w.x, global_position.y + 0.5, w.z), Vector3(w.x, global_position.y - 0.4, w.z), GM)
		var hy: float = h["position"].y if not h.is_empty() else global_position.y
		var st: float = _tread(w)
		if st > -900.0 and absf(st - hy) < 0.45:
			hy = st
		var o: float = clampf(hy - global_position.y, -0.32, 0.32)
		fo[i] = lerpf(fo[i], o, minf(1.0, dt * 16.0))
		low = minf(low, fo[i])
	pel = lerpf(pel, low, minf(1.0, dt * 12.0))
	_bench(dt)
	var down: float = pel + dip
	if bench > 0.0:
		# الحوض بالضبط فوگ المقعد
		var hy: float = (sk.transform * sk.get_bone_global_pose(PELVIS)).origin.y
		down = lerpf(down, bench_h + 0.095 - hy, bench)
	if absf(fo[0]) + absf(fo[1]) + absf(down) < 0.012:
		return
	sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) + Vector3(0, down, 0))
	if dip < -0.02:
		_twist(SPINE, Quaternion(Vector3.RIGHT, -dip * 1.1), 1.0)
		_twist(HEAD, Quaternion(Vector3.RIGHT, dip * 0.8), 1.0)
	var iv: Transform3D = sk.transform.affine_inverse()
	for i in 2:
		var leg: int = LEG_L if i == 0 else LEG_R
		var to: Vector3 = ft[i] + Vector3(0, fo[i], 0)
		var l: Vector3 = iv * to + sk.position
		_ik(leg, l, l + Vector3(0.05 if i == 0 else -0.05, 0.6, 1.5), 1.0, true)
		# القدم تبقى بنفس زاوية المشية
		var pb: Basis = sk.get_bone_global_pose(leg + 1).basis.orthonormalized()
		sk.set_bone_pose_rotation(leg + 2, (pb.transposed() * rot[i]).get_rotation_quaternion())


func _fly_pose(a: float) -> void:
	var w: float = clampf(absf(vy) / 3.0, 0.35, 1.0) * a
	_ik(LEG_L, Vector3(0.12, 0.20, 0.10), Vector3(0.2, 0.8, 1.6), w * 0.8, true)
	_ik(LEG_R, Vector3(-0.12, 0.13, -0.10), Vector3(-0.2, 0.7, 1.5), w * 0.8, true)
	_ik(ARM_L, Vector3(0.52, 1.18, 0.18), Vector3(0.7, 0.6, -0.8), w * 0.7, false)
	_ik(ARM_R, Vector3(-0.52, 1.18, 0.10), Vector3(-0.7, 0.6, -0.8), w * 0.7, false)
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.16), w)


func _climb_ik() -> void:
	var lean_k: float = _key(3)
	var drop: float = _key(4)
	sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) - Vector3(0, drop, 0))
	_twist(PELVIS, Quaternion(Vector3.RIGHT, lean_k * 0.40), 1.0)
	_twist(SPINE, Quaternion(Vector3.RIGHT, lean_k * 0.30), 1.0)
	_twist(CHEST, Quaternion(Vector3.RIGHT, lean_k * 0.30), 1.0)
	var look_up: float = smoothstep(0.05, 0.25, ck) * (1.0 - smoothstep(0.5, 0.72, ck)) if ch > 1.3 else 0.0
	_twist(HEAD, Quaternion(Vector3.RIGHT, -lean_k * 0.45 - 0.42 * look_up), 1.0)
	var iv: Transform3D = global_transform.affine_inverse()
	var sd: Vector3 = Vector3.UP.cross(-cn)
	# قدمين: النقطة نفسها على الحايط فما تزحلق
	for i in 2:
		var c: int = 7 if i == 0 else 10
		var s: float = -1.0 if i == 0 else 1.0
		var w: float = clampf(_key(c + 2), 0.0, 1.0)
		if w > 0.01:
			var p: Vector3 = iv * (ce - cn * _key(c + 1) + Vector3(0, _key(c), 0) + sd * 0.12 * s)
			_ik(LEG_R if i == 0 else LEG_L, p, p + Vector3(0.35 * s, 0.6, 1.3), w, true)
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var w: float = clampf(_key(5 + i), 0.0, 1.0)
		if w > 0.01:
			var p: Vector3 = iv * (ce - cn * 0.03 + Vector3(0, 0.03, 0) + sd * 0.23 * s)
			# الإيد تصعد من گدام الصدر للحافة، مو من الجنب
			var rest_at := Vector3(0.20 * s, 1.02 - drop, 0.26)
			var via := Vector3(0.21 * s, lerpf(1.45, p.y, 0.5), 0.36)
			var kk: float = smoothstep(0.0, 1.0, w)
			p = rest_at.lerp(via, kk).lerp(via.lerp(p, kk), kk)
			w = minf(1.0, w * 3.5)
			var above: float = smoothstep(-0.95, -0.4, _key(1))
			# وهو متعلگ الكوع لجوّه، ومن يدفع الكوع يصير لبرّه وفوگ
			_ik(ARM_R if i == 0 else ARM_L, p, p + Vector3(0.55 * s, lerpf(-0.7, 0.55, above), lerpf(-0.35, -0.7, above)), w, false)
			_grip(ARM_R if i == 0 else ARM_L, 0.7 * w, 0.8 * w, 0.4 * w)


# درج حقيقي: [عكس مكانه، x من، x إلى، z أول درجة، عمقها، ارتفاع أول درجة، الفرق، عددها]
var treads: Array = []


func _tread(w: Vector3) -> float:
	for q in treads:
		var l: Vector3 = (q[0] as Transform3D) * w
		if l.x < q[1] or l.x > q[2]:
			continue
		var k: float = (l.z + 0.06 - q[3]) / q[4]
		if k < 0.0 or k >= q[7] or l.y < q[5] - 0.8 or l.y > q[5] + q[6] * q[7] + 0.8:
			continue
		return ((q[0] as Transform3D).affine_inverse() * Vector3(l.x, q[5] + q[6] * floorf(k), l.z)).y
	return -999.0


# ضربة تجيه: يرجع ليورا ويهتز ظهره
var ouch_t: float = -1.0
var ouch_d := Vector3.ZERO


func ouch(from_d: Vector3, k: float) -> void:
	ouch_t = 0.0
	ouch_d = (from_d * Vector3(1, 0, 1)).normalized() * k
	hurt_n = 1 - hurt_n
	if act_on != "":
		act_stop()
	if mode == "walk" and not fly and moves.has("hurt1"):
		act("hurt%d" % (hurt_n + 1))


func _ouch_pose(dt: float) -> void:
	if ouch_t < 0.0:
		return
	ouch_t += dt
	var k: float = exp(-ouch_t * 5.0) * smoothstep(0.0, 0.05, ouch_t)
	if ouch_t > 0.9:
		ouch_t = -1.0
		return
	var l: Vector3 = Basis(Vector3.UP, -yaw) * ouch_d
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.55 * k * l.z) * Quaternion(Vector3.BACK, -0.55 * k * l.x), 1.0)
	_twist(HEAD, Quaternion(Vector3.RIGHT, 0.45 * k * l.z), 1.0)


# بوكس: يسرى، يمنى، وبعدها خطاف. كل ضغطة تكمل على الي قبلها
const COMBO := ["box_j", "box_c", "box_h"]
var hit_n: int = 0
var hit_was: float = 0.0
var hurt_n: int = 0
var lunge := Vector3.ZERO
signal punched


func fight_on() -> bool:
	return act_on in COMBO or act_on.begins_with("hurt")


# الضربة خلص شغلها ويگدر يبدي الي بعدها
func box_free() -> bool:
	return not act_on in COMBO or ap.current_animation == act_on and ap.current_animation_position > float(moves[act_on]["hit"]) + 0.24


# step: كم يتقدم حتى إيده توصل
func punch(step: Vector3 = Vector3.ZERO) -> bool:
	if mode != "walk" or fly or not box_free():
		return false
	hit_n = (hit_n + 1) % 3 if act_on in COMBO else 0
	hit_was = 0.0
	lunge = step
	act(COMBO[hit_n])
	return true


# رمي: يسحب إيده ورا راسه ويرمي لگدام
var toss_t: float = -1.0
var grip_on: bool = false
signal tossed


func toss() -> bool:
	if toss_t >= 0.0 or act_on in COMBO or mode != "walk" or fly:
		return false
	toss_t = 0.0
	if act_on != "":
		act_stop()
	return true


func _toss_pose(dt: float) -> void:
	if grip_on:
		_grip(ARM_R, 0.9, 1.0, 0.7)
	if toss_t < 0.0:
		return
	var was: float = toss_t
	toss_t += dt / 0.72
	if was < 0.50 and toss_t >= 0.50:
		tossed.emit()
	if toss_t >= 1.0:
		toss_t = -1.0
		return
	var w: float = smoothstep(0.0, 0.18, toss_t) * (1.0 - smoothstep(0.78, 1.0, toss_t))
	var out: float = smoothstep(0.34, 0.52, toss_t)
	var end: float = smoothstep(0.52, 0.80, toss_t)
	_twist(SPINE, Quaternion(Vector3.UP, 0.50 * w * (1.0 - out) * -1.0 + 0.45 * out * w) * Quaternion(Vector3.RIGHT, -0.16 * w * (1.0 - out) + 0.26 * out * w), 1.0)
	var a: Vector3 = Vector3(-0.34, 1.72, -0.24).lerp(Vector3(-0.20, 1.86, 0.46), out).lerp(Vector3(0.06, 1.05, 0.46), end)
	_ik(ARM_R, a, a + Vector3(-0.7, -0.35, -0.55).lerp(Vector3(-0.6, -0.7, -0.3), end), w, false)
	var b: Vector3 = Vector3(0.24, 1.36, 0.46).lerp(Vector3(0.28, 1.05, 0.05), out)
	_ik(ARM_L, b, b + Vector3(0.6, -0.8, -0.2), w * 0.8, false)


func _punch_pose(dt: float) -> void:
	if act_on == "" or not fight_on() or ap.current_animation != act_on:
		return
	var p: float = ap.current_animation_position
	var l: float = ap.current_animation_length
	if act_on in COMBO:
		var h: float = moves[act_on]["hit"]
		# خطوة لگدام ويه الضربة
		if lunge != Vector3.ZERO and p < h:
			global_position = _slide(global_position + lunge * minf(1.0, dt / h))
		fist_to[0] = 1.0
		fist_to[1] = 1.0
		if hit_was < h and p >= h:
			punched.emit()
		hit_was = p
	if p > l - 0.04:
		act_on = ""
		lock = ""
		clip = ""
		_play("idle_" + g, 0.32)


# گعدة على كرسي أو مسطبة: الحوض فوگ الخشب والرجلين على الگاع
var bench: float = 0.0
var bench_on: bool = false
var bench_h: float = 0.45
var bench_to := Vector3.ZERO
var bench_y: float = 0.0


# ارتفاع الحوض فوگ الخشب، والجسم يتوجه لمكانه أول الحركة
func _bench(dt: float) -> void:
	if bench_on and not act_on in ["sit_m", "up_sm"]:
		bench_on = false
	if bench_on and act_on == "sit_m" and ap.current_animation_position < 0.9:
		var k: float = 1.0 - exp(-dt * 7.0)
		global_position = global_position.lerp(Vector3(bench_to.x, global_position.y, bench_to.z), k)
		yaw = lerp_angle(yaw, bench_y, k)
		rotation.y = yaw
	var w: float = 0.0
	if bench_on:
		var n: float = ap.current_animation_position / maxf(ap.current_animation_length, 0.1)
		w = smoothstep(0.25, 0.85, n) if act_on == "sit_m" else 1.0 - smoothstep(0.1, 0.7, n)
	bench = w


# ============ السلاح ============
# الجسم الي فوگ يتوجه للهدف، السلاح ينثبت على الچتف أو گدام الوجه، والإيدين تمسكه بمكانها بالضبط
var gun_k: String = ""
var gun_n: Node3D = null
var gun_two: bool = false
var gun_aim: bool = false
var aim_y: float = 0.0
var aim_p: float = 0.0
var aim_w: float = 0.0
var aim_r: float = 0.0
var kick: float = 0.0
var rel_t: float = -1.0
var rel_l: float = 2.2
var go := Vector3.FORWARD


# n: السلاح كامل، قطعه: mag و slide/bolt. two: بندقية بإيدين على الچتف
func gun_hold(k: String, n: Node3D, two: bool) -> void:
	if gun_n != null and is_instance_valid(gun_n):
		gun_n.queue_free()
	gun_k = k
	gun_n = n
	gun_two = two
	rel_t = -1.0
	kick = 0.0
	strafe = false
	if n != null:
		add_child(n)
		n.visible = false


func gun_load(l: float) -> void:
	rel_t = 0.0
	rel_l = l


# مكان قطعة المخزن والإيد اليسار وقت التعبئة: [وزن، إزاحة المخزن]
func _load_at(u: float, low: Vector3) -> Array:
	var off: Vector3
	if u < 0.14:
		off = Vector3.ZERO
	elif u < 0.34:
		off = low * smoothstep(0.14, 0.34, u)
	elif u < 0.42:
		off = low
	else:
		off = low * (1.0 - smoothstep(0.42, 0.60, u))
	return [smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.90, 1.0, u)), off]


func _gun_pose(dt: float) -> void:
	if gun_n == null or not gun_n.visible:
		aim_w = 0.0
		return
	aim_w = move_toward(aim_w, 1.0 if gun_aim and rel_t < 0.0 else (0.45 if rel_t >= 0.0 else 0.0), dt * 6.0)
	kick = maxf(0.0, kick - dt * 9.0)
	var e: float = smoothstep(0.0, 1.0, aim_w)
	var rel: float = clampf(angle_difference(yaw, aim_y), -1.75, 1.75) if gun_aim or aim_w > 0.02 else 0.0
	aim_r = lerp_angle(aim_r, rel, 1.0 - exp(-dt * 22.0))
	var p: float = aim_p * e
	var qa: Quaternion = Quaternion(Vector3.UP, aim_r) * Quaternion(Vector3.RIGHT, -aim_p)
	# الصدر والراس
	var cq: Quaternion = (Quaternion(Vector3.UP, -0.24 if gun_two else -0.06) * Quaternion(Vector3.RIGHT, 0.05)).slerp(Quaternion(Vector3.UP, aim_r - (0.62 if gun_two else 0.0)) * Quaternion(Vector3.RIGHT, 0.09 - p * 0.55), e)
	var hq: Quaternion = Quaternion(Vector3.RIGHT, 0.04).slerp(Quaternion(Vector3.UP, aim_r) * Quaternion(Vector3.RIGHT, 0.05 - p * 0.85) * Quaternion(Vector3.BACK, 0.17 if gun_two else 0.0), e)
	var pg: Quaternion = sk.get_bone_global_pose(PELVIS).basis.get_rotation_quaternion()
	var g0: Quaternion = pg
	for i in 3:
		var tg: Quaternion = g0.slerp(cq, [0.40, 0.75, 1.0][i])
		sk.set_bone_pose_rotation(SPINE + i, pg.inverse() * tg)
		pg = tg
	var nk: Quaternion = cq.slerp(hq, 0.5)
	sk.set_bone_pose_rotation(HEAD - 1, pg.inverse() * nk)
	sk.set_bone_pose_rotation(HEAD, nk.inverse() * hq)
	# السلاح
	var sr: Vector3 = sk.get_bone_global_pose(ARM_R).origin
	var sl: Vector3 = sk.get_bone_global_pose(ARM_L).origin
	var mid: Vector3 = (sr + sl) * 0.5
	var lo: Transform3D
	var hi: Transform3D
	if gun_two:
		lo = Transform3D(Basis(Quaternion(Vector3.UP, 0.98) * Quaternion(Vector3.RIGHT, 0.40) * Quaternion(Vector3.BACK, 0.15)), sr + cq * Vector3(0.09, -0.27, 0.20))
		hi = Transform3D(Basis(qa), sr + cq * Vector3(0.065, -0.015, 0.055) + qa * Vector3(0, -0.03, 0.275))
	else:
		lo = Transform3D(Basis(Quaternion(Vector3.UP, 0.22) * Quaternion(Vector3.RIGHT, 0.88)), mid + cq * Vector3(-0.05, -0.33, 0.27))
		hi = Transform3D(Basis(qa), mid + qa * Vector3(-0.03, 0.085, 0.47))
	var ku: float = -1.0
	if rel_t >= 0.0:
		rel_t += dt
		ku = rel_t / rel_l
		if ku >= 1.0:
			rel_t = -1.0
			ku = -1.0
	var gt := Transform3D(Basis(lo.basis.get_rotation_quaternion().slerp(hi.basis.get_rotation_quaternion(), e)), lo.origin.lerp(hi.origin, e))
	if ku >= 0.0:
		var rw: float = smoothstep(0.0, 0.15, ku) * (1.0 - smoothstep(0.88, 1.0, ku))
		gt.basis = gt.basis * Basis(Vector3.BACK, (-0.42 if gun_two else -0.30) * rw)
	if kick > 0.0:
		gt = gt * Transform3D(Basis(Vector3.RIGHT, -0.055 * kick * (1.0 if gun_two else 1.9)), Vector3(0, 0, -0.030 * kick))
	gun_n.transform = sk.transform * gt
	# الإيدين
	var b: Basis = gt.basis
	var f: Vector3 = b * Vector3(0.22, -0.02, 1.0).normalized()
	var n: Vector3 = b * Vector3(1.0, 0.0, -0.22).normalized()
	var w: Vector3 = gt.origin - f * 0.088 - n * 0.030 + b * Vector3(0, 0.012, -0.012)
	_ik(ARM_R, w + sk.position, w + sk.position + Vector3(-0.55, -0.75, -0.25).lerp(Vector3(-0.60, -0.70, -0.10), e), 1.0, false)
	_palm(ARM_R, f, n, 1.0)
	_grip(ARM_R, 0.75, 1.0, 0.7)
	var c: Vector3 = Vector3(0, 0.032, 0.30) if gun_two else Vector3(0.020, -0.030, 0.018)
	var lf: Vector3 = Vector3(-0.50, 0.10, 0.86) if gun_two else Vector3(-0.42, 0.02, 0.90)
	var ln: Vector3 = Vector3(-0.10, 0.99, -0.10) if gun_two else Vector3(-0.92, -0.05, -0.38)
	var lk: float = 0.034 if gun_two else 0.048
	if gun_n.has_node("mag"):
		var mg: Node3D = gun_n.get_node("mag")
		mg.position = Vector3.ZERO
		if ku >= 0.0:
			var la: Array = _load_at(ku, Vector3(0.10, -0.26, -0.10) if gun_two else Vector3(0.08, -0.24, -0.02))
			mg.position = la[1]
			mg.visible = ku < 0.36 or ku > 0.42
			# الإيد على المخزن، وبعدها تسحب الترباس
			var mc: Vector3 = Vector3(0.0, -0.055, 0.17) if gun_two else Vector3(0.0, -0.075, -0.02)
			var bolt: float = smoothstep(0.64, 0.74, ku) * (1.0 - smoothstep(0.86, 0.96, ku))
			var pull: float = smoothstep(0.74, 0.80, ku) * (1.0 - smoothstep(0.82, 0.84, ku))
			var bc: Vector3 = Vector3(-0.030, 0.095, 0.15 - 0.075 * pull) if gun_two else Vector3(0.0, 0.055, 0.0 - 0.035 * pull)
			var mt: Vector3 = (mc + la[1]).lerp(bc, bolt)
			c = c.lerp(mt, la[0])
			lf = lf.lerp(Vector3(-0.55, 0.35, 0.65).lerp(Vector3(-0.85, -0.25, 0.35), bolt), la[0])
			ln = ln.lerp(Vector3(-0.5, 0.80, 0.3).lerp(Vector3(-0.1, -0.95, 0.1), bolt), la[0])
			lk = lerpf(lk, 0.036, la[0])
		else:
			mg.visible = true
	for z in ["slide", "bolt"]:
		if gun_n.has_node(z):
			var back: float = 0.0
			if ku >= 0.0:
				back = smoothstep(0.74, 0.80, ku) * (1.0 - smoothstep(0.82, 0.84, ku))
			elif kick > 0.55:
				back = sin((1.0 - kick) / 0.45 * PI)
			gun_n.get_node(z).position.z = -(0.036 if z == "slide" else 0.075) * back
	var lfw: Vector3 = (b * lf).normalized()
	var lnw: Vector3 = (b * ln).normalized()
	var lw: Vector3 = gt * c - lfw * 0.088 - lnw * lk
	_ik(ARM_L, lw + sk.position, lw + sk.position + Vector3(0.35, -0.85, -0.15), 1.0, false)
	_palm(ARM_L, lfw, lnw, 1.0)
	_grip(ARM_L, 0.62, 0.75, 0.45)


# نهاية السبطانة بالعالم
func muzzle() -> Vector3:
	return gun_n.global_transform * (gun_n.get_meta("muz", Vector3(0, 0.05, 0.4)) as Vector3) if gun_n != null else global_position + Vector3(0, 1.4, 0)


# مربوط على كرسي: الإيدين ورا ظهره
var tied: float = 0.0


func _tied_pose() -> void:
	if tied <= 0.0:
		return
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.10 * tied), 1.0)
	for q in [[ARM_L, 1.0], [ARM_R, -1.0]]:
		var h: Vector3 = sk.get_bone_global_pose(PELVIS).origin + sk.position + Vector3(0.05 * q[1], 0.10, -0.26)
		_ik(q[0], h, h + Vector3(0.7 * q[1], 0.35, -0.5), tied, false)
