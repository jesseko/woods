class_name Land
extends RefCounted
## The shape of the ground: how high the floor is, where paths are worn, and where nobody can stand.
## Kept as a grid seen from above, so a thousand people can ask it cheaply. No physics bodies.

const SIZE := 320.0
const CELLS := 640
const STEP := SIZE / CELLS

var base := PackedFloat32Array()     ## bare ground, metres
var floor_y := PackedFloat32Array()  ## ground plus decks and steps
var worn := PackedFloat32Array()     ## 0 fresh snow, 1 trodden
var solid := PackedByteArray()       ## 1 where you can't stand
var texture: ImageTexture


func _init() -> void:
	for grid in [base, floor_y, worn]:
		grid.resize(CELLS * CELLS)
	base.resize(CELLS * CELLS)
	floor_y.resize(CELLS * CELLS)
	worn.resize(CELLS * CELLS)
	solid.resize(CELLS * CELLS)


## Low hills everywhere except where a place needs level ground. flats holds Vector3(x, z, radius).
func roll(flats: Array[Vector3], height: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.013
	noise.fractal_octaves = 2
	var img := noise.get_image(CELLS, CELLS, false, false, false)
	for j in CELLS:
		var z := (j + 0.5) * STEP - SIZE * 0.5
		for i in CELLS:
			var x := (i + 0.5) * STEP - SIZE * 0.5
			var up := 1.0
			for f in flats:
				var d := Vector2(x - f.x, z - f.y).length()
				if d < f.z * 1.6:
					up = minf(up, smoothstep(f.z, f.z * 1.6, d))
			var rim := smoothstep(118.0, 156.0, Vector2(x, z).length())
			var h := (img.get_pixel(i, j).r - 0.5) * 2.0 * height * up + rim * rim * 9.0 * up
			base[j * CELLS + i] = h
			floor_y[j * CELLS + i] = h


func _box(center: Vector2, reach: float) -> Rect2i:
	var a := ((center - Vector2(reach, reach)) / STEP + Vector2(CELLS, CELLS) * 0.5).floor()
	var b := ((center + Vector2(reach, reach)) / STEP + Vector2(CELLS, CELLS) * 0.5).ceil()
	var lo := Vector2i(clampi(int(a.x), 0, CELLS), clampi(int(a.y), 0, CELLS))
	var hi := Vector2i(clampi(int(b.x), 0, CELLS), clampi(int(b.y), 0, CELLS))
	return Rect2i(lo, hi - lo)


## Runs change.call(index, x, z) for each cell near a point.
func each(center: Vector2, reach: float, change: Callable) -> void:
	var r := _box(center, reach)
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			change.call(j * CELLS + i, (i + 0.5) * STEP - SIZE * 0.5, (j + 0.5) * STEP - SIZE * 0.5)


func disc(center: Vector2, radius: float, y: float, ramp := 0.7) -> void:
	each(center, radius + ramp, func(at: int, x: float, z: float):
		var d := Vector2(x, z).distance_to(center)
		if d < radius + ramp:
			floor_y[at] = maxf(floor_y[at], lerpf(y, floor_y[at], smoothstep(radius, radius + ramp, d))))


func rect(center: Vector2, half: Vector2, angle: float, y: float, ramp := 0.6) -> void:
	each(center, half.length() + ramp, func(at: int, x: float, z: float):
		var q := (Vector2(x, z) - center).rotated(-angle).abs() - half
		var d := maxf(q.x, q.y)
		if d < ramp:
			floor_y[at] = maxf(floor_y[at], lerpf(y, floor_y[at], smoothstep(0.0, ramp, d))))


func wear(points: PackedVector2Array, width: float, amount := 1.0) -> void:
	for k in points.size() - 1:
		var a := points[k]
		var b := points[k + 1]
		each((a + b) * 0.5, a.distance_to(b) * 0.5 + width * 1.6, func(at: int, x: float, z: float):
			var p := Vector2(x, z)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
			worn[at] = maxf(worn[at], amount * (1.0 - smoothstep(width * 0.4, width * 1.5, d))))


func wear_disc(center: Vector2, radius: float, amount := 1.0) -> void:
	each(center, radius * 1.4, func(at: int, x: float, z: float):
		worn[at] = maxf(worn[at], amount * (1.0 - smoothstep(radius * 0.6, radius * 1.35, Vector2(x, z).distance_to(center)))))


func block_disc(center: Vector2, radius: float) -> void:
	each(center, radius + STEP, func(at: int, x: float, z: float):
		if Vector2(x, z).distance_to(center) < radius:
			solid[at] = 1)


func block_rect(center: Vector2, half: Vector2, angle: float) -> void:
	each(center, half.length() + STEP, func(at: int, x: float, z: float):
		var q := (Vector2(x, z) - center).rotated(-angle).abs()
		if q.x < half.x and q.y < half.y:
			solid[at] = 1)


func height_at(x: float, z: float) -> float:
	var u := x / STEP + CELLS * 0.5 - 0.5
	var v := z / STEP + CELLS * 0.5 - 0.5
	var i := clampi(int(u), 0, CELLS - 2)
	var j := clampi(int(v), 0, CELLS - 2)
	var fu := clampf(u - i, 0.0, 1.0)
	var fv := clampf(v - j, 0.0, 1.0)
	var at := j * CELLS + i
	return lerpf(lerpf(floor_y[at], floor_y[at + 1], fu), lerpf(floor_y[at + CELLS], floor_y[at + CELLS + 1], fu), fv)


func base_at(x: float, z: float) -> float:
	var i := clampi(int(x / STEP + CELLS * 0.5), 0, CELLS - 1)
	var j := clampi(int(z / STEP + CELLS * 0.5), 0, CELLS - 1)
	return base[j * CELLS + i]


func is_solid(x: float, z: float) -> bool:
	var i := int(x / STEP + CELLS * 0.5)
	var j := int(z / STEP + CELLS * 0.5)
	if i < 0 or j < 0 or i >= CELLS or j >= CELLS:
		return true
	return solid[j * CELLS + i] == 1


func on(p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.y) + lift, p.y)


## Gives the shaders the same picture of the ground that the people use.
func publish() -> void:
	var both := PackedFloat32Array()
	both.resize(CELLS * CELLS * 2)
	for at in CELLS * CELLS:
		both[at * 2] = floor_y[at]
		both[at * 2 + 1] = worn[at]
	texture = ImageTexture.create_from_image(Image.create_from_data(CELLS, CELLS, false, Image.FORMAT_RGF, both.to_byte_array()))
	RenderingServer.global_shader_parameter_set("height_map", texture)
	RenderingServer.global_shader_parameter_set("world_size", SIZE)


## One sheet of ground, finer near the middle of the map than a flat plane needs, cut into tiles so far ones can be skipped.
func build_mesh(parent: Node3D, material: Material) -> void:
	var tiles := 8
	var quads := 40
	var span := SIZE / tiles
	for tj in tiles:
		for ti in tiles:
			var v := PackedVector3Array()
			var ix := PackedInt32Array()
			var x0 := ti * span - SIZE * 0.5
			var z0 := tj * span - SIZE * 0.5
			for j in quads + 1:
				for i in quads + 1:
					var x := x0 + span * i / quads
					var z := z0 + span * j / quads
					v.append(Vector3(x, base_at(clampf(x, -159.9, 159.9), clampf(z, -159.9, 159.9)), z))
			for j in quads:
				for i in quads:
					var a := j * (quads + 1) + i
					ix.append_array([a, a + 1, a + quads + 2, a, a + quads + 2, a + quads + 1])
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_INDEX] = ix
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = material
			parent.add_child(node)
