extends Place
## Moon Meadow: pale spheres among black trees, and hundreds of people sitting on a floor of white tiles.

const WHITE := Color(0.92, 0.96, 1.0)
const RED := Color(1.0, 0.25, 0.15)


func _init() -> void:
	title = "Moon Meadow"
	center = Vector2(-88, 90)
	radius = 31.0
	air = Color(0.13, 0.145, 0.16)
	air_amount = 0.42
	ambient = Color(0.20, 0.21, 0.225)
	saturation = 0.45


func lay() -> void:
	floor_rect(center, Vector2(23, 19), 0.12, 0.15, {"pattern": 2, "tint": Color(0.98, 0.98, 1.0), "cell": 2.4, "turn": 0.12, "gloss": 0.5, "seam": 0.45}, 0.3, 1.0)


func build() -> void:
	var k := kit()
	lights.lamp(center + Vector2(-2, 2), 24.0, WHITE, 1.05, LightField.EVEN, 0.45, 24.0)
	lights.lamp(center + Vector2(9, 10), 12.0, WHITE, 1.1, LightField.BREATHE, 0.15, 12.0)
	lights.lamp(center + Vector2(-13, -6), 10.0, WHITE, 1.1, LightField.BREATHE, 0.25, 12.0)
	var globes: Array[Vector4] = [Vector4(-14, -7, 7.6, 3.6), Vector4(4, -6, 3.9, 3.7), Vector4(13.5, 3, 2.7, 1.6), Vector4(-17, 9, 1.4, 0.8), Vector4(20, -11, 3.5, 2.3), Vector4(-5, -19, 8.5, 3.0),
		Vector4(10, -20, 9.0, 3.8), Vector4(-24, -17, 7.5, 3.0), Vector4(23, 12, 2.9, 1.9), Vector4(2, 14, 1.0, 0.55), Vector4(-9, 16, 8.5, 1.3), Vector4(27, -22, 8.0, 4.0)]
	for g in globes:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/moon.gdshader")
		m.set_shader_parameter("seed", g.x)
		var ball := SphereMesh.new()
		ball.radius = g.w
		ball.height = g.w * 2.0
		ball.radial_segments = 48
		ball.rings = 28
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = m
		node.position = at(g.x, g.y, g.z)
		node.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		add_child(node)
		var top := node.position + Vector3(0, g.w, 0)
		k.pole(top, top + Vector3(0, 26, 0), 0.012, 0.012, Color(0.05, 0.05, 0.055), 3)
		if g.z - g.w < 1.0:
			land.block_disc(center + Vector2(g.x, g.y), g.w * 0.75)
	# groups on mats: circles of talk, mostly white, some black
	for j in 230:
		var a := rng.randf() * TAU
		var r := 21.0 * sqrt(rng.randf())
		var q := Vector2(cos(a) * r * 1.05, sin(a) * r * 0.88)
		if land.is_solid(center.x + q.x, center.y + q.y) or _lane(q):
			continue
		var n := rng.randi_range(1, 6)
		var suit := People.WHITE if rng.randf() < 0.70 else People.NIGHT
		if j % 2 == 0:
			k.block(at(q.x, q.y, 0.02), Vector3(rng.randf_range(1.0, 2.0), 0.03, 1.1), Color(0.10, 0.035, 0.03) if rng.randf() < 0.3 else Color(0.09, 0.09, 0.095), rng.randf() * TAU)
		for i in n:
			var t := TAU * i / n + j
			var s := q + Vector2(cos(t), sin(t)) * (0.35 + 0.16 * n)
			if land.is_solid(center.x + s.x, center.y + s.y):
				continue
			folk.add(at(s.x, s.y), (facing(s, q) if n > 1 else rng.randf() * TAU) + rng.randf_range(-0.3, 0.3), pick(["sit", "sit", "sit_talk", "meditate", "bow", "sit"]), pick([People.ROBE, People.ROBE, People.CLOAK, People.DRESS]), suit if rng.randf() < 0.88 else People.NIGHT)
	for j in 34:
		var a := rng.randf() * TAU
		var q := Vector2(cos(a), sin(a)) * rng.randf_range(9.0, 20.0)
		if not land.is_solid(center.x + q.x, center.y + q.y):
			folk.add(at(q.x, q.y), rng.randf() * TAU, pick(["idle", "talk", "listen"]), pick([People.ROBE, People.CLOAK]), People.WHITE if j % 3 else People.NIGHT)
	for j in 60:  # hair-fine lines hanging in the trees, and tiny red sparks
		var a := rng.randf() * TAU
		var p := at(cos(a) * rng.randf_range(14, 30), sin(a) * rng.randf_range(12, 28))
		k.pole(p + Vector3(0, rng.randf_range(0, 3), 0), p + Vector3(rng.randf_range(-0.4, 0.4), 26, 0), 0.010, 0.010, Color(0.02, 0.02, 0.022), 3)
		if j % 2 == 0:
			sparks.bulb(p + Vector3(0, rng.randf_range(1, 9), 0), RED, 0.7, 0.16, LightField.BREATHE, 0.3)
	for j in 80:  # black trees crowd the edge
		var a := TAU * j / 80.0
		var r := rng.randf_range(23.0, 32.0)
		if _lane(Vector2(cos(a), sin(a)) * r):
			continue
		var p := round_point(a, r)
		world.forest.plant(pick(["pine0", "pine2", "spruce1", "spruce0", "blossom1"]), land.on(p), rng.randf_range(0.8, 1.1), Color(0, 0, 0, 0))
		land.block_disc(p, 0.5)
	for j in 14:
		var a := TAU * j / 14.0
		var q := Vector2(cos(a), sin(a)) * (7.0 + 4.0 * (j % 3))
		if not land.is_solid(center.x + q.x, center.y + q.y):
			spot(center + q, facing(q, Vector2(-3, 3)), ["sit", "bow", "meditate", "sit"][j % 4])


func _lane(q: Vector2) -> bool:
	return absf(q.y + q.x * 0.55 - 1.0) < 1.5
