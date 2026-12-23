extends Node3D
# إنسان بهيكل عظمي: ملابس وشعر ولحية وحركات. كل شخص مجسم واحد ومادة وحدة حتى يبقى خفيف

const M3d = preload("res://m3d.gd")
const PELVIS := 0
const SPINE := 1
const CHEST := 3
const NECK := 4
const HEAD := 5
const ARM_L := 7
const LEG_L := 10
const ARM_R := 15
const LEG_R := 18
const SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform vec3 pal[8];
void vertex() {
	int k = int(COLOR.a * 8.0 + 0.5);
	vec3 c = COLOR.rgb;
	if (k > 0) { c *= 2.0 * pal[k]; }
	COLOR.rgb = c;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
"
# الشخصيات الجاهزة: وجه وملابس بصورة وحدة
const AV_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap;
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"

static var shader: Shader
static var lib: AnimationLibrary
# سرعة كل حركة مشي مثل ما انسجلت، ووضع الكعدة بالسيارة
static var pace: Dictionary = {}
static var seated: Array = []
static var av_sh: Shader
static var av_mats: Dictionary = {}
static var skins: Dictionary = {}
static var meshes: Dictionary = {}
static var order: Array = []
static var bias: int = 0

var look: Dictionary = {}
var g: String = "m"
var sk: Skeleton3D
var mi: MeshInstance3D
var ap: AnimationPlayer
var rest: Array = []
var lod: int = -1
var fixed_lod: int = -1
var want: String = "idle"
var clip: String = ""
var speed: float = 0.0
var last: Vector3 = Vector3.INF
var acc: float = 0.0
var lod_t: float = 0.0
var gap: float = 0.0
var tm: float = 0.0
# وزن حركة اليدين فوق الحركة الأساسية: [يسار، يمين]
var hw: Array = [0.0, 0.0]
var ht: Array = [Vector3.ZERO, Vector3.ZERO]
# السايق: أماكن اليدين والرجلين بمكان الشخص نفسه
var grips: Array = []
var pegs: Array = []
var lean: float = 0.0
var turn: float = 0.0
# الكعدة على كرسي: الحوض فوق نقطة الشخص والرجلين على الگاع
var chair: float = 0.0
# شخصية جاهزة أو فارغ
var av: String = ""
var style: int = 0
var idle_t: float = 0.0
# كل خطوة تنزل على الگاع تزيد هذا الرقم، والصوت ياخذ منه
var steps: int = 0
var foot: int = 0
# الصعود للسيارة: 0 واگف يم الباب، 1 كاعد. grab: الإيد على يدة الباب
var bk: float = 0.0
var bside: float = 1.0
var grab: bool = false
# يدة الباب وهو يتحرك، بمكانها بالعالم
var reach: Vector3 = Vector3.INF
var mount: Dictionary = {}
# مكان القدمين وقت الصعود، وشگد نثبتهم
var feet: Array = [Vector3.ZERO, Vector3.ZERO]
var feet_w: Array = [0.0, 0.0]
var rail: Array = []
# واگف فوگ الدواسات وهو يسوق
var rise: float = 0.0
# الرقصة الحالية ووقتها. الوقت ينتقل بالشبكة حتى الكل يركصون سوا
var dance: int = 0
var beat: float = 0.0
static var blob: PlaneMesh
var foot_sh: MeshInstance3D
var base_at: Vector3 = Vector3.ZERO


static func key_of(l: Dictionary) -> String:
	return "%s|%s|%s|%s|%s|%s|%s" % [l["g"], l.get("top", ""), l["cover"], l["hair"], l["beard"], l["mus"], l["glass"]]


# القطع المطلوبة حسب الشكل
static func pieces(l: Dictionary) -> Array:
	var f: bool = l["g"] == "f"
	var top: String = str(l.get("top", "tee"))
	if not ["tee", "shirt", "robe"].has(top):
		top = "shirt" if f else "tee"
	var out: Array = ["s_tee" if top == "tee" else "s_long", "eyes", "brow", top, "shoes"]
	if top != "robe":
		out.append("pants")
	var cv: String = str(l["cover"])
	if cv == "hijab" and f:
		out.append("hijab")
	elif cv == "shemagh" and not f:
		out.append_array(["shemagh", "agal"])
	elif cv == "helmet":
		out.append_array(["helmet", "visor"])
	elif cv == "cap":
		out.append("cap")
		out.append("h_fade" if not f else "h_pony")
	elif l["hair"] != "bald":
		out.append("h_" + str(l["hair"]))
	if not f:
		if l["beard"] != "none":
			out.append("b_" + str(l["beard"]))
		if l["mus"] != "none":
			out.append("m_" + str(l["mus"]))
	if l["glass"] != "none":
		out.append("g_" + str(l["glass"]))
	return out


static func pack_of(l: Dictionary) -> String:
	var a: String = str(l.get("av", ""))
	return "av_" + a if a != "" and M3d.has("av_" + a) else "hum_" + str(l["g"])


static func _av_mat(pk: String) -> ShaderMaterial:
	if av_mats.has(pk):
		return av_mats[pk]
	if av_sh == null:
		av_sh = Shader.new()
		av_sh.code = AV_SHADER
	var t: Array = M3d.head(pk)["tex"]
	var img := Image.new()
	img.load_webp_from_buffer(M3d.blob(pk).slice(int(t[0]), int(t[0]) + int(t[1])))
	if bias > 0:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	var m := ShaderMaterial.new()
	m.shader = av_sh
	m.set_shader_parameter("tex", ImageTexture.create_from_image(img))
	av_mats[pk] = m
	return m


static func _av_mesh(pk: String, lv: int) -> ArrayMesh:
	var key: String = pk + str(lv)
	if meshes.has(key):
		return meshes[key]
	var h: Dictionary = M3d.head(pk)["lod"][lv]
	var b: PackedByteArray = M3d.blob(pk)
	var nv: int = int(h["nv"])
	var o: int = int(h["o"])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array()
	o += nv * 8
	a[Mesh.ARRAY_BONES] = b.slice(o, o + nv * 16).to_int32_array()
	o += nv * 16
	a[Mesh.ARRAY_WEIGHTS] = b.slice(o, o + nv * 16).to_float32_array()
	o += nv * 16
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + int(h["ni"]) * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.7, 2.2))
	meshes[key] = m
	return m


