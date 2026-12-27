extends Place
## Lotus Stage: two great metal lotuses over pale round stages. Gowned dancers, and a crowd holding candles.

const ICE := Color(0.35, 0.88, 1.0)
const MOON := Color(0.90, 0.95, 1.0)
const FLAME := Color(1.0, 0.62, 0.30)
var stages: Array[Vector3] = [Vector3(-9, 4, 10.5), Vector3(12, -7, 9.0)]  # x, z, radius
var _next := 6.0


func _init() -> void:
	title = "Lotus Stage"
	center = Vector2(4, -94)
	radius = 34.0
	air = Color(0.06, 0.13, 0.17)
	air_amount = 0.35
	ambient = Color(0.17, 0.21, 0.25)


func lay() -> void:
	land.wear_disc(center, 30.0, 0.9)
	var stone := {"pattern": 3, "tint": Color(0.86, 0.87, 0.89), "cell": 1.9, "gloss": 0.6, "seam": 0.5}
	for s in stages:
		var p := center + Vector2(s.x, s.y)
		for step in 4:
			floor_disc(p, s.z + (3 - step) * 0.75, 0.22 * (step + 1), stone, 0.24, 0.3)
		land.block_disc(p, 2.3)


func build() -> void:
	var petal := ShaderMaterial.new()
	petal.shader = preload("res://shaders/petal.gdshader")
	world.materials["petal"] = petal
	var k := kit()
	var metal := Color(0.030, 0.036, 0.042)
	for s in stages:
		var p := at(s.x, s.y)
		var big := s.z / 10.5
		var neck := 7.6 * big
		for j in 22:  # stem: rods that lean out at the top like a sheaf
			var a := TAU * j / 22.0
			var r := (0.95 + 0.4 * (j % 3)) * big
			var o := Vector3(cos(a), 0, sin(a))
			var low := p + o * r * 1.05
			var mid := p + o * r * 0.85 + Vector3(0, neck * 0.7, 0)
			var top := p + o * r * 2.1 + Vector3(0, neck + 0.6, 0)
			k.pole(low, mid, 0.10, 0.075, metal, 5)
			k.pole(mid, top, 0.075, 0.06, metal, 5)
		for ring in 3:
			var count: int = [6, 7, 8][ring]
			for j in count:
				_petal(kit("petal"), p + Vector3(0, neck, 0), TAU * (j + ring * 0.5) / count, [5.2, 7.2, 9.2][ring] * big, [0.60, 1.05, 1.46][ring], metal)
		var xz := Vector2(p.x, p.z)
		sparks.bulb(p + Vector3(0, neck + 1.5, 0), ICE, 1.0, 4.5 * big, LightField.BREATHE, 0.0)
		sparks.cloud(Sparks.EMBERS, p + Vector3(0, neck + 1.0, 0), ICE, 0.8, 3.2, 16.0, 1)
		sparks.bulb(p + Vector3(0, neck + 4.5, 0), ICE, 0.5, 7.0 * big, LightField.BREATHE, 0.0)
		lights.lamp(xz, s.z * 1.5, MOON, 1.5, LightField.BREATHE, 0.55, 18.0)
		lights.lamp(xz, 7.0, ICE, 0.3, LightField.BREATHE, 1.3, 17.0)
		for j in 4:  # pools of light on the stage
			var a := TAU * j / 4.0 + s.x
			lights.lamp(xz + Vector2(cos(a), sin(a)) * s.z * 0.62, 3.6, MOON, 2.4, LightField.BREATHE)
		for j in 620:  # petals on the floor
			var a := rng.randf() * TAU
			var r := s.z * 1.15 * sqrt(rng.randf())
			var q := xz + Vector2(cos(a), sin(a)) * r
			k.scrap(land.on(q, 0.03), rng.randf_range(0.07, 0.14), Color(0.46, 0.07, 0.10) * rng.randf_range(0.6, 1.3), rng.randf() * TAU)
		for j in 13:
			var a := TAU * j / 13.0 + rng.randf_range(-0.2, 0.2)
			var r := s.z * rng.randf_range(0.42, 0.86)
			var q := xz + Vector2(cos(a), sin(a)) * r
			folk.add(land.on(q), a + rng.randf_range(-1.2, 1.2), pick(["swirl", "swirl", "swirl", "idle", "bow"]), People.GOWN, pick([People.BLACK_GOWN, People.BLACK_GOWN, People.NIGHT, People.WINE]), 0.0, 1.06)
	# the crowd, packed close behind the steps and looser further out
	for j in 5200:
		var a := rng.randf() * TAU
		var r := 29.0 * sqrt(rng.randf())
		var p := round_point(a, r)
		var best := 0
		var gap := 99.0
		for i in 2:
			var d := p.distance_to(center + Vector2(stages[i].x, stages[i].y)) - stages[i].z - 2.5
			if d < gap:
				gap = d
				best = i
		if gap < 0.6 or rng.randf() > exp(-gap * 0.10) or _lane(p):
			continue
		var stage := center + Vector2(stages[best].x, stages[best].y)
		var lit := rng.randf() < 0.17
		folk.add(land.on(p), facing(p, stage) + rng.randf_range(-0.3, 0.3), "candle" if lit else pick(["idle", "idle", "listen", "idle", "raise" if rng.randf() < 0.3 else "idle"]),
			pick([People.TROUSERS, People.TROUSERS, People.DRESS, People.CLOAK, People.HAT, People.GOWN]), pick([People.NIGHT, People.NIGHT, People.NIGHT, People.STONE, People.INDIGO]), 1.0 if lit else 0.0)
	sparks.cloud(Sparks.CLOUD, at(0, -10, 13), Color(1.0, 0.75, 0.5), 0.35, 34.0, 9.0, 2)
	for j in 18:
		var i := j % 2
		var a := TAU * j / 18.0
		var p := center + Vector2(stages[i].x, stages[i].y) + Vector2(cos(a), sin(a)) * (stages[i].z + 4.0)
		if not _lane(p):
			spot(p, facing(p, center + Vector2(stages[i].x, stages[i].y)), ["candle", "clap", "raise", "candle"][j % 4])


## A way through the crowd for people who walk.
func _lane(p: Vector2) -> bool:
	var q := p - center
	return absf(q.x - 0.4 * (q.y - 2.0) + 1.0) < 1.7 or absf(q.y - 21.0) < 1.6


func _petal(k: Kit, foot: Vector3, a: float, length: float, open: float, metal: Color) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	k.sheet(10, 16, func(s: float, t: float) -> Vector3:
		var x := (s - 0.5) * 2.0
		var wide := length * 0.33 * pow(sin(PI * pow(t, 0.72) * 0.97 + 0.03), 0.85) * (1.0 - 0.15 * t)
		var bend := open * (0.55 + 0.75 * t) - 0.95 * t * t * open * 0.75
		var along := length * t
		var p := foot + out * (0.7 + along * sin(bend)) + Vector3.UP * along * cos(bend)
		return p + side * wide * x + (Vector3.UP * 0.5 - out * 0.5) * wide * 0.55 * x * x,
		func(s: float, t: float) -> Array: return [Color(metal.r, metal.g, metal.b, 1.0), Vector2(s, t)])


## Every so often the dancers reach a height, and the arms of the crowd go up in a ring from the stage.
func live(dt: float, _near: float) -> void:
	_next -= dt
	if _next < 0.0:
		_next = rng.randf_range(13.0, 21.0)
		var s: Vector3 = stages[rng.randi() % 2]
		world.send_ripple(center + Vector2(s.x, s.y), 0.75, 30.0)
