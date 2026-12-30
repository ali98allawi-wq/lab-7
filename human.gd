extends Node3D

const Ragdoll = preload("res://ragdoll.gd")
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
# مفاصل الأصابع نضيفها على الهيكل: أصل الصوابع، نصها، والإبهام لكل إيد
const FING := 22
const FING_AT := {"hum_m": [0.104, -0.012, 0.148, -0.036, 0.052, -0.036, 0.045], "hum_f": [0.086, -0.010, 0.124, -0.030, 0.040, -0.030, 0.040], "": [0.100, -0.006, 0.138, -0.016, 0.048, -0.018, 0.040]}
# مكان الساعة على كل إيد: العظم، المسافة، المركز، ونص القطر
const WRIST := {"av_m1": [9, 0.014, -0.0147, 0.0001, 0.038, 0.0433], "av_m2": [9, 0.014, -0.0147, 0.0001, 0.038, 0.0433], "av_m3": [9, 0.014, -0.0048, -0.003, 0.0286, 0.0446], "av_m4": [8, 0.2489, -0.0007, -0.0046, 0.0264, 0.0357], "av_m5": [9, 0.014, -0.0044, 0.0005, 0.0285, 0.0412], "av_m6": [9, 0.014, -0.0046, -0.0011, 0.0266, 0.0385], "av_m7": [8, 0.2489, -0.0067, -0.0022, 0.0333, 0.0417], "av_m8": [9, 0.014, -0.0041, 0.0083, 0.026, 0.0461], "av_m9": [8, 0.2489, -0.0003, -0.0041, 0.0267, 0.0358], "av_m10": [9, 0.014, -0.0048, -0.0016, 0.0283, 0.0423], "av_m11": [9, 0.014, -0.0048, -0.0009, 0.0286, 0.0399], "av_m12": [9, 0.014, 0.0005, -0.0007, 0.0316, 0.0427], "av_m13": [8, 0.2489, -0.0025, -0.0038, 0.0331, 0.0442], "av_m14": [9, 0.014, -0.0049, 0.0004, 0.0352, 0.0453], "av_m15": [8, 0.2489, -0.0068, -0.004, 0.0349, 0.0447], "av_m16": [8, 0.2489, -0.0056, -0.0035, 0.0337, 0.0437], "av_f1": [9, 0.014, -0.0041, 0.0091, 0.0182, 0.0402], "av_f2": [9, 0.014, -0.0046, 0.0055, 0.02, 0.0347], "av_f3": [8, 0.2182, -0.0021, 0.0013, 0.0276, 0.0362], "av_f4": [8, 0.2182, -0.0045, 0.0045, 0.033, 0.0382], "av_f5": [8, 0.2182, -0.0133, 0.0045, 0.0397, 0.0444], "av_f6": [8, 0.2182, -0.0124, 0.003, 0.0388, 0.0399], "av_f7": [8, 0.2182, -0.0107, 0.0035, 0.0416, 0.0426], "hum_m": [8, 0.2215, -0.0066, 0.0078, 0.033, 0.0392], "hum_f": [8, 0.2272, -0.0018, 0.0085, 0.0266, 0.039]}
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
static var hands: Dictionary = {}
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
# أقل وقت بين حركتين، للناس الهواية بمكان واحد
var ease: float = 0.0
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
# الملابس المركبة (بالمدينة بس)
var fit: Variant = null
# الشخصيات الجديدة: folk يبني القطع، sync يعني لازم هسه
var folk: Variant = null
var fk_on: bool = false
var sync: bool = true
var need_lod: int = -1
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
	if l.has("mh"):
		return "mh_" + str(l["mh"]["b"])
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
	var big: String = "res://data/pp_%s.png" % pk.substr(3)
	m.set_shader_parameter("tex", load(big) if ResourceLoader.exists(big) else ImageTexture.create_from_image(img))
	av_mats[pk] = m
	return m


# مليكان المحل: نفس المجسم، بس الوجه والأيادي لون واحد مثل البلاستك
static var doll_sh: Shader = null


