class_name Sparks
extends Node3D
## Clouds of light points and glowing bulbs, gathered per place so that the ones out of sight are skipped.

enum { STRANDS, PILLAR, CURTAIN, CLOUD, WHEEL, EMBERS, PETALS, SWIMMERS }
const POINTS := 1024  ## in one cloud. Ask for more clouds with another seed to make it denser

const FAR := 80.0     ## past this from the middle of a place, a quarter of the points, each brighter and wider

static var _points: ArrayMesh
static var _few: ArrayMesh
static var _quad: ArrayMesh
var dots := PackedFloat32Array()
var bulbs := PackedFloat32Array()
var dot_materials: Array[ShaderMaterial] = []


func cloud(kind: int, p: Vector3, colour: Color, power: float, radius: float, height: float, layers := 1) -> void:
	var c := colour.srgb_to_linear() * power
	for k in layers:
		dots.append_array(People.row(p, 0, 1, c, Vector4(kind, radius, height, fposmod(p.x * 0.173 + p.z * 0.291 + k * 0.377, 1.0))))


func bulb(p: Vector3, colour: Color, power: float, size: float, kind := 0, core := 0.16) -> void:
	bulbs.append_array(People.row(p, 0, 1, colour.srgb_to_linear() * power, Vector4(size, kind, fposmod(p.x * 0.37 + p.y * 0.71 + p.z * 0.53, 1.0), core)))


static func squares(count: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in count:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			uv.append(corner)
			uv2.append(Vector2(k, 0))
		ix.append_array([k * 4, k * 4 + 1, k * 4 + 2, k * 4, k * 4 + 2, k * 4 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func publish(box: AABB, other := Color(0.15, 0.85, 1.0)) -> void:
	if not _points:
		_points = squares(POINTS)
		_few = squares(POINTS / 4)
		_quad = squares(1)
	if dots.size():
		for far: bool in [false, true]:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/dots.gdshader")
			m.set_shader_parameter("other_colour", other.srgb_to_linear())
			m.set_shader_parameter("stands_for", 4.0 if far else 1.0)
			dot_materials.append(m)
			var node := _node(_few if far else _points, dots, m, box)
			if far:
				node.visibility_range_begin = FAR
			else:
				node.visibility_range_end = FAR
	if bulbs.size():
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/halo.gdshader")
		_node(_quad, bulbs, m, box)


func _node(shape: Mesh, buffer: PackedFloat32Array, material: Material, box: AABB) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = People.multi(shape, buffer)
	node.material_override = material
	node.custom_aabb = box
	add_child(node)
	return node
