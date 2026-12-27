extends Place
## Lantern Market: a stacked machine house over a timber square, awnings, bulbs on wires, stalls, food, talk.

const AMBER := Color(1.0, 0.56, 0.24)
const BULB := Color(1.0, 0.66, 0.34)
const IRON := Color(0.030, 0.040, 0.046)
const PAINT := Color(0.055, 0.115, 0.14)
const WOOD := Color(0.085, 0.062, 0.046)
const DECK := 0.55


func _init() -> void:
	title = "Lantern Market"
	center = Vector2(-76, -66)
	radius = 34.0
	air = Color(0.24, 0.58, 0.68)
	air_amount = 1.1
	ambient = Color(0.17, 0.24, 0.275)


func lay() -> void:
	floor_rect(center, Vector2(25, 24), 0.0, DECK, {"pattern": 0, "tint": Color(0.52, 0.50, 0.48), "turn": 0.0, "cell": 0.38, "gloss": 0.55}, 0.6, 1.6)
	land.block_rect(center + Vector2(-5, -5), Vector2(6.4, 5.0), 0.0)
	land.block_rect(center + Vector2(4.5, -4.0), Vector2(3.4, 3.4), 0.0)


func p3(x: float, y: float, z: float) -> Vector3:
	return Vector3(center.x + x, DECK + y, center.y + z)


func build() -> void:
	lights.lamp(center, 46.0, Color(0.35, 0.80, 0.95), 0.30, LightField.STEADY, 0.55, 52.0)
	_machine_house()
	_awnings()
	_stalls()
	_seats()
	_wires()
	_strollers()


func _railing(k: Kit, a: Vector3, b: Vector3) -> void:
	var n := maxi(1, int(a.distance_to(b) / 1.1))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		k.pole(p, p + Vector3(0, 1.0, 0), 0.028, 0.028, IRON, 4)
	for h: float in [0.35, 0.68, 1.0]:
		k.pole(a + Vector3(0, h, 0), b + Vector3(0, h, 0), 0.022, 0.022, IRON, 4)


func _stairs(k: Kit, a: Vector3, b: Vector3, wide: float) -> void:
	var n := int(absf(b.y - a.y) / 0.24)
	var along := (b - a)
	var yaw := atan2(along.x, along.z)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		k.block(p, Vector3(wide, 0.05, 0.30), IRON * 1.6, yaw)
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * wide * 0.5
	for s: float in [-1.0, 1.0]:
		k.pole(a + side * s, b + side * s, 0.05, 0.05, IRON, 4)
		k.pole(a + side * s + Vector3(0, 0.95, 0), b + side * s + Vector3(0, 0.95, 0), 0.025, 0.025, IRON, 4)
		for i in range(0, n + 1, 3):
			var p := a.lerp(b, float(i) / n) + side * s
			k.pole(p, p + Vector3(0, 0.95, 0), 0.02, 0.02, IRON, 3)


## A container or cabin: plated walls, a window or two with someone's light on.
func _cabin(k: Kit, c: Vector3, s: Vector3, colour: Color, lit: float) -> void:
	k.block(c, s, colour)
	var h := s * 0.5
	for face in 4:
		var wide := s.x if face % 2 == 0 else s.z
		var deep := h.z if face % 2 == 0 else h.x
		var yaw := face * PI * 0.5
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var n := int(wide / 0.45)
		for i in n:  # ribs
			k.block(c + out * (deep + 0.02) + side * ((i + 0.5) / n - 0.5) * wide, Vector3(0.07, s.y * 0.96, 0.05), colour * 0.75, yaw)
		k.block(c + out * (deep + 0.03) + Vector3(0, h.y - 0.08, 0), Vector3(wide + 0.1, 0.14, 0.08), IRON, yaw)
		k.block(c + out * (deep + 0.03) - Vector3(0, h.y - 0.08, 0), Vector3(wide + 0.1, 0.14, 0.08), IRON, yaw)
		var windows := int(wide / 1.7)
		for i in windows:
			if rng.randf() < 0.62:
				var at_p := c + out * (deep + 0.05) + side * ((i + 0.5) / windows - 0.5) * wide * 0.9 + Vector3(0, 0.12, 0)
				var w := rng.randf_range(0.7, 1.2)
				var on := rng.randf() < lit
				k.block(at_p, Vector3(w + 0.14, 0.98, 0.05), IRON, yaw)
				k.block(at_p + out * 0.02, Vector3(w, 0.84, 0.05), Color(1.0, 0.36, 0.09) * rng.randf_range(0.9, 1.5) if on else Color(0.05, 0.10, 0.12), yaw, 1.0 if on else 0.05)
				k.block(at_p + out * 0.05, Vector3(0.04, 0.86, 0.04), IRON, yaw)
				k.block(at_p + out * 0.05, Vector3(w, 0.04, 0.04), IRON, yaw)
				if on:
					sparks.bulb(at_p + out * 0.35, AMBER, 0.35, 1.3, 0, 0.0)
		for i in 3:  # pipes and boxes
			var q := c + out * (deep + 0.16) + side * rng.randf_range(-0.48, 0.48) * wide
			if rng.randf() < 0.6:
				k.pole(q - Vector3(0, h.y, 0), q + Vector3(0, h.y * rng.randf_range(0.2, 1.4), 0), 0.06, 0.06, IRON * 1.4, 6)
			else:
				k.block(q + Vector3(0, rng.randf_range(-0.3, 0.3) * s.y, 0), Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.3, 0.7), 0.3), IRON * 1.8, yaw)


