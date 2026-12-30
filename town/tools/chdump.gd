extends SceneTree
# شخصياتنا مثل ما تطلع باللعبة إلى ملفات يفتحها بلندر
func _init() -> void:
	var F = load("res://folk.gd")
	F.ok()
	var L: Dictionary = {
		"ali": {"b": "m0", "g": "m", "skin": "m1", "hair": "short04", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "stub", "face": {}, "top": "male_casualsuit04_top", "topc": "", "bot": "male_casualsuit04_bot", "botc": "", "shoes": "shoes01", "me": true},
		"sara": {"b": "f0", "g": "f", "skin": "f1", "hair": "long01", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": "toigo_fisherman_sweater", "topc": "", "bot": "female_casualsuit01_bot", "botc": "", "shoes": "shoes01", "me": true},
		"dish": {"b": "m1", "g": "m", "skin": "m2", "hair": "short04", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "full", "face": {}, "top": "dish", "topc": "", "bot": "", "botc": "", "shoes": "shoes05", "me": true},
		"suit": {"b": "m2", "g": "m", "skin": "m3", "hair": "short02", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": "male_elegantsuit01_top", "topc": "", "bot": "male_elegantsuit01_bot", "botc": "", "shoes": "shoes05", "me": true}}
	for n in L:
		var w: Dictionary = L[n]
		var r: Dictionary = F._work(w, 0)
		var f := FileAccess.open("/tmp/ch/%s.bin" % n, FileAccess.WRITE)
		var h: Array = []
		var o: Array = []
		for q in r["l"]:
			var a: Array = q[0]
			var t: String = str(q[2]) if q[2] is String else ""
			h.append([q[1][0], q[1][1], t, a[0].size(), a[Mesh.ARRAY_INDEX].size(), q[3]["slot"], q[3]["cut"], float(q[3].get("lum", 1.0)), a[Mesh.ARRAY_BONES].size() / a[0].size()])
			o.append(a)
			if t != "":
				var x: Texture2D = F._tex(t, 0)
				var im: Image = x.get_image() if x != null else null
				if im != null:
					if im.is_compressed():
						im.decompress()
					im.save_png("/tmp/ch/%s.png" % t.replace("/", "_"))
				else:
					print("NOTEX ", t)
		if n == "dish":
			var no := PackedByteArray()
			no.resize(int(F.H["p"]["skin"]["nv"]))
			var a: Array = F._arrays(F.H["p"]["skin"], "skin", w, 0, no, Vector3.ZERO, 99.0)
			var g := FileAccess.open("/tmp/ch/dish_body.bin", FileAccess.WRITE)
			g.store_32(a[0].size())
			g.store_32(a[Mesh.ARRAY_INDEX].size())
			g.store_buffer(a[0].to_byte_array())
			g.store_buffer(PackedInt32Array(a[Mesh.ARRAY_BONES]).to_byte_array())
			g.store_buffer(PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]).to_byte_array())
			g.store_buffer(PackedInt32Array(a[Mesh.ARRAY_INDEX]).to_byte_array())
		var b: Array = F.bones(w["b"])
		var jt: Array = []
		for i in b.size():
			var p: Vector3 = F._joint(b, i)
			jt.append([b[i][0], int(b[i][1]), p.x, p.y, p.z])
		var js: PackedByteArray = JSON.stringify({"s": h, "b": jt}).to_utf8_buffer()
		f.store_32(js.size())
		f.store_buffer(js)
		for a in o:
			f.store_buffer(a[0].to_byte_array())
			f.store_buffer(a[Mesh.ARRAY_TEX_UV].to_byte_array())
			f.store_buffer(PackedInt32Array(a[Mesh.ARRAY_BONES]).to_byte_array())
			f.store_buffer(PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]).to_byte_array())
			f.store_buffer(PackedInt32Array(a[Mesh.ARRAY_INDEX]).to_byte_array())
		print("OK ", n, " ", h)
	quit()
