class_name Crowd
extends Node3D
## Everyone who moves: walkers between places, small groups, couples on the ballroom floor, slow rings, children at tag.
##
## Each person is a row in a few packed arrays. Steering is worked out for a third of them each frame, and everybody
## glides every frame, which keeps some hundreds of people cheap in plain GDScript.
##
## What makes them more than traffic:
##   groups keep together and slow down for each other; two-way streams sort themselves into lanes;
##   people step aside early and to one side; moods spread from neighbour to neighbour;
##   small lights are handed from person to person in arcs, and the player can call them in and lead a procession.

signal light_passed(from: Vector3, to: Vector3)
signal light_landed(at: Vector3, to_hero: bool)

enum { ROUTE, APPROACH, STAY, GATHER, FOLLOW, ORBIT, TAG }

const WALKERS := 430
const CELL := 1.6
const GRID := 200

var tuning := CrowdTuning.new()
var world: World
var land: Land
var hero_pos := Vector3.ZERO
var hero_calls := false      ## the player holds a light up
var hero_lights := 0

var n := 0
var px := PackedFloat32Array()
var pz := PackedFloat32Array()
var py := PackedFloat32Array()
var vx := PackedFloat32Array()
var vz := PackedFloat32Array()
var wx := PackedFloat32Array()   # wanted velocity
var wz := PackedFloat32Array()
var yaw := PackedFloat32Array()
var phase := PackedFloat32Array()
var pace := PackedFloat32Array()
var tall := PackedFloat32Array()
var seed_of := PackedFloat32Array()
var state := PackedInt32Array()
var clip_a := PackedInt32Array()
var clip_b := PackedInt32Array()
var blend := PackedFloat32Array()
var timer := PackedFloat32Array()
var lead := PackedInt32Array()    # who this one goes with, or -1
var side := PackedFloat32Array()  # place in the group, or lane
var look := PackedFloat32Array()  # head turn
var glow := PackedFloat32Array()
var suit := PackedInt32Array()
var stuck := PackedFloat32Array()
var route: Array = []             # PackedVector2Array per person
var leg := PackedInt32Array()
var goal := PackedVector2Array()
var goal_yaw := PackedFloat32Array()
var goal_clip := PackedInt32Array()
var spot_of: Array = []
var home: Array[String] = []

var _outfit := PackedInt32Array()
var _slot := PackedInt32Array()
var _multi: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _shadow: MultiMesh
var _shadow_buf := PackedFloat32Array()
var _head := PackedInt32Array()
var _next := PackedInt32Array()
var _turn := 0
var _rng := RandomNumberGenerator.new()
var _it := -1
var _tag_rest := 0.0

# lights that travel: owner, or in flight
var lights: Array[Dictionary] = []
var _flares: MultiMesh
var _flare_buf := PackedFloat32Array()
const TRAIL := 14
const LIGHTS := 22


func setup(w: World) -> void:
	world = w
	land = w.land
	_rng.seed = 77
	_people()
	_head.resize(GRID * GRID)
	_next.resize(n)
	_make_meshes()
	for k in LIGHTS:
		lights.append({"owner": _rng.randi() % WALKERS, "from": Vector3.ZERO, "t": -1.0, "to": -1, "wait": _rng.randf() * 4.0, "warm": _rng.randf() < 0.35})


func _add(p: Vector2, outfit: int, cloth: int, how: int, size := 1.0) -> int:
	px.append(p.x); pz.append(p.y); py.append(land.height_at(p.x, p.y))
	for a: PackedFloat32Array in [vx, vz, wx, wz]:
		a.append(0.0)
	yaw.append(_rng.randf() * TAU)
	phase.append(_rng.randf())
	pace.append(_rng.randf_range(0.82, 1.2))
	tall.append(size * _rng.randf_range(0.93, 1.07))
	seed_of.append(_rng.randf())
	state.append(how)
	clip_a.append(1); clip_b.append(1); blend.append(0.0)
	timer.append(_rng.randf_range(1.0, 14.0))
	lead.append(-1)
	side.append(_rng.randf_range(0.3, 1.0))
	look.append(0.0); glow.append(0.0)
	suit.append(cloth)
	stuck.append(0.0)
	route.append(PackedVector2Array()); leg.append(0)
	goal.append(p); goal_yaw.append(0.0); goal_clip.append(0)
	spot_of.append(null); home.append("")
	_outfit.append(outfit)
	n += 1
	return n - 1


