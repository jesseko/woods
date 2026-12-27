extends Place
## Bloom Plaza: great flowers of light on the ground, people on blankets round them, stippled cloud trees above.

const CYAN := Color(0.25, 0.88, 1.0)
const ROSE := Color(1.0, 0.42, 0.55)
var flowers: Array[Vector3] = [Vector3(-8, 9, 10.5), Vector3(13, -12, 7.5)]


func _init() -> void:
	title = "Bloom Plaza"
	center = Vector2(106, 22)
	radius = 34.0
	air = Color(0.11, 0.14, 0.18)
	air_amount = 0.32
	ambient = Color(0.115, 0.135, 0.165)


func lay() -> void:
	floor_disc(center, 32.0, 0.12, {"pattern": 2, "tint": Color(0.60, 0.61, 0.64), "cell": 2.6, "turn": 0.5, "gloss": 0.8}, 0.3, 1.5)


func build() -> void:
	for f in flowers:
		var disc := Kit.new()
		disc.sheet(64, 10, func(s: float, t: float) -> Vector3:
			var a := s * TAU
			return Vector3(cos(a) * t, 0.0, sin(a) * t), func(s: float, t: float) -> Array: return [Color.WHITE, Vector2(cos(s * TAU) * t, sin(s * TAU) * t)])
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bloom_flower.gdshader")
		m.set_shader_parameter("seed", f.x)
		m.set_shader_parameter("petals", 11.0 if f.z > 9.0 else 12.0)
		if f.z < 9.0:
			m.set_shader_parameter("b_colour", Vector3(0.75, 0.72, 0.95))
		var node := disc.node(m)
		node.scale = Vector3(f.z, 1, f.z)
		node.position = at(f.x, f.y, 0.12)
		add_child(node)
		var xz := center + Vector2(f.x, f.y)
		floor_disc(xz, f.z + 0.3, 0.18, {"pattern": 3, "tint": Color(0.10, 0.11, 0.14), "cell": 2.5, "gloss": 0.2, "seam": 0.8}, 0.1, 0.3)
		lights.lamp(xz, f.z * 2.5, CYAN, 1.3, LightField.BREATHE, 0.45, f.z * 2.0)
		lights.lamp(xz, 3.0, Color(0.8, 0.95, 1.0), 1.2, LightField.BEAT, 0.5, 6.0)
		lights.lamp(xz + Vector2(f.z * 0.5, f.z * 0.55), f.z * 0.8, ROSE, 0.8, LightField.BREATHE, 0.35, f.z)
	var k := kit()
	# cloud trees: thin poles under stacked stippled discs
	for j in 44:
		var a := rng.randf() * TAU
		var r := 31.0 * sqrt(rng.randf())
		var p := Vector2(cos(a), sin(a)) * r
		var clear := 99.0
		for f in flowers:
			clear = minf(clear, p.distance_to(Vector2(f.x, f.y)) - f.z)
		if clear < 1.5 or _lane(p):
			continue
		var c: Color = pick([ROSE, CYAN, Color(0.95, 0.85, 0.82), CYAN, ROSE])
		var foot := at(p.x, p.y)
		var h := rng.randf_range(3.6, 7.0)
		for i in 5:
			k.pole(foot + Vector3(cos(i * 1.3) * 0.5, 0, sin(i * 1.3) * 0.5), foot + Vector3(cos(i * 1.3) * 0.9, h, sin(i * 1.3) * 0.9), 0.022, 0.015, Color(0.05, 0.05, 0.055), 3)
		for i in 3:
			sparks.cloud(Sparks.CLOUD, foot + Vector3(rng.randf_range(-0.8, 0.8), h - i * 1.1, rng.randf_range(-0.8, 0.8)), c, 1.0, 2.0 - i * 0.35, 0.65, 1)
		sparks.bulb(foot + Vector3(0, 1.0, 0), c, 1.1, 1.5, LightField.BREATHE, 0.0)
		k.pole(foot, foot + Vector3(0, 0.75, 0), 0.42, 0.24, c.lightened(0.3), 9, 1.2, true)
		lights.lamp(center + p, 5.5, c, 1.5, LightField.BREATHE, 0.45, 8.0)
		land.block_disc(center + p, 0.8)
	# blankets in rows round the flowers, a few lit from within
	for f in flowers:
		for ring in 4:
			var r := f.z + 2.4 + ring * 2.1
			var n := int(TAU * r / 2.5)
			for j in n:
				var a := TAU * j / n + ring * 0.3
				var q := Vector2(f.x, f.y) + Vector2(cos(a), sin(a)) * r
				if _lane(q) or q.length() > 31.0 or land.is_solid(center.x + q.x, center.y + q.y) or rng.randf() < 0.2:
					continue
				var other: Vector3 = flowers[1] if f == flowers[0] else flowers[0]
				if q.distance_to(Vector2(other.x, other.y)) < other.z + 1.8:
					continue
				var lit := rng.randf() < 0.14
				var c: Color = pick([Color(0.05, 0.10, 0.14), Color(0.10, 0.04, 0.06), Color(0.03, 0.04, 0.05), Color(0.08, 0.08, 0.09)])
				if lit:
					c = pick([CYAN, ROSE, Color(0.7, 0.6, 1.0)])
					lights.lamp(center + q, 2.6, c, 1.0, LightField.BREATHE)
				k.block(at(q.x, q.y, 0.03), Vector3(1.9, 0.05, 1.6), c, PI * 0.5 - a, 0.55 if lit else 0.0)
				for i in rng.randi_range(1, 3):
					var s := q + Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * (i - 1.0) * 0.62 + Vector2(cos(a), sin(a)) * rng.randf_range(-0.3, 0.3)
					folk.add(at(s.x, s.y, 0.05), facing(s, Vector2(f.x, f.y)) + rng.randf_range(-0.5, 0.5), pick(["sit", "sit", "sit_talk", "lie", "sit"]), pick([1, 5, 1, 4]), pick([People.NIGHT, People.STONE, People.INDIGO, People.TEAL, People.ROSE]))
	for j in 190:
		var a := rng.randf() * TAU
		var f: Vector3 = pick(flowers)
		var q := Vector2(f.x, f.y) + Vector2(cos(a), sin(a)) * (f.z + rng.randf_range(0.4, 2.0))
		if not land.is_solid(center.x + q.x, center.y + q.y):
			folk.add(at(q.x, q.y), facing(q, Vector2(f.x, f.y)), pick(["idle", "listen", "raise", "talk"]), pick([1, 5, 0]), People.NIGHT)
	for j in 14:
		var f: Vector3 = flowers[j % 2]
		var a := TAU * j / 14.0
		var q := center + Vector2(f.x, f.y) + Vector2(cos(a), sin(a)) * (f.z + 1.6)
		spot(q, facing(q, center + Vector2(f.x, f.y)), ["idle", "sit", "groove", "glance"][j % 4])


func _lane(q: Vector2) -> bool:
	return absf(q.x + q.y * 0.9 - 2.0) < 3.4