static func mesh_of(l: Dictionary, lv: int) -> ArrayMesh:
	var key: String = key_of(l) + str(lv)
	if meshes.has(key):
		return meshes[key]
	var pk: String = "hum_" + str(l["g"])
	var h: Dictionary = M3d.head(pk)
	var a: Array = []
	for p in pieces(l):
		if not h["p"].has(p):
			continue
		var r: Variant = h["p"][p][lv]
		if r == null or int(r["ni"]) == 0:
			continue
		var b: Array = M3d.arrays(pk, r, true)
		if a.is_empty():
			a = b
			continue
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			a[q].append_array(b[q])
		var ix: PackedInt32Array = b[Mesh.ARRAY_INDEX]
		for i in ix.size():
			ix[i] += n
		a[Mesh.ARRAY_INDEX].append_array(ix)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.7, 2.2))
	meshes[key] = m
	order.append(key)
	if order.size() > 70:
		meshes.erase(order.pop_front())
	return m


static func _lib() -> AnimationLibrary:
	if lib != null:
		return lib
	lib = AnimationLibrary.new()
	var h: Dictionary = M3d.head("anim")
	var b: PackedByteArray = M3d.blob("anim")
	var bones: Array = M3d.head("hum_m")["bones"]
	b = M3d.blob("anim")
	var base := Vector3(bones[0][2], bones[0][3], bones[0][4])
	for k in h:
		var q: Dictionary = h[k]
		var n: int = int(q["n"])
		var nb: int = bones.size()
		var o: int = int(q["o"])
		var rot: PackedVector4Array = b.slice(o, o + n * nb * 16).to_vector4_array()
		o += n * nb * 16
		var pos: PackedVector3Array = b.slice(o, o + n * 12).to_vector3_array()
		var an := Animation.new()
		an.length = q["len"]
		an.loop_mode = Animation.LOOP_LINEAR if q["loop"] else Animation.LOOP_NONE
		for i in nb:
			var t: int = an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(t, NodePath("Sk:" + str(bones[i][0])))
			for f in n:
				var v: Vector4 = rot[f * nb + i]
				an.rotation_track_insert_key(t, an.length * f / (n - 1), Quaternion(v.x, v.y, v.z, v.w).normalized())
		var pt: int = an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(pt, NodePath("Sk:pelvis"))
		for f in n:
			an.position_track_insert_key(pt, an.length * f / (n - 1), base + pos[f] * 0.885)
		lib.add_animation(k, an)
		if q.has("v"):
			pace[k] = maxf(0.3, float(q["v"]))
	var st: Animation = lib.get_animation("sit")
	for i in bones.size():
		seated.append(st.rotation_track_interpolate(i, 0.4))
	seated.append(st.position_track_interpolate(bones.size(), 0.4))
	return lib


func setup(l: Dictionary, lv: int = -1) -> void:
	look = l
	g = str(l["g"])
	fixed_lod = lv
	if shader == null:
		shader = Shader.new()
		shader.code = SHADER
	var pk: String = pack_of(l)
	av = pk if pk.begins_with("av_") else ""
	style = randi()
	var bones: Array = M3d.head(pk)["bones"]
	sk = Skeleton3D.new()
	sk.name = "Sk"
	add_child(sk)
	# ظل ناعم تحت الرجلين
	if blob == null:
		var ss := Shader.new()
		ss.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never;\nvoid fragment() { float d = length(UV - 0.5) * 2.0; ALBEDO = vec3(0.01, 0.03, 0.04); ALPHA = (1.0 - smoothstep(0.15, 1.0, d)) * 0.5; }"
		var bm := ShaderMaterial.new()
		bm.shader = ss
		blob = PlaneMesh.new()
		blob.size = Vector2(1.05, 1.05)
		blob.material = bm
	foot_sh = MeshInstance3D.new()
	foot_sh.mesh = blob
	foot_sh.position.y = 0.035
	foot_sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foot_sh)
	var at: Array = []
	for i in bones.size():
		sk.add_bone(bones[i][0])
		var o := Vector3(bones[i][2], bones[i][3], bones[i][4])
		var pr: int = int(bones[i][1])
		if pr >= 0:
			sk.set_bone_parent(i, pr)
		sk.set_bone_rest(i, Transform3D(Basis(), o))
		sk.set_bone_pose_position(i, o)
		rest.append(o)
		at.append(o + (at[pr] if pr >= 0 else Vector3.ZERO))
	if not skins.has(pk):
		var s := Skin.new()
		for i in bones.size():
			s.add_bind(i, Transform3D(Basis(), -at[i]))
		skins[pk] = s
	# حركات الولد والبنت نفسها، والفرق بارتفاع الحوض نحطه هنا
	var mb: Array = M3d.head("hum_m")["bones"]
	base_at = rest[0] - Vector3(mb[0][2], mb[0][3], mb[0][4])
	sk.position = base_at
	mi = MeshInstance3D.new()
	mi.skin = skins[pk]
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	if av != "":
		mi.material_override = _av_mat(pk)
	else:
		var m := ShaderMaterial.new()
		m.shader = shader
		mi.material_override = m
		# إيدين بحجم طبيعي
		sk.set_bone_pose_scale(ARM_L + 2, Vector3.ONE * 0.86)
		sk.set_bone_pose_scale(ARM_R + 2, Vector3.ONE * 0.86)
	ap = AnimationPlayer.new()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", _lib())
	dye(l)
	_set_lod(fixed_lod if fixed_lod >= 0 else 1)
	tm = randf() * 9.0
	_play("idle_" + g, 0.0)
	ap.seek(randf() * 2.0, true)