const DRESS_BY_PLACE := {
	"hub": [[1, 3, 4, 5], [0, 6, 7, 0]], "crossing": [[1, 3, 5, 4], [0, 0, 7]], "market": [[1, 4, 5, 3], [3, 4, 7, 9]], "lotus": [[1, 0, 5, 3], [0, 7, 10]],
	"blossom": [[1, 5, 0, 4], [0, 5, 9, 8]], "bloom": [[1, 5, 4, 5], [4, 5, 8, 7]], "pond": [[5, 0, 1, 2], [8, 5, 2]], "tree": [[2, 2, 0, 3], [1, 1, 7]],
	"moon": [[2, 3, 2, 5], [1, 1, 0]], "ball": [[0, 1, 0, 1], [2, 0, 10]]}


func _any(list: Array) -> Variant:
	return list[_rng.randi() % list.size()]


func _people() -> void:
	var ids := world.places.keys()
	# groups of one to four who travel the paths
	while n < WALKERS:
		var id: String = ids[_rng.randi() % ids.size()]
		var size: int = [1, 1, 2, 2, 2, 3, 3, 4][_rng.randi() % 8]
		var wear: Array = DRESS_BY_PLACE[id]
		var first := -1
		var path: Array = _any(world.links[id])
		var pts: PackedVector2Array = path[1]
		var start := _rng.randi_range(0, pts.size() - 2)
		var p := pts[start].lerp(pts[start + 1], _rng.randf())
		for k in size:
			var i := _add(p + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)), _any(wear[0]), _any(wear[1]), ROUTE, 0.68 if k == 3 else 1.0)
			if k == 0:
				first = i
				route[i] = pts
				leg[i] = start + 1
				home[i] = path[0]
			else:
				lead[i] = first
				side[i] = [0.0, 0.62, -0.62, 1.2][k]
				pace[i] = 1.25
				state[i] = GATHER
	# couples on the ballroom floor: two rows each, moved as one
	var ball: Place = world.places.get("ball")
	if ball:
		for c in 15:
			var o: Vector2 = [Vector2(-7, 6), Vector2(3, -2), Vector2(15, -8), Vector2(-13, -5)][c % 4]
			for k in 2:
				var i := _add(ball.center + o, People.TROUSERS if k == 0 else People.GOWN, People.NIGHT if k == 0 else [People.SILVER, People.WHITE, People.BLACK_GOWN][c % 3], ORBIT)
				route[i] = PackedVector2Array([ball.center + o, Vector2(1.5 + 0.95 * (c / 4), 0.36), Vector2(TAU * c / 15.0 * 3.0, float(k))])
				clip_a[i] = People.clip("lead" if k == 0 else "follow")
				seed_of[i] = 0.013 * c
	# slow rings: two that pass each other round the spires, one in white round the great tree
	for ring: Array in [["hub", 10.0, 34, 0.42, 0], ["hub", 13.6, 40, -0.40, 0], ["tree", 10.6, 26, 0.34, 1], ["lotus", 0.0, 0, 0.0, 0]]:
		var place: Place = world.places.get(ring[0])
		for k in ring[2] if place else 0:
			var i := _add(place.center, _any([1, 3, 5, 0, 4]) if ring[4] == 0 else _any([0, 2, 2]), _any([0, 0, 6, 7]) if ring[4] == 0 else 1, ORBIT)
			route[i] = PackedVector2Array([place.center, Vector2(ring[1] + _rng.randf_range(-0.35, 0.35), ring[3]), Vector2(TAU * k / ring[2] + _rng.randf_range(-0.03, 0.03), 2.0)])
	# children at tag, through the market and between the blankets
	for g in 2:
		var place: Place = world.places.get(["market", "bloom"][g])
		if not place:
			continue
		for k in 5:
			var i := _add(place.center + Vector2(3 + k, 9), _any([1, 5]), _any([3, 5, 4, 9]), TAG, 0.62)
			home[i] = place.id
			lead[i] = -2 - g  # which game
			glow[i] = 1.0 if k == 0 else 0.0
	stuck.resize(n)


