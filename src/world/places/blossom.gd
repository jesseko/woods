extends Place
## Blossom Walk: a wide boardwalk through pink stippled trees, past pillars of sparks and glass flower towers.

const PINK := Color(1.0, 0.36, 0.60)
const SALMON := Color(1.0, 0.60, 0.55)
const PETAL := Color(1.0, 0.56, 0.74)
const CYAN := Color(0.25, 0.80, 1.0)
const LAMP := Color(1.0, 0.80, 0.60)
const YAW := -0.62


func _init() -> void:
	title = "Blossom Walk"
	center = Vector2(80, -66)
	radius = 38.0
	air = Color(0.17, 0.12, 0.20)
	air_amount = 0.40
	ambient = Color(0.16, 0.165, 0.215)


func _along(u: float, s: float) -> Vector2:  # u runs along the walk, s across
	return center + Vector2(u, s).rotated(YAW)


func lay() -> void:
	floor_rect(center, Vector2(40, 4.2), YAW, 0.75, {"pattern": 0, "tint": Color(0.50, 0.49, 0.50), "turn": YAW + PI * 0.5, "cell": 0.42, "gloss": 0.7}, 0.5, 1.4)
	floor_rect(_along(2, -13), Vector2(13, 8.0), YAW, 0.75, {"pattern": 0, "tint": Color(0.50, 0.50, 0.54), "turn": YAW, "cell": 0.42, "gloss": 0.7}, 0.5, 1.4)


func build() -> void:
	var k := kit()
	var wood := Color(0.055, 0.045, 0.045)
	for side: float in [-1.0, 1.0]:  # railings and foot lamps
		for j in 29:
			var u := -39.0 + j * 2.8
			if side < 0 and u > -12.0 and u < 16.0:
				continue
			var p := land.on(_along(u, side * 4.0))
			k.pole(p - Vector3(0, 0.4, 0), p + Vector3(0, 1.05, 0), 0.05, 0.05, wood, 5)
			if j < 28 and not (side < 0 and u + 2.8 > -12.0 and u < 16.0):
				for h: float in [0.55, 1.0]:
					k.pole(p + Vector3(0, h, 0), land.on(_along(u + 2.8, side * 4.0), h), 0.028, 0.028, wood, 4)
			if j % 2 == 0:
				var q := _along(u, side * 3.75)
				sparks.bulb(land.on(q, 0.16), LAMP, 1.4, 0.32, 0, 0.2)
				lights.lamp(q, 3.4, LAMP, 1.0)
	# pillars of sparks in tall panes of dark glass
	for q: Vector3 in [Vector3(-27, -9, 24), Vector3(-15, 9.5, 27), Vector3(8, 9, 22), Vector3(24, -9, 26), Vector3(33, 9, 24), Vector3(-36, 10, 20)]:
		var xz := _along(q.x, q.y)
		var p := land.on(xz)
		var warm := int(q.x) % 2 == 0
		sparks.cloud(Sparks.PILLAR, p, PINK if warm else CYAN, 1.25, 1.35, q.z, 3)
		for c: Vector2 in [Vector2(-1.5, -1.5), Vector2(1.5, -1.5), Vector2(1.5, 1.5), Vector2(-1.5, 1.5)]:
			k.pole(p + Vector3(c.x, 0, c.y), p + Vector3(c.x, q.z, c.y), 0.05 if c.x * c.y > 0 else 0.13, 0.05 if c.x * c.y > 0 else 0.13, Color(0.02, 0.018, 0.02), 4)
		lights.lamp(xz, 9.0, PINK if warm else CYAN, 1.5, LightField.BEAT, 0.9, 18.0)
		land.block_disc(xz, 2.3)
	_tower(_along(-6, -20), 6.4, 19.0)
	_tower(_along(10.5, -20.5), 5.0, 14.0)
	# blossom trees and low bushes
	var trees := 0
	for j in 900:
		var p := _along(rng.randf_range(-46, 46), rng.randf_range(-34, 34))
		var q := (p - center).rotated(-YAW)
		if absf(q.y) < 6.4 or (q.y < 0 and q.y > -23.0 and absf(q.x - 2.0) < 15.5) or land.is_solid(p.x, p.y) or p.distance_to(center) > 44.0:
			continue
		if rng.randf() < 0.55 and trees < 150:
			trees += 1
			world.forest.plant("blossom%d" % (rng.randi() % 3), land.on(p), rng.randf_range(0.8, 1.25), pick([PETAL, PETAL, Color(0.95, 0.62, 0.82), Color(0.90, 0.46, 0.66)]))
			land.block_disc(p, 0.6)
			if trees % 3 == 0:
				lights.lamp(p, 7.0, PINK, 0.9, LightField.BREATHE, 0.32, 9.0)
			elif trees % 7 == 0:
				lights.lamp(p, 6.0, CYAN, 0.6, LightField.BREATHE, 0.22, 9.0)
		elif rng.randf() < 0.25:
			world.forest.plant("bush%d" % (rng.randi() % 2), land.on(p), rng.randf_range(0.8, 1.6), PETAL)
	# little round roofs with lamps, where people eat
	for q: Vector2 in [Vector2(-24, 8.5), Vector2(17, 10), Vector2(27, 14), Vector2(-7, 11)]:
		var xz := _along(q.x, q.y)
		var p := land.on(xz)
		k.pole(p, p + Vector3(0, 3.0, 0), 0.06, 0.06, wood, 5)
		k.pole(p + Vector3(0, 2.4, 0), p + Vector3(0, 3.1, 0), 2.1, 0.1, Color(0.16, 0.10, 0.12), 12)
		lights.lamp(xz, 5.0, LAMP, 1.6, LightField.STEADY, 0.2, 7.0)
		for j in 5:
			sparks.bulb(p + Vector3(cos(j * 1.26) * 1.7, 2.2, sin(j * 1.26) * 1.7), LAMP, 1.0, 0.25, 0, 0.2)
			folk.add(land.on(xz + Vector2(cos(j * 1.26 + 0.4), sin(j * 1.26 + 0.4)) * 1.5), facing(Vector2(cos(j * 1.26 + 0.4), sin(j * 1.26 + 0.4)), Vector2.ZERO), pick(["talk", "listen", "idle"]), pick([0, 1, 4, 5]), pick([People.NIGHT, People.ROSE, People.INDIGO, People.SAND]))
	# watchers in front of the towers
	for j in 210:
		var q := Vector2(rng.randf_range(-10.5, 14.5), rng.randf_range(-13.5, -6.0))
		var p := _along(q.x, q.y)
		var to := _along(-5, -19) if q.x < 2.5 else _along(9, -20)
		folk.add(land.on(p), facing(p, to) + rng.randf_range(-0.5, 0.5), pick(["idle", "listen", "talk", "idle", "groove", "groove"]), pick([1, 1, 5, 4, 0]), pick([People.NIGHT, People.STONE, People.SAND, People.ROSE, People.INDIGO, People.TEAL]))
	for j in 70:
		var p := _along(rng.randf_range(-38, 38), rng.randf_range(2.6, 3.6) * (1 if rng.randf() < 0.5 else -1))
		folk.add(land.on(p), facing(p, _along((p - center).rotated(-YAW).x, 0)) + PI + rng.randf_range(-0.4, 0.4), pick(["idle", "listen", "talk"]), pick([0, 1, 3, 5]), pick([People.NIGHT, People.NIGHT, People.ROSE, People.WINE]))
	sparks.cloud(Sparks.PETALS, at(0, 0), Color(1.0, 0.45, 0.62), 0.9, 36.0, 13.0, 2)
	for j in 16:
		spot(_along(-9.0 + 1.5 * j, -5.0 - (j % 3)), facing(Vector2.ZERO, Vector2(0, -1).rotated(YAW)), ["idle", "groove", "talk", "clap"][j % 4])


