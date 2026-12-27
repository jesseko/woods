class_name Forest
extends Node3D
## Every tree and bush, planted in batches by kind and by patch of land.

const CELL := 40.0
const NEAR := 66.0   ## past this a crown is drawn with a third of its leaves, each wider
const THIN := 3
const TRUNK := {"pine0": 0.55, "pine1": 0.7, "pine2": 0.45, "spruce0": 0.2, "spruce1": 0.25, "spruce2": 0.15, "sapling0": 0.1, "sapling1": 0.1,
	"blossom0": 0.25, "blossom1": 0.3, "blossom2": 0.2}
const TALL := {"pine0": 20.0, "pine1": 22.0, "pine2": 18.0, "spruce0": 5.0, "spruce1": 7.0, "spruce2": 4.0, "sapling0": 4.0, "sapling1": 5.0,
	"blossom0": 4.5, "blossom1": 5.0, "blossom2": 3.5, "bush0": 1.0, "bush1": 1.0}

var count := 0
var _rows := {}
var _shade := {}
var _far := {}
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
		var wood: ArrayMesh = load("res://assets/trees/%s_wood.res" % kind)
		_batch(wood, _rows[key], world.materials.trunk).visibility_range_end = NEAR
		_batch(_simpler(wood), _rows[key], world.materials.trunk).visibility_range_begin = NEAR
		if ResourceLoader.exists("res://assets/trees/%s_leaf.res" % kind):
			var look: ShaderMaterial = world.materials.blossom if key[2] else world.materials.needles
			var crown: ArrayMesh = load("res://assets/trees/%s_leaf.res" % kind)
			_batch(crown, _rows[key], look).visibility_range_end = NEAR
			_batch(_thinned(crown), _rows[key], _wide(look)).visibility_range_begin = NEAR
	var ribbon := People.shadow_mesh()
	ribbon.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 2, 40))
	for cell: Vector2i in _shade:
		var node := MultiMeshInstance3D.new()
		node.multimesh = People.multi(ribbon, _shade[cell])
		node.material_override = world.materials.shadow
		add_child(node)
	_rows.clear()
	_shade.clear()


func _batch(shape: ArrayMesh, rows: PackedFloat32Array, material: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = People.multi(shape, rows)
	node.material_override = material
	node.extra_cull_margin = 1.0
	add_child(node)
	return node


func _wide(m: ShaderMaterial) -> ShaderMaterial:
	if not _far.has(m):
		var wide: ShaderMaterial = m.duplicate()
		var plump: Variant = m.get_shader_parameter("plump")
		wide.set_shader_parameter("plump", (1.0 if plump == null else float(plump)) * sqrt(THIN) * 0.95)
		_far[m] = wide
	return _far[m]


## The same crown, but only every third leaf is asked for.
func _thinned(full: ArrayMesh) -> ArrayMesh:
	if not _far.has(full):
		var a := full.surface_get_arrays(0)
		var few := PackedInt32Array()
		for k in range(0, a[Mesh.ARRAY_VERTEX].size(), 4 * THIN):
			few.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		_far[full] = _with(a, few, full.get_aabb())
	return _far[full]


## The same trunk and twigs with fewer corners. A big one, like the Great Tree, is left alone.
func _simpler(full: ArrayMesh) -> ArrayMesh:
	if full.surface_get_array_index_len(0) > 20000:
		return full
	if not _far.has(full):
		var a := full.surface_get_arrays(0)
		var work := ImporterMesh.new()
		work.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		work.generate_lods(25.0, 60.0, [])
		_far[full] = _with(a, work.get_surface_lod_indices(0, 0), full.get_aabb()) if work.get_surface_lod_count(0) else full
	return _far[full]


func _with(a: Array, few: PackedInt32Array, box: AABB) -> ArrayMesh:
	a[Mesh.ARRAY_INDEX] = few
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.custom_aabb = box
	return out