func _make_meshes() -> void:
	var material := People.material(false)
	world.look.people.append(material)
	_slot.resize(n)
	for o in People.OUTFITS.size():
		var rows := PackedFloat32Array()
		var count := 0
		for i in n:
			if _outfit[i] == o:
				_slot[i] = count
				count += 1
				rows.append_array(People.row(Vector3(px[i], py[i], pz[i]), 0, tall[i], Color(suit[i] / 255.0, 0, 0, seed_of[i]), Vector4.ZERO))
		_buf.append(rows)
		var node := MultiMeshInstance3D.new()
		node.multimesh = People.multi(People.mesh(o, "crowd"), rows)
		node.material_override = material
		node.custom_aabb = AABB(Vector3(-160, -5, -160), Vector3(320, 30, 320))
		add_child(node)
		_multi.append(node.multimesh)
	for i in n:
		_shadow_buf.append_array(People.row(Vector3.ZERO, 0, 1, Color.WHITE, Vector4(0.25 * tall[i], 1.7 * tall[i], 0, 0)))
	var shade := MultiMeshInstance3D.new()
	shade.multimesh = People.multi(People.shadow_mesh(), _shadow_buf)
	shade.material_override = world.materials.shadow
	shade.custom_aabb = AABB(Vector3(-160, -5, -160), Vector3(320, 30, 320))
	add_child(shade)
	_shadow = shade.multimesh
	_flare_buf.resize(LIGHTS * TRAIL * 20)
	var flare := MultiMeshInstance3D.new()
	flare.multimesh = People.multi(Sparks.squares(1), _flare_buf)
	flare.material_override = ShaderMaterial.new()
	flare.material_override.shader = preload("res://shaders/halo.gdshader")
	flare.custom_aabb = shade.custom_aabb
	add_child(flare)
	_flares = flare.multimesh


# --- Every frame --------------------------------------------------------------

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_sort_into_cells()
	_turn = (_turn + 1) % 3
	var i := _turn
	while i < n:
		if state[i] < ORBIT:
			_decide(i, dt * 3.0)
			_steer(i)
		elif state[i] == TAG:
			_play_tag(i, dt * 3.0)
			_steer(i)
		i += 3
	if hero_calls:
		_call_in(dt)
	_glide(dt)
	_carry_lights(dt)
	for o in _multi.size():
		_multi[o].buffer = _buf[o]
	_shadow.buffer = _shadow_buf


## While the player holds a light up, people close by turn and come along, a few at a time.
func _call_in(dt: float) -> void:
	_call_rest -= dt
	if _call_rest > 0.0:
		return
	_call_rest = 0.3
	var following := 0
	var best := -1
	var near := 11.0
	for i in WALKERS:
		if state[i] == FOLLOW:
			following += 1
		elif state[i] < GATHER:
			var d := Vector2(px[i] - hero_pos.x, pz[i] - hero_pos.z).length()
			if d < near:
				near = d
				best = i
	if best >= 0 and following < tuning.follow_you:
		_follow(best)


func _follow(i: int) -> void:
	if spot_of[i]:
		spot_of[i].taken = false
		spot_of[i] = null
	state[i] = FOLLOW
	timer[i] = 28.0
	side[i] = _rng.randf_range(-1.0, 1.0)

var _call_rest := 0.0


func _sort_into_cells() -> void:
	_head.fill(-1)
	for i in n:
		var c := (int(pz[i] / CELL) + 100) * GRID + int(px[i] / CELL) + 100
		if c >= 0 and c < _head.size():
			_next[i] = _head[c]
			_head[c] = i


