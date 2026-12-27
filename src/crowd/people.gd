class_name People
extends RefCounted
## What a person can wear and do. The bodies and movements come from tools/gen/people.py.

enum { GOWN, TROUSERS, ROBE, CLOAK, HAT, DRESS }
enum { NIGHT, WHITE, SILVER, RUST, TEAL, ROSE, WINE, STONE, INDIGO, SAND, BLACK_GOWN, HERO }

const OUTFITS: Array[String] = ["gown", "trousers", "robe", "cloak", "hat", "dress"]
const CLIPS: Array[String] = ["idle", "walk", "run", "talk", "listen", "raise", "clap", "candle", "sit", "sit_talk",
	"meditate", "bench", "lie", "bow", "lead", "follow", "swirl", "groove", "work", "swim", "glance"]
const SECONDS: Array[float] = [6.4, 1.10, 0.66, 5.2, 6.8, 4.6, 1.9, 7.4, 8.2, 5.6, 13.0, 7.0, 9.0, 9.5, 2.14, 2.14, 5.72, 1.43, 4.2, 2.6, 2.4]
const HANDS := Vector3(0, 1.12, 0.36)  ## where a carried light sits


static func mesh(outfit: int, level: String) -> Mesh:
	return load("res://assets/people/person_%s_%s.res" % [OUTFITS[outfit], level])


static func clip(name: String) -> int:
	return CLIPS.find(name)


static func material(still: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/person.gdshader")
	m.set_shader_parameter("poses", preload("res://assets/people/poses.res"))
	m.set_shader_parameter("clip_seconds", PackedFloat32Array(SECONDS))
	m.set_shader_parameter("seated_crowd", still)
	return m


## A ribbon on the ground that the shadow shader bends away from the light.
static func shadow_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in 7:
		for i in 3:
			v.append(Vector3(i - 1.0, 0, j / 6.0))
	for j in 6:
		for i in 2:
			var a := j * 3 + i
			ix.append_array([a, a + 1, a + 4, a, a + 4, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 2, 12))
	return out


static func shadow_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shadow.gdshader")
	m.render_priority = -110
	return m


static func multi(shape: Mesh, buffer: PackedFloat32Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = shape
	mm.instance_count = buffer.size() / 20
	if buffer.size():
		mm.buffer = buffer
	return mm


## Twenty numbers for one MultiMesh entry: a place, a facing, a size, a colour and four of the shader's own.
static func row(p: Vector3, yaw: float, size: float, colour: Color, own: Vector4) -> PackedFloat32Array:
	var s := sin(yaw) * size
	var k := cos(yaw) * size
	return PackedFloat32Array([k, 0, s, p.x, 0, size, 0, p.y, -s, 0, k, p.z, colour.r, colour.g, colour.b, colour.a, own.x, own.y, own.z, own.w])
