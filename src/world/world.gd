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
var links := {}                       ## place id -> [[other id, points from here to there], ...]
var extra := Sparks.new()
var crowd := Crowd.new()

const ROADS: Array = [["ball", "market"], ["market", "lotus"], ["lotus", "blossom"], ["blossom", "bloom"], ["bloom", "pond"], ["pond", "tree"], ["tree", "moon"],
	["moon", "crossing"], ["crossing", "ball"], ["hub", "crossing"], ["hub", "market"], ["hub", "lotus"], ["hub", "blossom"], ["hub", "bloom"], ["hub", "pond"], ["hub", "tree"], ["crossing", "tree"]]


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
	_make_roads()
	land.publish()
	land.build_mesh(self, materials.ground)
	for id: String in places:
		places[id].build()
		places[id].finish()
	under = preload("res://src/world/places/under.gd").new()
	add_child(under)
	under.start(self)
	under.build()
	under.finish()
	_light_roads()
	_plant_forest()
	add_child(forest)
	forest.publish(self)
	add_child(folk)
	folk.publish()
	var shown := 0
	for p in folk.candles:
		extra.bulb(p, Color(1.0, 0.70, 0.40), 1.0, 0.34, LightField.FIRE, 0.18)
		shown += 1
		if shown % 4 == 0:
			lights.lamp(Vector2(p.x, p.z), 2.6, Color(1.0, 0.62, 0.32), 0.5, LightField.FIRE)
	add_child(extra)
	extra.publish(AABB(Vector3(-160, -5, -160), Vector3(320, 40, 320)))
	for node in folk.get_children():
		var m: ShaderMaterial = node.material_override
		if m.shader.resource_path.ends_with("person.gdshader"):
			if not look.people.has(m): look.people.append(m)
		elif not look.shadows.has(m): look.shadows.append(m)
	under.visible = false
	lights.publish()
	add_child(crowd)
	crowd.setup(self)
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
	materials.blossom.set_shader_parameter("tall", false)
	materials.blossom.set_shader_parameter("plump", 1.55)
	materials.shadow = People.shadow_material()
	look.shadows.append(materials.shadow)


## Trodden ways between the places, each with a few low lamps. Walkers follow the same points.
func _make_roads() -> void:
	for road: Array in ROADS:
		if not places.has(road[0]) or not places.has(road[1]):
			continue
		var a: Place = places[road[0]]
		var b: Place = places[road[1]]
		var d := (b.center - a.center).normalized()
		var from := a.center + d * a.radius * 0.80
		var to := b.center - d * b.radius * 0.80
		var bow := Vector2(-d.y, d.x) * rng.randf_range(4.0, 8.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		var pts := PackedVector2Array()
		var count := maxi(int(from.distance_to(to) / 4.0), 3)
		for k in count + 1:
			var t := float(k) / count
			pts.append(from.lerp(to, t) + bow * sin(t * PI) + Vector2(-d.y, d.x) * sin(t * TAU) * 2.0)
		paths.append(pts)
		land.wear(pts, 2.6)
		var back := pts.duplicate()
		back.reverse()
		for pair: Array in [[a.id, b.id, pts], [b.id, a.id, back]]:
			if not links.has(pair[0]):
				links[pair[0]] = []
			links[pair[0]].append([pair[1], pair[2]])


func _light_roads() -> void:
	var k := Kit.new()
	var white := Color(1.0, 0.92, 0.82)
	for pts in paths:
		for j in range(1, pts.size() - 1, 3):
			var d := (pts[j + 1] - pts[j - 1]).normalized()
			var p := pts[j] + Vector2(-d.y, d.x) * (3.1 if (j / 3) % 2 else -3.1)
			var foot := land.on(p)
			k.pole(foot, foot + Vector3(0, 0.9, 0), 0.03, 0.025, Color(0.03, 0.03, 0.033), 4)
			k.block(foot + Vector3(0, 1.0, 0), Vector3(0.16, 0.22, 0.16), Color(1.0, 0.85, 0.66), 0.0, 1.8)
			extra.bulb(foot + Vector3(0, 1.0, 0), white, 0.9, 0.5, LightField.BREATHE, 0.0)
			lights.lamp(p, 7.5, white, 1.5, LightField.BREATHE, 0.22, 9.0)
	add_child(k.node(materials.solid))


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
		var room := p.distance_to(under.center) - 30.0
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
	var below := focus and focus.global_position.y < -20.0
	var here := under if below else nearest_place(p)
	RenderingServer.global_shader_parameter_set("under_top", -40.0 if below else 0.0)
	var gap := maxf(p.distance_to(here.center) - here.radius, 0.0)
	var inside := 1.0 - smoothstep(4.0, 34.0, gap)
	look.air = look.air.lerp(NIGHT_AIR.lerp(here.air, inside), amount)
	look.air_amount = lerpf(look.air_amount, lerpf(0.55, here.air_amount, inside), amount)
	look.ambient = look.ambient.lerp(NIGHT.lerp(here.ambient, inside), amount)
	look.place_saturation = lerpf(look.place_saturation, lerpf(0.85, here.saturation, inside), amount)
	return here


## While you swim, the land above is put away, so that nothing shines through the water's roof.
func show_land(on: bool) -> void:
	for node in get_children():
		if node is Node3D and node != look and node != under:
			node.visible = on
	under.visible = not on


## Arms go up in a ring that runs outward from p.
func send_ripple(p: Vector2, strength: float, reach: float) -> void:
	_ripple = [p, 0.0, strength, reach]

var _ripple: Array = []
var under: Place
var focus: Node3D     ## whom the world is being looked at through
var here: Place


func _process(dt: float) -> void:
	if focus:
		var p := Vector2(focus.global_position.x, focus.global_position.z)
		here = settle(p, 1.0 - exp(-dt * 0.9))
		if here == under:
			under.live(dt, 1.0)
		for id: String in places:
			var away: float = p.distance_to(places[id].center) - places[id].radius
			if away < 40.0:
				places[id].live(dt, clampf(1.0 - away / 40.0, 0.0, 1.0))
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
