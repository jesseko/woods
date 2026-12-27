class_name Gathering
extends Node3D
## People who stay where they are: watchers, sitters, singers. The graphics card moves them, so thousands are cheap.
## They still turn their heads to someone passing, give way, and lift their arms when a ripple goes through.

const CELL := 32.0
const NEAR := 62.0

var count := 0
var candles: Array[Vector3] = []
var _groups := {}   # Vector3i(cell x, cell z, outfit) -> buffer
var _shade := {}    # Vector2i cell -> buffer
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 11


func add(p: Vector3, yaw: float, clip: String, outfit: int, suit: int, glow := 0.0, size := 1.0, turn := 0.0) -> void:
	var tall := size * _rng.randf_range(0.92, 1.07)
	var cell := Vector2i((Vector2(p.x, p.z) / CELL).floor())
	var key := Vector3i(cell.x, cell.y, outfit)
	if not _groups.has(key):
		_groups[key] = PackedFloat32Array()
	if not _shade.has(cell):
		_shade[cell] = PackedFloat32Array()
	var at := People.clip(clip)
	_groups[key].append_array(People.row(p, yaw, tall, Color(suit / 255.0, glow, turn, _rng.randf()), Vector4(at, 0, 0, 0)))
	var low := at >= 8 and at <= 13
	_shade[cell].append_array(People.row(p, 0, 1, Color.WHITE, Vector4(0.34 if low else 0.25, (0.9 if low else 1.7) * tall, 0.0 if low else 1.0, 0)))
	if glow > 0.0:
		candles.append(p + Vector3(0, People.HANDS.y * tall, 0) + Vector3(sin(yaw), 0, cos(yaw)) * People.HANDS.z * tall)
	count += 1


func publish() -> void:
	var material := People.material(true)
	var shadow := People.shadow_material()
	var ribbon := People.shadow_mesh()
	for key: Vector3i in _groups:
		for level: String in ["crowd", "far"]:
			var node := MultiMeshInstance3D.new()
			node.multimesh = People.multi(People.mesh(key.z, level), _groups[key])
			node.material_override = material
			node.extra_cull_margin = 1.0
			if level == "crowd":
				node.visibility_range_end = NEAR
			else:
				node.visibility_range_begin = NEAR
			add_child(node)
	for cell: Vector2i in _shade:
		var node := MultiMeshInstance3D.new()
		node.multimesh = People.multi(ribbon, _shade[cell])
		node.material_override = shadow
		add_child(node)
	_groups.clear()
	_shade.clear()
