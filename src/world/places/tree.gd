extends Place
## The Great Tree in a mirror of shallow water, ringed by people in white; and beside it the Star Well.

const PEARL := Color(1.0, 0.94, 0.88)
const COOL := Color(0.75, 0.88, 1.0)
const WELL := Vector2(17, 13)
const WELL_R := 6.5
var _next := 5.0


func _init() -> void:
	title = "The Great Tree"
	center = Vector2(-8, 104)
	radius = 34.0
	air = Color(0.22, 0.23, 0.26)
	air_amount = 0.6
	ambient = Color(0.17, 0.18, 0.20)
	saturation = 0.7


func lay() -> void:
	land.wear_disc(center, 30.0, 0.4)
	land.each(center, 26.0, func(at: int, x: float, z: float):
		var q := Vector2(x, z) - center
		var d := q.length()
		var h := land.base[at]
		if d < 22.0:  # a dish with an island: people wade
			h = lerpf(-0.22, h, smoothstep(17.5, 21.5, d))
			h = maxf(h, 0.55 - d * 0.075)
		land.base[at] = h
		land.floor_y[at] = h)
	land.block_disc(center, 3.2)
	land.block_disc(center + WELL, WELL_R - 0.2)


func build() -> void:
	var water := ShaderMaterial.new()
	water.shader = preload("res://shaders/water.gdshader")
	water.render_priority = -105
	water.set_shader_parameter("deep", Color(0.13, 0.14, 0.17))
	water.set_shader_parameter("lit_water", 0.6)
	water.set_shader_parameter("hole", Vector3(center.x + WELL.x, center.y + WELL.y, WELL_R + 0.6))
	var kw := Kit.new()
	kw.disc(Vector3.ZERO, 20.5, 0.01, Color.WHITE, 64)
	var pool := kw.node(water)
	pool.position = Vector3(center.x, -0.10, center.y)
	add_child(pool)
	world.forest.plant("great", Vector3(center.x, 0.1, center.y), 1.0)
	var k := kit()
	for q: Vector4 in [Vector4(-5, -5, 11, 4.6), Vector4(6, -4, 10, 4.0), Vector4(1, 8, 9, 1.6)]:
		lights.lamp(center + Vector2(q.x, q.y), q.z, PEARL, q.w, LightField.BREATHE, 1.5, 17.0)
	lights.lamp(center, 27.0, COOL, 0.42, LightField.EVEN, 0.45, 30.0)
	sparks.bulb(at(-4.5, -4.0, 2.0), PEARL, 0.9, 7.5, LightField.BREATHE, 0.0)
	sparks.bulb(at(5.5, -3.5, 2.0), PEARL, 0.8, 6.5, LightField.BREATHE, 0.0)
	sparks.cloud(Sparks.CLOUD, at(-5, -4, 5), PEARL, 1.6, 9.0, 4.0, 2)
	sparks.cloud(Sparks.CLOUD, at(6, -3, 5), COOL, 1.3, 8.0, 4.0, 2)
	sparks.cloud(Sparks.WHEEL, at(0, 0, 0.35), PEARL, 0.8, 19.0, 0.6, 2)
	sparks.cloud(Sparks.EMBERS, at(0, 0, 0), PEARL, 0.7, 15.0, 12.0, 1)
	# threads of light let down through the branches
	for j in 190:
		var a := rng.randf() * TAU
		var r := 17.0 * pow(rng.randf(), 0.7)
		var p := at(cos(a) * r, sin(a) * r)
		var g := rng.randf_range(0.12, 0.65) * (1.0 - r / 24.0)
		k.pole(p, p + Vector3(0, rng.randf_range(7.0, 22.0), 0), 0.009, 0.004, Color(1.0, 0.95, 0.9), 3, g)
		if j % 9 == 0:
			sparks.bulb(p + Vector3(0, 0.05, 0), PEARL, 0.9, 0.5, LightField.BREATHE, 0.12)
	# people in white stand in the water, in broken rings, hands to each other
	for ring in 3:
		var r := 13.2 + ring * 1.9
		var n := int(TAU * r / 0.95)
		for j in n:
			var a := TAU * j / n + ring * 0.02
			if rng.randf() < 0.20 + 0.2 * ring or fposmod(a, TAU / 3.0) < 0.16:
				continue
			var p := round_point(a, r + rng.randf_range(-0.3, 0.3))
			folk.add(land.on(p), facing(p, center) + rng.randf_range(-0.15, 0.15), "raise" if rng.randf() < 0.07 else "idle", pick([People.GOWN, People.ROBE, People.ROBE, People.DRESS, People.CLOAK]), People.WHITE)
	for j in 15:
		var a := TAU * j / 15.0 + rng.randf_range(-0.12, 0.12)
		var p := round_point(a, rng.randf_range(5.2, 7.0))
		folk.add(land.on(p), a + PI * 0.5 * pick([1, -1]) + rng.randf_range(-0.8, 0.8), pick(["meditate", "sit", "sit_talk"]), pick([0, 2, 5]), pick([People.BLACK_GOWN, People.NIGHT, People.STONE]))
	_well(k)
	for j in 12:
		var a := TAU * j / 12.0
		var p := round_point(a, 11.6)
		spot(p, facing(p, center), ["raise", "idle", "bow", "idle"][j % 4])