func _lattice(k: Kit, foot: Vector3, h: float, w: float) -> void:
	var c := [Vector3(-w, 0, -w), Vector3(w, 0, -w), Vector3(w, 0, w), Vector3(-w, 0, w)]
	for i in 4:
		k.pole(foot + c[i], foot + c[i] * 0.7 + Vector3(0, h, 0), 0.045, 0.035, IRON, 4)
	var n := int(h / (w * 1.7))
	for j in n:
		var y0 := h * j / n
		var y1 := h * (j + 1) / n
		var s0 := lerpf(1.0, 0.7, float(j) / n)
		var s1 := lerpf(1.0, 0.7, (j + 1.0) / n)
		for i in 4:
			var a: Vector3 = c[i]
			var b: Vector3 = c[(i + 1) % 4]
			k.pole(foot + a * s0 + Vector3(0, y0, 0), foot + b * s1 + Vector3(0, y1, 0), 0.022, 0.022, IRON, 3)
			k.pole(foot + a * s1 + Vector3(0, y1, 0), foot + b * s1 + Vector3(0, y1, 0), 0.022, 0.022, IRON, 3)


func _machine_house() -> void:
	var k := kit()
	var c := Vector3(-5, 0, -5)
	# ground floor: open shops behind posts, a dark core
	k.block(p3(c.x, 1.5, c.z), Vector3(8.4, 3.0, 5.6), Color(0.05, 0.036, 0.028))
	for x: float in [-11.0, -7.6, -4.0, -0.6, 2.2]:
		for z: float in [-10.0, 0.0]:
			k.pole(p3(x, 0, z), p3(x, 3.3, z), 0.13, 0.13, IRON, 5)
	k.block(p3(c.x + 0.6, 3.35, c.z), Vector3(14.2, 0.22, 11.0), IRON * 1.3)
	_railing(k, p3(-11.5, 3.46, 0.5), p3(2.7, 3.46, 0.5))
	_railing(k, p3(2.7, 3.46, 0.5), p3(2.7, 3.46, -10.5))
	# the stack
	_cabin(k, p3(-7.2, 5.0, -5.4), Vector3(6.2, 3.0, 7.0), PAINT, 0.7)
	_cabin(k, p3(-0.6, 4.75, -6.2), Vector3(4.6, 2.5, 5.0), PAINT * 0.8, 0.6)
	_cabin(k, p3(-4.6, 7.9, -5.0), Vector3(9.4, 2.7, 4.2), PAINT * 1.15, 0.65)
	_cabin(k, p3(-8.0, 10.4, -5.6), Vector3(3.8, 2.3, 3.6), PAINT * 0.9, 0.8)
	_cabin(k, p3(-2.2, 10.2, -5.8), Vector3(4.4, 1.9, 3.2), PAINT * 0.75, 0.5)
	k.block(p3(-4.6, 9.35, -3.4), Vector3(11.0, 0.16, 7.2), IRON * 1.2)
	_railing(k, p3(-10.0, 9.4, 0.1), p3(0.8, 9.4, 0.1))
	_railing(k, p3(0.8, 9.4, 0.1), p3(0.8, 9.4, -6.8))
	k.pole(p3(-5.2, 9.4, -6.2), p3(-5.2, 13.2, -6.2), 1.15, 1.15, IRON * 1.9, 14, 0.0, true)  # water tank
	k.pole(p3(-5.2, 13.2, -6.2), p3(-5.2, 13.9, -6.2), 1.25, 0.2, IRON * 1.4, 14)
	for q: Vector3 in [Vector3(-1.2, 11.2, -5.0), Vector3(-9.2, 11.5, -6.6), Vector3(1.0, 6.0, -8.0)]:
		k.pole(p3(q.x, q.y, q.z), p3(q.x, q.y + 3.0, q.z), 0.28, 0.24, IRON * 1.6, 8, 0.0, true)
	_lattice(k, p3(-8.6, 11.5, -5.0), 6.5, 0.5)
	_lattice(k, p3(-1.0, 11.2, -6.4), 4.2, 0.35)
	k.pole(p3(-1.0, 15.4, -6.4), p3(-1.0, 15.6, -6.4), 1.0, 0.8, IRON * 1.4, 12, 0.0, true)
	for i in 5:
		k.pole(p3(-12.0 + i * 1.5, 15.2 - i * 0.2, -5.0), p3(-5.0 + i * 1.2, 15.8 - i * 0.5, -5.0), 0.03, 0.03, IRON, 3)
	_stairs(k, p3(5.6, 0.0, 1.8), p3(3.0, 3.4, -0.9), 1.3)
	_stairs(k, p3(1.6, 3.5, -1.2), p3(1.6, 9.3, -7.8), 1.1)
	_stairs(k, p3(-13.0, 0.0, -1.0), p3(-11.2, 3.4, -4.6), 1.1)
	# the small house beside it
	_cabin(k, p3(4.6, 1.7, -4.4), Vector3(5.6, 3.4, 5.6), PAINT * 0.6, 0.9)
	k.block(p3(4.6, 3.5, -4.4), Vector3(6.4, 0.14, 6.4), IRON * 1.3)
	_railing(k, p3(1.6, 3.55, -1.3), p3(7.7, 3.55, -1.3))
	_railing(k, p3(7.7, 3.55, -1.3), p3(7.7, 3.55, -7.5))
	# light spilling out under the house
	for q: Vector3 in [Vector3(-8.5, 0.8, 6.0), Vector3(-4.5, 1.1, 7.0), Vector3(-0.5, 0.9, 6.0), Vector3(5.0, -0.6, 6.0), Vector3(8.4, -4.5, 5.0), Vector3(-12.4, -5.0, 6.0), Vector3(-5.0, -10.8, 7.0)]:
		lights.lamp(center + Vector2(q.x, q.y), q.z, AMBER, 5.0, LightField.STEADY, 0.35, q.z * 1.3)
	for i in 34:
		sparks.bulb(p3(-11.0 + i * 0.41, 3.0 - 0.18 * absf(sin(i * 0.8)), 0.55), BULB, 1.5, 0.30, 0, 0.18)
	_shop(k, Vector2(-9.0, -1.2), 0.0, 3.2)
	_shop(k, Vector2(-4.8, -1.2), 0.0, 3.6)
	_shop(k, Vector2(-0.8, -1.6), 0.0, 2.8)
	for i in 4:  # people up on the decks
		folk.add(p3(-9.5 + i * 3.2, 3.46, -0.2), rng.randf_range(-0.6, 0.6), pick(["idle", "talk", "listen"]), pick([1, 4, 5]), pick([People.RUST, People.TEAL, People.NIGHT]))
	folk.add(p3(-3.0, 9.45, -0.8), 0.3, "idle", People.HAT, People.NIGHT)
	folk.add(p3(-7.0, 9.45, -1.0), -0.5, "talk", People.DRESS, People.RUST)


