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
		elif event.keycode == KEY_ESCAPE:
			get_tree().quit()


## Set down at the edge of a place, facing in.
func go_to(id: String) -> void:
	var place: Place = world.places[id]
	var way: PackedVector2Array = world.links[id][0][1]
	hero.place_at(way[0])
	hero.yaw = Place.facing(way[0], place.center)
	rig.snap()
	world.settle(way[0], 1.0)