func doll() -> void:
	if doll_sh == null:
		doll_sh = Shader.new()
		doll_sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float top = 1.8;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec4 c = texture(tex, UV);
	vec3 s = pow(c.rgb, vec3(1.0 / 2.2));
	bool skin = s.r > s.b * 1.35 && s.r > 0.35 && s.g > s.b * 1.05;
	if (p.y > top - 0.30 || (abs(p.x) > 0.24 && p.y < 1.0 && p.y > 0.6) || (skin && p.y > top - 0.42)) { c = vec4(0.79, 0.72, 0.60, 1.0); ROUGHNESS = 0.45; } else { ROUGHNESS = 0.85; }
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	SPECULAR = 0.3;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
"""
	var m := ShaderMaterial.new()
	m.shader = doll_sh
	m.set_shader_parameter("tex", mi.material_override.get_shader_parameter("tex"))
	m.set_shader_parameter("top", 1.80 if g == "m" else 1.68)
	mi.material_override = m
	ap.advance(0.0)
	set_process(false)


static func _av_arrays(pk: String, lv: int) -> Array:
	var key: String = pk + str(lv)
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
	if lv == 0:
		a[Mesh.ARRAY_BONES] = _fingers(pk, key, a)
	return a


static func _av_mesh(pk: String, lv: int) -> ArrayMesh:
	var key: String = pk + str(lv)
	if meshes.has(key):
		return meshes[key]
	var a: Array = _av_arrays(pk, lv)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-1.1, -0.3, -1.1), Vector3(2.2, 2.7, 2.2))
	meshes[key] = m
	return m


# عظام الهيكل ويه مفاصل الأصابع
static func bones_of(pk: String) -> Array:
	if pk.begins_with("mh_"):
		return load("res://folk.gd").bones(pk.substr(3))
	var l: Array = M3d.head(pk)["bones"].duplicate()
	var q: Array = FING_AT.get(pk, FING_AT[""])
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var hb: int = (ARM_L if i == 0 else ARM_R) + 2
		var n: int = l.size()
		l.append(["fing%d" % i, hb, q[0] * s, q[1], 0.0])
		l.append(["tips%d" % i, n, (q[2] - q[0]) * s, q[3] - q[1], 0.0])
		l.append(["thumb%d" % i, hb, q[4] * s, q[5], q[6]])
	return l


# نقسم نقاط الكف على الأصابع مرة وحدة لكل مجسم قريب
static func _fingers(pk: String, key: String, a: Array) -> PackedInt32Array:
	if hands.has(key):
		return hands[key].duplicate()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var l: Array = M3d.head(pk)["bones"]
	var q: Array = FING_AT.get(pk, FING_AT[""])
	var man: bool = pk == "hum_m"
	var fem: bool = pk == "hum_f"
	for i in 2:
		var s: float = 1.0 if i == 0 else -1.0
		var hb: int = (ARM_L if i == 0 else ARM_R) + 2
		var o := Vector3.ZERO
		var k: int = hb
		while k >= 0:
			o += Vector3(l[k][2], l[k][3], l[k][4])
			k = int(l[k][1])
		var nb: int = FING + i * 3
		for n in v.size():
			var x: float = (v[n].x - o.x) * s
			if x < 0.035:
				continue
			var w: float = 0.0
			for j in range(n * 4, n * 4 + 4):
				if bi[j] == hb:
					w += bw[j]
			if w <= 0.5:
				continue
			var y: float = v[n].y - o.y
			var th: bool = false
			var tip: bool = false
			if man:
				th = y < -0.047 and x < 0.108
				tip = y < -0.036
			elif fem:
				th = y < -0.040 and x < 0.088
				tip = y < -0.030
			else:
				th = v[n].z - o.z > 0.0385 and x > 0.045 and x < 0.118
				tip = x > 0.138
			var to: int = -1
			if th:
				to = nb + 2
			elif x > float(q[0]):
				to = nb + 1 if tip else nb
			if to >= 0:
				for j in range(n * 4, n * 4 + 4):
					if bi[j] == hb:
						bi[j] = to
	hands[key] = bi.duplicate()
	return bi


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
		if lv == 0 and str(p).begins_with("s_"):
			b[Mesh.ARRAY_BONES] = _fingers(pk, pk + str(p), b)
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
	av = pk if pk.begins_with("av_") or pk.begins_with("mh_") else ""
	fk_on = pk.begins_with("mh_")
	if fk_on:
		folk = load("res://folk.gd")
	style = randi()
	var bones: Array = bones_of(pk)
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
	if fk_on:
		pass
	elif av != "":
		fit = null
		if look.has("fit") and ResourceLoader.exists("res://fit.gd"):
			fit = load("res://fit.gd")
			if not fit.ok(pk.substr(3), look["fit"]):
				fit = null
		mi.material_override = _av_mat(pk) if fit == null else null
	else:
		var m := ShaderMaterial.new()
		m.shader = shader
		mi.material_override = m
		# إيدين بحجم طبيعي
		sk.set_bone_pose_scale(ARM_L + 2, Vector3.ONE * 0.86)
		sk.set_bone_pose_scale(ARM_R + 2, Vector3.ONE * 0.86)
		hs = 0.86
	if bool(l.get("watch", false)):
		_watch()
	ap = AnimationPlayer.new()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", _lib())
	dye(l)
	_build(str(l.get("body", "fit")))
	_set_lod(fixed_lod if fixed_lod >= 0 else 1)
	tm = randf() * 9.0
	_play("idle_" + g, 0.0)
	ap.seek(randf() * 2.0, true)


# حجم الكف
var hs: float = 1.0
# طيّة الأصابع هسه والمطلوبة: [الأصل، النص، الإبهام] لكل إيد
var fg: Array = [Vector3.ZERO, Vector3.ZERO]
var fg_to: Array = [Vector3.ZERO, Vector3.ZERO]
var fg_on: bool = false
var wat: BoneAttachment3D = null
static var wat_m: Dictionary = {}


func _grip(a: int, c1: float, c2: float, th: float) -> void:
	# صوابع الشخصيات الجاهزة ممدودة أكثر، فنطويها أكثر
	fg_to[0 if a == ARM_L else 1] = Vector3(c1, c2, th) + (Vector3(0.42, 0.40, 0.10) if av != "" else Vector3.ZERO)


var fist: Array[float] = [0.0, 0.0]
var fist_to: Array[float] = [0.0, 0.0]


# ============ الأصابع الحقيقية ============
# لكل إيد 21 رقم: كل إصبع [الأصل، النص، الراس، الفتحة]، وبعدها الإبهام [دوران 3، النص، الراس]
const HF := 28
const LOOSE := [0.16, 0.26, 0.16, 0.0, 0.24, 0.34, 0.20, 0.0, 0.31, 0.40, 0.24, 0.0, 0.36, 0.44, 0.26, 0.0, 0.12, 0.0, 0.10, 0.12, 0.18]
const FIST := [1.30, 1.60, 0.90, 0.0, 1.32, 1.62, 0.90, 0.0, 1.34, 1.62, 0.90, 0.0, 1.36, 1.60, 0.90, 0.0, 0.05, 0.48, 0.0, 0.60, 0.60]
static var hax: Dictionary = {}
var hp: Array = []
var hp_to: Array = [null, null]
var hp_w: Array[float] = [0.0, 0.0]


func _rig() -> bool:
	return av != "" and av.begins_with("mh_") and sk.get_bone_count() >= HF + 30


func _set_fingers(i: int, q: Array) -> void:
	var b: String = av.substr(3)
	if not hax.has(b):
		var o: Array = []
		var N: Dictionary = folk.hand()
		for s in 2:
			var l: Array = []
			for f in 5:
				var a: Array = N["a"][b][s][f]
				var x := Vector3(a[0], a[1], a[2]).normalized()
				var j0: Array = N["j"][b][s][f * 3]
				var j1: Array = N["j"][b][s][15 + f]
				l.append([x, x.cross(Vector3(j1[0] - j0[0], j1[1] - j0[1], j1[2] - j0[2])).normalized()])
			o.append(l)
		hax[b] = o
	var A: Array = hax[b][i]
	var n: int = HF + i * 15
	var sg: float = 1.0 if i == 0 else -1.0
	for f in 4:
		var x: Vector3 = A[f][0]
		sk.set_bone_pose_rotation(n + f * 3, Quaternion(A[f][1], float(q[f * 4 + 3]) * sg) * Quaternion(x, -float(q[f * 4])))
		sk.set_bone_pose_rotation(n + f * 3 + 1, Quaternion(x, -float(q[f * 4 + 1])))
		sk.set_bone_pose_rotation(n + f * 3 + 2, Quaternion(x, -float(q[f * 4 + 2])))
	var t := Vector3(q[16], float(q[17]) * sg, float(q[18]) * sg)
	sk.set_bone_pose_rotation(n + 12, Quaternion(t.normalized(), t.length()) if t.length() > 0.001 else Quaternion.IDENTITY)
	sk.set_bone_pose_rotation(n + 13, Quaternion(A[4][0], float(q[19])))
	sk.set_bone_pose_rotation(n + 14, Quaternion(A[4][0], float(q[20])))


func _curl_real(dt: float) -> void:
	if hp.is_empty():
		hp = [LOOSE.duplicate(), LOOSE.duplicate()]
		for i in 2:
			_set_fingers(i, hp[i])
	for i in 2:
		var c: Vector3 = fg_to[i]
		var to: Array = LOOSE
		if hp_to[i] != null:
			to = hp_to[i]
		elif fist_to[i] > 0.0:
			to = FIST
		elif c != Vector3.ZERO:
			to = []
			for f in 4:
				to.append_array([c.x + 0.03 * f, c.y + 0.02 * f, c.y * 0.6, 0.0])
			to.append_array([0.10, 0.12 * c.z, 0.05, c.z * 0.5, c.z * 0.5])
		var k: float = minf(1.0, dt * (16.0 if hp_to[i] != null else 9.0))
		var far: float = 0.0
		for z in 21:
			var d: float = float(to[z]) - float(hp[i][z])
			far = maxf(far, absf(d))
			hp[i][z] = float(hp[i][z]) + d * k
		if far > 0.003:
			_set_fingers(i, hp[i])
		fg_to[i] = Vector3.ZERO
		fist_to[i] = 0.0
		hp_to[i] = null


# مسكة جاهزة: الغرض مكانه xf (بمحاور الشخص)، والكف تجي عليه بالضبط. ترجّع مكان الرسغ
func grip_at(a: int, k: String, xf: Transform3D) -> Transform3D:
	var h: Dictionary = folk.hand()["g"]["f" if g == "f" else "m"][k]
	var o := Vector3(h["o"][0], h["o"][1], h["o"][2])
	var r := Quaternion(h["r"][0], h["r"][1], h["r"][2], h["r"][3])
	if (0 if a == ARM_L else 1) != int(h["s"]):
		o.x = -o.x
		r = Quaternion(r.x, -r.y, -r.z, r.w)
	return Transform3D(xf.basis.orthonormalized() * Basis(r), xf * o)


func grip_q(a: int, k: String) -> void:
	hp_to[0 if a == ARM_L else 1] = folk.hand()["g"]["f" if g == "f" else "m"][k]["q"]


func _hold(a: int, k: String, xf: Transform3D, pole: Vector3, w: float) -> void:
	var t: Transform3D = grip_at(a, k, xf)
	_ik(a, t.origin, t.origin + pole, w, false)
	_wrist(a, t.basis, w)
	if w > 0.4:
		grip_q(a, k)


# اتجاه الكف: نص اللفة على الساعد حتى الرسغ ما ينبرم
func _wrist(a: int, b: Basis, w: float) -> void:
	var f: Quaternion = sk.get_bone_global_pose(a + 1).basis.get_rotation_quaternion()
	var r: Quaternion = f.inverse() * b.get_rotation_quaternion()
	if r.w < 0.0:
		r = -r
	var tw: float = clampf(2.0 * atan2(r.x, r.w), -2.4, 2.4) * 0.55 * w
	sk.set_bone_pose_rotation(a + 1, sk.get_bone_pose_rotation(a + 1) * Quaternion(Vector3.RIGHT, tw))
	r = Quaternion(Vector3.RIGHT, -tw) * r
	sk.set_bone_pose_rotation(a + 2, sk.get_bone_pose_rotation(a + 2).slerp(r, w))


# مسكة الستيرن والمقود: [اسم المسكة، مكان الغرض لليسار، ولليمين]
var hold2: Array = []


func _curl(dt: float) -> void:
	if _rig():
		_curl_real(dt)
		return
	var on: bool = false
	for i in 2:
		if fist[i] > 0.0 or fist_to[i] > 0.0:
			on = true
		fg[i] = fg[i].lerp(fg_to[i], minf(1.0, dt * 9.0))
		if fg[i].length_squared() < 0.0004 and fg_to[i] == Vector3.ZERO:
			fg[i] = Vector3.ZERO
		else:
			on = true
		fg_to[i] = Vector3.ZERO
	if not on and not fg_on:
		return
	fg_on = on
	var mh: bool = look.has("mh")
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var c: Vector3 = fg[i]
		if mh:
			# محور الطي على خط أصول الصوابع، والقبضة تنسد والإبهام فوگها
			fist[i] = move_toward(fist[i], fist_to[i], dt * 9.0)
			fist_to[i] = 0.0
			var w: float = smoothstep(0.0, 1.0, fist[i])
			var ax := Vector3(-0.167, 0.307 * -s, 0.937 * s).normalized()
			var th := Quaternion(0.34, 0.282 * -s, 0.105 * -s, 0.891).normalized()
			sk.set_bone_pose_rotation(FING + i * 3, Quaternion(ax, lerpf(c.x, 1.25, w)))
			sk.set_bone_pose_rotation(FING + i * 3 + 1, Quaternion(ax, lerpf(c.y, 1.5, w)))
			sk.set_bone_pose_rotation(FING + i * 3 + 2, Quaternion(Vector3.BACK, c.z * s).slerp(th, w))
			sk.set_bone_pose_scale(FING + i * 3, Vector3(1, 1, lerpf(1.0, 0.9, w)))
			sk.set_bone_pose_scale(FING + i * 3 + 1, Vector3(1, 1, lerpf(1.0, 0.8, w)))
			continue
		for k in 3:
			sk.set_bone_pose_rotation(FING + i * 3 + k, Quaternion(Vector3.BACK, c[k] * s))


# ساعة بالإيد اليسار: سير ووجه، حجمها على گد الرسغ
func _watch() -> void:
	if wat != null:
		return
	var pk: String = av if av != "" else "hum_" + g
	var t: Array = WRIST[pk]
	# الكم الطويل يغطي الرسغ، فالساعة تنلبس بعد حافة الكم
	if av == "" and str(look.get("top", "tee")) != "tee":
		pk += "_s"
		t = [ARM_L + 2, 0.020, -0.012, 0.004, 0.030, 0.039]
	wat = BoneAttachment3D.new()
	wat.bone_name = sk.get_bone_name(int(t[0]))
	sk.add_child(wat)
	if not wat_m.has(pk):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x0: float = t[1]
		var top: float = float(t[2]) + float(t[4])
		var tri := func(a: Vector3, b: Vector3, c: Vector3, k: Color) -> void:
			var n: Vector3 = (b - a).cross(c - a).normalized()
			for p in [a, b, c]:
				st.set_color(k)
				st.set_normal(n)
				st.add_vertex(p)
		var dark := Color(0.035, 0.035, 0.04)
		var steel := Color(0.62, 0.65, 0.70)
		var face := Color(0.93, 0.93, 0.89)
		for i in 18:
			var a0: float = TAU * i / 18.0
			var a1: float = TAU * (i + 1) / 18.0
			var p0 := Vector3(x0 - 0.010, float(t[2]) + float(t[4]) * cos(a0), float(t[3]) + float(t[5]) * sin(a0))
			var p1 := Vector3(x0 - 0.010, float(t[2]) + float(t[4]) * cos(a1), float(t[3]) + float(t[5]) * sin(a1))
			var wd := Vector3(0.020, 0, 0)
			tri.call(p0, p0 + wd, p1 + wd, dark)
			tri.call(p0, p1 + wd, p1, dark)
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var o := Vector3(x0, top, float(t[3]))
			var up := Vector3(0, 0.0065, 0)
			tri.call(o + up, o + d1 * 0.021 + up, o + d0 * 0.021 + up, steel)
			tri.call(o + d0 * 0.021 - up, o + d0 * 0.021 + up, o + d1 * 0.021 + up, steel)
			tri.call(o + d0 * 0.021 - up, o + d1 * 0.021 + up, o + d1 * 0.021 - up, steel)
			tri.call(o + up * 1.1, o + d1 * 0.0172 + up * 1.1, o + d0 * 0.0172 + up * 1.1, face)
		# عقربين
		var c0 := Vector3(x0, top + 0.0076, float(t[3]))
		for e in [[Vector3(-0.004, 0, 0.0125), 0.0011], [Vector3(-0.008, 0, -0.005), 0.0015]]:
			var dr: Vector3 = e[0]
			var sd: Vector3 = dr.cross(Vector3.UP).normalized() * float(e[1])
			tri.call(c0 - sd, c0 + dr, c0 + sd, dark)
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.35
		st.set_material(m)
		wat_m[pk] = st.commit()
	var n := MeshInstance3D.new()
	n.mesh = wat_m[pk]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 16.0
	wat.add_child(n)


# ضعيف، رياضي، أو عريض: نوسّع الجذع ونرجّع الرقبة والچتف لحجمهم
func _build(b: String) -> void:
	var k: float = {"slim": 0.93, "big": 1.11}.get(b, 1.0)
	if k == 1.0 or av != "":
		return
	sk.set_bone_pose_scale(SPINE, Vector3(k, 1.0, k))
	for i in [NECK, ARM_L - 1, ARM_R - 1]:
		sk.set_bone_pose_scale(i, Vector3(1.0 / k, 1.0, 1.0 / k))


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
	if fk_on:
		if k == lod:
			need_lod = -1
			return
		var m: ArrayMesh = folk.mesh(look["mh"], k, (sync or fixed_lod == 0) and mi.mesh == null)
		if m == null:
			need_lod = k
			return
		need_lod = -1
		lod = k
		mi.mesh = m
		return
	if k != lod:
		lod = k
		if fit != null:
			mi.mesh = fit.mesh(av.substr(3), look["fit"], k, _av_arrays, bones_of)
		else:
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
	if need_lod >= 0 and lod_t > 0.05:
		lod_t = 0.05
	if lod_t <= 0.0:
		lod_t = randf_range(0.25, 0.5)
		var cam: Camera3D = get_viewport().get_camera_3d()
		var d: float = cam.global_position.distance_to(global_position) if cam != null else 5.0
		gap = 0.0 if d < 20.0 else (0.045 if d < 45.0 else 0.11)
		gap = maxf(gap, ease)
		if fixed_lod < 0:
			var k: int = 0 if d < 7.0 else (1 if d < 26.0 else 2)
			_set_lod(clampi(k + bias + (1 if ease > 0.0 else 0), 0, 2))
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


var strafe: bool = false
var back_k: float = 0.0
var last_p := Vector3.ZERO


func step(dt: float) -> void:
	if want == "walk" or want == "holdwalk":
		var p: Vector3 = global_position
		if last != Vector3.INF and dt > 0.0:
			var v: float = Vector2(p.x - last.x, p.z - last.z).length() / dt
			if v < 14.0:
				speed = lerpf(speed, v, minf(1.0, dt * 12.0))
		# يصوّب ويمشي لورا أو على جنب: الرجلين تمشي بالعكس
		if strafe and dt > 0.0:
			var mv: Vector3 = p - last_p
			if mv.length() > 0.004:
				back_k = lerpf(back_k, 1.0 if mv.normalized().dot(global_basis.z) < -0.25 else 0.0, minf(1.0, dt * 10.0))
		else:
			back_k = 0.0
		last_p = p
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
			ap.speed_scale = clampf(speed / float(pace.get(c, 1.4)), 0.55, 1.75) * (-1.0 if back_k > 0.5 else 1.0)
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
				if calm:
					# بالنوافذ يباوع علينا وما يلتفت
					if clip != "idle_" + g:
						_play("idle_" + g, 0.4)
				elif idle_t <= 0.0:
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
	_phone()
	_hands(dt)
	_curl(dt)
	_jump(dt)
	_climb_pose()
	_limit()
	_air(dt)
	_dust(dt)
	_fall(dt)
	_pack()
	_say(dt)


# الكلام: say_a قوة الصوت هسه (0..1). الحلگ يفتح، والراس يتحرك وقت الكلام بس
var say_a: float = 0.0
var say_s: float = 0.0
var say_e: float = 0.0
var say_big: float = 1.0
var jaw_on: bool = false


func _limit() -> void:
	pass


func _say(dt: float) -> void:
	say_s = lerpf(say_s, say_a, 1.0 - exp(-dt * (26.0 if say_a > say_s else 16.0)))
	say_e = lerpf(say_e, 1.0 if say_a > 0.06 else 0.0, 1.0 - exp(-dt * 5.0))
	if say_s < 0.004 and say_e < 0.01:
		if jaw_on:
			jaw_on = false
			mi.set_instance_shader_parameter("jaw", Vector3.ZERO)
		return
	jaw_on = true
	var q := Quaternion.from_euler(Vector3((say_s * 0.10 + sin(tm * 3.1) * 0.045) * say_big, sin(tm * 1.7 + 1.0) * 0.09 * say_big, sin(tm * 2.3) * 0.035 * say_big) * say_e)
	sk.set_bone_pose_rotation(HEAD, sk.get_bone_pose_rotation(HEAD) * q)
	if fk_on and lod < 2:
		mi.set_instance_shader_parameter("jaw", sk.get_bone_global_pose(HEAD).basis * Vector3(0, -0.0125, -0.003) * say_s)


var dk: float = 0.0
# القفزة: يوطّي، يدفع، يطير حسب الجاذبية، ويمتص النزلة بركبه
var hop_t: float = -1.0
var hop_run: bool = false
const DIP := 0.13
const LAND := 0.24


func hop(run: bool) -> void:
	if hop_t >= 0.0 or rag != null:
		return
	hop_t = 0.0
	hop_run = run


func air_t() -> float:
	return 2.0 * (3.7 if hop_run else 2.55) / 9.8


func _jump(dt: float) -> void:
	if hop_t < 0.0:
		return
	hop_t += dt * (1.0 if not hop_run or hop_t > DIP else 1.7)
	var fly: float = air_t()
	if hop_t >= DIP + fly + LAND or want == "down" or want == "board" or want == "drive":
		hop_t = -1.0
		foot_sh.scale = Vector3.ONE
		return
	var s: float = 0.965 if g == "f" else 1.0
	var t: float = hop_t - DIP
	var dip: float = 0.0
	var y: float = 0.0
	var a: float = 0.0
	if t < 0.0:
		dip = sin(PI / 2.0 * hop_t / DIP)
	elif t < fly:
		dip = 1.0 - smoothstep(0.0, 0.09, t)
		y = (3.7 if hop_run else 2.55) * t - 4.9 * t * t
		a = smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(fly - 0.12, fly, t))
	else:
		dip = sin(PI * (t - fly) / LAND) * (0.8 if hop_run else 1.0)
	var low: float = (0.10 if hop_run else 0.16) * dip
	sk.set_bone_pose_position(PELVIS, sk.get_bone_pose_position(PELVIS) - Vector3(0, low, 0))
	sk.position.y += y
	foot_sh.scale = Vector3.ONE * lerpf(1.0, 0.72, clampf(y / 0.7, 0.0, 1.0))
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.30 * dip - (0.0 if hop_run else 0.12) * a), 1.0)
	_twist(HEAD, Quaternion(Vector3.RIGHT, -0.20 * dip), 1.0)
	var up := Vector3(0, y, 0)
	if a > 0.01:
		if hop_run:
			# رجل لگدام مثنية ورجل ممدودة لورا، والإيدين عكسهم
			_ik(LEG_R, Vector3(-0.11, 0.42, 0.42) * s + up, Vector3(-0.2, 1.0, 2.0) + up, a, true)
			_ik(LEG_L, Vector3(0.11, 0.30, -0.42) * s + up, Vector3(0.2, 0.6, 1.6) + up, a, true)
			_ik(ARM_L, Vector3(0.24, 1.28, 0.42) * s + up, Vector3(0.6, 0.5, -0.2) + up, a, false)
			_ik(ARM_R, Vector3(-0.32, 1.12, -0.32) * s + up, Vector3(-0.8, 0.9, -1.0) + up, a, false)
		else:
			_ik(LEG_L, Vector3(0.12, 0.16, -0.06) * s + up, Vector3(0.2, 0.7, 1.6) + up, a, true)
			_ik(LEG_R, Vector3(-0.12, 0.16, -0.06) * s + up, Vector3(-0.2, 0.7, 1.6) + up, a, true)
	if dip > 0.01:
		_ik(LEG_L, Vector3(0.12, 0.09, 0.02) * s + up, Vector3(0.25, 0.6, 1.6) + up, dip * (0.4 if hop_run else 1.0), true)
		_ik(LEG_R, Vector3(-0.12, 0.09, 0.02) * s + up, Vector3(-0.25, 0.6, 1.6) + up, dip * (0.4 if hop_run else 1.0), true)
	if not hop_run:
		# الإيدين تنزل لورا بالدفعة، وتصعد فوگ الراس بالطيرة
		var w: float = maxf(dip, a)
		var hi: float = a if t >= 0.0 else 0.0
		for q in [[ARM_L, 1.0], [ARM_R, -1.0]]:
			var lo := Vector3(0.30 * q[1], 0.92 - low, -0.20) * s
			var top := Vector3(0.26 * q[1], 1.98, 0.08) * s
			_ik(q[0], lo.lerp(top, hi) + up, Vector3(0.9 * q[1], 1.2, -0.4) + up, w, false)


# التسلق: hang شكد متعلگ، pull مرحلة السحب، edge مكان الحافة بالعالم
var hang: float = 0.0
var pull: float = 0.0
var edge: Vector3 = Vector3.ZERO
# بالهوا وهو يوگع
var air: float = 0.0
var air_k: float = 0.0
# بعد الگومة ينكت نفسه ويباوع على روحه: ثواني باقية
var dust: float = 0.0
const DUST := 1.7


func _climb_pose() -> void:
	if hang <= 0.01 and pull <= 0.01:
		return
	var s: float = 0.965 if g == "f" else 1.0
	var iv: Transform3D = global_transform.affine_inverse()
	var e: Vector3 = iv * edge
	var k: float = smoothstep(0.0, 0.55, pull) * (1.0 - smoothstep(0.75, 1.0, pull))
	# بالسحب الصدر يميل فوگ الحافة، وبعدها يعدل
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.55 * k), 1.0)
	_twist(HEAD, Quaternion(Vector3.RIGHT, -0.45 * hang * (1.0 - k)), 1.0)
	if hang > 0.01:
		for q in [[ARM_L, 1.0], [ARM_R, -1.0]]:
			var to := Vector3(0.23 * q[1], e.y, maxf(0.16, e.z))
			_ik(q[0], to, to + Vector3(0.55 * q[1], -0.7, -0.5), hang, false)
	var kick: float = sin(clampf(pull, 0.0, 1.0) * PI)
	if pull <= 0.01:
		# متعلگ: رجليه على الحايط
		_ik(LEG_L, Vector3(0.13, 0.36, 0.24) * s, Vector3(0.3, 1.0, 1.6), hang * 0.9, true)
		_ik(LEG_R, Vector3(-0.13, 0.12, 0.20) * s, Vector3(-0.3, 0.8, 1.6), hang * 0.9, true)
	else:
		# يرفع ركبته على الحافة وبعدها الثانية
		var a: float = smoothstep(0.15, 0.55, pull) * (1.0 - smoothstep(0.85, 1.0, pull))
		_ik(LEG_R, Vector3(-0.14, 0.52, 0.34) * s, Vector3(-0.35, 1.2, 1.6), a, true)
		_ik(LEG_L, Vector3(0.12, 0.10, -0.18) * s, Vector3(0.25, 0.6, 1.4), kick * 0.6, true)


# يرفرف بإيديه وهو يوگع
func _air(dt: float) -> void:
	air_k = move_toward(air_k, air, dt * 4.0)
	if air_k <= 0.01:
		return
	var f: float = sin(tm * 11.0)
	_ik(ARM_L, Vector3(0.62, 1.55 + 0.20 * f, 0.10 - 0.16 * f), Vector3(0.7, 0.4, -0.7), air_k, false)
	_ik(ARM_R, Vector3(-0.62, 1.55 - 0.20 * f, 0.10 + 0.16 * f), Vector3(-0.7, 0.4, -0.7), air_k, false)
	_ik(LEG_L, Vector3(0.18, 0.24 + 0.10 * f, 0.14 + 0.16 * f), Vector3(0.3, 0.8, 1.6), air_k * 0.9, true)
	_ik(LEG_R, Vector3(-0.18, 0.24 - 0.10 * f, 0.14 - 0.16 * f), Vector3(-0.3, 0.8, 1.6), air_k * 0.9, true)
	_twist(SPINE, Quaternion(Vector3.RIGHT, 0.22), air_k)


# ينكت ملابسه: الصدر، وبعده الفخذ يمين ويسار، وراسه منزل على نفسه
func _dust(dt: float) -> void:
	if dust <= 0.0:
		return
	if want == "down" or speed > 0.5:
		dust = 0.0
		return
	dust = maxf(0.0, dust - dt)
	var t: float = DUST - dust
	var w: float = smoothstep(0.0, 0.22, t) * smoothstep(0.0, 0.28, dust)
	var s: float = 0.965 if g == "f" else 1.0
	var b: float = sin(t * 15.0)
	var c: float = smoothstep(0.62, 0.85, t)
	_twist(SPINE, Quaternion(Vector3.RIGHT, lerpf(0.10, 0.34, c)), w)
	_twist(HEAD, Quaternion(Vector3.RIGHT, 0.42) * Quaternion(Vector3.UP, 0.22 * sin(t * 3.4)), w)
	var l: Vector3 = Vector3(0.10, 1.22 + 0.07 * b, 0.30).lerp(Vector3(0.19, 0.84 + 0.09 * b, 0.25), c) * s
	var r: Vector3 = Vector3(-0.13, 1.12 - 0.07 * b, 0.29).lerp(Vector3(-0.19, 0.84 - 0.09 * b, 0.25), c) * s
	_ik(ARM_L, l, Vector3(0.9, 0.7, -0.3), w, false)
	_ik(ARM_R, r, Vector3(-0.9, 0.7, -0.3), w, false)


# الوگعة الفيزيائية، موجودة بس وهو طايح
var rag: Ragdoll = null
var push := Vector3.ZERO
static var wall: Callable = Callable()


func _fall(dt: float) -> void:
	if want == "down":
		if rag == null:
			rag = Ragdoll.new()
			rag.start(self, push, wall)
			push = Vector3.ZERO
		if rag.up < 0.0:
			rag.step(dt)
	elif rag != null:
		if rag.up < 0.0:
			rag.rise()
		rag.up += dt / 2.4
		if rag.up >= 1.0:
			drop_rag()
			dust = DUST
	if rag != null:
		rag.apply(self)
		var at: Vector3 = sk.get_bone_global_pose(PELVIS).origin
		if rag != null and rag.up > 0.0:
			# يگوم: الظل بين حوضه ورجليه
			at = at.lerp((sk.get_bone_global_pose(LEG_L + 2).origin + sk.get_bone_global_pose(LEG_R + 2).origin) * 0.5, 0.6 * rag.up + 0.2)
		foot_sh.position = Vector3(at.x, 0.035, at.z)


func drop_rag() -> void:
	if rag == null:
		return
	rag = null
	# الحوض يرجع لحسابه الأصلي، والحركة العادية تكمل من نفس الوضعية
	sk.set_bone_pose_position(PELVIS, rest[PELVIS])
	sk.position = base_at
	foot_sh.position = Vector3(0, 0.035, 0)


var calm: bool = false


func dance_on(i: int) -> void:
	if dance != i:
		if i >= IDLE or dance >= IDLE:
			beat = 0.0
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


# الموبايل بإيده بحركة التصفح والمكالمة
func _phone() -> void:
	var on: bool = want == "dance" and (dance == 6 or dance == 12 or dance == 14) and pw > 0.4
	if not on:
		if mob != null:
			mob.queue_free()
			mob = null
		return
	if mob == null:
		mob = MeshInstance3D.new()
		for k in 2:
			var b := BoxMesh.new()
			b.size = Vector3(0.072, 0.15, 0.011) if k == 0 else Vector3(0.065, 0.138, 0.001)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("14181c") if k == 0 else Color("7cc4e8")
			m.roughness = 0.35
			if k == 1:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b.material = m
			var n: MeshInstance3D = mob
			if k == 1:
				n = MeshInstance3D.new()
				n.position.z = 0.006
				mob.add_child(n)
			n.mesh = b
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mob)
	# الموبايل ثابت بالكف نفسه، وين ما تروح الإيد يروح وياها
	var hb: Transform3D = sk.get_bone_global_pose(ARM_R + 2)
	mob.transform = Transform3D(hb.basis.orthonormalized(), hb.origin + sk.position) * mob_in


# الجنطة على الظهر
func _pack() -> void:
	if not look.get("pack", false):
		return
	if bp == null:
		bp = MeshInstance3D.new()
		var b: RefCounted = load("res://meshbuf.gd").new()
		b.box(0, -0.20, -0.19, 0.30, 0.42, 0.16, "2f5d4a")
		b.box(0, -0.17, -0.285, 0.23, 0.19, 0.06, "3b7560")
		b.box(0, 0.16, -0.19, 0.27, 0.08, 0.17, "3b7560")
		for s in [-1.0, 1.0]:
			b.box(0.115 * s, -0.14, 0.115, 0.045, 0.36, 0.02, "24493a")
			b.box(0.115 * s, 0.21, -0.02, 0.045, 0.02, 0.28, "24493a")
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		bp.mesh = b.mesh(m)
		bp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bp)
	bp.visible = want != "drive" and want != "sit" and want != "eat" and want != "board" and want != "sleep"
	if bp.visible:
		bp.transform = sk.transform * Transform3D(sk.get_bone_global_pose(CHEST).basis.orthonormalized(), sk.get_bone_global_pose(CHEST).origin)


var bp: MeshInstance3D = null
var mob: MeshInstance3D = null
var mob_in := Transform3D()
# وزن الإيد بحركة الوگوف
var pw: float = 0.0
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
	if dance >= IDLE:
		_idle_pose(w)
		return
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


const IDLE := 6
# الموبايل گدام الوجه: مكانه، اتجاه طوله، ووجهه للعيون
const PHONE := Vector3(-0.015, 1.33, 0.31)
const PH_UP := Vector3(0, 0.80, 0.60)
const PH_EYE := Vector3(0, 0.60, -0.80)
const PH_HOLD := Vector3(0.978, 0.204, -0.051)
const PH_TAP := Vector3(-0.72, 0.50, 0.48)


# حركات الوگوف: 6 موبايل، 7 ساعة، 8 إيد بالخصر، 9 تكتيف، 10 تمطّي، 11 ترتيب الشعر والهدوم، 12 مكالمة، 13 يباوع يمين ويسار
# الرجلين والجسم يبقون على الوگفة العادية، والإيدين بس تتحرك
# يدير الكف: f وين تمتد الصوابع، n وين يباوع باطن الكف
func _palm(a: int, f: Vector3, n: Vector3, w: float) -> void:
	var fx: Vector3 = f.normalized() * (1.0 if a == ARM_L else -1.0)
	var y: Vector3 = -(n - f.normalized() * n.dot(f.normalized())).normalized()
	var m := Basis(fx, y, fx.cross(y))
	var q: Quaternion = (sk.get_bone_global_pose(a + 1).basis.orthonormalized().transposed() * m).get_rotation_quaternion()
	sk.set_bone_pose_rotation(a + 2, sk.get_bone_pose_rotation(a + 2).slerp(q, w))


func _idle_pose(w: float) -> void:
	var s: float = 0.965 if g == "f" else 1.0
	var l := Vector3(0.2, 0.9, 0.05)
	var r := Vector3(-0.2, 0.9, 0.05)
	var wl: float = 0.0
	var wr: float = 0.0
	var tap := Vector3.ZERO
	var pl := Vector3(0.45, -0.8, -0.35)
	var pr := Vector3(-0.45, -0.8, -0.35)
	var nod: float = 0.0
	var turn_h: float = 0.0
	var tilt: float = 0.0
	var bend: float = 0.0
	var t: float = beat
	match dance:
		6:
			# يتصفح: الموبايل ممسوك بالصوابع، والإيد الثانية تمرر على الشاشة وما تدخل بيها
			wr = 1.0
			wl = smoothstep(0.2, 0.7, fposmod(t, 5.0)) * (1.0 - smoothstep(3.6, 4.3, fposmod(t, 5.0)))
			r = PHONE - PH_HOLD * 0.092 * hs / s - PH_EYE * 0.040 * hs / s + PH_UP * 0.012
			tap = PHONE + PH_EYE * 0.022 + PH_UP * (0.022 * sin(t * 4.2) - 0.024)
			l = tap - PH_TAP.normalized() * 0.158 * hs / s
			pr = Vector3(-0.35, -0.9, -0.10)
			pl = Vector3(0.45, -0.9, -0.10)
			bend = 0.05
			nod = 0.42 + 0.02 * sin(t * 0.8)
			_grip(ARM_R, 0.05, 1.05, 1.15 if av == "" else 0.7)
			_grip(ARM_L, -0.25, -0.25, -0.2)
		7:
			# يرفع إيد الساعة بس ويباوع عليها
			var c: float = fposmod(t, 6.0)
			wl = smoothstep(0.1, 0.8, c) * (1.0 - smoothstep(2.9, 3.7, c))
			l = Vector3(0.045, 1.20, 0.335)
			pl = Vector3(0.75, -0.75, -0.25)
			bend = 0.03 * wl
			nod = 0.34 * wl
			turn_h = 0.12 * wl + 0.3 * sin((c - 3.7) * 1.5) * smoothstep(3.7, 4.1, c) * (1.0 - smoothstep(5.4, 6.0, c))
			_watch()
			if wl > 0.3:
				_grip(ARM_L, 0.35, 0.45, -0.25)
		8:
			# الكف على الخصر من برّه، الصوابع لگدام
			wr = 1.0
			wl = smoothstep(3.0, 3.8, fposmod(t, 9.0)) * (1.0 - smoothstep(8.0, 8.8, fposmod(t, 9.0)))
			r = Vector3(-0.232, 1.075, -0.015)
			l = Vector3(0.232, 1.075, -0.015)
			pr = Vector3(-1.2, 0.05, -0.55)
			pl = Vector3(1.2, 0.05, -0.55)
			turn_h = 0.22 * sin(t * 0.55)
			_grip(ARM_R, 0.10, -0.10, -0.35)
			if wl > 0.3:
				_grip(ARM_L, 0.10, -0.10, -0.35)
		9:
			# ساعد فوگ ساعد، وكل كف على الإيد الثانية
			wl = 1.0
			wr = 1.0
			var fw: float = 0.012 if g == "f" else 0.0
			l = Vector3(-0.075, 1.235 + 0.004 * sin(t * 1.6), 0.245 + fw)
			r = Vector3(0.075, 1.165 + 0.004 * sin(t * 1.6), 0.200 + fw)
			pl = Vector3(0.8, -0.55, -0.05)
			pr = Vector3(-0.8, -0.55, -0.05)
			turn_h = 0.2 * sin(t * 0.5)
			nod = 0.05
			_grip(ARM_L, 0.45, 0.25, 0.15)
			_grip(ARM_R, 0.25, 0.20, 0.10)
		10:
			var c: float = fposmod(t, 7.0)
			var u: float = smoothstep(0.2, 1.6, c) * (1.0 - smoothstep(3.6, 4.8, c))
			wl = u
			wr = u
			l = Vector3(0.16, 1.98, 0.02)
			r = Vector3(-0.10, 1.94, 0.02)
			pl = Vector3(0.8, 0.4, -0.1)
			pr = Vector3(-0.8, 0.4, -0.1)
			bend = -0.16 * u
			nod = -0.22 * u
			tilt = 0.10 * sin(t * 1.3) * u
		11:
			var c: float = fposmod(t, 8.0)
			wr = smoothstep(0.2, 0.9, c) * (1.0 - smoothstep(6.4, 7.2, c))
			wl = smoothstep(3.4, 4.1, c) * (1.0 - smoothstep(6.4, 7.2, c))
			var dn: float = smoothstep(3.0, 3.9, c)
			r = Vector3(-0.10 + 0.05 * sin(t * 3.2), 1.70, 0.11 - 0.04 * cos(t * 3.2)).lerp(Vector3(-0.13, 1.02 + 0.03 * sin(t * 5.0), 0.17), dn)
			l = Vector3(0.13, 1.02 + 0.03 * sin(t * 5.0), 0.17)
			pr = Vector3(-0.8, 0.2, -0.1).lerp(pr, dn)
			nod = 0.10 * (1.0 - dn) + 0.34 * wl
		12:
			wr = 1.0
			pr = Vector3(-1.3, -2.0, 1.9)
			_grip(ARM_R, 0.18, 0.55, 0.25)
			wl = smoothstep(2.0, 2.6, fposmod(t, 6.0)) * (1.0 - smoothstep(4.6, 5.3, fposmod(t, 6.0)))
			l = Vector3(0.22 + 0.05 * sin(t * 3.0), 1.16 + 0.05 * sin(t * 2.3), 0.32)
			tilt = -0.10
			turn_h = 0.25 * sin(t * 0.7)
			nod = 0.06 + 0.05 * sin(t * 1.9)
		14:
			# يصور: الموبايل مرفوع گدام عيونه
			wr = 1.0
			pr = Vector3(-0.6, -1.0, -0.2)
			turn_h = 0.10 * sin(t * 0.6)
			_grip(ARM_R, 0.05, 1.05, 1.15 if av == "" else 0.7)
		13:
			var c: float = fposmod(t, 7.0)
			turn_h = 0.75 * smoothstep(0.3, 1.1, c) * (1.0 - smoothstep(2.4, 3.2, c)) - 0.75 * smoothstep(3.4, 4.2, c) * (1.0 - smoothstep(5.6, 6.5, c))
	pw = wr * w
	now_p = {}
	_twist(SPINE, Quaternion(Vector3.RIGHT, bend) * Quaternion(Vector3.UP, turn_h * 0.25) * Quaternion(Vector3.BACK, tilt), w)
	_twist(HEAD, Quaternion(Vector3.UP, turn_h * 0.8) * Quaternion(Vector3.RIGHT, nod) * Quaternion(Vector3.BACK, tilt * 0.8), w)
	var up: Vector3 = PH_UP
	var eye: Vector3 = PH_EYE
	var at: Vector3 = PHONE * s
	var hf: Vector3 = PH_HOLD
	if dance == 12:
		# على الأذن: مايل من الأذن للحلگ، ويتبع حركة الراس
		var hd: Transform3D = sk.get_bone_global_pose(HEAD)
		var bs: Basis = hd.basis.orthonormalized()
		at = sk.position + hd.origin + bs * (Vector3(-0.108, 0.045, 0.04) if g == "f" else Vector3(-0.098, 0.045, 0.035))
		up = (bs * Vector3(-0.10, 0.88, -0.46)).normalized()
		eye = bs * Vector3(1.0, 0.10, 0.16)
		eye = (eye - up * eye.dot(up)).normalized()
		hf = bs * Vector3(-0.05, 0.80, 0.62)
		hf = (hf - eye * hf.dot(eye)).normalized()
		r = (at - hf * 0.082 * hs - eye * 0.040 * hs) / s
	elif dance == 14:
		at = Vector3(-0.015, 1.57, 0.42) * s
		up = Vector3(0, 0.985, 0.171)
		eye = Vector3(0, 0.171, -0.985)
		hf = (hf - eye * hf.dot(eye)).normalized()
		r = (at - hf * 0.092 * hs - eye * 0.040 * hs) / s
	if wl > 0.01:
		_ik(ARM_L, l * s, l * s + pl, wl * w, false)
	if wr > 0.01:
		_ik(ARM_R, r * s, r * s + pr, wr * w, false)
	match dance:
		6, 12, 14:
			_palm(ARM_R, hf, eye, w)
			# مكان الموبايل بالنسبة للكف
			var hy: Vector3 = -(eye - hf * eye.dot(hf)).normalized()
			var hm := Basis(-hf, hy, (-hf).cross(hy)).transposed()
			mob_in = Transform3D(hm * Basis(up.cross(eye), up, eye), hm * (at - r * s))
			if dance == 6 and wl > 0.01:
				_palm(ARM_L, PH_TAP, -PH_EYE, wl * w)
		7:
			if wl > 0.01:
				_palm(ARM_L, Vector3(-0.88, 0.16, 0.10), Vector3(-0.1, -0.72, 0.62), wl * w)
		8:
			_palm(ARM_R, Vector3(0.30, -0.42, 0.86), Vector3(1, -0.05, -0.25), w)
			if wl > 0.01:
				_palm(ARM_L, Vector3(-0.30, -0.42, 0.86), Vector3(-1, -0.05, -0.25), wl * w)
		9:
			_palm(ARM_L, Vector3(-0.88, 0.34, -0.34), Vector3(-0.30, 0.05, -0.95), w)
			_palm(ARM_R, Vector3(0.90, 0.10, -0.42), Vector3(0.30, 0.10, -0.95), w)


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
		# إيد تمسك حافة الباب المفتوح، والثانية تروح للستيرن
		if k > 0.05 and k < 0.6:
			rail = [car * Vector3(sd * (w + 0.42), 0.98, seat.z + 0.50), car * Vector3(sd * (absf(seat.x) + 0.05), 0.98, seat.z + 0.50)]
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
		"carry":
			# شايل صندوق بإيديه الثنتين
			a = [true, true]
			ht[0] = Vector3(0.24, 1.10, 0.40) * s
			ht[1] = Vector3(-0.24, 1.10, 0.40) * s
		"hold", "holdwalk":
			a = [true, true]
			ht[0] = Vector3(0.05, 1.12, 0.47) * s
			ht[1] = Vector3(-0.06, 1.06, 0.30) * s
	if want == "drive" or want == "ride" or (want == "sit" and not pegs.is_empty()):
		if not grips.is_empty():
			_grip(ARM_L, 0.30, 0.45, 0.25)
			_grip(ARM_R, 0.30, 0.45, 0.25)
			a = [true, true]
			ht[0] = grips[0]
			ht[1] = grips[1]
		if lean != 0.0:
			sk.set_bone_pose_rotation(SPINE, sk.get_bone_pose_rotation(SPINE) * Quaternion(Vector3.RIGHT, lean))
			sk.set_bone_pose_rotation(HEAD, sk.get_bone_pose_rotation(HEAD) * Quaternion(Vector3.RIGHT, -lean * 0.75))
		if turn != 0.0:
			sk.set_bone_pose_rotation(HEAD, Quaternion(Vector3.UP, -turn * 0.35) * sk.get_bone_pose_rotation(HEAD))
			if want == "ride":
				# چتوفه تلحگ المقود حتى إيده توصل
				sk.set_bone_pose_rotation(SPINE, Quaternion(Vector3.UP, -turn * 0.30) * sk.get_bone_pose_rotation(SPINE))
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
		if hw[i] > 0.01 and hold2.size() > 2 and (want == "drive" or want == "ride") and reach == Vector3.INF and _rig():
			_hold(ARM_L if i == 0 else ARM_R, hold2[0], hold2[i + 1], Vector3(0.55 if i == 0 else -0.55, -0.75, -0.35), smoothstep(0.0, 1.0, hw[i]))
		elif hw[i] > 0.01:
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