func _play(i: int, clip: int) -> void:
	if clip_b[i] == clip:
		return
	if blend[i] >= 0.5:
		clip_a[i] = clip_b[i]
	clip_b[i] = clip
	blend[i] = 0.0


func _decide(i: int, dt: float) -> void:
	timer[i] -= dt
	var p := Vector2(px[i], pz[i])
	var speed := tuning.walk_speed * pace[i]
	var target := goal[i]
	match state[i]:
		ROUTE:
			var pts: PackedVector2Array = route[i]
			var at := leg[i]
			if at >= pts.size():
				_arrive(i)
				return
			var a := pts[at - 1] if at > 0 else p
			var along := (pts[at] - a).normalized()
			# keep to one side of the path, so that streams going both ways pass through each other
			target = pts[at] + Vector2(-along.y, along.x) * (tuning.keep_right * 1.7 * side[i] + 0.5 * sin(seed_of[i] * 40.0))
			if p.distance_to(target) < 1.8 or (pts[at] - p).dot(along) < 0.0:
				leg[i] = at + 1
			for k in [i + 1, i + 2, i + 3]:  # wait for one's own
				if k < n and lead[k] == i and Vector2(px[k], pz[k]).distance_squared_to(p) > 9.0:
					speed *= 0.55
					break
		APPROACH:
			if p.distance_to(target) < 0.45:
				state[i] = STAY
				timer[i] = tuning.stay_seconds * _rng.randf_range(0.5, 1.6)
				_play(i, goal_clip[i])
			elif stuck[i] > 2.5:
				goal[i] = p
		STAY:
			wx[i] = 0.0
			wz[i] = 0.0
			_mood(i)
			if timer[i] <= 0.0:
				_leave(i)
			return
		GATHER:
			var k := lead[i]
			if k < 0:
				state[i] = ROUTE
				_leave(i)
				return
			var q := Vector2(px[k], pz[k])
			var f := Vector2(sin(yaw[k]), cos(yaw[k]))
			if state[k] == STAY:
				# stand round the leader in a loose circle, facing in
				target = q + f.rotated(side[i] * 1.5 + PI * 0.55) * 1.0
				if p.distance_to(target) < 0.4:
					wx[i] = 0.0
					wz[i] = 0.0
					goal_yaw[i] = Place.facing(p, q) if goal_clip[k] == 0 or goal_clip[k] == 3 else yaw[k]
					_play(i, [3, 4, 0][int(seed_of[i] * 3.0 + world.look.clock * 0.07) % 3] if goal_clip[k] != 8 else 8)
					return
			else:
				target = q + Vector2(f.y, -f.x) * side[i] - f * (0.15 if absf(side[i]) < 1.0 else 0.8) + Vector2(vx[k], vz[k]) * 0.5
			speed = clampf(p.distance_to(target) * 1.4, 0.0, tuning.walk_speed * 1.9)
		FOLLOW:
			var back := timer[i] <= 0.0 or p.distance_to(Vector2(hero_pos.x, hero_pos.z)) > 34.0
			if back:
				state[i] = ROUTE
				_nearest_path(i)
				return
			var h := Vector2(hero_pos.x, hero_pos.z)
			var row := 1.7 + 1.0 * absf(side[i]) * 3.0
			target = h + (p - h).normalized() * row
			speed = clampf((p.distance_to(target) - 0.3) * 1.5, 0.0, 4.6)
			if p.distance_to(h) < row + 0.6:
				goal_yaw[i] = Place.facing(p, h)
				if speed < 0.3:
					_play(i, 7)
	var d := target - p
	var l := d.length()
	if l > 0.05:
		wx[i] = d.x / l * minf(speed, l * 2.0 + 0.2)
		wz[i] = d.y / l * minf(speed, l * 2.0 + 0.2)
	else:
		wx[i] = 0.0
		wz[i] = 0.0