## A counter with shelves of small bright things, a keeper, and room for people in front.
func _shop(k: Kit, q: Vector2, yaw: float, wide: float) -> void:
	var out := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var o := p3(q.x, 0, q.y)
	k.block(o + out * 0.9 + Vector3(0, 0.5, 0), Vector3(wide, 1.0, 0.6), WOOD, yaw)
	k.block(o + out * 0.9 + Vector3(0, 1.03, 0), Vector3(wide + 0.2, 0.07, 0.8), WOOD * 1.8, yaw)
	k.block(o - out * 0.62 + Vector3(0, 1.4, 0), Vector3(wide, 2.6, 0.12), WOOD * 0.8, yaw)
	for h: float in [0.9, 1.45, 2.0]:
		k.block(o - out * 0.45 + Vector3(0, h, 0), Vector3(wide, 0.05, 0.35), WOOD * 1.5, yaw)
		for i in int(wide * 5.0):
			var s := side * ((i + 0.5) / (wide * 5.0) - 0.5) * wide
			var c: Color = pick([Color(0.5, 0.28, 0.10), Color(0.30, 0.10, 0.06), Color(0.12, 0.22, 0.20), Color(0.55, 0.42, 0.2), Color(0.16, 0.10, 0.07)])
			k.pole(o - out * 0.42 + s + Vector3(0, h, 0), o - out * 0.42 + s + Vector3(0, h + rng.randf_range(0.14, 0.36), 0), 0.055, 0.04, c, 5, 0.35 if rng.randf() < 0.3 else 0.05)
	for i in int(wide * 3.0):
		var s := side * ((i + 0.5) / (wide * 3.0) - 0.5) * wide
		k.block(o + out * rng.randf_range(0.75, 1.05) + s + Vector3(0, 1.12, 0), Vector3(0.2, rng.randf_range(0.08, 0.25), 0.2), pick([Color(0.45, 0.25, 0.10), Color(0.35, 0.10, 0.07), Color(0.5, 0.4, 0.25)]), rng.randf(), 0.1)
	sparks.bulb(o + out * 0.6 + Vector3(0, 2.45, 0), BULB, 2.0, 0.8, 0, 0.12)
	sparks.bulb(o + out * 0.2 + Vector3(0, 1.6, 0), AMBER, 0.55, 2.0, 0, 0.0)
	var at2 := center + q
	folk.add(land.on(at2) + out * 0.25 if not land.is_solid(at2.x, at2.y) else o + out * 0.25, yaw, "work", pick([1, 4, 5]), pick([People.RUST, People.TEAL, People.SAND]))
	var front := at2 + Vector2(out.x, out.z) * 1.75
	for i in int(wide / 0.9):
		var s := front + Vector2(side.x, side.z) * ((i + 0.5) / float(int(wide / 0.9)) - 0.5) * wide
		if i % 2 == 0:
			folk.add(land.on(s), yaw + PI + rng.randf_range(-0.4, 0.4), pick(["talk", "listen", "idle"]), pick([1, 3, 4, 5]), pick([People.NIGHT, People.TEAL, People.RUST, People.STONE]))
		else:
			spot(s, yaw + PI, ["listen", "talk", "idle"][i % 3])


