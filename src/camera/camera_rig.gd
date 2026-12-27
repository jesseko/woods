class_name CameraRig
extends Node3D
## Three ways to look at the same world.
##   ABOVE    fixed angle, like the pictures: you run in every direction and the view never turns
##   TURNING  the same height, but the view swings round so that ahead is up the screen
##   BEHIND   third person, close behind; left and right turn you and the camera together

enum { ABOVE, TURNING, BEHIND }
const NAMES: Array[String] = ["Above, fixed", "Above, turning with you", "Behind you"]

signal changed(name: String)

var tuning := CameraTuning.new()
var mode := ABOVE
var hero: Hero
var world: World
var camera := Camera3D.new()
var turn := deg_to_rad(45.0)   ## which way the camera looks from, about the upright axis
var tilt := deg_to_rad(36.0)
var distance := 46.0
var lens := 28.0
var zoom := 1.0
var look_up := 0.0
var _at := Vector3.ZERO
var _mix := 1.0                ## 1 above, 0 behind
var _mouse_rest := 0.0
var driven := false            ## a film moves the camera itself


func setup(w: World, h: Hero) -> void:
	world = w
	hero = h
	camera.far = 420.0
	camera.near = 0.15
	add_child(camera)
	camera.make_current()
	_at = hero.global_position
	set_mode(mode, true)


func set_mode(m: int, at_once := false) -> void:
	mode = m
	if m == ABOVE:
		turn = lerp_angle(turn, deg_to_rad(tuning.above_turn), 1.0 if at_once else 0.0)
	changed.emit(NAMES[m])


func snap() -> void:
	_at = hero.global_position
	if mode != ABOVE:
		turn = hero.yaw + PI


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera"):
		set_mode((mode + 1) % 3)
	elif event is InputEventMouseMotion and (event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)):
		turn -= event.relative.x * 0.005
		look_up = clampf(look_up + event.relative.y * 0.003, -0.5, 0.9)
		_mouse_rest = 2.5
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(zoom * 0.92, 0.35)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(zoom * 1.08, 2.4)
	elif event is InputEventPanGesture:
		zoom = clampf(zoom * (1.0 + event.delta.y * 0.03), 0.35, 2.4)
	elif event is InputEventMagnifyGesture:
		zoom = clampf(zoom / event.factor, 0.35, 2.4)


func _process(dt: float) -> void:
	if driven:
		return
	var t := tuning
	var stick := Input.get_vector("left", "right", "up", "down")
	var pad := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if pad.length() > 0.1:
		turn -= pad.x * dt * 2.4
		look_up = clampf(look_up + pad.y * dt * 1.2, -0.5, 0.9)
		_mouse_rest = 1.5
	_mouse_rest -= dt
	if not hero.auto:
		# keys are read the way the screen shows them
		var f := Vector2(-sin(turn), -cos(turn))
		var r := Vector2(-f.y, f.x)
		if mode == BEHIND or hero.under:
			turn -= stick.x * dt * 1.9 * (1.0 if stick.y <= 0.1 else -0.6)
			f = Vector2(-sin(turn), -cos(turn))
			r = Vector2(-f.y, f.x)
			hero.steer = f * -stick.y + r * stick.x * (0.35 if absf(stick.y) > 0.1 else 1.0)
		else:
			hero.steer = f * -stick.y + r * stick.x
		hero.wants_run = Input.is_action_pressed("run")
	if _mouse_rest <= 0.0:
		look_up = lerpf(look_up, 0.0, dt * 0.8)
		if mode == ABOVE:
			turn = lerp_angle(turn, deg_to_rad(t.above_turn), 1.0 - exp(-dt * 1.6))
		elif hero.speed > 0.5:
			var eager := t.turn_with_you if mode == TURNING else t.behind_follow
			var away := wrapf(hero.yaw + PI - turn, -PI, PI)
			if absf(away) < 2.7:  # walking toward the camera doesn't whip it round
				turn += away * (1.0 - exp(-dt * eager))
	if hero.under:
		_float(dt)
		return
	var above := mode != BEHIND
	var k := 1.0 - exp(-dt * t.ease * 0.6)
	_mix = lerpf(_mix, 1.0 if above else 0.0, k)
	distance = lerpf(distance, (t.above_distance if above else t.behind_distance) * zoom, k)
	tilt = lerpf(tilt, deg_to_rad(t.above_tilt) if above else atan2(t.behind_height - 1.0, t.behind_distance) + 0.06 + look_up, k)
	lens = lerpf(lens, t.above_lens if above else t.behind_lens, k)
	var ahead := Vector3(hero.velocity.x, 0, hero.velocity.z) * (0.45 if above else 0.12)
	_at = _at.lerp(hero.global_position + ahead + Vector3(0, lerpf(1.35, 1.0, _mix), 0), 1.0 - exp(-dt * t.ease))
	var up_screen := Vector3(-sin(turn), 0, -cos(turn)) * t.above_lead * _mix * minf(zoom, 1.2)  # leave more of the view ahead than behind
	aim(_at + up_screen, turn, tilt, distance, lens)


## Under the lake we hang below and behind, looking up at the light.
func _float(dt: float) -> void:
	var k := 1.0 - exp(-dt * 1.6)
	if hero.speed > 0.3 and _mouse_rest <= 0.0:
		var away := wrapf(hero.yaw + PI - turn, -PI, PI)
		if absf(away) < 2.7:
			turn += away * (1.0 - exp(-dt * 0.7))
	_at = _at.lerp(hero.global_position + Vector3(0, 0.9, 0), 1.0 - exp(-dt * 3.0))
	distance = lerpf(distance, 8.5 * zoom, k)
	tilt = lerpf(tilt, -0.80 + look_up * 0.6, k)
	lens = lerpf(lens, 66.0, k)
	var out := Vector3(sin(turn) * cos(tilt), sin(tilt), cos(turn) * cos(tilt))
	camera.global_position = _at + out * distance
	camera.look_at(_at)
	camera.fov = lens
	RenderingServer.global_shader_parameter_set("open_view", Vector4(0.5, 1.0, 0.2, 0.4))
	world.look.from_above = 0.0


func aim(at: Vector3, about: float, down: float, far: float, wide: float) -> void:
	var out := Vector3(sin(about) * cos(down), sin(down), cos(about) * cos(down))
	var p := at + out * far
	p.y = maxf(p.y, world.land.height_at(p.x, p.z) + 0.45)
	camera.global_position = p
	camera.look_at(at)
	camera.fov = wide
	see(p.distance_to(at))


## Trees between the camera and the person melt away, and the mist thickens a little when we look down through it.
func see(far: float) -> void:
	var high := smoothstep(12.0, 32.0, far)
	RenderingServer.global_shader_parameter_set("open_view", Vector4(lerpf(1.5, far * 0.80, high), lerpf(5.0, far * 1.05, high), lerpf(0.4, far * 0.66, high), lerpf(1.2, far * 0.74, high)))
	world.look.from_above = high
	world.look.focus = far