## Nobody walks through anybody: look ahead a second and a half, and step to the side in good time.
func _steer(i: int) -> void:
	var x := px[i]
	var z := pz[i]
	var ax := wx[i]
	var az := wz[i]
	var room := tuning.personal_space
	var cx := int(x / CELL) + 100
	var cz := int(z / CELL) + 100
	var going := ax * ax + az * az > 0.04
	var sx := 0.0
	var sz := 0.0
	var see := 0.0
	for j in range(maxi(cz - 1, 0), mini(cz + 2, GRID)):
		for k in range(maxi(cx - 1, 0), mini(cx + 2, GRID)):
			var o := _head[j * GRID + k]
			while o >= 0:
				if o != i:
					var dx := px[o] - x
					var dz := pz[o] - z
					var d2 := dx * dx + dz * dz
					if d2 < room * room and d2 > 0.0001:
						var d := sqrt(d2)
						var push := (room - d) / room * 1.6
						sx -= dx / d * push
						sz -= dz / d * push
					elif going and d2 < 6.0:
						var rx := vx[o] - ax
						var rz := vz[o] - az
						var rr := rx * rx + rz * rz
						if rr > 0.05:
							var t := -(dx * rx + dz * rz) / rr
							if t > 0.0 and t < 1.6:
								var mx := dx + rx * t
								var mz := dz + rz * t
								var m2 := mx * mx + mz * mz
								if m2 < room * room:
									var cross := ax * dz - az * dx
									var s := -1.0 if cross > 0.0 or (absf(cross) < 0.05 and i > o) else 1.0
									var w := (1.0 - t / 1.6) * 0.9
									sx += -az * s * w
									sz += ax * s * w
				o = _next[o]
	# the player gets room, and a look
	var hx := hero_pos.x - x
	var hz := hero_pos.z - z
	var hd := hx * hx + hz * hz
	if hd < 30.0:
		if hd < 1.7 and hd > 0.001 and state[i] != FOLLOW:
			var d := sqrt(hd)
			sx -= hx / d * (1.3 - d) * 3.0
			sz -= hz / d * (1.3 - d) * 3.0
		if seed_of[i] > 0.3:
			see = clampf(wrapf(atan2(hx, hz) - yaw[i], -PI, PI), -1.2, 1.2)
	look[i] = lerpf(look[i], see, 0.25)
	ax += sx * tuning.give_way
	az += sz * tuning.give_way
	# walls, water, trunks: try a little to either side, then further
	var sp := sqrt(ax * ax + az * az)
	if sp > 0.05:
		var ux := ax / sp
		var uz := az / sp
		if land.is_solid(x + ux * 0.8, z + uz * 0.8) and not land.is_solid(x, z):
			var turn_to := 1.0 if seed_of[i] > 0.5 else -1.0
			for a: float in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
				var q := Vector2(ux, uz).rotated(a * turn_to)
				if not land.is_solid(x + q.x * 0.9, z + q.y * 0.9):
					ax = q.x * sp
					az = q.y * sp
					break
	wx[i] = ax
	wz[i] = az
	if going and vx[i] * vx[i] + vz[i] * vz[i] < 0.03:
		stuck[i] += 0.05
		if stuck[i] > 4.0:
			stuck[i] = 0.0
			if state[i] == ROUTE: leg[i] += 1
	else:
		stuck[i] = maxf(stuck[i] - 0.1, 0.0)