func _awnings() -> void:
	var k := kit()
	for a: Array in [[Vector2(-17, 9), 4.6, 3.8, 0.25, Color(0.34, 0.19, 0.09), 0.10], [Vector2(-8, 16), 3.8, 3.2, -0.15, Color(0.36, 0.21, 0.11), 0.09], [Vector2(17.5, 1), 3.8, 4.0, 0.1, Color(0.16, 0.27, 0.31), 0.02],
			[Vector2(17, 16), 4.6, 4.4, -0.3, Color(0.15, 0.26, 0.30), 0.02], [Vector2(3.5, 20), 3.8, 3.0, 0.35, Color(0.32, 0.19, 0.11), 0.08], [Vector2(14, -15), 4.6, 4.0, 0.2, Color(0.15, 0.25, 0.29), 0.02], [Vector2(-20, -10), 4.2, 4.6, 0.0, Color(0.16, 0.27, 0.31), 0.02]]:
		var c: Vector2 = a[0]
		var w: float = a[1]
		var d: float = a[2]
		var turn: float = a[3]
		var corners: Array[Vector3] = []
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var r := Vector2(q.x * w, q.y * d).rotated(turn)
			var p := p3(c.x + r.x, 3.1 + 0.7 * float(q.x * q.y > 0), c.y + r.y)
			corners.append(p)
			var foot := Vector3(p.x, DECK, p.z)
			k.pole(foot, p + Vector3(0, 0.3, 0), 0.05, 0.04, WOOD, 5)
			k.pole(p, foot + Vector3(q.x, 0, q.y) * 0.9, 0.012, 0.012, IRON, 3)
		k.cloth(corners[0], corners[1], corners[2], corners[3], 0.9, a[4], a[5], 10)
		for i in 4:
			for p in k.rope(corners[i], corners[(i + 1) % 4], 0.35, 0.012, IRON, 7):
				sparks.bulb(p - Vector3(0, 0.13, 0), BULB, 1.4, 0.26, 0, 0.2)
		lights.lamp(center + c, 7.0, AMBER, 1.5, LightField.STEADY, 0.3, 8.0)


