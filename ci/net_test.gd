extends SceneTree
# لاعبين اثنين: واحد يفتح غرفة والثاني يلگاها ويدخل

var g: Node


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run(OS.get_cmdline_user_args().has("host"))


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run(is_host: bool) -> void:
	await wait(0.3)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.close_dialog()
	g.pname = "حويدر" if is_host else "علي"
	g.set_quality(0)
	if is_host:
		g.garage[0]["k"] = "suv"
		g.garage[0]["c"] = "1f7fd1"
		g.garage[0]["m"]["h"] = 3
		g._make_car()
		g.open_settings()
		g.net.host()
		var t: float = 0.0
		while g.net.players.is_empty() and t < 60.0:
			await wait(0.2)
			t += 0.2
		g.close_dialog()
		g._toggle_car()
		g.hour = 17.0
		for i in 60:
			g.car_z += 0.25
			g.v = 5.0
			await wait(0.1)
		g.v = 0.0
		await wait(12)
	else:
		await wait(2)
		g.open_settings()
		g.net.search()
		var t: float = 0.0
		while g.net.rooms.is_empty() and t < 40.0:
			await wait(0.2)
			t += 0.2
		print("ROOMS ", g.net.rooms)
		await wait(0.3)
		root.get_texture().get_image().save_jpg("shots/n1_rooms.jpg", 0.85)
		if g.net.rooms.is_empty():
			quit()
			return
		g.net.join(g.net.rooms.keys()[0])
		while g.net.players.is_empty() and t < 60.0:
			await wait(0.2)
			t += 0.2
		await wait(1.0)
		root.get_texture().get_image().save_jpg("shots/n2_joined.jpg", 0.85)
		g.close_dialog()
		g.me_x += 3.0
		await wait(8.0)
		var id: int = g.net.players.keys()[0]
		var w: Vector2 = g.net.where(id)
		g.me_x = w.x - 1.5
		g.me_z = w.y - 9.0
		g.cam_h = 0.0
		g.me_h = 0.0
		await wait(1.0)
		root.get_texture().get_image().save_jpg("shots/n3_friend.jpg", 0.85)
		g.open_map()
		await wait(0.5)
		root.get_texture().get_image().save_jpg("shots/n4_map.jpg", 0.85)
		print("NET OK name=", g.net.players[id]["n"], " pos=", w, " hour=", g.hour)
	quit()
