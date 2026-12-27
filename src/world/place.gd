class_name Place
extends Node3D
## One mini world. Each place says what it looks like, how its air is coloured, and where people can go in it.
## A place fills these in, then draws itself in build().

var id := ""
var title := ""
var center := Vector2.ZERO
var radius := 28.0
var air := Color(0.05, 0.08, 0.11)     ## colour of the far mist when you stand here
var air_amount := 1.0
var ambient := Color(0.13, 0.155, 0.19)
var saturation := 1.0
var spots: Array[Dictionary] = []      ## where a passer-by may stop: {p, yaw, clip, group}
var gates: Array[Vector2] = []         ## where paths come in
var world: World
var land: Land
var lights: LightField
var folk: Gathering
var sparks := Sparks.new()
var kits := {}                          ## material name -> Kit
var rng := RandomNumberGenerator.new()


## Level the ground, lay floors. Runs before anything is drawn.
func lay() -> void:
	pass


func build() -> void:
	pass


## Called every frame while the player is near.
func live(_dt: float, _near: float) -> void:
	pass


func start(w: World) -> void:
	world = w
	land = w.land
	lights = w.lights
	folk = w.folk
	rng.seed = hash(id)
	add_child(sparks)


func finish() -> void:
	for key: String in kits:
		if not kits[key].is_empty():
			add_child(kits[key].node(world.materials.get(key, world.materials.solid)))
	var r := radius * 1.7
	sparks.publish(AABB(Vector3(center.x - r, -30, center.y - r), Vector3(r * 2, 75, r * 2)), other_colour())
	if sparks.dot_material:
		world.look.dots.append(sparks.dot_material)


func other_colour() -> Color:
	return Color(0.15, 0.85, 1.0)


func kit(name := "solid") -> Kit:
	if not kits.has(name):
		kits[name] = Kit.new()
	return kits[name]


func at(x: float, z: float, lift := 0.0) -> Vector3:
	return land.on(center + Vector2(x, z), lift)


func round_point(angle: float, r: float) -> Vector2:
	return center + Vector2(cos(angle), sin(angle)) * r


static func facing(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


func pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func spot(p: Vector2, yaw: float, clip: String, group := 0) -> void:
	spots.append({"p": p, "yaw": yaw, "clip": clip, "group": group, "taken": false})


## A floor of boards or stone with a dark edge. Raises the ground people walk on.
func floor_rect(p: Vector2, half: Vector2, angle: float, y: float, pattern: Dictionary, thick := 0.35, ramp := 0.6) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(half.x * 2, thick, half.y * 2)
	_floor(mesh, Vector3(p.x, y - thick * 0.5, p.y), -angle, pattern)
	land.rect(p, half, angle, y, ramp)


func floor_disc(p: Vector2, r: float, y: float, pattern: Dictionary, thick := 0.35, ramp := 0.6) -> void:
	var k := Kit.new()
	k.disc(Vector3.ZERO, r, thick, Color.WHITE, 72)
	_floor(k.mesh(), Vector3(p.x, y, p.y), 0.0, pattern)
	land.disc(p, r, y, ramp)


func _floor(mesh: Mesh, p: Vector3, yaw: float, pattern: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/floor.gdshader")
	for key: String in pattern:
		m.set_shader_parameter(key, pattern[key])
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = p
	node.rotation.y = yaw
	add_child(node)