# ألوان بس، بدون إعادة بناء
func dye(l: Dictionary) -> void:
	look = l
	if av != "":
		return
	var c := PackedVector3Array()
	for q in ["ffffff", l["skin"], l["shirt"], l["pants"], l["hairc"], l["beardc"], l["coverc"] if str(l["coverc"]) != "" else "ffffff", l["musc"]]:
		var k: Color = Color(str(q)).srgb_to_linear()
		c.append(Vector3(k.r, k.g, k.b))
	mi.material_override.set_shader_parameter("pal", c)


func _set_lod(k: int) -> void:
	if k != lod:
		lod = k
		mi.mesh = _av_mesh(av, k) if av != "" else mesh_of(look, k)


func _play(c: String, blend: float = 0.22) -> void:
	if clip != c:
		clip = c
		ap.play(c, blend)


func state(s: String) -> void:
	want = s
	foot_sh.visible = s != "drive" and s != "board" and s != "ride" and s != "sleep"


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		last = Vector3.INF
		return
	acc += dt
	tm += dt
	lod_t -= dt
	if lod_t <= 0.0:
		lod_t = randf_range(0.25, 0.5)
		var cam: Camera3D = get_viewport().get_camera_3d()
		var d: float = cam.global_position.distance_to(global_position) if cam != null else 5.0
		gap = 0.0 if d < 20.0 else (0.045 if d < 45.0 else 0.11)
		if fixed_lod < 0:
			var k: int = 0 if d < 7.0 else (1 if d < 26.0 else 2)
			_set_lod(clampi(k + bias, 0, 2))
	if acc < gap:
		return
	step(acc)
	acc = 0.0


# كل شخص له مشيته ووگفته
func _var(l: Array) -> String:
	return l[absi(style) % l.size()]


func _walk_clip() -> String:
	if g == "f":
		return _var(["walk_f", "walk2_f"])
	return _var(["walk_m", "walk2_m", "walk3_m"])


func step(dt: float) -> void:
	if want == "walk" or want == "holdwalk":
		var p: Vector3 = global_position
		if last != Vector3.INF and dt > 0.0:
			var v: float = Vector2(p.x - last.x, p.z - last.z).length() / dt
			if v < 14.0:
				speed = lerpf(speed, v, minf(1.0, dt * 12.0))
		last = p
		if speed < 0.2:
			_play("idle_" + g, 0.3)
			ap.speed_scale = 1.0
		else:
			var c: String = _walk_clip()
			if speed > (4.0 if clip.begins_with("run") else 4.5):
				c = "run_" + g
			elif speed > (2.1 if clip.begins_with("jog") else 2.5):
				c = "jog_" + g
			_play(c, 0.28)
			ap.speed_scale = clampf(speed / float(pace.get(c, 1.4)), 0.55, 1.75)
			# القدم تلمس الگاع مرتين بكل دورة
			var ph: float = ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
			var f: int = 0 if ph < 0.5 else 1
			if f != foot:
				foot = f
				steps += 1
	else:
		last = global_position
		speed = 0.0
		ap.speed_scale = 1.0
		match want:
			"sit", "eat":
				if pegs.is_empty() and grips.is_empty():
					_play("sit_" + g, 0.45)
				else:
					_play("sit", 0.2)
			"drive", "ride":
				_play("sit", 0.2)
			"talk":
				_play("talk_f" if g == "f" else _var(["talk_m", "talk2_m"]), 0.35)
			"wave":
				_play("wave_" + g, 0.25)
			"clap":
				_play("clap_" + g, 0.25)
			"board":
				_play("idle_" + g, 0.15)
			"dance":
				_play("idle_" + g, 0.3)
			_:
				idle_t -= dt
				if idle_t <= 0.0:
					idle_t = randf_range(7.0, 16.0)
					_play(["idle_f", "idle2_f"].pick_random() if g == "f" else ["idle_m", "idle2_m", "idle3_m"].pick_random(), 0.6)
				elif not clip.begins_with("idle"):
					_play("idle_" + g, 0.35)
	ap.advance(dt)
	if want == "board":
		_board_pose()
	var on: bool = (want == "sit" or want == "eat") and pegs.is_empty() and grips.is_empty()
	chair = move_toward(chair, 1.0 if on else 0.0, dt * 3.5)
	sk.position = base_at
	if chair > 0.05:
		for a in [LEG_L, LEG_R]:
			var f2: Vector3 = sk.get_bone_global_pose(a + 2).origin + sk.position + Vector3(0, 0.075 * chair, 0)
			_ik(a, f2, f2 + Vector3(0, 0.6, 1.4), 1.0, true)
	if want == "ride" and rise > 0.01:
		sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) + Vector3(0, 0.27, 0.10) * rise)
		sk.set_bone_pose_rotation(SPINE, sk.get_bone_pose_rotation(SPINE) * Quaternion(Vector3.RIGHT, 0.34 * rise))
		sk.set_bone_pose_rotation(HEAD, sk.get_bone_pose_rotation(HEAD) * Quaternion(Vector3.RIGHT, -0.28 * rise))
	dk = move_toward(dk, 1.0 if want == "dance" else 0.0, dt * 3.0)
	if dk > 0.01:
		beat += dt
		mix_p = minf(1.0, mix_p + dt * 1.8)
		_dance_pose(smoothstep(0.0, 1.0, dk))
	_cig()
	_hands(dt)


