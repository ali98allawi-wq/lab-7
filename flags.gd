extends RefCounted
# العلم العراقي: يرفرف بالهواء. الصورة مدمجة بالكود حتى توصل ويه التحديث

const PNG := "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"
const SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float side = 1.0;
uniform float power = 1.0;
void vertex() {
	float k = UV.x;
	float s = TIME * 4.2 + MODEL_MATRIX[3].x * 0.7;
	float w = sin(k * 7.0 - s) * 0.09 + sin(k * 13.0 - s * 1.7 + UV.y * 3.0) * 0.035;
	VERTEX.z += w * k * power * 3.0;
	VERTEX.y -= k * k * 0.12 * power;
	NORMAL = normalize(vec3(-cos(k * 7.0 - s) * 0.55 * k, 0.0, 1.0));
}
void fragment() {
	ALBEDO = texture(tex, vec2(FRONT_FACING ? UV.x : 1.0 - UV.x, UV.y)).rgb;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.12;
}
"

var tex: ImageTexture
var mats: Dictionary = {}


func _init() -> void:
	var img := Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(PNG))
	img.convert(Image.FORMAT_RGB8)
	img.generate_mipmaps()
	tex = ImageTexture.create_from_image(img)


func _mat(power: float) -> ShaderMaterial:
	if not mats.has(power):
		var sh := Shader.new()
		sh.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("power", power)
		mats[power] = m
	return mats[power]


# قماش العلم: يبدأ من السارية ويمتد. w العرض
func cloth(w: float, power: float, seg: int = 14) -> MeshInstance3D:
	var h: float = w * 2.0 / 3.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		for j in 4:
			var u0: float = float(i) / seg
			var u1: float = float(i + 1) / seg
			var v0: float = j / 4.0
			var v1: float = (j + 1) / 4.0
			for q in [[u0, v0], [u1, v0], [u1, v1], [u0, v0], [u1, v1], [u0, v1]]:
				st.set_uv(Vector2(q[0], q[1]))
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(q[0] * w, -q[1] * h, 0))
	st.set_material(_mat(power))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.extra_cull_margin = w
	return mi
