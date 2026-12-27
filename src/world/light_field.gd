class_name LightField
extends Node
## Every lamp in the world, drawn from above into two pictures that all the shaders read.
## A lamp costs almost nothing, so there can be hundreds, and they can move, flicker and follow the beat.

enum { STEADY, FIRE, BREATHE, BEAT, EVEN }

const SHARP := 1024  ## pixels across the whole map for light on the ground
const SOFT := 256    ## and for the glow in the mist

var _ground := PackedFloat32Array()
var _air := PackedFloat32Array()
var _live: Array[MultiMesh] = []
var _live_buf: Array[PackedFloat32Array] = []
var live_max := 200
var live_count := 0


## power lights the ground out to radius; glow fills the mist out to glow_radius.
func lamp(p: Vector2, radius: float, colour: Color, power: float, kind := STEADY, glow := 0.0, glow_radius := 0.0, stretch := 1.0, angle := 0.0) -> void:
	var c := colour.srgb_to_linear()
	_put(_ground, p, radius, c, power, kind, stretch, angle, SHARP)
	if glow > 0.0:
		_put(_air, p, glow_radius if glow_radius > 0.0 else radius * 2.0, c, glow, kind, stretch, angle, SOFT)


func _put(buf: PackedFloat32Array, p: Vector2, radius: float, c: Color, power: float, kind: int, stretch: float, angle: float, px: int) -> void:
	var s := 2.0 * radius / Land.SIZE * px
	var at := (p / Land.SIZE + Vector2(0.5, 0.5)) * px
	var ca := cos(angle) * s
	var sa := sin(angle) * s
	buf.append_array([ca * stretch, -sa, 0.0, at.x, sa * stretch, ca, 0.0, at.y,
		c.r * power, c.g * power, c.b * power, float(kind) + fposmod(p.x * 0.137 + p.y * 0.311, 0.98)])


func publish() -> void:
	for map: Array in [[_ground, SHARP, "light_map"], [_air, SOFT, "glow_map"]]:
		var view := SubViewport.new()
		view.size = Vector2i(map[1], map[1])
		view.use_hdr_2d = true
		view.disable_3d = true
		view.transparent_bg = false
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		var black := ColorRect.new()
		black.color = Color.BLACK
		black.size = view.size
		view.add_child(black)
		var buf: PackedFloat32Array = map[0]
		view.add_child(_sheet(buf, buf.size() / 12))
		var blank := PackedFloat32Array()
		blank.resize(live_max * 12)
		var live := _sheet(blank, live_max)
		view.add_child(live)
		_live.append(live.multimesh)
		_live_buf.append(blank)
		add_child(view)
		RenderingServer.global_shader_parameter_set(map[2], view.get_texture())


func _sheet(buf: PackedFloat32Array, count: int) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	mm.mesh = quad
	mm.instance_count = count
	if count:
		mm.buffer = buf
	var node := MultiMeshInstance2D.new()
	node.multimesh = mm
	node.material = ShaderMaterial.new()
	node.material.shader = preload("res://shaders/lamp.gdshader")
	return node


## Lamps that move: call begin, then carry for each, then send, once a frame.
func begin() -> void:
	live_count = 0
	for buf in _live_buf:
		buf.fill(0.0)


func carry(p: Vector2, radius: float, linear: Color, power: float, glow := 0.0) -> void:
	if live_count >= live_max or _live_buf.is_empty():
		return
	for k in 2:
		var px := SHARP if k == 0 else SOFT
		var r := radius if k == 0 else radius * 1.8
		var e := power if k == 0 else glow
		var s := 2.0 * r / Land.SIZE * px
		var i := live_count * 12
		var buf := _live_buf[k]
		buf[i] = s
		buf[i + 5] = s
		buf[i + 3] = (p.x / Land.SIZE + 0.5) * px
		buf[i + 7] = (p.y / Land.SIZE + 0.5) * px
		buf[i + 8] = linear.r * e
		buf[i + 9] = linear.g * e
		buf[i + 10] = linear.b * e
	live_count += 1


func send() -> void:
	for k in _live.size():
		_live[k].buffer = _live_buf[k]