var dk: float = 0.0


func dance_on(i: int) -> void:
	if dance != i:
		dance = i
		# ننتقل للحركة الجديدة بنعومة
		if dk > 0.05 and not now_p.is_empty():
			was_p = now_p
			mix_p = 0.0
	state("dance")


# الجگارة بين صوابعه ودخانها، تنخلق وقت الحاجة وتنشال بعدها
func _cig() -> void:
	var on: bool = want == "dance" and dance == 4
	if not on:
		if cig != null:
			cig.queue_free()
			puff.queue_free()
			cig = null
			puff = null
		return
	if cig == null:
		cig = Node3D.new()
		for k in 2:
			var c := CylinderMesh.new()
			c.top_radius = 0.008
			c.bottom_radius = 0.008
			c.height = 0.095 if k == 0 else 0.014
			c.radial_segments = 6
			c.rings = 1
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color("f3efe6") if k == 0 else Color("ff6a2a")
			c.material = m
			var n := MeshInstance3D.new()
			n.mesh = c
			n.rotation.x = PI / 2.0
			n.position.z = 0.0 if k == 0 else 0.054
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cig.add_child(n)
		add_child(cig)
		puff = CPUParticles3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.16, 0.16)
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.vertex_color_use_as_albedo = true
		pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		pm.billboard_keep_scale = true
		var gt := GradientTexture2D.new()
		gt.width = 32
		gt.height = 32
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 0.55))
		gr.set_color(1, Color(1, 1, 1, 0.0))
		gt.gradient = gr
		pm.albedo_texture = gt
		qm.material = pm
		puff.mesh = qm
		puff.amount = 14
		puff.lifetime = 1.7
		puff.local_coords = false
		puff.direction = Vector3(0, 0.25, 1)
		puff.spread = 14.0
		puff.gravity = Vector3(0, 0.22, 0)
		puff.initial_velocity_min = 0.55
		puff.initial_velocity_max = 0.9
		puff.scale_amount_min = 0.6
		puff.scale_amount_max = 1.5
		var pc := Gradient.new()
		pc.set_color(0, Color(0.93, 0.94, 0.95, 0.75))
		pc.set_color(1, Color(0.9, 0.92, 0.94, 0.0))
		puff.color_ramp = pc
		puff.emitting = false
		add_child(puff)
	var hb: Transform3D = sk.get_bone_global_pose(ARM_R + 2)
	var out: Vector3 = (hb.basis * Vector3(-1, 0, 0)).normalized()
	cig.position = sk.position + hb.origin + out * 0.09 + Vector3(0.012, 0.014, 0.045)
	cig.rotation = Vector3(-0.12, 0.1, 0.0)
	var hp: Transform3D = sk.get_bone_global_pose(HEAD)
	puff.position = sk.position + hp * Vector3(0, 0.05, 0.19)
	var c5: float = fposmod(beat, 5.2)
	puff.emitting = c5 > 2.9 and c5 < 4.1


var cig: Node3D = null
var puff: CPUParticles3D = null
var was_p: Dictionary = {}
var now_p: Dictionary = {}
var mix_p: float = 1.0


func _twist(b: int, q: Quaternion, w: float) -> void:
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.IDENTITY.slerp(q, w))


