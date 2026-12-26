extends SceneTree
var F
func newmask(w: Dictionary) -> Array:
	var b: String = w["b"]; var g: String = b.left(1)
	var hid := PackedByteArray(); hid.resize(int(F.H["p"]["skin"]["nv"]))
	var jb: Vector3 = F._joint(F.bones(b), 5); var hd: Array = F.H["hd"][g]
	var dh: Vector3 = jb - F._joint(F.bones(g + "0"), 5)
	var a: Array = F._arrays(F.H["p"]["skin"], "skin", w, 0, hid, dh, 99.0)
	var v: PackedVector3Array = a[0]; var n: PackedVector3Array = a[1]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ey: float = jb.y + float(hd[0]); var fz: float = jb.z + float(hd[1])
	print(b, " ey ", ey, " jb ", jb, " hd ", hd)
	# دمج الرؤوس المتطابقة للتنعيم
	var id := {}; var mp := PackedInt32Array(); mp.resize(v.size()); var P := []; var N := []
	for i in v.size():
		if absf(v[i].x) > 0.13 or v[i].y < jb.y - 0.125 or v[i].y > ey + 0.02: mp[i] = -1; continue
		var k := Vector3i(v[i] * 20000.0)
		if not id.has(k): id[k] = P.size(); P.append(v[i]); N.append(n[i])
		mp[i] = id[k]
	var T := []
	for i in range(0, ix.size(), 3):
		var q := [mp[ix[i]], mp[ix[i + 1]], mp[ix[i + 2]]]
		if q[0] < 0 or q[1] < 0 or q[2] < 0: continue
		var c: Vector3 = (P[q[0]] + P[q[1]] + P[q[2]]) / 3.0
		if c.z < jb.z - 0.03 or absf(c.x) > 0.078 + 0.02 * absf(float(w["face"].get("headWidth", 0.0))): continue
		T.append(q)
	var nb := []; nb.resize(P.size())
	for i in P.size(): nb[i] = {}
	for t in T:
		for j in 3: nb[t[j]][t[(j + 1) % 3]] = 1; nb[t[j]][t[(j + 2) % 3]] = 1
	var cy: float = 9.0
	for i in P.size():
		if P[i].z > fz - 0.034 and absf(P[i].x) < 0.012: cy = minf(cy, P[i].y)
	# قالب: من وسط الراس نرمي خطوط للخارج، وناخذ أبعد نقطة من الجلد
	var NC := 45; var NR := 17; var zc: float = jb.z + 0.012
	var am: float = deg_to_rad(86.0)
	var R := []; var Y := []
	for c in NC:
		var th: float = lerpf(-am, am, float(c) / (NC - 1)); var f: float = absf(th) / am
		var dir := Vector3(sin(th), 0, cos(th))
		var top: float = ey - 0.021 - 0.034 * f * f + 0.005 * exp(-pow(th / 0.16, 2.0))
		var bot: float = cy + 0.004 + 0.052 * pow(f, 1.6)
		var col := []; var ys := []
		for r in NR:
			var y: float = lerpf(top, bot, float(r) / (NR - 1)); var best: float = 0.0
			var o := Vector3(0, y, zc)
			for t in T:
				var a0: Vector3 = P[t[0]]; var b0: Vector3 = P[t[1]]; var c0: Vector3 = P[t[2]]
				if minf(a0.y, minf(b0.y, c0.y)) > y or maxf(a0.y, maxf(b0.y, c0.y)) < y: continue
				var h = Geometry3D.ray_intersects_triangle(o, dir, a0, b0, c0)
				if h != null: best = maxf(best, (h - o).length())
			col.append(best); ys.append(y)
		for p0 in P:
			var pr := Vector2(p0.x, p0.z - zc); var an: float = atan2(pr.x, pr.y)
			if absf(an - th) > am / (NC - 1) * 2.0: continue
			for r in NR:
				if absf(ys[r] - p0.y) <= (top - bot) / (NR - 1) * 1.05: col[r] = maxf(col[r], pr.length())
		for r in NR:
			if col[r] < 0.02: col[r] = col[r - 1] if r > 0 else 0.07
		# القماش مشدود من فوگ لجوّه: الغلاف المحدب للعمود
		var hu := col.duplicate()
		for r in NR:
			for a1 in range(0, r):
				for b1 in range(r + 1, NR):
					hu[r] = maxf(hu[r], lerpf(col[a1], col[b1], float(r - a1) / (b1 - a1)))
		R.append(hu); Y.append(ys)
	var W0 := R.duplicate(true)
	for c in NC:
		for r in NR:
			for q in [-1, 1]:
				if c + q >= 0 and c + q < NC: R[c][r] = maxf(R[c][r], W0[c + q][r] - 0.0008)
	W0 = R.duplicate(true)
	for it in 5:
		var R2 := R.duplicate(true)
		for c in NC:
			for r in NR:
				var m: float = 0.0; var k2: float = 0.0
				for q in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
					var c2: int = c + q[0]; var r2: int = r + q[1]
					if c2 >= 0 and c2 < NC and r2 >= 0 and r2 < NR: m += R[c2][r2]; k2 += 1.0
				R2[c][r] = maxf(W0[c][r], lerpf(R[c][r], m / k2, 0.5))
		R = R2
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	var NX: int = NR + 2
	for c in NC:
		var th: float = lerpf(-am, am, float(c) / (NC - 1))
		for r in NX:
			var rr: float = R[c][mini(r, NR - 1)] + 0.0040; var y: float = Y[c][mini(r, NR - 1)]
			if r == NR: rr -= 0.010; y -= 0.007
			if r == NR + 1: rr -= 0.028; y -= 0.008
			st.set_color(Color(0.6 if r in [0] else 1.0, 0, 0)); st.add_vertex(Vector3(sin(th) * rr, y, zc + cos(th) * rr))
	for c in NC - 1:
		for r in NX - 1:
			var a1: int = c * NX + r; var b1: int = a1 + NX
			for q in [a1, a1 + 1, b1, b1, a1 + 1, b1 + 1]: st.add_index(q)
	st.generate_normals()
	return [st.commit(), jb]
