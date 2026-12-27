class_name Kit
extends RefCounted
## Builds one mesh out of many simple parts: boxes, poles, ropes, cloth, discs, petals.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var g := PackedVector2Array()
var ix := PackedInt32Array()


func box(at: Transform3D, size: Vector3, colour: Color, glow := 0.0) -> void:
	var h := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var a := (axis + 1) % 3
			var b := (axis + 2) % 3
			var start := v.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := normal * h
				p[a] = corner.x * h[a]
				p[b] = corner.y * h[b]
				v.append(at * p)
				n.append(at.basis * normal)
				c.append(colour)
				g.append(Vector2(glow, 0))
			if side < 0.0:
				ix.append_array([start, start + 1, start + 2, start, start + 2, start + 3])
			else:
				ix.append_array([start, start + 2, start + 1, start, start + 3, start + 2])


func block(center: Vector3, size: Vector3, colour: Color, yaw := 0.0, glow := 0.0) -> void:
	box(Transform3D(Basis(Vector3.UP, yaw), center), size, colour, glow)


## A pole or cone from a to b.
func pole(a: Vector3, b: Vector3, ra: float, rb: float, colour: Color, sides := 6, glow := 0.0, caps := false) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := x.cross(d)
	var start := v.size()
	for k in sides:
		var t := TAU * k / sides
		var o := x * cos(t) + y * sin(t)
		v.append(a + o * ra)
		v.append(b + o * rb)
		n.append(o)
		n.append(o)
		c.append(colour)
		c.append(colour)
		g.append(Vector2(glow, 0))
		g.append(Vector2(glow, 0))
	for k in sides:
		var i := start + k * 2
		var j := start + ((k + 1) % sides) * 2
		ix.append_array([i, i + 1, j + 1, i, j + 1, j])
	if caps:
		for e in 2:
			var mid := v.size()
			v.append(b if e else a)
			n.append(d if e else -d)
			c.append(colour)
			g.append(Vector2(glow, 0))
			for k in sides:
				var t := TAU * k / sides
				v.append((b if e else a) + (x * cos(t) + y * sin(t)) * (rb if e else ra))
				n.append(d if e else -d)
				c.append(colour)
				g.append(Vector2(glow, 0))
			for k in sides:
				ix.append_array([mid, mid + 1 + k, mid + 1 + (k + 1) % sides])


## A cable that hangs. Returns points along it, for bulbs.
func rope(a: Vector3, b: Vector3, sag: float, r: float, colour: Color, parts := 10) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for k in parts + 1:
		var t := float(k) / parts
		pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for k in parts:
		pole(pts[k], pts[k + 1], r, r, colour, 3)
	return pts


## Cloth stretched between four corners, hanging in the middle.
func cloth(a: Vector3, b: Vector3, d: Vector3, e: Vector3, sag: float, colour: Color, glow := 0.0, parts := 8) -> void:
	var start := v.size()
	for j in parts + 1:
		for i in parts + 1:
			var s := float(i) / parts
			var t := float(j) / parts
			var p := a.lerp(b, s).lerp(e.lerp(d, s), t)
			p.y -= sag * (4.0 * s * (1.0 - s) * 0.5 + 4.0 * t * (1.0 - t) * 0.5) + sag * 0.12 * sin(s * 9.0) * sin(t * 7.0)
			v.append(p)
			n.append(Vector3.UP)
			c.append(colour * (0.85 + 0.3 * absf(sin(s * 11.0 + t * 3.0))))
			g.append(Vector2(glow, 0))
	for j in parts:
		for i in parts:
			var k := start + j * (parts + 1) + i
			ix.append_array([k, k + 1, k + parts + 2, k, k + parts + 2, k + parts + 1])
	_smooth(start)