func _tower(xz: Vector2, r: float, h: float) -> void:
	if not world.materials.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/glass.gdshader")
		world.materials["glass"] = m
	var p := land.on(xz)
	var k := kit()
	var glass := kit("glass")
	for j in 4:  # curved panes of different heights
		var a0 := TAU * j / 4.0 + 0.3
		var hh: float = h * [1.0, 0.72, 0.88, 0.6][j]
		var rr: float = r * [0.62, 0.8, 0.55, 0.72][j]
		glass.sheet(18, 5, func(s: float, t: float) -> Vector3:
			var a := a0 + (s - 0.3) * 1.9
			return p + Vector3(cos(a) * rr, t * hh, sin(a) * rr), func(s: float, t: float) -> Array: return [SALMON * 0.9, Vector2(s, t)])
		for e in 7:
			var a := a0 + (e / 6.0 - 0.3) * 1.9
			k.pole(p + Vector3(cos(a) * rr, 0, sin(a) * rr), p + Vector3(cos(a) * rr, hh, sin(a) * rr), 0.025, 0.025, Color(0.10, 0.11, 0.12), 3)
	for j in 92:  # flowers climb the glass
		var t := pow(rng.randf(), 1.4)
		var a := rng.randf_range(-0.7, 0.7) + 1.1 + (2.4 if j % 3 == 0 else 0.0) + t * 0.7
		var o := Vector3(cos(a), 0, sin(a))
		k.flower(p + o * r * rng.randf_range(0.80, 0.95) + Vector3(0, 0.8 + t * h * 0.66, 0), o + Vector3(rng.randf_range(-0.4, 0.4), 0.3, rng.randf_range(-0.4, 0.4)), rng.randf_range(0.45, 1.05) * (1.2 - t * 0.5), 6 + j % 3,
			Color(0.95, 0.11, 0.17).lerp(Color(1.0, 0.30, 0.30), rng.randf()), 1.0 + 1.1 * (1.0 - t))
	for j in 16:
		var a := TAU * j / 16.0
		var q := xz + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.95, 1.35)
		world.forest.plant("bush%d" % (j % 2), land.on(q), rng.randf_range(1.6, 2.6), Color(1.0, 0.64, 0.62))
	sparks.bulb(p + Vector3(0, 1.4, 0), Color(1.0, 0.38, 0.32), 0.8, 5.0, LightField.BEAT, 0.0)
	sparks.bulb(p + Vector3(0, h * 0.85, 0), CYAN, 0.35, 5.0, LightField.BREATHE, 0.0)
	lights.lamp(xz, r * 2.6, SALMON, 3.4, LightField.BREATHE, 1.5, r * 3.2)
	land.block_disc(xz, r * 1.1)


func other_colour() -> Color:
	return Color(0.2, 0.75, 1.0)
