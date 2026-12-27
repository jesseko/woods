extends Place
## Cube Pond: a block of crystal full of blossom, rooted in a lily pond, with people on the bank.

const VIOLET := Color(0.62, 0.45, 1.0)
const BLUE := Color(0.32, 0.45, 1.0)
const LILAC := Color(0.86, 0.60, 0.98)
const R := 17.0


func _init() -> void:
	title = "Cube Pond"
	center = Vector2(68, 94)
	radius = 31.0
	air = Color(0.10, 0.09, 0.20)
	air_amount = 0.36
	ambient = Color(0.11, 0.11, 0.18)


func _shore(a: float) -> float:
	return R + 1.8 * sin(a * 3.0 + 0.6) + 1.0 * sin(a * 5.0)


func lay() -> void:
	land.wear_disc(center, 25.0, 0.6)
	land.each(center, 22.0, func(at: int, x: float, z: float):
		var q := Vector2(x, z) - center
		var d := q.length() - _shore(q.angle())
		if d < 1.0:
			land.base[at] = lerpf(-1.6, land.base[at], smoothstep(-2.5, 1.0, d))
			land.floor_y[at] = land.base[at]
		if d < -0.4:
			land.solid[at] = 1)


func build() -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/water.gdshader")
	water.render_priority = -105
	water.set_shader_parameter("deep", Color(0.05, 0.10, 0.20))
	water.set_shader_parameter("mirror", 1.1)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(46, 46)
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.material_override = water
	node.position = Vector3(center.x, -0.28, center.y)
	add_child(node)
	var k := kit()
	# the cube, standing on its roots
	var mid := Vector3(center.x, 4.6, center.y)
	var cube := MeshInstance3D.new()
	var box := BoxMesh.new()
	cube.mesh = box
	cube.scale = Vector3.ONE * 6.4
	cube.position = mid
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/crystal.gdshader")
	cube.material_override = glass
	add_child(cube)
	var blocks: Array[MeshInstance3D] = [cube]
	for j in 7:  # offset slabs, so it is not a plain box
		var slab := cube.duplicate() as MeshInstance3D
		var s := rng.randf_range(1.0, 2.6)
		slab.scale = Vector3(s, rng.randf_range(0.5, 1.4), s)
		slab.position = mid + Vector3([-1, 1, 0, 1, -1, 0, 1][j] * 2.0, 3.2 if j < 5 else -3.2, [-1, -1, 1, 1, 0, 0, 0][j] * 2.0)
		add_child(slab)
		blocks.append(slab)
	# its reflection: the same blocks upside down under the surface, dimmer
	var under := glass.duplicate() as ShaderMaterial
	under.shader = under.shader.duplicate()
	under.shader.code = under.shader.code.replace("cull_disabled;", "cull_disabled, depth_test_disabled;").replace("* through_mist(vp)", "* through_mist(vp) * 0.30")
	for block in blocks:
		var twin := block.duplicate() as MeshInstance3D
		twin.position.y = -0.56 - block.position.y
		twin.scale.y *= -1.0
		twin.material_override = under
		add_child(twin)
	for j in 5:
		world.forest.plant("blossom2", mid + Vector3(rng.randf_range(-1.4, 1.4), -2.6 + j * 0.45, rng.randf_range(-1.4, 1.4)), 0.42 + 0.06 * j, Color(3.0, 2.0, 2.9))
	world.forest.plant("roots", Vector3(center.x, 1.7, center.y), 0.52)
	sparks.bulb(mid, VIOLET, 0.55, 9.0, LightField.BREATHE, 0.0)
	sparks.cloud(Sparks.CLOUD, mid, LILAC, 1.4, 2.8, 2.8, 1)
	lights.lamp(center, 15.0, Color(0.55, 0.60, 1.0), 1.0, LightField.BREATHE, 1.2, 22.0)
	lights.lamp(center + Vector2(4, 4), 8.0, Color(0.45, 0.72, 1.0), 1.4, LightField.BREATHE, 0.8, 12.0)
	# lily pads: hundreds of small discs in drifts
	var pads := kit("solid")
	for drift in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.5, 15.0)
		var c := Vector2(cos(a), sin(a)) * r
		var hue: Color = pick([Color(0.42, 0.26, 0.55), Color(0.25, 0.30, 0.58), Color(0.55, 0.30, 0.50), Color(0.20, 0.42, 0.50)])
		for j in rng.randi_range(10, 30):
			var q := c + Vector2(rng.randfn(0, 1.5), rng.randfn(0, 1.1))
			if q.length() > _shore(q.angle()) - 1.0:
				continue
			var s := rng.randf_range(0.16, 0.42)
			pads.disc(Vector3(center.x + q.x, -0.235 + rng.randf() * 0.02, center.y + q.y), s, 0.015, hue * rng.randf_range(0.9, 2.2), 9)
			if rng.randf() < 0.05:
				k.flower(Vector3(center.x + q.x, -0.2, center.y + q.y), Vector3.UP, 0.24, 7, LILAC, 1.5, 0.7)
	# the bank: blossom trees, glowing flowers, stones, ferns
	for j in 46:
		var a := TAU * j / 46.0 + rng.randf_range(-0.06, 0.06)
		var r := _shore(a) + rng.randf_range(4.8, 13.0)
		var p := round_point(a, r)
		if j % 5 == 0 or land.is_solid(p.x, p.y):
			continue
		world.forest.plant("blossom%d" % (j % 3), land.on(p), rng.randf_range(0.75, 1.1), pick([LILAC, Color(0.92, 0.55, 0.85), Color(0.75, 0.55, 1.0)]) * 0.85)
		land.block_disc(p, 0.6)
		if j % 3 == 0:
			lights.lamp(p, 6.0, LILAC, 0.9, LightField.BREATHE, 0.35, 8.0)
	for j in 60:
		var a := rng.randf() * TAU
		var p := round_point(a, _shore(a) + rng.randf_range(0.2, 1.4))
		var foot := land.on(p)
		world.forest.plant("fern" if j % 2 else "bush%d" % (j % 4 / 2), foot, rng.randf_range(0.6, 1.2), Color(0, 0, 0, 0) if j % 2 else pick([LILAC, Color(1.0, 0.45, 0.75)]))
		if j % 3 == 0:
			var c: Color = pick([Color(1.0, 0.50, 0.75), Color(0.55, 0.65, 1.0), LILAC])
			for i in 9:
				k.flower(foot + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.3, 0.8), rng.randf_range(-0.5, 0.5)), Vector3(rng.randf_range(-0.6, 0.6), 1, rng.randf_range(-0.6, 0.6)), rng.randf_range(0.08, 0.20), 6, c, 1.5, 0.8)
			lights.lamp(p, 3.0, c, 1.3, LightField.BREATHE)
	for j in 78:  # stones along the edge
		var a := TAU * j / 78.0
		var p := round_point(a, _shore(a) + 0.3)
		k.block(land.on(p, 0.02), Vector3(rng.randf_range(0.6, 1.4), 0.4, rng.randf_range(0.5, 0.9)), Color(0.10, 0.10, 0.12), rng.randf() * TAU)
	sparks.cloud(Sparks.SWIMMERS, Vector3(center.x, 0.3, center.y), Color(0.8, 0.85, 1.0), 0.35, 18.0, 3.5, 1)
	sparks.cloud(Sparks.PETALS, Vector3(center.x, 0, center.y), LILAC, 0.35, 24.0, 9.0, 1)
	# people: most sit with their feet to the water, some stand in twos
	for j in 78:
		var a := rng.randf() * TAU
		var p := round_point(a, _shore(a) + rng.randf_range(1.5, 3.6))
		folk.add(land.on(p), facing(p, center) + rng.randf_range(-0.4, 0.4), pick(["sit", "sit", "sit_talk", "idle", "listen", "meditate"]), pick([0, 1, 2, 5, 3]), pick([People.INDIGO, People.NIGHT, People.ROSE, People.SILVER, People.BLACK_GOWN]))
	for j in 14:
		var a := TAU * j / 14.0 + 0.2
		var p := round_point(a, _shore(a) + 2.6)
		if not land.is_solid(p.x, p.y):
			spot(p, facing(p, center), ["sit", "idle", "listen", "meditate"][j % 4])