## A grid of points from make.call(s, t) -> Vector3, s and t from 0 to 1. paint.call(s, t) -> [Color, glow]
func sheet(cols: int, rows: int, make: Callable, paint: Callable) -> void:
	var start := v.size()
	for j in rows + 1:
		for i in cols + 1:
			var s := float(i) / cols
			var t := float(j) / rows
			v.append(make.call(s, t))
			n.append(Vector3.UP)
			var p: Array = paint.call(s, t)
			c.append(p[0])
			g.append(p[1] if p[1] is Vector2 else Vector2(p[1], 0))
	for j in rows:
		for i in cols:
			var k := start + j * (cols + 1) + i
			ix.append_array([k, k + 1, k + cols + 2, k, k + cols + 2, k + cols + 1])
	_smooth(start)


func _smooth(start: int) -> void:
	var sum := PackedVector3Array()
	sum.resize(v.size() - start)
	var from := ix.size()
	while from > 0 and ix[from - 3] >= start:
		from -= 3
		var a := ix[from]
		var b := ix[from + 1]
		var d := ix[from + 2]
		var f := (v[b] - v[a]).cross(v[d] - v[a])
		sum[a - start] += f
		sum[b - start] += f
		sum[d - start] += f
	for k in sum.size():
		n[start + k] = -sum[k].normalized() if sum[k].length() > 0.0 else Vector3.UP


## A flat disc with a skirt, for steps and stages.
func disc(center: Vector3, radius: float, thick: float, colour: Color, sides := 64) -> void:
	var start := v.size()
	for ring in 4:  # middle, top edge, top edge again (side), bottom edge
		for k in sides:
			var t := TAU * k / sides
			var o := Vector3(cos(t), 0, sin(t))
			v.append(center + o * (0.0 if ring == 0 else radius) - Vector3(0, thick if ring == 3 else 0.0, 0))
			n.append(Vector3.UP if ring < 2 else o)
			c.append(colour)
			g.append(Vector2.ZERO)
	for ring: int in [0, 2]:
		for k in sides:
			var a := start + ring * sides + k
			var b := start + ring * sides + (k + 1) % sides
			ix.append_array([a, b + sides, b, a, a + sides, b + sides])


## A small flat square lying anyhow: a petal on the floor, a page, a leaf.
func scrap(p: Vector3, r: float, colour: Color, yaw: float, glow := 0.0) -> void:
	var a := Vector3(cos(yaw), 0, sin(yaw)) * r
	var b := Vector3(-sin(yaw), 0.12, cos(yaw)) * r * 0.7
	var start := v.size()
	for q: Vector3 in [p - a - b, p + a - b, p + a + b, p - a + b]:
		v.append(q)
		n.append(Vector3.UP)
		c.append(colour)
		g.append(Vector2(glow, 0))
	ix.append_array([start, start + 1, start + 2, start, start + 2, start + 3])


## A flower with cupped petals, facing along dir.
func flower(p: Vector3, dir: Vector3, r: float, petals: int, colour: Color, glow: float, cup := 0.35) -> void:
	var z := dir.normalized()
	var x := z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(z)
	for k in petals:
		var t := TAU * k / petals
		var out := x * cos(t) + y * sin(t)
		var side := z.cross(out)
		var start := v.size()
		var wide := r * 2.3 / petals
		for q: Array in [[p, 0.35], [p + out * r * 0.55 + side * wide + z * r * cup * 0.6, 0.8], [p + out * r + z * r * cup, 1.25], [p + out * r * 0.55 - side * wide + z * r * cup * 0.6, 0.8], [p + out * r * 0.55 + z * r * cup * 0.2, 0.55]]:
			v.append(q[0])
			n.append((z - out * 0.4).normalized())
			c.append(colour * q[1])
			g.append(Vector2(glow, 0))
		ix.append_array([start, start + 1, start + 4, start + 1, start + 2, start + 4, start + 2, start + 3, start + 4, start + 3, start, start + 4])


func is_empty() -> bool:
	return ix.is_empty()


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV2] = g
	a[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func node(material: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh()
	out.material_override = material
	return out
