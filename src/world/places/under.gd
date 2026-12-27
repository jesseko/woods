extends Place
## Under the Lake: what is at the bottom of the Star Well. People swim up a river of light under a roof of blossom.
## It lies far below a corner of the map, so that its lights have a piece of the light picture to themselves.

const TOP := -40.0
const PEARL := Color(1.0, 0.93, 0.90)
const RIVER := Vector2(0.64, 0.77)   ## which way the light runs, seen from above
const SWIMMERS := 46
var _multi: Array[MultiMesh] = []
var _rows: Array[PackedFloat32Array] = []
var _who: Array[Dictionary] = []
var _clock := 0.0


func _init() -> void:
	id = "under"
	title = "Under the Lake"
	center = Vector2(126, -126)
	radius = 26.0
	air = Color(0.05, 0.10, 0.12)
	air_amount = 0.5
	ambient = Color(0.10, 0.13, 0.145)
	saturation = 0.85


func build() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/leaf.gdshader")
	m.set_shader_parameter("melt_near", false)
	m.set_shader_parameter("plump", 1.0)
	var roof := MeshInstance3D.new()
	roof.mesh = load("res://assets/trees/canopy_leaf.res")
	roof.material_override = m
	roof.position = Vector3(center.x, TOP, center.y)
	add_child(roof)
	for k in 9:
		var s := (k - 4.0) * 5.6
		var side := Vector2(-RIVER.y, RIVER.x) * 1.5 * sin(s * 0.22)
		lights.lamp(center + RIVER * s + side, 6.5, PEARL, 3.4 - 0.25 * absf(k - 4.0), LightField.BREATHE, 1.0, 9.0)
	lights.lamp(center, 27.0, Color(0.45, 0.62, 0.68), 0.16, LightField.EVEN, 0.25, 30.0)
	sparks.cloud(Sparks.SWIMMERS, Vector3(center.x, TOP - 16.0, center.y), Color(0.7, 0.85, 0.85), 0.35, 22.0, 15.0, 2)
	sparks.cloud(Sparks.CLOUD, Vector3(center.x, TOP - 3.0, center.y), PEARL, 0.7, 14.0, 3.0, 2)
	var material := People.material(true)
	material.set_shader_parameter("shade", 0.8)
	for o in 2:
		var rows := PackedFloat32Array()
		for k in SWIMMERS / 2:
			rows.append_array(People.row(Vector3.ZERO, 0, 1, Color(People.BLACK_GOWN / 255.0, 0, 0, rng.randf()), Vector4(19, 0, 0, 0)))
			var mate: bool = k % 3 == 1 and _who.size() > 0
			_who.append({"o": o, "k": k, "s": rng.randf_range(-25, 25), "side": rng.randfn(0, 3.6), "deep": rng.randf_range(1.6, 6.5), "pace": rng.randf_range(0.45, 0.85), "seed": rng.randf() * TAU, "with": _who.size() - 1 if mate else -1, "size": rng.randf_range(0.95, 1.08)})
		_rows.append(rows)
		var node := MultiMeshInstance3D.new()
		node.multimesh = People.multi(People.mesh([People.DRESS, People.TROUSERS][o], "crowd"), rows)
		node.material_override = material
		node.custom_aabb = AABB(Vector3(center.x - 32, TOP - 20, center.y - 32), Vector3(64, 30, 64))
		add_child(node)
		_multi.append(node.multimesh)


## Swimmers drift up the river of light, weave a little, and some go two by two.
func live(dt: float, _near: float) -> void:
	_clock += dt
	var across := Vector2(-RIVER.y, RIVER.x)
	for w in _who:
		var s: float = fposmod(w.s + _clock * w.pace + 25.0, 50.0) - 25.0
		var side: float = w.side + 1.5 * sin(s * 0.22) + 0.8 * sin(_clock * 0.25 + w.seed)
		var deep: float = w.deep + 0.7 * sin(_clock * 0.33 + w.seed * 2.0)
		if w.with >= 0:
			var o: Dictionary = _who[w.with]
			s = fposmod(o.s + _clock * o.pace + 25.0, 50.0) - 25.0 - 0.35
			side = o.side + 1.5 * sin(s * 0.22) + 0.8 * sin(_clock * 0.25 + o.seed) + 1.05
			deep = o.deep + 0.7 * sin(_clock * 0.33 + o.seed * 2.0)
		var p := center + RIVER * s + across * side
		var yaw := atan2(RIVER.x, RIVER.y) + 0.35 * sin(_clock * 0.3 + w.seed) - (0.3 if w.side > 0 else -0.3)
		var b := (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.35 + 0.25 * sin(_clock * 0.4 + w.seed)) * Basis(Vector3.BACK, 0.35 * sin(_clock * 0.27 + w.seed * 3.0))).scaled(Vector3.ONE * w.size * smoothstep(25.0, 22.0, absf(s)))
		var r := _rows[w.o]
		var i: int = w.k * 20
		for a in 3:
			r[i + a * 4] = b.x[a]
			r[i + a * 4 + 1] = b.y[a]
			r[i + a * 4 + 2] = b.z[a]
		r[i + 3] = p.x
		r[i + 7] = TOP - deep
		r[i + 11] = p.y
	for o in 2:
		_multi[o].buffer = _rows[o]