func _init(): go()
func go():
	F = load("res://folk.gd"); F.ok(); print(F.H["p"].keys().filter(func(k): return "mask" in k), F.H["hd"])
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode cull_disabled; uniform vec4 c:source_color; varying float e; void vertex(){e=COLOR.r;} void fragment(){ if(e<0.5) discard; ALBEDO=c.rgb*(e<0.62?0.8:1.0); ROUGHNESS=.85; SPECULAR=.2;  }"
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = 1; env.environment.background_color = Color("2a3038"); env.environment.ambient_light_source = 2; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.5; root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 30, 0); sun.light_energy = 1.0; root.add_child(sun)
	var cam := Camera3D.new(); cam.fov = 22; root.add_child(cam)
	var W := [F.anyone(1), F.anyone(4), {}, {}]
	var base: Dictionary = {"b":"m0","skin":"m1","hair":"short04","hc":"17120f","brow":"eyebrow001","eye":"brown","beard":"","must":false,"face":{},"top":"male_casualsuit05_top","bot":"male_casualsuit04_bot","shoes":"shoes04"}
	var gb: Dictionary = {"b":"f0","skin":"f1","hair":"long01","hc":"17120f","brow":"eyebrow008","eye":"brown","beard":"","must":false,"face":{},"top":"toigo_fisherman_sweater","bot":"toigo_wool_pants","shoes":"shoes02"}
	var fat := base.duplicate(true); fat["face"] = {"headWidth":1.0,"chinWidth":1.0,"noseLength":0.9,"lips":1.0}
	var thin := gb.duplicate(true); thin["face"] = {"headWidth":-1.0,"headLength":1.0,"chinWidth":-1.0,"noseLength":1.0}
	var im: Image = null
	var c := 0
	for w in [base, fat, gb, thin]:
		for mode in 2:
			for yaw in [0.35, 1.35]:
				var h := Node3D.new(); root.add_child(h)
				var u: Dictionary = w.duplicate(true)
				if mode == 0: u["mask"] = "mask_blue"
				var m := MeshInstance3D.new(); m.mesh = F.mesh(u, 0, true); h.add_child(m)
				var r := newmask(w)
				if mode == 1:
					var q := MeshInstance3D.new(); q.mesh = r[0]; var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("c", Color("23262b")); q.material_override = mt; h.add_child(q)
				var j: Vector3 = r[1] + Vector3(0, 0.05, 0.02)
				cam.look_at_from_position(j + Vector3(sin(yaw), 0.02, cos(yaw)) * 1.0, j)
				for z in 4: await process_frame
				var g: Image = root.get_texture().get_image(); g.convert(Image.FORMAT_RGB8)
				if im == null: im = Image.create(g.get_width() * 4, g.get_height() * 4, false, Image.FORMAT_RGB8)
				im.blit_rect(g, Rect2i(0, 0, g.get_width(), g.get_height()), Vector2i((c % 4) * g.get_width(), (c / 4) * g.get_height())); c += 1
				h.queue_free()
	im.save_jpg("/tmp/mask.jpg"); quit()
