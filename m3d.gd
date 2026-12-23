extends RefCounted
# يقرأ ملفات المجسمات الجاهزة (art/*.m3d) ويحوّلها لمجسمات بدون استيراد

const DIRS := ["res://art/", "user://art/"]
static var heads: Dictionary = {}
static var packs: Dictionary = {}
static var open_name: String = ""
static var open_blob := PackedByteArray()


static func path(n: String) -> String:
	for d in DIRS:
		if FileAccess.file_exists(d + n + ".m3d"):
			return d + n + ".m3d"
	return ""


static func has(n: String) -> bool:
	return path(n) != ""


static func head(n: String) -> Dictionary:
	if heads.has(n):
		return heads[n]
	var f := FileAccess.open(path(n), FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "M3D1":
		push_error("m3d missing " + n)
		return {}
	var hl: int = f.get_32()
	var zl: int = f.get_32()
	var rl: int = f.get_32()
	var h: Dictionary = JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	packs[n] = [f.get_buffer(zl), rl]
	heads[n] = h
	return h


static func blob(n: String) -> PackedByteArray:
	if open_name != n:
		head(n)
		open_blob = packs[n][0].decompress(packs[n][1], FileAccess.COMPRESSION_DEFLATE)
		open_name = n
	return open_blob


static func let_go() -> void:
	open_name = ""
	open_blob = PackedByteArray()


# r: {nv, ni, o}. bones = مجسم بعظام
static func arrays(n: String, r: Dictionary, bones: bool) -> Array:
	var b: PackedByteArray = blob(n)
	var nv: int = int(r["nv"])
	var o: int = int(r["o"])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(o, o + nv * 12).to_vector3_array()
	o += nv * 12
	a[Mesh.ARRAY_COLOR] = b.slice(o, o + nv * 16).to_color_array()
	o += nv * 16
	if bones:
		a[Mesh.ARRAY_BONES] = b.slice(o, o + nv * 16).to_int32_array()
		o += nv * 16
		a[Mesh.ARRAY_WEIGHTS] = b.slice(o, o + nv * 16).to_float32_array()
		o += nv * 16
	else:
		a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + nv * 8).to_vector2_array()
		o += nv * 8
	a[Mesh.ARRAY_INDEX] = b.slice(o, o + int(r["ni"]) * 4).to_int32_array()
	return a