# الرقصات: 0 هوسة، 1 هز الچتف، 2 نزول للگاع، 3 چوبي. كل وحدة وزنها محسوب بالدگات
func _dance_pose(w: float) -> void:
	var s: float = 0.965 if g == "f" else 1.0
	var b: float = beat * [2.0, 1.9, 1.9, 2.1, 1.0, 1.0][dance]
	var ph: float = fposmod(b, 1.0)
	var odd: bool = int(floor(b)) % 2 == 1
	var hip := Vector3.ZERO
	var ft: Array = [Vector3(0.13, 0.09, 0.0), Vector3(-0.13, 0.09, 0.0)]
	var hd: Array = [Vector3(0.45, 1.2, 0.2), Vector3(-0.45, 1.2, 0.2)]
	var bend: float = 0.0
	var side: float = 0.0
	var yaw: float = 0.0
	# رجفة الچتف: سريعة وتطلع من الصدر والترقوة
	var shake: float = 0.0
	var nod: float = 0.0
	match dance:
		4:
			# يدخن: نفس كل خمس ثواني، يرفعها لحلگه وينزلها وينفخ
			var c5: float = fposmod(beat, 5.2)
			var hold: float = smoothstep(0.5, 1.3, c5) * (1.0 - smoothstep(2.3, 3.0, c5))
			hip = Vector3(0.035, -0.025, 0.0)
			ft = [Vector3(0.12, 0.09, 0.02), Vector3(-0.15, 0.09, 0.10)]
			side = -0.04
			bend = 0.05 + 0.02 * sin(beat * 1.3)
			nod = 0.30 - 0.42 * hold - 0.16 * smoothstep(2.9, 3.4, c5) * (1.0 - smoothstep(4.2, 5.0, c5))
			hd = [Vector3(0.05, 1.10, 0.23), Vector3(-0.21, 1.04, 0.25).lerp(Vector3(-0.055, 1.50, 0.215), hold)]
		5:
			# گاعد على الرصيف: ظهره محني وراسه نازل، وكل شوية يمسح عيونه
			var c8: float = fposmod(beat, 9.0)
			var wipe: float = smoothstep(4.6, 5.3, c8) * (1.0 - smoothstep(6.9, 7.6, c8))
			hip = Vector3(0.0, -0.80, -0.16)
			ft = [Vector3(0.17, 0.09, 0.40), Vector3(-0.17, 0.09, 0.33)]
			bend = 0.62 + 0.025 * sin(beat * 1.5)
			nod = 0.42 + 0.05 * sin(beat * 0.9)
			yaw = 0.05 * sin(beat * 0.6)
			hd = [Vector3(0.12, 0.44, 0.40), Vector3(-0.10, 0.43, 0.38).lerp(Vector3(-0.04, 0.70, 0.35), wipe)]
		0:
			# يدگ برجله ويقفز، وإيده اليمين مرفوعة تهز
			var up: float = sin(PI * ph)
			hip.y = up * 0.075 - 0.05
			var f: int = 1 if odd else 0
			ft[f].y += up * 0.24
			ft[f].z += up * 0.12
			bend = 0.16 + 0.10 * (1.0 - up)
			yaw = 0.22 * sin(PI * b)
			side = 0.05 * (1.0 if odd else -1.0) * up
			var both: bool = fposmod(b, 16.0) > 8.0
			hd[1] = Vector3(-0.30, 1.98 + 0.10 * sin(TAU * b), 0.16 + 0.10 * cos(TAU * b))
			hd[0] = Vector3(0.30, 1.98 + 0.10 * sin(TAU * b), 0.16 - 0.10 * cos(TAU * b)) if both else Vector3(0.30, 1.04, 0.10)
		1:
			hip = Vector3(0.055 * sin(PI * b), -0.07 - 0.025 * absf(sin(PI * b)), 0)
			ft[0].x = 0.19
			ft[1].x = -0.19
			ft[0].z = 0.08
			shake = 1.0
			yaw = 0.10 * sin(PI * b * 0.5)
			bend = -0.06
			var sw: float = 0.05 * sin(PI * b)
			hd = [Vector3(0.64, 1.36 + sw, 0.20), Vector3(-0.64, 1.36 - sw, 0.20)]
		2:
			# ثمن دگات: ينزل، يهز تحت، ويرفع نفسه
			var c: float = fposmod(b, 10.0)
			var low: float = smoothstep(0.8, 3.6, c) * (1.0 - smoothstep(6.4, 9.0, c))
			hip = Vector3(0.03 * sin(PI * b), -0.06 - 0.40 * low, -0.16 * low)
			ft[0] = Vector3(0.24, 0.09, 0.10)
			ft[1] = Vector3(-0.24, 0.09, -0.04)
			bend = 0.95 * low - 0.05
			shake = 0.75 + 0.45 * low
			hd = [Vector3(0.62, lerpf(1.38, 0.52, low), lerpf(0.18, 0.62, low)), Vector3(-0.62, lerpf(1.38, 0.52, low), lerpf(0.18, 0.62, low))]
		_:
			# چوبي: خطوة، خطوة، ورفسة خفيفة، والچتف يدگ وياها
			var c4: float = fposmod(b, 4.0)
			var st: int = int(c4)
			var u: float = sin(PI * ph)
			hip = Vector3(0.10 * sin(PI * 0.5 * c4), -0.05 + 0.03 * u, 0)
			if st == 1:
				ft[1] += Vector3(-0.10 * u, 0.12 * u, 0.05 * u)
			elif st == 3:
				ft[1] += Vector3(0.10 * u, 0.26 * u, 0.42 * u)
			else:
				ft[0] += Vector3(0.10 * u, 0.12 * u, 0.0)
			yaw = 0.14 * sin(PI * 0.5 * c4)
			shake = 0.35
			hd = [Vector3(0.58, 1.18 + 0.12 * u, 0.12), Vector3(-0.58, 1.18 + 0.12 * u, 0.12)]
	if mix_p < 1.0:
		var m: float = smoothstep(0.0, 1.0, mix_p)
		hip = was_p["hip"].lerp(hip, m)
		for i in 2:
			ft[i] = was_p["ft"][i].lerp(ft[i], m)
			hd[i] = was_p["hd"][i].lerp(hd[i], m)
		bend = lerpf(was_p["bend"], bend, m)
		nod = lerpf(was_p["nod"], nod, m)
	now_p = {"hip": hip, "ft": ft, "hd": hd, "bend": bend, "nod": nod}
	var q: float = sin(TAU * beat * 5.2) * shake
	sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) + hip * w)
	_twist(SPINE, Quaternion(Vector3.RIGHT, bend * 0.55) * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.BACK, side), w)
	_twist(CHEST, Quaternion(Vector3.RIGHT, bend * 0.45) * Quaternion(Vector3.UP, q * 0.16), w)
	_twist(ARM_L - 1, Quaternion(Vector3.UP, q * 0.20) * Quaternion(Vector3.BACK, absf(q) * 0.10), w)
	_twist(ARM_R - 1, Quaternion(Vector3.UP, q * 0.20) * Quaternion(Vector3.BACK, -absf(q) * 0.10), w)
	_twist(HEAD, Quaternion(Vector3.RIGHT, nod - (bend * 0.6 if dance < 4 else 0.0)) * Quaternion(Vector3.UP, -yaw * 0.6 - q * 0.1), w)
	for i in 2:
		var o: float = 1.0 if i == 0 else -1.0
		_ik(LEG_L if i == 0 else LEG_R, ft[i] * s, ft[i] * s + Vector3(0.25 * o, 0.6, 1.2), w, true)
		_ik(ARM_L if i == 0 else ARM_R, hd[i] * s + Vector3(0, 0, q * 0.03 * o), hd[i] * s + Vector3(0.5 * o, -0.8, -0.35), w, false)


