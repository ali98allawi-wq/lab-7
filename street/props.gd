extends RefCounted
# يقرا props.bin: المجسمات الجاهزة المخففة، ويركب خاماتها

var head: Dictionary = {}
var data: PackedByteArray
var done: Dictionary = {}
var mats: Dictionary = {}
var leafy: Shader


func _init() -> void:
	var f := FileAccess.open("res://props.bin", FileAccess.READ)
	var a: int = f.get_32()
	var b: int = f.get_32()
	var c: int = f.get_32()
	head = JSON.parse_string(f.get_buffer(a).get_string_from_utf8())
	data = f.get_buffer(b).decompress(c, FileAccess.COMPRESSION_DEFLATE)


func _mat(n: String) -> Material:
	if mats.has(n):
		return mats[n]
	var out: Material
	if n.begins_with("@"):
		var s := ShaderMaterial.new()
		s.shader = leafy
		s.set_shader_parameter("tex", load("res://tex/%s.png" % n.substr(1)))
		s.set_shader_parameter("sway", 0.05)
		s.set_shader_parameter("cut", 0.38)
		out = s
	else:
		var m := StandardMaterial3D.new()
		var p: String = "res://tex/p_" + n
		if n.ends_with("trunk") or n.ends_with("branches"):
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if n.ends_with("glass"):
			m.albedo_color = Color(0.75, 0.80, 0.82)
			m.roughness = 0.15
			m.metallic_specular = 0.6
		elif ResourceLoader.exists(p + ".jpg"):
			m.albedo_texture = load(p + ".jpg")
			if ResourceLoader.exists(p + "_n.jpg"):
				m.normal_enabled = true
				m.normal_texture = load(p + "_n.jpg")
			if ResourceLoader.exists(p + "_r.jpg"):
				var r: Texture2D = load(p + "_r.jpg")
				m.roughness_texture = r
				m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
				m.metallic = 1.0
				m.metallic_texture = r
				m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		else:
			m.albedo_color = Color(0.9, 0.88, 0.8)
		out = m
	mats[n] = out
	return out


# far: 1 = الأوراق والساق بس، للشجر البعيد
func mesh(n: String, far: int = 0) -> ArrayMesh:
	var key: String = n + str(far)
	if done.has(key):
		return done[key]
	var am := ArrayMesh.new()
	for q in head[n]:
		var mn: String = q["m"]
		if far == 1 and mn.ends_with("branches"):
			continue
		var o: int = int(q["o"])
		var nv: int = int(q["nv"])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = data.slice(o, o + nv * 12).to_vector3_array()
		o += nv * 12
		a[Mesh.ARRAY_NORMAL] = data.slice(o, o + nv * 12).to_vector3_array()
		o += nv * 12
		a[Mesh.ARRAY_TEX_UV] = data.slice(o, o + nv * 8).to_vector2_array()
		o += nv * 8
		if q["c"]:
			a[Mesh.ARRAY_COLOR] = data.slice(o, o + nv * 16).to_color_array()
			o += nv * 16
		a[Mesh.ARRAY_INDEX] = data.slice(o, o + int(q["nt"]) * 12).to_int32_array()
		if not mn.begins_with("@"):
			var t := ArrayMesh.new()
			t.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var st := SurfaceTool.new()
			st.create_from(t, 0)
			st.generate_tangents()
			a = st.commit_to_arrays()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(am.get_surface_count() - 1, _mat(mn))
	done[key] = am
	return am