func _glide(dt: float) -> void:
	var ease_v := 1.0 - exp(-dt * 5.0)
	var ease_y := 1.0 - exp(-dt * 6.0)
	var clock := world.look.clock
	for i in n:
		var how := state[i]
		var glide_clip := clip_b[i]
		if how == ORBIT:
			var o: PackedVector2Array = route[i]
			var r := o[1].x
			var a: float
			if o[2].y < 1.5:  # a couple: round the floor, and round each other
				a = o[2].x + clock * o[1].y / r * 1.6
				var spin := clock * TAU / 5.72 + o[2].x * 3.0
				var f := Vector2(sin(spin), cos(spin))
				var at := o[0] + Vector2(cos(a), sin(a)) * r + f * (-0.27 if o[2].y < 0.5 else 0.27)
				px[i] = at.x
				pz[i] = at.y
				yaw[i] = spin if o[2].y < 0.5 else spin + PI
				blend[i] = 0.0
			else:
				a = o[2].x + clock * o[1].y / r
				var at := o[0] + Vector2(cos(a), sin(a)) * (r + 0.25 * sin(clock * 0.3 + seed_of[i] * 20.0))
				px[i] = at.x
				pz[i] = at.y
				yaw[i] = -a if o[1].y > 0.0 else PI - a
				phase[i] = fposmod(phase[i] + absf(o[1].y) * dt / 1.32, 1.0)
				clip_a[i] = 1
				blend[i] = 0.0
			py[i] = land.height_at(px[i], pz[i])
		else:
			vx[i] += (wx[i] - vx[i]) * ease_v
			vz[i] += (wz[i] - vz[i]) * ease_v
			var nx := px[i] + vx[i] * dt
			var nz := pz[i] + vz[i] * dt
			if land.is_solid(nx, nz) and not land.is_solid(px[i], pz[i]):
				if not land.is_solid(nx, pz[i]): nz = pz[i]
				elif not land.is_solid(px[i], nz): nx = px[i]
				else:
					nx = px[i]
					nz = pz[i]
			px[i] = nx
			pz[i] = nz
			py[i] += (land.height_at(nx, nz) - py[i]) * minf(dt * 12.0, 1.0)
			var sp := sqrt(vx[i] * vx[i] + vz[i] * vz[i])
			var run := sp > 2.6
			if sp > 0.22:
				var to := atan2(vx[i], vz[i])
				yaw[i] += wrapf(to - yaw[i], -PI, PI) * ease_y
				phase[i] = fposmod(phase[i] + sp * dt / ((2.5 if run else 1.32) * tall[i]), 1.0)
				if glide_clip != 1 and glide_clip != 2:
					_play(i, 2 if run else 1)
				elif run and glide_clip == 1 or not run and sp < 2.2 and glide_clip == 2:
					_play(i, 2 if run else 1)
			else:
				if how == STAY or how == GATHER or how == FOLLOW:
					yaw[i] += wrapf(goal_yaw[i] - yaw[i], -PI, PI) * ease_y * 0.6
				if glide_clip == 1 or glide_clip == 2:
					_play(i, goal_clip[i] if how == STAY else 0)
			blend[i] = minf(blend[i] + dt * 3.2, 1.0)
		var buf := _buf[_outfit[i]]
		var b := _slot[i] * 20
		var s := sin(yaw[i]) * tall[i]
		var c := cos(yaw[i]) * tall[i]
		buf[b] = c
		buf[b + 2] = s
		buf[b + 3] = px[i]
		buf[b + 7] = py[i]
		buf[b + 8] = -s
		buf[b + 10] = c
		buf[b + 11] = pz[i]
		buf[b + 13] = glow[i]
		buf[b + 14] = look[i]
		buf[b + 16] = clip_a[i]
		buf[b + 17] = phase[i]
		buf[b + 18] = clip_b[i]
		buf[b + 19] = blend[i]
		b = i * 20
		_shadow_buf[b + 3] = px[i]
		_shadow_buf[b + 7] = py[i]
		_shadow_buf[b + 11] = pz[i]


# --- Coming, staying, going -----------------------------------------------------

func _arrive(i: int) -> void:
	var place: Place = world.places[home[i]]
	var best: Dictionary = {}
	for k in 7:
		if place.spots.is_empty():
			break
		var s: Dictionary = place.spots[_rng.randi() % place.spots.size()]
		if not s.taken and not land.is_solid(s.p.x, s.p.y):
			best = s
			break
	if best.is_empty():
		_leave(i)
		return
	best.taken = true
	spot_of[i] = best
	goal[i] = best.p
	goal_yaw[i] = best.yaw
	goal_clip[i] = People.clip(best.clip)
	state[i] = APPROACH
	stuck[i] = 0.0


func _leave(i: int) -> void:
	if spot_of[i]:
		spot_of[i].taken = false
		spot_of[i] = null
	var from := home[i]
	if from == "":
		from = world.nearest_place(Vector2(px[i], pz[i])).id
	var next: Array = _any(world.links[from])
	home[i] = next[0]
	route[i] = next[1]
	leg[i] = 1
	state[i] = ROUTE