# من الوگفة للكعدة: رجل تدخل، الجسم ينزل وينحني، وبعدها الرجل الثانية
func _board_pose() -> void:
	# الشاحنة: التسلق أول، والماطور: يلزم الستيرن أول. وبعدها الكعدة
	var e: float = bk
	if mount.get("two", false):
		e = clampf((bk - 0.34) / 0.6, 0.0, 1.0)
	elif float(mount.get("floor", 0.0)) > 0.9:
		e = clampf((bk - 0.48) / 0.5, 0.0, 1.0)
	var inner: float = smoothstep(0.05, 0.5, e)
	var outer: float = smoothstep(0.5, 0.97, e)
	var body: float = smoothstep(0.15, 0.85, e)
	for i in seated.size() - 1:
		var w: float = body
		if i >= LEG_L and i < LEG_L + 4:
			w = outer if bside > 0.0 else inner
		elif i >= LEG_R and i < LEG_R + 4:
			w = inner if bside > 0.0 else outer
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(seated[i], w))
	sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS).lerp(seated[-1], body))
	# ينحني ويوطّي راسه حتى ما يضرب السگف
	var duck: float = sin(PI * clampf((e - 0.05) / 0.9, 0.0, 1.0)) * (0.35 + 0.65 * float(mount.get("duck", 1.0)))
	sk.set_bone_pose_rotation(SPINE, sk.get_bone_pose_rotation(SPINE) * Quaternion(Vector3.RIGHT, lean * body + 0.34 * duck) * Quaternion(Vector3.BACK, 0.22 * duck * bside))
	sk.set_bone_pose_rotation(CHEST, sk.get_bone_pose_rotation(CHEST) * Quaternion(Vector3.RIGHT, 0.2 * duck))
	sk.set_bone_pose_rotation(HEAD, sk.get_bone_pose_rotation(HEAD) * Quaternion(Vector3.RIGHT, -lean * 0.75 * body + 0.1 * duck))


# خطوة قدم من نقطة لنقطة، ترتفع بالنص
static func _stride(a: Vector3, b: Vector3, k: float, up: float) -> Vector3:
	var m: float = smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0))
	return a.lerp(b, m) + Vector3(0, sin(PI * m) * up, 0)


