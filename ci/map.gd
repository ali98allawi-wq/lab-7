extends SceneTree
# صورة المدينة من فوگ للخريطة: قطع 280 متر، كل متر 1.6 نقطة

const T := 280.0
var g: Node


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func _run() -> void:
	await create_timer(0.2).timeout
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(2)
	g.hour = 13.5
	await create_timer(1.5).timeout
	# نوگف اللعبة حتى ما يرجع الضباب ولا الناس
	g.set_process(false)
	g.set_physics_process(false)
	g.env.fog_enabled = false
	g.env.ambient_light_energy = 0.62
	var keep: Array = [g.city.root, g.sun, g.sv]
	for n in g.city.detail_nodes + g.city.cell_nodes:
		n.visibility_range_end = 0.0
	for n in g.get_children():
		if n is Node3D and not keep.has(n) and n != g.city.root.get_parent():
			n.visible = false
	g.sun.shadow_enabled = true
	g.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	g.sun.directional_shadow_max_distance = 460.0
	g.sun.light_energy = 0.85
	g.sun.look_at_from_position(Vector3(-6, 11, -5), Vector3.ZERO, Vector3.UP)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	g.sv.msaa_3d = Viewport.MSAA_4X
	g.sv.size = Vector2i(448, 448)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = T
	c.near = 1.0
	c.far = 300.0
	g.sv.add_child(c)
	c.make_current()
	var w: float = g.city.WX
	var h: float = g.city.WZ
	var nx: int = ceili(w / T)
	var nz: int = ceili(h / T)
	var img := Image.create_empty(nx * 448, nz * 448, false, Image.FORMAT_RGB8)
	for i in nx:
		for j in nz:
			c.look_at_from_position(Vector3((i + 0.5) * T, 240.0, (j + 0.5) * T), Vector3((i + 0.5) * T, 0.0, (j + 0.5) * T), Vector3(0, 0, -1))
			for k in 3:
				await process_frame
			var p: Image = g.sv.get_texture().get_image()
			p.convert(Image.FORMAT_RGB8)
			img.blit_rect(p, Rect2i(0, 0, 448, 448), Vector2i(i * 448, j * 448))
	img = img.get_region(Rect2i(0, 0, int(w * 1.6), int(h * 1.6)))
	img.save_png("shots/map.png")
	print("MAP DONE ", img.get_size())
	quit()
