extends SceneTree
# مقارنة ثقل النسخ: عدد أوامر الرسم والمثلثات والذاكرة بنفس الأماكن وبكل جودة

var g: Node


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	var t0: int = Time.get_ticks_msec()
	await wait(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	print("PERF load ms ", Time.get_ticks_msec() - t0, " mem MB ", OS.get_static_memory_usage() / 1048576, " video MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	g.made = true
	g._begin()
	g.auto_q = false
	var food: Dictionary = {}
	var home: Dictionary = g.city.places[0]
	var show: Dictionary = {}
	for p in g.city.places:
		if p["id"] == "food":
			food = p
		if p["id"] == "show1":
			show = p
	var mq := Vector2(show["x"], show["door"]["z"])
	var wd: Variant = g.city.get("d")
	if wd is Dictionary and wd.has("mosque"):
		mq = Vector2(float(wd["mosque"][0]), float(wd["mosque"][1]) - 43.0)
	elif g.get("feast") != null and g.feast.get("o0") != null:
		mq = Vector2(g.feast.o0.x, g.feast.o0.z)
	for q in 3:
		g.set_quality(q)
		for s in [["street", home["x"] + 60.0, home["rz"] + 3.4, PI / 2.0, true], ["center", home["x"] - 60.0, home["rz"] - 3.4, -PI / 2.0, true], ["food", food["x"], food["door"]["z"] - 3.0, PI, false], ["lot", show["x"], show["door"]["z"] + 26.0, PI, false], ["mosque", mq.x, mq.y + 26.0, PI, false], ["hill", 1850.0, 400.0, 0.0, false]]:
			if g.get("feast") != null:
				# أثقل حالة: الكل يهوس
				g.music.on = s[0] == "mosque"
				g.music.dj = g.music.on
			g.in_car = s[4]
			g.car_x = s[1]
			g.car_z = s[2]
			g.car_h = s[3]
			g.me_x = s[1]
			g.me_z = s[2]
			g.me_h = s[3]
			g.cam_h = s[3]
			g.v = 0.0
			await wait(7.0)
			var d: float = 0.0
			var p: float = 0.0
			var c: int = 0
			var t1: int = Time.get_ticks_usec()
			for k in 40:
				await process_frame
				d += RenderingServer.viewport_get_render_info(g.sv.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
				p += RenderingServer.viewport_get_render_info(g.sv.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
				c += 1
			var ms: float = (Time.get_ticks_usec() - t1) / 1000.0 / c
			print("PERF q%d %-7s draws %d  tris %dk  frame %.1f ms  script %.1f ms" % [q, s[0], int(d / c), int(p / c / 1000.0), ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	print("PERF mem MB ", OS.get_static_memory_usage() / 1048576, " video MB ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	print("PERF DONE")
	quit()