# at و h الوگفة برّه، والهدف مقعد جوّه السيارة نفسها، فالتبديل ما يبين.
# كل شي ينحسب نسبة للسيارة: باب صالون، تسلق شاحنة، أو رجل تعبر فوگ الماطور
func board(drv: Node3D, k: float, at: Vector3, h: float) -> void:
	state("board")
	foot_sh.visible = false
	bk = k
	mount = drv.get_meta("mount", {})
	var car: Transform3D = drv.get_parent().global_transform
	var inv: Transform3D = car.affine_inverse()
	var to: Transform3D = drv.transform
	var a := Transform3D(inv.basis.orthonormalized() * Basis(Vector3.UP, h), inv * at)
	var sd: float = 1.0 if a.origin.x > to.origin.x else -1.0
	bside = sd
	var seat: Vector3 = mount.get("seat", to.origin)
	var w: float = mount.get("w", 0.9)
	var fl: float = mount.get("floor", 0.2)
	var o: Vector3
	var turn_k: float
	feet_w = [0.0, 0.0]
	rail = []
	if mount.get("two", false):
		var s := Vector3(sd * 0.40, a.origin.y, seat.z + 0.2)
		var go: float = smoothstep(0.32, 0.8, k)
		o = a.origin.lerp(s, smoothstep(0.0, 0.26, k)).lerp(to.origin, go) + Vector3(0, sin(PI * go) * 0.13, 0)
		turn_k = smoothstep(0.0, 0.25, k)
		# الرجل البعيدة تعبر من ورا فوگ المقعد، والقريبة تبقى بالگاع لحد ما يستقر
		var far: int = 1 if sd > 0.0 else 0
		var peg: Array = [Vector3(0.2, 0.4, seat.z), Vector3(-0.2, 0.4, seat.z)]
		for i in mini(2, drv.pegs.size()):
			peg[i] = to * Vector3(drv.pegs[i])
		var g0 := s + Vector3(-sd * 0.10, 0.09, 0.0)
		var g1 := s + Vector3(sd * 0.10, 0.09, 0.0)
		var m: float = smoothstep(0.30, 0.78, k)
		var top := Vector3(sd * 0.06, seat.y + 0.62, seat.z - 0.85)
		feet[far] = g0.lerp(top, m).lerp(top.lerp(peg[far], m), m)
		feet_w[far] = smoothstep(0.26, 0.32, k)
		feet[1 - far] = _stride(g1, peg[1 - far], (k - 0.8) / 0.2, 0.05)
		feet_w[1 - far] = feet_w[far]
	elif fl > 0.9:
		var s2 := Vector3(sd * (w + 0.30), a.origin.y, seat.z + 0.12)
		var s1: float = fl * 0.36
		var sm: float = fl * 0.70
		var y: float = lerpf(a.origin.y, s1, smoothstep(0.16, 0.31, k))
		# ما يوگف كامل فوگ الدرجة، يدخل منحني من الدرجة الثانية
		y = lerpf(y, sm, smoothstep(0.31, 0.46, k))
		var over: float = smoothstep(0.46, 0.93, k)
		o = a.origin.lerp(s2, smoothstep(0.0, 0.14, k))
		o.y = y
		o = o.lerp(to.origin, over)
		turn_k = smoothstep(0.50, 0.85, k)
		var fx: float = sd * (w - 0.02)
		var z0: float = seat.z + 0.12
		for i in 2:
			var fz: float = z0 + sd * (0.11 if i == 0 else -0.11)
			var gr := Vector3(sd * (w + 0.18), 0.09, fz)
			if i == 1:
				feet[i] = _stride(gr, Vector3(fx, s1 + 0.09, fz), (k - 0.06) / 0.13, 0.12)
				if k > 0.34:
					feet[i] = _stride(Vector3(fx, s1 + 0.09, fz), Vector3(sd * (w - 0.35), fl + 0.09, fz), (k - 0.34) / 0.15, 0.10)
			else:
				feet[i] = _stride(gr, Vector3(fx, sm + 0.09, fz), (k - 0.18) / 0.15, 0.10)
				if k > 0.48:
					feet[i] = _stride(Vector3(fx, sm + 0.09, fz), Vector3(sd * (w - 0.40), fl + 0.09, fz), (k - 0.48) / 0.14, 0.08)
			feet_w[i] = smoothstep(0.02, 0.08, k) * (1.0 - smoothstep(0.62, 0.82, k))
		# إيد على مقبض الكابينة وإيد على الباب
		if k > 0.04 and k < 0.58:
			rail = [car * Vector3(sd * w, y + 1.38, z0 + 0.27), car * Vector3(sd * w, y + 1.22, z0 - 0.27)]
	else:
		var m1: float = smoothstep(0.10, 0.80, k)
		o = a.origin.lerp(to.origin, m1)
		o.y = lerpf(a.origin.y, to.origin.y, smoothstep(0.25, 0.92, k))
		turn_k = smoothstep(0.0, 0.5, k)
	var sc: float = lerpf(1.0, to.basis.get_scale().x, smoothstep(0.2, 0.9, k))
	var b := Basis(a.basis.get_rotation_quaternion().slerp(to.basis.orthonormalized().get_rotation_quaternion(), turn_k)).scaled(Vector3.ONE * sc)
	global_transform = car * Transform3D(b, o)
	for i in 2:
		feet[i] = car * feet[i]
	var two: bool = mount.get("two", false)
	grips = []
	if k > (0.16 if two else 0.6) and drv.grips.size() > 1:
		var gi: Transform3D = global_transform.affine_inverse() * drv.global_transform
		grips = [gi * Vector3(drv.grips[0]), gi * Vector3(drv.grips[1])]
	pegs = drv.pegs if k > 0.78 else []
	lean = drv.lean


# كاعد بمقعد صاحبه ويتحرك وياه
func seat_in(q: Node3D) -> void:
	var two: bool = q.get_meta("mount")["two"]
	state("ride" if two else "sit")
	foot_sh.visible = false
	grips = q.grips
	pegs = q.pegs
	lean = q.lean
	bk = 1.0
	grab = false
	global_transform = q.global_transform


func off_board() -> void:
	grips = []
	pegs = []
	lean = 0.0
	bk = 0.0
	grab = false
	reach = Vector3.INF
	feet_w = [0.0, 0.0]
	rail = []
	scale = Vector3.ONE
	rotation = Vector3(0, rotation.y, 0)


