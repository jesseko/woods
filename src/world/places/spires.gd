extends Place
## Ember Spires: black needles round a ring of small fires, red lanterns, a slow crowd. The middle of the map.

const EMBER := Color(1.0, 0.42, 0.16)
const RED := Color(1.0, 0.13, 0.08)
const WARM := Color(1.0, 0.80, 0.58)


func _init() -> void:
	title = "Ember Spires"
	center = Vector2(0, 0)
	radius = 31.0
	air = Color(0.19, 0.225, 0.265)
	air_amount = 0.5
	ambient = Color(0.31, 0.345, 0.385)


func lay() -> void:
	land.wear_disc(center, 27.0, 0.8)
	floor_disc(center, 9.0, 0.35, {"pattern": 3, "tint": Color(0.05, 0.05, 0.052), "cell": 0.75}, 0.6)
	floor_disc(center, 6.2, 0.6, {"pattern": 3, "tint": Color(0.04, 0.038, 0.04), "cell": 0.6}, 0.6)
	land.block_disc(center, 5.4)


func build() -> void:
	var k := kit()
	var black := Color(0.018, 0.018, 0.021)
	var needles: Array[Vector3] = [Vector3(0, 0, 25), Vector3(2.1, -1.0, 15), Vector3(-2.0, 1.2, 12), Vector3(0.7, 2.4, 9), Vector3(-1.2, -2.3, 13.5), Vector3(3.2, 1.6, 8), Vector3(-3.4, -0.7, 7.5)]
	for q in needles:
		var p := at(q.x, q.y)
		var r := q.z * 0.062
		k.pole(p, p + Vector3(0, q.z, 0), r, 0.02, black, 4)
		k.pole(p, p + Vector3(0, q.z * 0.8, 0), r * 1.25, 0.03, black * 0.8, 3)
		for h in 14:  # small lit slits
			var y := q.z * (0.05 + 0.055 * h)
			var a := rng.randf() * TAU
			var rr := lerpf(r, 0.02, y / q.z) * 0.85
			k.block(p + Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.05, 0.22, 0.05), Color(1.0, 0.5, 0.25), a, 0.9)
	for j in 44:  # thin rods, a black thicket
		var a := rng.randf() * TAU
		var r := rng.randf_range(5.0, 8.6)
		var p := at(cos(a) * r, sin(a) * r)
		k.pole(p, p + Vector3(0, rng.randf_range(2.5, 8.0), 0), 0.07, 0.01, black, 4)
	for j in 46:  # the ring of flames
		var a := TAU * j / 46.0
		var p := at(cos(a) * 8.7, sin(a) * 8.7)
		k.pole(p, p + Vector3(0, 0.55, 0), 0.05, 0.09, black, 5)
		sparks.bulb(p + Vector3(0, 0.75, 0), EMBER, 1.0, 0.42, LightField.FIRE, 0.18)
		if j % 3 == 0:
			lights.lamp(Vector2(p.x, p.z) + Vector2(cos(a), sin(a)) * 0.8, 3.6, EMBER, 1.1, LightField.FIRE, 0.16, 8.0)
	sparks.cloud(Sparks.EMBERS, at(0, 0), EMBER, 0.45, 8.0, 14.0, 1)
	lights.lamp(center + Vector2(1.0, 4.4), 3.2, EMBER, 3.0, LightField.FIRE, 0.2, 6.0)
	sparks.bulb(at(1.0, 4.4, 0.5), EMBER, 2.2, 1.2, LightField.FIRE, 0.12)
	lights.lamp(center, 8.0, EMBER, 0.10, LightField.FIRE, 0.45, 26.0)
	# red lanterns on tall thin poles
	for j in 84:
		var a := rng.randf() * TAU
		var r := rng.randf_range(11.5, 32.0)
		var p := at(cos(a) * r, sin(a) * r)
		var h := rng.randf_range(2.6, 5.2)
		k.pole(p, p + Vector3(0, h, 0), 0.025, 0.018, black, 3)
		k.pole(p + Vector3(0, h - 0.16, 0), p + Vector3(0, h + 0.16, 0), 0.17, 0.11, Color(1.0, 0.10, 0.05), 7, 1.7, true)
		sparks.bulb(p + Vector3(0, h, 0), RED, 0.8, 0.75, 0, 0.0)
		if j % 2 == 0:
			lights.lamp(Vector2(p.x, p.z), 4.0, RED, 0.22, LightField.BREATHE)
	# warm lamps where the paths come in
	for j in 13:
		var a := TAU * j / 13.0 + 0.2
		var r := 22.0 + 4.0 * sin(j * 2.3)
		var p := center + Vector2(cos(a), sin(a)) * r
		var top := land.on(p) + Vector3(0, 4.2, 0)
		k.pole(land.on(p), top, 0.05, 0.04, black, 5)
		sparks.bulb(top, WARM, 1.5, 0.7, 0, 0.14)
		lights.lamp(p, 9.0, WARM, 2.8, LightField.BREATHE, 0.55, 12.0)
	lights.lamp(center + Vector2(9, 26), 6.0, RED, 1.6, LightField.BREATHE, 0.3, 9.0)
	for j in 150:  # stands of spruce break the ring up
		var a := floorf(rng.randf() * 8.0) * TAU / 8.0 + 0.33 + rng.randf_range(-0.13, 0.13)
		var r := rng.randf_range(12.5, 30.0)
		var p := round_point(a, r)
		world.forest.plant("spruce%d" % (rng.randi() % 3), land.on(p), rng.randf_range(0.45, 1.05))
		land.block_disc(p, 0.45)
	# the crowd that stands: thick near the fire, thinner outside
	for j in 1900:
		var a := rng.randf() * TAU
		var r := 10.2 + 17.0 * pow(rng.randf(), 1.5)
		var p := round_point(a, r)
		if fposmod(a - 0.33 + TAU / 16.0, TAU / 8.0) < 0.36 and r > 12.0 or land.is_solid(p.x, p.y):
			continue
		if absf(fposmod(a, PI * 0.5) - PI * 0.25) < 0.10:
			continue  # lanes for walkers
		var look_in := facing(p, center) + rng.randf_range(-0.5, 0.5)
		if rng.randf() < 0.2:
			look_in = rng.randf() * TAU
		folk.add(land.on(p), look_in, pick(["idle", "idle", "listen", "talk", "candle"]), pick([People.TROUSERS, People.TROUSERS, People.CLOAK, People.HAT, People.DRESS, People.GOWN]),
			pick([People.NIGHT, People.NIGHT, People.NIGHT, People.STONE, People.WINE, People.RUST]))
	for j in 26:
		var a := TAU * j / 26.0 + 0.1
		var p := round_point(a, 11.0 + (j % 3) * 1.1)
		spot(p, facing(p, center), ["idle", "candle", "raise", "listen"][j % 4])