func _nearest_path(i: int) -> void:
	var p := Vector2(px[i], pz[i])
	var here := world.nearest_place(p)
	home[i] = here.id
	lead[i] = -1
	_leave(i)
	# join the path at the closest point and not at its start
	var pts: PackedVector2Array = route[i]
	var best := 1
	for k in range(1, pts.size()):
		if pts[k].distance_to(p) < pts[best].distance_to(p):
			best = k
	leg[i] = best


## Clapping, dancing and lifted arms spread from one to the next, and wear off.
func _mood(i: int) -> void:
	if _rng.randf() > 0.02 * tuning.catch_mood * 3.0:
		return
	var c := (int(pz[i] / CELL) + 100) * GRID + int(px[i] / CELL) + 100
	for k in [c, c - 1, c + 1, c - GRID, c + GRID]:
		var o := _head[k]
		while o >= 0:
			if o != i and clip_b[o] in [5, 6, 17]:
				goal_clip[i] = clip_b[o]
				_play(i, clip_b[o])
				return
			o = _next[o]
	if _rng.randf() < 0.25:
		var again: int = _any([goal_clip[i], 0, 3, 4, 5])
		if goal_clip[i] < 8:
			_play(i, again)


## Tag: the one with the light runs after the nearest; a touch hands it over.
func _play_tag(i: int, dt: float) -> void:
	var game := lead[i]
	var it := -1
	for k in range(n - 10, n):
		if lead[k] == game and glow[k] > 0.5:
			it = k
	var place: Place = world.places[home[i]]
	var p := Vector2(px[i], pz[i])
	var go := Vector2.ZERO
	timer[i] -= dt
	if it == i:
		var near := -1
		var far := INF
		for k in range(n - 10, n):
			if k != i and lead[k] == game:
				var d := Vector2(px[k], pz[k]).distance_to(p)
				if d < far:
					far = d
					near = k
		if near >= 0 and timer[i] <= 0.0:
			go = (Vector2(px[near], pz[near]) - p).normalized() * 3.7
			if far < 0.75:
				glow[i] = 0.0
				glow[near] = 1.0
				timer[near] = 1.6  # a breath before the chase goes on
				light_landed.emit(Vector3(px[near], py[near] + 1.0, pz[near]), false)
	elif it >= 0:
		var away := p - Vector2(px[it], pz[it])
		if away.length() < 7.0:
			go = away.normalized().rotated(0.7 * sin(world.look.clock * 1.3 + seed_of[i] * 30.0)) * 3.5
		else:
			go = Vector2(sin(world.look.clock * 0.6 + seed_of[i] * 50.0), cos(world.look.clock * 0.5 + seed_of[i] * 31.0)) * 1.0
	var out := p - place.center - Vector2(6, 9)
	if out.length() > 13.0:
		go = go * 0.4 - out.normalized() * 3.0
	wx[i] = go.x
	wz[i] = go.y


# --- Small lights ----------------------------------------------------------------

func _hands(i: int) -> Vector3:
	return Vector3(px[i] + sin(yaw[i]) * 0.36, py[i] + 1.12 * tall[i], pz[i] + cos(yaw[i]) * 0.36)


