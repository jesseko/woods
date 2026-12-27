class_name Hero
extends Node3D
## The placeholder main character: a pale coat, a long red scarf, a small light. Built like everybody else.

signal stepped(surface: String, strength: float)

const IDLE := 0
const WALK := 1
const RUN := 2

var tuning := HeroTuning.new()
var world: World
var velocity := Vector3.ZERO
var yaw := 0.6
var speed := 0.0
var holding := 0.0          ## 0 to 1: the light held up
var sitting := false
var dancing := false
var steer := Vector2.ZERO   ## set by the camera rig: where the keys point, in world directions
var wants_run := false
signal dived
var under := false          ## swimming beneath the lake
var _deep := 5.0
var auto := false           ## a film or a test is driving

var _clip := IDLE
var _from := IDLE
var _blend := 1.0
var _phase := 0.0
var _step := 0.0
var _hop := 0.0
var _fall := 0.0
var _body := MeshInstance3D.new()
var _skin: ShaderMaterial
var _scarf := MeshInstance3D.new()
var _knots: PackedVector3Array = []
var _glow := MultiMeshInstance3D.new()
var _shadow := MultiMeshInstance3D.new()


func setup(w: World) -> void:
	world = w
	_body.mesh = load("res://assets/people/person_hero_near.res")
	_skin = People.material(false)
	_skin.set_shader_parameter("body_light", 0.012)
	_skin.set_shader_parameter("solo_color", Color(People.HERO / 255.0, 0.6, 0.0, 0.31))
	_body.material_override = _skin
	_body.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	add_child(_body)
	_shadow.multimesh = People.multi(People.shadow_mesh(), People.row(Vector3.ZERO, 0, 1, Color.WHITE, Vector4(0.26, 1.75, 0, 0)))
	_shadow.material_override = w.materials.shadow
	add_child(_shadow)
	_glow.multimesh = People.multi(Sparks.squares(1), People.row(Vector3.ZERO, 0, 1, Color(1.0, 0.72, 0.45) * 0.9, Vector4(0.7, 1, 0.2, 0.12)))
	_glow.material_override = ShaderMaterial.new()
	_glow.material_override.shader = preload("res://shaders/halo.gdshader")
	add_child(_glow)
	_scarf.mesh = ImmediateMesh.new()
	_scarf.top_level = true
	_scarf.material_override = w.materials.solid
	_scarf.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400)
	add_child(_scarf)
	place_at(Vector2(global_position.x, global_position.z))


func place_at(p: Vector2) -> void:
	global_position = world.land.on(p)
	velocity = Vector3.ZERO
	_knots.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sit"):
		sitting = not sitting
		dancing = false
	elif event.is_action_pressed("dance"):
		dancing = not dancing
		sitting = false
	elif event.is_action_pressed("hop") and (under or at_well()):
		dived.emit()
	elif event.is_action_pressed("hop") and _hop <= 0.0 and not sitting:
		_fall = 4.1
		_hop = 0.001


## Close enough to the edge of the Star Well to dive in.
func at_well() -> bool:
	var tree: Place = world.places.tree
	return not under and Vector2(global_position.x, global_position.z).distance_to(tree.center + tree.WELL) < tree.WELL_R + 2.4


func _swim(dt: float) -> void:
	var u := world.under
	var want := steer.limit_length(1.0)
	velocity = velocity.lerp(Vector3(want.x, 0, want.y) * (2.6 if wants_run else 1.5), 1.0 - exp(-dt * 1.8))
	var p := Vector2(global_position.x + velocity.x * dt, global_position.z + velocity.z * dt) - u.center
	p = p.limit_length(21.0) + u.center
	speed = Vector2(velocity.x, velocity.z).length()
	var t := world.look.clock
	global_position = Vector3(p.x, u.TOP - _deep + 0.25 * sin(t * 0.7), p.y)
	if speed > 0.15:
		yaw += wrapf(atan2(velocity.x, velocity.z) - yaw, -PI, PI) * (1.0 - exp(-dt * 2.5))
	_body.rotation = Vector3(-0.22 + 0.08 * sin(t * 0.7), yaw, 0.10 * sin(t * 0.5))
	_skin.set_shader_parameter("solo_custom", Vector4(19, 0, 19, 1))
	_glow.position = Vector3(sin(yaw), 0.35, cos(yaw)) * 1.05
	_cloth(dt)
	RenderingServer.global_shader_parameter_set("hero", Vector4(global_position.x, global_position.y, global_position.z, 0))
	world.lights.carry(p, 4.0, Color(1.0, 0.60, 0.32), 0.3, 0.05)


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_shadow.visible = not under
	if under:
		_swim(dt)
		return
	var land := world.land
	var want := steer.limit_length(1.0)
	if want.length() > 0.15:
		sitting = false
		dancing = false
	var top := tuning.run if wants_run else tuning.walk
	var goal := Vector3(want.x, 0, want.y) * top * (0.0 if sitting else 1.0)
	velocity = velocity.lerp(goal, 1.0 - exp(-dt * tuning.quickness))
	var p := global_position
	var nx := p.x + velocity.x * dt
	var nz := p.z + velocity.z * dt
	const R := 0.32
	if land.is_solid(nx + signf(velocity.x) * R, p.z) and not land.is_solid(p.x, p.z):
		nx = p.x
	if land.is_solid(nx, nz + signf(velocity.z) * R) and not land.is_solid(p.x, p.z):
		nz = p.z
	if Vector2(nx, nz).length() > 150.0:
		nx = p.x
		nz = p.z
	velocity.x = lerpf(velocity.x, (nx - p.x) / maxf(dt, 0.001), 0.5)
	velocity.z = lerpf(velocity.z, (nz - p.z) / maxf(dt, 0.001), 0.5)
	if _hop > 0.0:
		_hop += _fall * dt
		_fall -= 12.0 * dt
		if _hop <= 0.0:
			_hop = 0.0
			stepped.emit(surface(), 1.4)
	var ground := land.height_at(nx, nz)
	global_position = Vector3(nx, lerpf(p.y - maxf(_was_hop, 0.0), ground, 1.0 - exp(-dt * 14.0)) + _hop, nz)
	_was_hop = _hop
	speed = Vector2(velocity.x, velocity.z).length()
	if speed > 0.25:
		yaw += wrapf(atan2(velocity.x, velocity.z) - yaw, -PI, PI) * (1.0 - exp(-dt * tuning.turning))
	_body.rotation = Vector3(0, yaw, 0)
	holding = move_toward(holding, 1.0 if (Input.is_action_pressed("light") or auto_light) else 0.0, dt * 3.0)
	_animate(dt)
	_cloth(dt)
	var hand := Vector3(sin(yaw) * 0.25, lerpf(1.05, 2.05, holding), cos(yaw) * 0.25)
	if sitting:
		hand.y = 0.35
	_glow.position = hand
	var power := tuning.lantern * lerpf(0.40, 1.7, holding)
	RenderingServer.global_shader_parameter_set("hero", Vector4(global_position.x, global_position.y, global_position.z, holding))
	world.lights.carry(Vector2(nx, nz) + Vector2(sin(yaw), cos(yaw)) * 0.4, tuning.lantern_reach * lerpf(1.0, 1.7, holding), Color(1.0, 0.60, 0.32), power, 0.10 * power)

