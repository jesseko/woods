class_name World
extends Node3D
## Puts the whole landscape together: ground, places, paths, trees, people, light, sound.

const PLACES := {
	"hub": preload("res://src/world/places/spires.gd"),
	"crossing": preload("res://src/world/places/crossing.gd"),
	"market": preload("res://src/world/places/market.gd"),
	"lotus": preload("res://src/world/places/lotus.gd"),
	"blossom": preload("res://src/world/places/blossom.gd"),
	"bloom": preload("res://src/world/places/bloom.gd"),
	"pond": preload("res://src/world/places/pond.gd"),
	"tree": preload("res://src/world/places/tree.gd"),
	"moon": preload("res://src/world/places/moon.gd"),
	"ball": preload("res://src/world/places/ballroom.gd"),
}

const NIGHT_AIR := Color(0.10, 0.13, 0.17)
const NIGHT := Color(0.12, 0.145, 0.175)

var land := Land.new()
var lights := LightField.new()
var folk := Gathering.new()
var forest := Forest.new()
var look := Look.new()
var places: Dictionary = {}
var materials := {}
var paths: Array[PackedVector2Array] = []
var rng := RandomNumberGenerator.new()
var ready_in := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	rng.seed = 5
	add_child(look)
	add_child(lights)
	_make_materials()
	var flats: Array[Vector3] = []
	for id: String in PLACES:
		var place: Place = PLACES[id].new()
		place.id = id
		places[id] = place
		flats.append(Vector3(place.center.x, place.center.y, place.radius))
	land.roll(flats, 1.6)
	for id: String in places:
		add_child(places[id])
		places[id].start(self)
		places[id].lay()
	land.publish()
	land.build_mesh(self, materials.ground)
	for id: String in places:
		places[id].build()
		places[id].finish()
	_plant_forest()
	add_child(forest)
	forest.publish(self)
	add_child(folk)
	folk.publish()
	for node in folk.get_children():
		var m: ShaderMaterial = node.material_override
		if m.shader.resource_path.ends_with("person.gdshader"):
			if not look.people.has(m): look.people.append(m)
		elif not look.shadows.has(m): look.shadows.append(m)
	lights.publish()
	ready_in = Time.get_ticks_msec() - t0
	print("woods: %d people standing or sitting, %d trees, ready in %d ms" % [folk.count, forest.count, ready_in])


func _make_materials() -> void:
	for pair: Array in [["ground", "ground"], ["solid", "solid"], ["trunk", "solid"], ["needles", "leaf"], ["blossom", "leaf"]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % pair[1])
		materials[pair[0]] = m
	materials.trunk.set_shader_parameter("melt_near", true)
	materials.trunk.set_shader_parameter("reach", 7.0)
	materials.blossom.set_shader_parameter("glow", 0.12)
	materials.shadow = People.shadow_material()
	look.shadows.append(materials.shadow)


## Tall pines and spruces everywhere that no place or path needs.
func _plant_forest() -> void:
	var tries := 0
	var taken := {}
	while tries < 5200:
		tries += 1
		var p := Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150))
		var cell := Vector2i((p / 3.2).floor())
		if taken.has(cell):
			continue
		var room := 999.0
		for id: String in places:
			room = minf(room, p.distance_to(places[id].center) - places[id].radius)
		for path in paths:
			for k in path.size() - 1:
				room = minf(room, p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[k], path[k + 1])) - 5.0)
		if room < 0.0:
			continue
		if rng.randf() > lerpf(0.55, 0.95, clampf(room / 25.0, 0.0, 1.0)) * smoothstep(-0.5, 0.3, sin(p.x * 0.07) * cos(p.y * 0.06) + 0.5):
			continue
		taken[cell] = true
		var kind := "pine%d" % (rng.randi() % 3) if rng.randf() < 0.55 else "spruce%d" % (rng.randi() % 3)
		forest.plant(kind, land.on(p), rng.randf_range(0.8, 1.25))
		land.block_disc(p, 0.5)


## The air, the faint night light and the strength of colour glide toward those of the place you are in.
func settle(p: Vector2, amount := 1.0) -> Place:
	var here := nearest_place(p)
	var gap := maxf(p.distance_to(here.center) - here.radius, 0.0)
	var inside := 1.0 - smoothstep(4.0, 34.0, gap)
	look.air = look.air.lerp(NIGHT_AIR.lerp(here.air, inside), amount)
	look.air_amount = lerpf(look.air_amount, lerpf(0.55, here.air_amount, inside), amount)
	look.ambient = look.ambient.lerp(NIGHT.lerp(here.ambient, inside), amount)
	look.place_saturation = lerpf(look.place_saturation, lerpf(0.85, here.saturation, inside), amount)
	return here


## Arms go up in a ring that runs outward from p.
func send_ripple(p: Vector2, strength: float, reach: float) -> void:
	_ripple = [p, 0.0, strength, reach]

var _ripple: Array = []


func _process(dt: float) -> void:
	if _ripple.is_empty():
		return
	_ripple[1] += dt * 5.5
	var left: float = 1.0 - _ripple[1] / _ripple[3]
	if left <= 0.0:
		_ripple = []
		RenderingServer.global_shader_parameter_set("ripple", Vector4.ZERO)
	else:
		RenderingServer.global_shader_parameter_set("ripple", Vector4(_ripple[0].x, _ripple[0].y, _ripple[1], _ripple[2] * minf(1.0, left * 3.0)))


func nearest_place(p: Vector2) -> Place:
	var best: Place
	var far := INF
	for id: String in places:
		var d: float = p.distance_to(places[id].center) - places[id].radius
		if d < far:
			far = d
			best = places[id]
	return best
