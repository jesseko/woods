class_name Forest
extends Node3D
## Every tree and bush, planted in batches by kind and by patch of land.

const CELL := 40.0
const TRUNK := {"pine0": 0.55, "pine1": 0.7, "pine2": 0.45, "spruce0": 0.2, "spruce1": 0.25, "spruce2": 0.15, "sapling0": 0.1, "sapling1": 0.1,
	"blossom0": 0.25, "blossom1": 0.3, "blossom2": 0.2}
const TALL := {"pine0": 20.0, "pine1": 22.0, "pine2": 18.0, "spruce0": 5.0, "spruce1": 7.0, "spruce2": 4.0, "sapling0": 4.0, "sapling1": 5.0,
	"blossom0": 4.5, "blossom1": 5.0, "blossom2": 3.5, "bush0": 1.0, "bush1": 1.0}

var count := 0
var _rows := {}
var _shade := {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 21


## tint colours blossom; leave it out for the dark trees.
func plant(kind: String, p: Vector3, size := 1.0, tint := Color(0, 0, 0, 0)) -> void:
	var cell := Vector2i((Vector2(p.x, p.z) / CELL).floor())
	var key := [kind, cell, tint.a > 0.0]
	if not _rows.has(key):
		_rows[key] = PackedFloat32Array()
	var c := tint.srgb_to_linear()
	_rows[key].append_array(People.row(p, _rng.randf() * TAU, size, Color.WHITE, Vector4(c.r, c.g, c.b, tint.a)))
	if TRUNK.has(kind):
		if not _shade.has(cell):
			_shade[cell] = PackedFloat32Array()
		_shade[cell].append_array(People.row(p, 0, 1, Color.WHITE, Vector4(TRUNK[kind] * size * 1.1, TALL[kind] * size * 0.55, 0, 0)))
	count += 1


func publish(world: World) -> void:
	for key: Array in _rows:
		var kind: String = key[0]
		_batch("res://assets/trees/%s_wood.res" % kind, _rows[key], world.materials.trunk)
		if ResourceLoader.exists("res://assets/trees/%s_leaf.res" % kind):
			_batch("res://assets/trees/%s_leaf.res" % kind, _rows[key], world.materials.blossom if key[2] else world.materials.needles)
	var ribbon := People.shadow_mesh()
	ribbon.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 2, 40))
	for cell: Vector2i in _shade:
		var node := MultiMeshInstance3D.new()
		node.multimesh = People.multi(ribbon, _shade[cell])
		node.material_override = world.materials.shadow
		add_child(node)
	_rows.clear()
	_shade.clear()


func _batch(path: String, rows: PackedFloat32Array, material: Material) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = People.multi(load(path), rows)
	node.material_override = material
	node.extra_cull_margin = 1.0
	add_child(node)
