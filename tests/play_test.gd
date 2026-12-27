extends Node
## Plays the real demo with pretend key presses: walking, running, cameras, the light, jumping to places, the dive.
##   godot --headless --path . --fixed-fps 30 res://tests/play_test.tscn

var main: Node
var bad := 0


func _ready() -> void:
	main = load("res://scenes/woods.tscn").instantiate()
	add_child(main)
	await wait(0.5)
	var hero: Hero = main.hero
	var rig: CameraRig = main.rig
	print("lamps on the ground: ", main.world.lights._ground.size() / 12)
	for mode in 3:
		check(rig.mode == mode, "camera %d is on" % mode)
		var from := hero.global_position
		hold("up", true)
		await wait(2.0)
		var went := hero.global_position - from
		check(went.length() > 2.5, "walked %.1f m with camera %d" % [went.length(), mode])
		var away: Vector3 = hero.global_position - rig.camera.global_position
		check(Vector2(went.x, went.z).normalized().dot(Vector2(away.x, away.z).normalized()) > 0.7, "up means away from the camera")
		hold("up", false)
		tap(KEY_C)
		await wait(1.5)
	check(rig.mode == 0, "the camera key comes round again")
	hold("light", true)
	await wait(12.0)
	print("     lights with you: %d" % main.world.crowd.hero_lights)
	var with := 0
	for s in main.world.crowd.state:
		if s == Crowd.FOLLOW: with += 1
	check(with > 0, "%d people came to the light" % with)
	hold("light", false)
	for k in 10:
		tap((KEY_0 + k) as Key)
		await wait(0.7)
		var id: String = main.world.places.keys()[(k + 9) % 10]
		check(main.world.here.id == id, "key %d leads to %s" % [k, main.world.places[id].title])
		check(not main.world.land.is_solid(hero.global_position.x, hero.global_position.z), "and it is a place to stand")
	var tree: Place = main.world.places.tree
	hero.place_at(tree.center + tree.WELL + Vector2(tree.WELL_R + 1.5, 0))
	await wait(0.4)
	tap(KEY_SPACE)
	await wait(2.0)
	check(hero.under and hero.global_position.y < -30.0, "dived into the well")
	hold("up", true)
	await wait(3.0)
	hold("up", false)
	check(hero.speed > 0.4, "can swim")
	tap(KEY_SPACE)
	await wait(2.0)
	check(not hero.under and hero.global_position.y > -3.0, "and came back up")
	tap(KEY_X)
	await wait(0.5)
	check(hero.sitting, "sits down")
	check(main.sound._layers.size() == 23, "all 23 layers of the music are there")
	print("play test: ", "FAILED, %d wrong" % bad if bad else "passed")
	get_tree().quit(1 if bad else 0)


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok " if ok else "BAD", what])
	if not ok: bad += 1


func wait(s: float) -> void:
	for k in int(s * 30.0):
		await get_tree().process_frame


func hold(action: String, on: bool) -> void:
	if on: Input.action_press(action)
	else: Input.action_release(action)


func tap(key: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