func _carry_lights(dt: float) -> void:
	var field := world.lights
	hero_lights = 0
	var hero_hand := hero_pos + Vector3(0, 2.0 if hero_calls else 1.2, 0)
	for k in lights.size():
		var l := lights[k]
		var colour := Color(1.0, 0.62, 0.38) if l.warm else Color(0.55, 1.0, 0.80)
		var here: Vector3
		if l.t < 0.0:
			var i: int = l.owner
			here = hero_hand + Vector3(sin(world.look.clock * 1.1 + k), 0.25 * sin(world.look.clock * 1.7 + k * 2.0), cos(world.look.clock * 1.1 + k)) * 0.75 if i < 0 else _hands(i)
			if i < 0:
				hero_lights += 1
			else:
				glow[i] = 1.0
			l.wait -= dt
			if l.wait <= 0.0:
				_send_light(l, here)
			_flare(k, 0, here, colour, 0.5 if i < 0 else 0.42, 1.0)
			for s in range(1, TRAIL):
				_flare(k, s, here, colour, 0.0, 0.0)
		else:
			var to: Vector3 = hero_hand if l.to < 0 else _hands(l.to)
			var up: float = 1.2 + l.from.distance_to(to) * 0.38
			l.t += dt / (1.0 + l.from.distance_to(to) * 0.085)
			for s in TRAIL:
				var t := clampf(l.t - s * 0.032, 0.0, 1.0)
				var q: Vector3 = l.from.lerp(to, t) + Vector3(0, up * 4.0 * t * (1.0 - t), 0)
				if s == 0:
					here = q
				_flare(k, s, q, colour, 0.55 * pow(1.0 - float(s) / TRAIL, 1.5) + 0.08, 1.4 * pow(1.0 - float(s) / TRAIL, 1.6))
			if l.t >= 1.0:
				l.t = -1.0
				l.owner = l.to
				l.wait = tuning.pass_light_every * _rng.randf_range(0.6, 1.8)
				light_landed.emit(to, l.to < 0)
				if l.to >= 0 and state[l.to] == STAY:
					goal_clip[l.to] = 5
					_play(l.to, 5)
		field.carry(Vector2(here.x, here.z), 4.6, colour.srgb_to_linear(), 0.75, 0.10)
	_flares.buffer = _flare_buf


func _send_light(l: Dictionary, from: Vector3) -> void:
	l.wait = 0.8
	var reach := tuning.pass_light_reach
	var to := -9
	var to_hero := from.distance_to(hero_pos) < reach * 2.2
	if l.owner < 0 and hero_calls:
		return  # you keep what you call in
	if hero_calls and to_hero and l.owner >= 0:
		to = -1
		var i: int = l.owner
		var following := 0
		for k in WALKERS:
			if state[k] == FOLLOW: following += 1
		if following < tuning.follow_you and state[i] < GATHER:
			_follow(i)
	else:
		for k in 26:
			var j := _rng.randi() % n
			if state[j] == TAG or j == l.owner or glow[j] > 0.5:
				continue
			var d := Vector2(px[j] - from.x, pz[j] - from.z).length()
			if d < reach and d > 2.5:
				to = j
				break
	if to == -9:
		if l.owner >= 0 and _rng.randf() < 0.10:  # nobody near: the light turns up in a livelier spot
			glow[l.owner] = 0.0
			l.owner = _rng.randi() % n
			while state[l.owner] == TAG:
				l.owner = _rng.randi() % n
		return
	if l.owner >= 0:
		glow[l.owner] = 0.0
	l.from = from
	l.to = to
	l.t = 0.0
	light_passed.emit(from, hero_pos if to < 0 else _hands(to))


func _flare(k: int, s: int, p: Vector3, c: Color, size: float, power: float) -> void:
	var b := (k * TRAIL + s) * 20
	_flare_buf[b] = 1.0
	_flare_buf[b + 5] = 1.0
	_flare_buf[b + 10] = 1.0
	_flare_buf[b + 3] = p.x
	_flare_buf[b + 7] = p.y
	_flare_buf[b + 11] = p.z
	_flare_buf[b + 12] = c.r * c.r * power
	_flare_buf[b + 13] = c.g * c.g * power
	_flare_buf[b + 14] = c.b * c.b * power
	_flare_buf[b + 15] = 1.0
	_flare_buf[b + 16] = size
	_flare_buf[b + 17] = 0.0
	_flare_buf[b + 18] = float(k) / LIGHTS
	_flare_buf[b + 19] = 0.17


## How many people are within r of p. For the murmur.
func near_count(p: Vector2, r: float) -> int:
	var c := 0
	for i in n:
		if absf(px[i] - p.x) < r and absf(pz[i] - p.y) < r:
			c += 1
	return c
