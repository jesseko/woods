extends Place
## The Crossing: open snow where long lines of walkers meet in a green pool of light.

const GREEN := Color(0.40, 1.0, 0.72)
const WHITE := Color(1.0, 0.95, 0.88)


func _init() -> void:
	title = "The Crossing"
	center = Vector2(-48, 44)
	radius = 22.0
	air = Color(0.07, 0.095, 0.10)
	air_amount = 0.30
	ambient = Color(0.12, 0.135, 0.15)
	saturation = 0.8


func lay() -> void:
	land.wear_disc(center, 12.0, 0.9)


func build() -> void:
	var k := kit()
	lights.lamp(center, 15.0, GREEN, 1.5, LightField.BREATHE, 0.55, 20.0)
	lights.lamp(center + Vector2(13, 8), 9.0, WHITE, 2.3, LightField.BREATHE, 0.4, 12.0)
	lights.lamp(center + Vector2(-15, -7), 8.0, WHITE, 0.9, LightField.BREATHE, 0.2, 12.0)
	# two needles of light with sparks climbing round them
	for q: Vector2 in [Vector2(-1.5, -3), Vector2(12, -9)]:
		var p := at(q.x, q.y)
		k.pole(p, p + Vector3(0, 15, 0), 0.016, 0.004, Color(0.35, 1.0, 0.7), 4, 1.4 if q.x < 0 else 0.5)
		sparks.cloud(Sparks.PILLAR, p, GREEN if q.x < 0 else WHITE, 0.55, 1.0, 17.0, 1)
		sparks.bulb(p + Vector3(0, 0.3, 0), GREEN if q.x < 0 else WHITE, 1.6, 0.8, LightField.BREATHE, 0.1)
	# threads that arc from one gathering to another
	var ends: Array[Vector2] = [Vector2(-1.5, -3), Vector2(13, 6), Vector2(-13, -8), Vector2(6, 13), Vector2(12, -9), Vector2(-8, 12)]
	for j in 7:
		var a := ends[j % 6]
		var b := ends[(j * 2 + 1) % 6]
		if a == b: continue
		var pa := at(a.x, a.y, 1.4)
		var pb := at(b.x, b.y, 1.4)
		var up := a.distance_to(b) * 0.42
		var last := pa
		var c := Color(0.35, 1.0, 0.68) if j % 2 else Color(1.0, 0.55, 0.42)
		for s in range(1, 25):
			var t := s / 24.0
			var p := pa.lerp(pb, t) + Vector3(0, up * 4.0 * t * (1.0 - t), 0)
			k.pole(last, p, 0.010, 0.010, c, 3, 0.55)
			if s % 5 == (j % 5):
				sparks.bulb(p, c, 1.2, 0.30, LightField.BREATHE, 0.16)
			last = p
	for j in 100:
		var a := rng.randf() * TAU
		var r := 3.0 + 17.0 * sqrt(rng.randf())
		var p := round_point(a, r)
		var yaw := rng.randf() * TAU
		var suit: int = pick([People.NIGHT, People.NIGHT, People.STONE, People.NIGHT])
		folk.add(land.on(p), yaw, pick(["idle", "talk", "listen"]), pick([People.TROUSERS, People.CLOAK, People.DRESS, People.HAT]), suit)
		if rng.randf() < 0.65:  # mostly in twos and threes
			var q := p + Vector2(sin(yaw), cos(yaw)) * rng.randf_range(0.8, 1.1)
			folk.add(land.on(q), yaw + PI + rng.randf_range(-0.3, 0.3), pick(["listen", "talk", "idle"]), pick([People.TROUSERS, People.DRESS]), suit)
	for j in 14:
		var p := round_point(TAU * j / 14.0, 6.0 + (j % 3) * 2.5)
		spot(p, facing(p, center), ["idle", "raise", "listen", "glance"][j % 4])