var _was_hop := 0.0
var auto_light := false


func surface() -> String:
	var here := world.nearest_place(Vector2(global_position.x, global_position.z))
	if global_position.y < -0.08 and here.id == "tree":
		return "water"
	var raised := world.land.height_at(global_position.x, global_position.z) - world.land.base_at(global_position.x, global_position.z) > 0.08
	if raised:
		return "board" if here.id in ["market", "ball", "blossom"] else "stone"
	return "snow"


func _animate(dt: float) -> void:
	var next := IDLE
	if sitting:
		next = 8
	elif speed > 3.6:
		next = RUN
	elif speed > 0.3:
		next = WALK
	elif holding > 0.3:
		next = 5
	elif dancing:
		next = 17
	if next != _clip:
		_from = _clip
		_clip = next
		_blend = 0.0
	_blend = minf(_blend + dt * 5.0, 1.0)
	var stride := 2.7 if _clip == RUN else 1.42
	_phase = fposmod(_phase + speed * dt / stride, 1.0)
	if speed > 0.3:
		_step += speed * dt / stride * 2.0
		if _step > 1.0:
			_step -= 1.0
			if _hop <= 0.0:
				stepped.emit(surface(), 1.0 if _clip == RUN else 0.6)
	_skin.set_shader_parameter("solo_custom", Vector4(_from, _phase, _clip, _blend))


## The scarf: a dozen knots on a string that lag behind.
func _cloth(dt: float) -> void:
	var back := Vector3(-sin(yaw), 0, -cos(yaw))
	var root := global_position + Vector3(0, 0.08, 0) - back * 0.45 if under else global_position + Vector3(0, 1.43 - (0.80 if sitting else 0.0) - 0.02 * speed, 0) + back * 0.09
	if _knots.size() != 11:
		_knots.clear()
		for k in 11:
			_knots.append(root + back * 0.05 * k - Vector3(0, 0.12 * k, 0))
	_knots[0] = root
	var t := world.look.clock
	for k in range(1, 11):
		var wind := Vector3(sin(t * 1.3 + k * 0.6), 0.25 * sin(t * 2.1 + k), cos(t * 1.1 + k * 0.5)) * (0.25 + speed * 0.10)
		_knots[k] += ((Vector3(0, -2.2, 0) if not under else Vector3(0, 0.12, 0) + back * 0.5) + wind + back * 0.4) * dt
		var d := _knots[k] - _knots[k - 1]
		_knots[k] = _knots[k - 1] + d.normalized() * 0.125
		if not under:
			_knots[k].y = maxf(_knots[k].y, global_position.y + 0.06)
	var im: ImmediateMesh = _scarf.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	for k in 11:
		var w := 0.045 + 0.012 * sin(k * 0.9)
		var twist := across.rotated(Vector3.UP, 0.9 * sin(k * 0.55 + t * 1.4))
		for s: float in [-1.0, 1.0]:
			im.surface_set_normal((back + twist.cross(Vector3.UP) * 0.6 + Vector3(0, 0.6, 0)).normalized())
			im.surface_set_color(Color(0.50, 0.035, 0.024) * (1.0 if k < 9 or k % 2 else 1.6))
			im.surface_set_uv2(Vector2(0.06, 0))
			im.surface_add_vertex(_knots[k] + twist * s * w)
	im.surface_end()