func _hands(dt: float) -> void:
	var a: Array = [false, false]
	var s: float = 0.965 if g == "f" else 1.0
	match want:
		"board":
			if grab:
				a[0 if bside < 0.0 else 1] = true
				ht[0 if bside < 0.0 else 1] = Vector3(0.12 * -bside, 1.02, 0.42) * s
		"raise":
			a[1] = true
			ht[1] = Vector3(-0.27, 1.98, 0.12 + sin(tm * 2.0) * 0.02) * s
		"eat":
			a[1] = true
			var k: float = smoothstep(0.1, 0.9, sin(tm * 2.2) * 0.5 + 0.5)
			ht[1] = Vector3(-0.17, 0.82, 0.40).lerp(Vector3(-0.055, 1.14, 0.17), k)
		"work":
			a = [true, true]
			ht[0] = Vector3(0.20 + sin(tm * 5.0) * 0.06, 1.10, 0.42)
			ht[1] = Vector3(-0.17 + sin(tm * 6.1) * 0.07, 1.16 + cos(tm * 5.0) * 0.05, 0.44)
		"hold", "holdwalk":
			a = [true, true]
			ht[0] = Vector3(0.05, 1.12, 0.47) * s
			ht[1] = Vector3(-0.06, 1.06, 0.30) * s
	if want == "drive" or want == "ride" or (want == "sit" and not pegs.is_empty()):
		if not grips.is_empty():
			a = [true, true]
			ht[0] = grips[0]
			ht[1] = grips[1]
		if lean != 0.0:
			sk.set_bone_pose_rotation(SPINE, sk.get_bone_pose_rotation(SPINE) * Quaternion(Vector3.RIGHT, lean))
			sk.set_bone_pose_rotation(HEAD, sk.get_bone_pose_rotation(HEAD) * Quaternion(Vector3.RIGHT, -lean * 0.75))
		if turn != 0.0:
			sk.set_bone_pose_rotation(HEAD, Quaternion(Vector3.UP, -turn * 0.35) * sk.get_bone_pose_rotation(HEAD))
		for i in pegs.size():
			_ik(LEG_L if i == 0 else LEG_R, pegs[i], pegs[i] + Vector3(0.12 if i == 0 else -0.12, 0.5, 1.2), 1.0, true)
	if want == "board" and grips.size() > 1:
		a = [true, true]
		ht[0] = grips[0]
		ht[1] = grips[1]
	if want == "board" and (feet_w[0] > 0.0 or feet_w[1] > 0.0):
		var iv: Transform3D = global_transform.affine_inverse()
		for i in 2:
			var ft: Vector3 = iv * Vector3(feet[i])
			_ik(LEG_L if i == 0 else LEG_R, ft, ft + Vector3(0.12 if i == 0 else -0.12, 0.7, 1.2), feet_w[i], true)
		if rail.size() > 1:
			for i in 2:
				a[i] = true
				ht[i] = iv * Vector3(rail[i if bside > 0.0 else 1 - i])
	elif want == "board" and pegs.size() > 1:
		for i in 2:
			_ik(LEG_L if i == 0 else LEG_R, pegs[i], pegs[i] + Vector3(0.12 if i == 0 else -0.12, 0.5, 1.2), smoothstep(0.75, 1.0, bk), true)
	if reach != Vector3.INF:
		var rl: Vector3 = global_transform.affine_inverse() * reach
		var ri: int = 0 if rl.x > 0.0 else 1
		a[ri] = true
		ht[ri] = rl
	for i in 2:
		hw[i] = move_toward(hw[i], 1.0 if a[i] else 0.0, dt * 5.0)
		if hw[i] > 0.01:
			_ik(ARM_L if i == 0 else ARM_R, ht[i], ht[i] + Vector3(0.55 if i == 0 else -0.55, -0.75, -0.35), smoothstep(0.0, 1.0, hw[i]), false)


static func _frame(d: Vector3, n: Vector3) -> Basis:
	return Basis(d, n, d.cross(n))


# نوصّل الإيد أو الرجل لنقطة، والمفصل يميل باتجاه pole
func _ik(a: int, to: Vector3, pole: Vector3, w: float, leg: bool) -> void:
	var t: Vector3 = to - sk.position
	var pb: Transform3D = sk.get_bone_global_pose(sk.get_bone_parent(a))
	var s: Vector3 = pb * rest[a]
	var l1: float = rest[a + 1].length()
	var l2: float = rest[a + 2].length()
	var d: Vector3 = t - s
	var l: float = clampf(d.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.006)
	d = d.normalized()
	var x: float = (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var h: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var pl: Vector3 = pole - sk.position - s
	pl = (pl - d * pl.dot(d)).normalized()
	var e: Vector3 = s + d * x + pl * h
	var d1: Vector3 = (e - s).normalized()
	var d2: Vector3 = (s + d * l - e).normalized()
	var n: Vector3 = d1.cross(d2)
	if n.length() < 0.02:
		n = pl.cross(d)
	n = n.normalized()
	var d0: Vector3 = Vector3.DOWN if leg else Vector3(1.0 if a == ARM_L else -1.0, 0, 0)
	var n0: Vector3 = Vector3.RIGHT if leg else Vector3(0, -1.0 if a == ARM_L else 1.0, 0)
	var inv: Basis = _frame(d0, n0).transposed()
	var g1: Basis = _frame(d1, n) * inv
	var g2: Basis = _frame(d2, n) * inv
	var q1: Quaternion = (pb.basis.orthonormalized().transposed() * g1).get_rotation_quaternion()
	var q2: Quaternion = (g1.transposed() * g2).get_rotation_quaternion()
	sk.set_bone_pose_rotation(a, sk.get_bone_pose_rotation(a).slerp(q1, w))
	sk.set_bone_pose_rotation(a + 1, sk.get_bone_pose_rotation(a + 1).slerp(q2, w))
	if leg:
		sk.set_bone_pose_rotation(a + 2, g2.transposed().get_rotation_quaternion())


# مكان عقدة الشخص حتى ينزل حوضه بهاي النقطة وهو كاعد
static func seat_off(fem: bool) -> Vector3:
	return Vector3(0, -(0.546 if not fem else 0.529), 0.344)