func _stalls() -> void:
	var k := kit()
	_shop(k, Vector2(-19, 6.2), 0.2, 3.4)
	_shop(k, Vector2(-23, -9), PI * 0.5, 3.6)
	_shop(k, Vector2(15, -17.2), 0.2, 3.8)
	_shop(k, Vector2(19.5, 2.0), -PI * 0.5, 4.0)
	_shop(k, Vector2(17, 18.0), PI, 3.4)
	_shop(k, Vector2(1.5, 21.2), PI + 0.3, 3.0)
	for q: Vector2 in [Vector2(1, 8), Vector2(-13, 3), Vector2(10, 9), Vector2(-2, 15), Vector2(9, -10), Vector2(-15, 18), Vector2(21, 9)]:  # lamp posts
		var foot := p3(q.x, 0, q.y)
		_lattice(k, foot, 3.0, 0.17)
		k.block(foot + Vector3(0, 3.2, 0), Vector3(0.40, 0.45, 0.40), Color(1.0, 0.55, 0.20), 0.3, 1.5)
		k.block(foot + Vector3(0, 3.5, 0), Vector3(0.55, 0.08, 0.55), IRON, 0.3)
		sparks.bulb(foot + Vector3(0, 3.2, 0), AMBER, 1.3, 1.5, LightField.FIRE, 0.0)
		lights.lamp(center + q, 7.5, AMBER, 3.6, LightField.FIRE, 0.4, 9.0)
		land.block_disc(center + q, 0.4)
	for j in 40:  # crates, sacks, pots
		var q := Vector2(rng.randf_range(-23, 23), rng.randf_range(-22, 22))
		var near_edge := absf(q.x) > 18.0 or absf(q.y) > 18.0
		if near_edge and not land.is_solid(center.x + q.x, center.y + q.y):
			k.block(p3(q.x, 0.25, q.y), Vector3(rng.randf_range(0.4, 0.8), 0.5, rng.randf_range(0.4, 0.8)), WOOD * rng.randf_range(0.6, 1.5), rng.randf())


func _seats() -> void:
	var k := kit()
	for t: Array in [[Vector2(-18, 10.5), 0.3], [Vector2(-14.5, 8.2), 0.2], [Vector2(-8, 13.2), -0.1], [Vector2(-4.6, 15.4), 0.1], [Vector2(14, 5.4), 0.1], [Vector2(12.5, 1.6), 0.0], [Vector2(15, 12), -0.3], [Vector2(12.0, 15.0), -0.2], [Vector2(4, 17), 0.35], [Vector2(12, -13), 0.2], [Vector2(-19, -12.5), 0.0]]:
		var c: Vector2 = t[0]
		var yaw: float = t[1]
		var side := Vector2(cos(yaw), -sin(yaw))
		var out := Vector2(sin(yaw), cos(yaw))
		k.block(p3(c.x, 0.74, c.y), Vector3(1.9, 0.07, 0.8), WOOD * 1.5, yaw)
		for s: float in [-1.0, 1.0]:
			var b := c + out * s * 0.85
			k.block(p3(b.x, 0.44, b.y), Vector3(1.9, 0.07, 0.32), WOOD * 1.3, yaw)
			for e: float in [-0.75, 0.75]:
				var l := c + side * e + out * s * 0.3
				k.pole(p3(l.x, 0, l.y), p3(l.x, 0.72, l.y), 0.04, 0.04, WOOD, 4)
				var l2 := b + side * e
				k.pole(p3(l2.x, 0, l2.y), p3(l2.x, 0.44, l2.y), 0.04, 0.04, WOOD, 4)
				if rng.randf() < 0.78:
					var p := b + side * e * 0.75
					folk.add(p3(p.x, 0, p.y), yaw + (PI if s > 0 else 0.0) + rng.randf_range(-0.15, 0.15), "bench", pick([1, 4, 5, 3]), pick([People.NIGHT, People.TEAL, People.RUST, People.STONE, People.SAND]))
		for i in 5:
			var p := c + side * rng.randf_range(-0.8, 0.8) + out * rng.randf_range(-0.25, 0.25)
			k.pole(p3(p.x, 0.78, p.y), p3(p.x, 0.78 + rng.randf_range(0.1, 0.28), p.y), 0.045, 0.03, pick([Color(0.4, 0.22, 0.08), Color(0.12, 0.2, 0.16), Color(0.35, 0.3, 0.25)]), 6, 0.25)
		sparks.bulb(p3(c.x, 1.0, c.y), AMBER, 1.0, 0.7, LightField.FIRE, 0.12)
		lights.lamp(center + c, 3.2, AMBER, 1.3, LightField.FIRE)
		land.block_rect(center + c, Vector2(1.0, 1.0), -yaw)
	# rugs with people sitting in circles
	for r: Array in [[Vector2(-6, 6.5), 0.35], [Vector2(5.5, 12.5), -0.4], [Vector2(20, -7), 0.2]]:
		var c: Vector2 = r[0]
		for i in 9:
			var q := c + Vector2((i - 4) * 0.42, 0).rotated(-r[1])
			k.block(p3(q.x, 0.02, q.y), Vector3(0.42, 0.03, 2.4), [Color(0.05, 0.22, 0.26), Color(0.36, 0.15, 0.06), Color(0.30, 0.24, 0.10), Color(0.04, 0.12, 0.17)][i % 4], r[1])
		for i in 5:
			var a := TAU * i / 5.0
			var q := c + Vector2(cos(a), sin(a)) * 0.95
			folk.add(p3(q.x, 0.02, q.y), facing(q, c), pick(["sit", "sit_talk", "sit"]), pick([1, 5, 3]), pick([People.NIGHT, People.TEAL, People.RUST]))
		sparks.bulb(p3(c.x, 0.35, c.y), AMBER, 1.0, 0.6, LightField.FIRE, 0.15)


