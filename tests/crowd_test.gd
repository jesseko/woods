extends Node
## Lets the crowd live for three minutes with nobody watching, then checks that it behaved.
##   godot --headless --path . --fixed-fps 30 res://tests/crowd_test.tscn

var world := World.new()
var passed := 0
var worst_jump := 0.0


func _ready() -> void:
	add_child(world)
	var c := world.crowd
	c.light_landed.connect(func(_p: Vector3, _h: bool): passed += 1)
	c.hero_pos = Vector3(-31, 0, 34)
	var seen_states := {}
	var visited := {}
	var last := c.px.duplicate()
	var stood_in_wall := 0
	var overlaps := 0
	var checks := 0
	var t0 := Time.get_ticks_usec()
	for f in 5400:
		world.lights.begin()
		await get_tree().process_frame
		if f == 3000:
			c.hero_calls = true
		if f % 30 == 0:
			checks += 1
			for i in c.n:
				seen_states[c.state[i]] = seen_states.get(c.state[i], 0) + 1
				if is_nan(c.px[i]) or absf(c.px[i]) > 160.0:
					fail("someone left the map: %d" % i)
				if c.state[i] < c.ORBIT and world.land.is_solid(c.px[i], c.pz[i]):
					stood_in_wall += 1
				if c.state[i] == c.STAY and c.home[i] != "":
					visited[c.home[i]] = visited.get(c.home[i], 0) + 1
			for i in range(0, 430, 3):
				for j in range(i + 1, 430):
					if Vector2(c.px[i] - c.px[j], c.pz[i] - c.pz[j]).length_squared() < 0.05:
						overlaps += 1
		for i in range(0, 430, 7):
			worst_jump = maxf(worst_jump, absf(c.px[i] - last[i]))
		last = c.px.duplicate()
	var ms := (Time.get_ticks_usec() - t0) / 5400.0 / 1000.0
	var following := 0
	for i in c.n:
		if c.state[i] == c.FOLLOW: following += 1
	var people: int = checks * c.n
	print("a frame takes %.2f ms without drawing" % ms)
	print("lights passed: %d, with the player at the end: %d, people following: %d" % [passed, c.hero_lights, following])
	print("time spent (route, approach, stay, gather, follow, orbit, tag): ", range(7).map(func(k: int): return "%d%%" % (100.0 * seen_states.get(k, 0) / people)))
	print("places where people stopped: ", visited)
	print("in a wall: %.2f%% of the time. Standing in each other: %.3f pairs a second. Biggest step in a frame: %.2f m" % [100.0 * stood_in_wall / people, overlaps / float(checks), worst_jump])
	if passed < 100: fail("lights hardly travel")
	if visited.size() < 8: fail("people don't reach the places")
	if stood_in_wall > people * 0.02: fail("people stand in walls")
	if worst_jump > 0.5: fail("somebody jumped")
	print("crowd test: ", "FAILED" if _failed else "passed")
	get_tree().quit(1 if _failed else 0)

var _failed := false


func fail(why: String) -> void:
	_failed = true
	print("  not right: ", why)
