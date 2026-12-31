extends SceneTree
const Man = preload("res://man.gd")
var W: Node3D
func look(b: String, top: String) -> Dictionary:
	var f: bool = b.begins_with("f")
	return {"mh": {"b": b, "skin": "m1" if not f else "f1", "hair": "short01" if not f else "long01", "hc": "17120f", "brow": "eyebrow001", "eye": "brown", "beard": "", "face": {}, "top": top, "topc": "2f6fb0", "bot": "male_casualsuit04_bot" if not f else "female_casualsuit01_bot", "botc": "3b4a66", "shoes": "shoes01"}, "g": b.left(1), "av": "", "skin": "cf9a72", "shirt": "1f7fd1", "pants": "2c3a42", "cover": "none", "hair": "fade", "hairc": "231815", "beard": "none", "beardc": "231815", "mus": "none", "musc": "231815", "glass": "none", "coverc": ""}
func _initialize() -> void:
	go()
func go() -> void:
	W = Node3D.new(); root.add_child(W)
	RenderingServer.global_shader_parameter_set("night", 0.0)
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color("9fb3c4"); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color.WHITE; we.environment.ambient_light_energy = 0.55; W.add_child(we)
	var s := DirectionalLight3D.new(); s.rotation = Vector3(-0.8, 0.7, 0); W.add_child(s)
	var fl := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = WorldBoundaryShape3D.new(); fl.add_child(cs); W.add_child(fl)
	var tag: String = OS.get_environment("TAG")
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.1; W.add_child(cam)
	for bd in OS.get_environment("BODY").split(","):
		var m: Man = Man.new(); W.add_child(m)
		m.sync = true
		m.setup(look(bd, "male_casualsuit04_top" if bd[0] == "m" else "female_casualsuit01_top"), 0)
		m.ready_up()
		for i in 200:
			await process_frame
			if m.mi.mesh != null: break
		print(bd, " mesh ", m.mi.mesh != null, " rest clav ", m.rest[6], m.rest[7], " chest ", m.rest[3])
		m.set_process(false)
		for k in OS.get_environment("ACTS").split(","):
			m.act_on = ""; m.lock = ""; m.vel = {"walk": 1.4, "jog": 3.0, "run": 5.5}.get(k, 0.0)
			m.want = "walk"
			if k == "idle": m.state("stop")
			elif k in ["walk", "jog", "run"]: m.state("walk")
			elif k.begins_with("sit"):
				m.state("stop"); m.act("sit_m"); m.bench_on = true; m.bench_h = 0.51; m.bench_to = m.global_position; m.bench_y = m.yaw
			var o: Array = []; var mn: Array = [999.0,999.0,999.0,999.0,999.0]; var mx: Array = [-999.0,-999.0,-999.0,-999.0,-999.0]
			for i in 240:
				if m.act_on != "": m.act_step(false)
				if k in ["walk", "jog", "run"]: m.global_position.z += m.vel / 60.0
				m.step(1.0 / 60.0)
				if i > 120:
					var c: Transform3D = m.sk.get_bone_global_pose(3); var p: Transform3D = m.sk.get_bone_global_pose(0)
					var sl: Vector3 = m.sk.get_bone_global_pose(7).origin; var sr: Vector3 = m.sk.get_bone_global_pose(15).origin; var nk: Vector3 = m.sk.get_bone_global_pose(4).origin
					var ax: Vector3 = sl - sr
					var v: Array = [rad_to_deg(atan2(-ax.z, ax.x)), rad_to_deg(atan2(ax.y, ax.x)), rad_to_deg(c.basis.get_euler(EULER_ORDER_YXZ).y), (nk.y - (sl.y + sr.y) / 2.0) * 100.0, m.sk.get_bone_global_pose(9).origin.x * 100.0]
					for z in 5: mn[z] = minf(mn[z], v[z]); mx[z] = maxf(mx[z], v[z])
				if i >= 180 and i % 8 == 0 and i < 228:
					for vw in 2:
						var a: float = [0.0, PI / 2.0][vw]
						cam.global_position = m.global_position + Vector3(sin(a) * 5.0, 0.95, cos(a) * 5.0); cam.look_at(m.global_position + Vector3(0, 0.95, 0))
						await process_frame; await process_frame
						root.get_texture().get_image().save_png("res://shots/%s_%s_%s_%d_%d.png" % [tag, bd, k, vw, (i - 184) / 8])
			print("%s %-5s clip %s shoulderYaw %.0f..%.0f tilt %.0f..%.0f chestYaw %.0f..%.0f neckAboveShoulder %.1f..%.1f handLx %.0f..%.0f" % [bd, k, m.clip, mn[0], mx[0], mn[1], mx[1], mn[2], mx[2], mn[3], mx[3], mn[4], mx[4]])
			if k == "walk":
				var an: Animation = m.ap.get_animation(m.clip)
				for b in [0, 1, 2, 3, 4, 6, 7, 14, 15]:
					var t: int = an.find_track(NodePath("Sk:" + m.sk.get_bone_name(b)), Animation.TYPE_ROTATION_3D)
					var l0 := Vector3.ONE * 999.0; var l1 := -l0
					for f in 40:
						var e: Vector3 = an.rotation_track_interpolate(t, an.length * f / 40.0).get_euler() * 180.0 / PI; l0 = l0.min(e); l1 = l1.max(e)
					print("   bone ", b, " ", m.sk.get_bone_name(b), " ", l0.round(), " ", l1.round())
		m.queue_free()
	quit()