## A round shaft full of slow lights. The ground shader leaves a hole for it.
func _well(k: Kit) -> void:
	var c := center + WELL
	var y := land.height_at(c.x + WELL_R + 1.0, c.y)
	world.materials.ground.set_shader_parameter("hole", Vector3(c.x, c.y, WELL_R))
	var rock := Color(0.030, 0.029, 0.031)
	k.sheet(48, 14, func(s: float, t: float) -> Vector3:
		var a := s * TAU
		var r := WELL_R * (1.02 - 0.32 * t) + 0.28 * sin(t * 60.0) * 0.4 + 0.2 * sin(a * 5.0 + t * 4.0)
		return Vector3(c.x + cos(a) * r, y + 0.05 - t * 17.0, c.y + sin(a) * r), func(_s: float, t: float) -> Array: return [rock * (1.3 - t), 0.0])
	for j in 40:
		var a := TAU * j / 40.0
		var p := c + Vector2(cos(a), sin(a)) * (WELL_R + 0.25)
		k.block(Vector3(p.x, y + 0.03, p.y), Vector3(1.05, 0.3, 0.7), Color(0.09, 0.088, 0.09) * rng.randf_range(0.7, 1.3), -a + PI * 0.5 + rng.randf_range(-0.1, 0.1))
	var top := Vector3(c.x, y - 12.0, c.y)
	sparks.cloud(Sparks.CURTAIN, top, PEARL, 1.0, WELL_R * 0.93, 12.0, 5)
	sparks.cloud(Sparks.SWIMMERS, Vector3(c.x, y - 11.0, c.y), Color(1.0, 0.85, 0.75), 1.3, WELL_R * 0.8, 9.5, 1)
	sparks.cloud(Sparks.WHEEL, Vector3(c.x, y - 13.0, c.y), COOL, 1.5, WELL_R * 0.8, 2.0, 2)
	sparks.bulb(Vector3(c.x, y - 13.0, c.y), COOL, 0.7, 7.0, LightField.BREATHE, 0.0)
	for j in 16:
		var a := TAU * j / 16.0 + 0.1
		lights.lamp(c + Vector2(cos(a), sin(a)) * (WELL_R + 0.1), 3.8, PEARL, 1.7, LightField.BREATHE, 0.2, 6.0)
	for ring in 3:
		var n := 26 + ring * 5
		for j in n:
			var a := TAU * j / n + ring * 0.13 + rng.randf_range(-0.05, 0.05)
			var p := c + Vector2(cos(a), sin(a)) * (WELL_R + 1.0 + ring * 1.15 + rng.randf_range(-0.15, 0.2))
			if rng.randf() < 0.14 + ring * 0.12 or land.height_at(p.x, p.y) < -0.02 or absf(angle_difference(a, 0.9)) < 0.16:
				continue
			folk.add(land.on(p), facing(p, c) + rng.randf_range(-0.2, 0.2), pick(["sit", "sit", "meditate", "sit_talk", "lie" if ring == 2 else "sit"]) if ring < 2 or rng.randf() < 0.5 else "idle", pick([0, 1, 2, 3, 5]), pick([People.NIGHT, People.NIGHT, People.BLACK_GOWN, People.STONE, People.WINE]))
	for j in 26:
		var a := rng.randf() * TAU
		world.forest.plant("fern", land.on(c + Vector2(cos(a), sin(a)) * (WELL_R + rng.randf_range(0.7, 5.0))), rng.randf_range(0.7, 1.3))


## Now and then the ones in white lift their arms, from the trunk outward.
func live(dt: float, _near: float) -> void:
	_next -= dt
	if _next < 0.0:
		_next = rng.randf_range(16.0, 26.0)
		world.send_ripple(center, 0.9, 24.0)
