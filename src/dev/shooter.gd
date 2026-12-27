class_name Shooter
extends Node
## Takes pictures of the running game from the command line, so a change can be judged by eye:
##   godot --path . -- --shot=/tmp/a.png --cam=x,y,z,lookx,looky,lookz --fov=30 --after=2.0
## Several shots: separate them with ";" in --shots, each "file|x,y,z,lx,ly,lz|fov|seconds".

static func wanted() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			return true
	return false


func run(world: Node) -> void:
	var list := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			list = a.trim_prefix("--shots=")
	var cam := Camera3D.new()
	cam.far = 500.0
	world.add_child(cam)
	cam.make_current()
	for one in list.split(";", false):
		var part := one.split("|")
		var f := part[1].split_floats(",")
		cam.global_position = Vector3(f[0], f[1], f[2])
		cam.look_at(Vector3(f[3], f[4], f[5]))
		cam.fov = float(part[2])
		var from := Vector3(f[3], f[4], f[5])
		RenderingServer.global_shader_parameter_set("hero", Vector4(from.x, from.y, from.z, 0))
		world.look.clock = float(part[3])
		world.look.from_above = 1.0 if f[1] > 14.0 else 0.0
		RenderingServer.global_shader_parameter_set("open_view", Vector4(40, 56, 34, 38) if f[1] > 14.0 else Vector4(2, 6, 0.6, 1.6))
		world.settle(Vector2(f[3], f[5]))
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_msec()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("%s: %d ms a frame, %d triangles, %d draws" % [part[0], Time.get_ticks_msec() - t0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(part[0])
	get_tree().quit()