## Bulbs on long wires from trunk to trunk and up to the house.
func _wires() -> void:
	var k := kit()
	var posts: Array[Vector3] = []
	for q: Vector2 in [Vector2(-24, 14), Vector2(-13, 22), Vector2(6, 24), Vector2(22, 19), Vector2(24, 6), Vector2(24, -9), Vector2(17, -21), Vector2(-24, -2), Vector2(-22, -18), Vector2(-10, -22)]:
		world.forest.plant("pine%d" % (posts.size() % 3), land.on(center + q), 1.15)
		land.block_disc(center + q, 0.8)
		posts.append(p3(q.x, rng.randf_range(5.5, 8.0), q.y))
	var roof := [p3(-10, 9.6, 0), p3(0.8, 9.6, 0), p3(2.7, 4.6, 0.5), p3(7.7, 4.5, -1.3), p3(-11, 11.0, -5)]
	for i in posts.size():
		for to: Vector3 in [roof[i % 5], posts[(i + 1) % posts.size()], roof[(i + 2) % 5] if i % 2 else posts[(i + 3) % posts.size()]]:
			var n := int(posts[i].distance_to(to) / 1.5)
			for p in k.rope(posts[i], to, posts[i].distance_to(to) * rng.randf_range(0.05, 0.10), 0.014, IRON, maxi(n, 4)):
				if rng.randf() < 0.5:
					sparks.bulb(p - Vector3(0, 0.18, 0), BULB, 1.15, rng.randf_range(0.26, 0.5), LightField.BREATHE if rng.randf() < 0.2 else 0, 0.22)


func _strollers() -> void:
	for j in 230:
		var q := Vector2(rng.randf_range(-22, 22), rng.randf_range(-21, 23))
		if land.is_solid(center.x + q.x, center.y + q.y) or absf(q.x - 8.0) < 1.6 or absf(q.y - 10.5) < 1.2:
			continue
		var yaw := rng.randf() * TAU
		var suit: int = pick([People.NIGHT, People.TEAL, People.RUST, People.STONE, People.NIGHT])
		folk.add(p3(q.x, 0, q.y), yaw, pick(["talk", "idle", "listen"]), pick([1, 1, 4, 5, 3]), suit)
		if j % 3 == 0:
			var r := q + Vector2(sin(yaw), cos(yaw)) * 0.95
			if not land.is_solid(center.x + r.x, center.y + r.y):
				folk.add(p3(r.x, 0, r.y), yaw + PI, pick(["listen", "talk"]), pick([1, 5, 4]), pick([People.TEAL, People.SAND, People.NIGHT]))
