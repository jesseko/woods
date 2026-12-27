extends Node3D
## The demo: the world, the one you play, a camera, sound, and a few words on the screen.

const START := Vector2(-31, 34)

var world := World.new()
var hero := Hero.new()
var rig := CameraRig.new()
var sound := SoundWorld.new()
var hud := Hud.new()


func _ready() -> void:
	Keys.make()
	add_child(world)
	if Shooter.wanted():
		var shooter := Shooter.new()
		add_child(shooter)
		shooter.run(world)
		return
	hero.position = Vector3(START.x, 0, START.y)
	add_child(hero)
	hero.setup(world)
	world.focus = hero
	add_child(rig)
	rig.setup(world, hero)
	add_child(sound)
	sound.setup(world, hero)
	add_child(hud)
	hud.setup(world, rig)
	process_priority = -10
	hero.dived.connect(dive)
	if Film.wanted():
		var film := Film.new()
		add_child(film)
		film.run(self)


func _process(_dt: float) -> void:
	# lamps that move are gathered anew each frame: everyone adds theirs after this, and the last one sends them
	world.lights.send()
	world.lights.begin()
	world.crowd.hero_pos = hero.global_position
	world.crowd.hero_calls = hero.holding > 0.4


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode - KEY_0
		if k >= 0 and k <= 9:
			go_to(world.places.keys()[(k + 9) % 10])
		elif event.keycode == KEY_G:
			_scale = {1.0: 0.75, 0.75: 0.5, 0.5: 1.0}[_scale]
			get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			get_viewport().scaling_3d_scale = _scale
			hud.say("Picture detail: %d%%   (%d frames a second)" % [_scale * 100, Engine.get_frames_per_second()])
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()


## Into the Star Well, and back out of it, through a moment of dark.
func dive() -> void:
	if _diving:
		return
	_diving = true
	var dark := create_tween()
	dark.tween_method(func(v: float) -> void: world.look.lens.set_shader_parameter("fade", v), 0.0, 1.0, 0.5)
	await dark.finished
	if hero.under:
		hero.under = false
		var tree: Place = world.places.tree
		var out: Vector2 = tree.center + tree.WELL + Vector2(1, 0.8).normalized() * (tree.WELL_R + 2.0)
		hero.place_at(out)
		rig.set_mode(rig.mode, true)
	else:
		hero.under = true
		hero.global_position = Vector3(world.under.center.x, world.under.TOP - 5.0, world.under.center.y) - Vector3(world.under.RIVER.x, 0, world.under.RIVER.y) * 9.0
		hero.velocity = Vector3.ZERO
		hero.yaw = atan2(world.under.RIVER.x, world.under.RIVER.y)
		hero._knots.clear()
		rig.turn = hero.yaw + PI
		rig.tilt = -0.80
		rig.distance = 7.5
		rig._at = hero.global_position
	world.show_land(not hero.under)
	world.settle(Vector2(hero.global_position.x, hero.global_position.z), 1.0)
	var light := create_tween()
	light.tween_method(func(v: float) -> void: world.look.lens.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
	_diving = false

var _diving := false
var _scale := 1.0


## Set down at the edge of a place, facing in.
func go_to(id: String) -> void:
	if hero.under:
		hero.under = false
		world.show_land(true)
	var place: Place = world.places[id]
	var way: PackedVector2Array = world.links[id][0][1]
	hero.place_at(way[0])
	hero.yaw = Place.facing(way[0], place.center)
	rig.snap()
	world.settle(way[0], 1.0)
