extends Place
## Strand Ballroom: a raised floor in the dark woods where couples turn among cones of hanging light.

const ICE := Color(0.42, 0.86, 1.0)
const PEARL := Color(0.86, 0.90, 1.0)
const DECK := 1.1
var cones: Array[Vector3] = []


func _init() -> void:
	title = "Strand Ballroom"
	center = Vector2(-104, 6)
	radius = 27.0
	air = Color(0.10, 0.22, 0.28)
	air_amount = 0.30
	ambient = Color(0.10, 0.135, 0.17)


func lay() -> void:
	var boards := {"pattern": 0, "tint": Color(0.80, 0.84, 0.88), "turn": 0.35, "cell": 0.30, "gloss": 0.5}
	floor_rect(center + Vector2(-4, 0), Vector2(16, 13), 0.35, DECK, boards, 1.6, 1.2)
	floor_rect(center + Vector2(13, -9).rotated(0.0), Vector2(10, 9), 0.35, DECK, boards, 1.6, 1.2)


func build() -> void:
	# where the cones hang: a loose grid with open floor left between
	var open: Array[Vector2] = [Vector2(-7, 6), Vector2(3, -2), Vector2(15, -8), Vector2(-13, -5)]
	for k in 90:
		var q := Vector2(rng.randf_range(-19, 11), rng.randf_range(-12, 12)) if k % 3 else Vector2(rng.randf_range(5, 22), rng.randf_range(-17, -1))
		var ok := true
		for o in open:
			ok = ok and q.distance_to(o) > 4.4
		for o in cones:
			ok = ok and q.distance_to(Vector2(o.x, o.y)) > 2.9
		if ok and absf(land.height_at(center.x + q.x, center.y + q.y) - DECK) < 0.05:
			cones.append(Vector3(q.x, q.y, rng.randf_range(0.75, 1.25)))
	for q in cones:
		var p := at(q.x, q.y)
		var warm: Color = PEARL if rng.randf() < 0.45 else ICE
		sparks.cloud(Sparks.STRANDS, p + Vector3(0, 0.1, 0), warm, 1.0, 1.9 * q.z, 9.5 * q.z, 3)
		lights.lamp(Vector2(p.x, p.z), 5.0, warm, 0.8, LightField.BREATHE, 0.5, 8.0)
		forest_sapling(p, q.z)
	for o in open:
		var p := center + o
		lights.lamp(p, 10.0, ICE, 4.2, LightField.BREATHE, 1.6, 15.0)
	# couples and those who watch
	for o in open:
		for k in 5:
			var a := TAU * k / 5.0 + rng.randf()
			var p := center + o + Vector2(cos(a), sin(a)) * rng.randf_range(1.4, 3.8)
			pair(p, a)
	for k in 60:
		var q: Vector3 = pick(cones)
		var a := rng.randf() * TAU
		var p := center + Vector2(q.x, q.y) + Vector2(cos(a), sin(a)) * rng.randf_range(2.0, 2.8)
		if absf(land.height_at(p.x, p.y) - DECK) > 0.05:
			continue
		var near: Vector2 = open[0]
		for o in open:
			if (center + o).distance_to(p) < (center + near).distance_to(p):
				near = o
		var suit: int = pick([People.NIGHT, People.NIGHT, People.SILVER, People.BLACK_GOWN, People.STONE])
		folk.add(land.on(p), facing(p, center + near) + rng.randf_range(-0.7, 0.7), pick(["idle", "listen", "talk", "idle"]), pick([People.GOWN, People.TROUSERS, People.TROUSERS, People.GOWN]), suit)


func pair(p: Vector2, yaw: float) -> void:
	var d := Vector2(sin(yaw), cos(yaw)) * 0.27
	folk.add(land.on(p - d), yaw, "lead", People.TROUSERS, People.NIGHT)
	folk.add(land.on(p + d), yaw + PI, "follow", People.GOWN, pick([People.SILVER, People.WHITE, People.BLACK_GOWN]))


func forest_sapling(p: Vector3, size: float) -> void:
	if rng.randf() < 0.55:
		world.forest.plant("sapling%d" % (rng.randi() % 2), p, size)
