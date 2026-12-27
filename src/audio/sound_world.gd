class_name SoundWorld
extends Node
## One piece of music in many layers that never stops. Each place is a different mix of the layers, listed in
## audio/manifest.json, so walking from place to place is a slow change of mix. Around it: wind, murmur, water, steps.

signal beat(strong: bool)

const SILENT := -60.0
var tuning := SoundTuning.new()
var world: World
var hero: Hero
var manifest: Dictionary = {}
var _score: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var _layers: Array[String] = []
var _level := PackedFloat32Array()
var _loops := {}
var _shots: Array[AudioStreamPlayer] = []
var _next_shot := 0
var _last_beat := -1
var _place := ""
var _owl := 40.0
var _applause := 20.0


func setup(w: World, h: Hero) -> void:
	world = w
	hero = h
	for b: String in ["Music", "World"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	if not FileAccess.file_exists("res://audio/manifest.json"):
		return
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://audio/manifest.json"))
	_sync = AudioStreamSynchronized.new()
	for name: String in manifest.layers:
		var s := _load("res://audio/%s" % manifest.layers[name].file, true)
		if s:
			_layers.append(name)
			_level.append(SILENT)
	_sync.stream_count = _layers.size()
	for k in _layers.size():
		_sync.set_sync_stream(k, _load("res://audio/%s" % manifest.layers[_layers[k]].file, true))
		_sync.set_sync_stream_volume(k, SILENT)
	_score = AudioStreamPlayer.new()
	_score.stream = _sync
	_score.bus = "Music"
	add_child(_score)
	_score.play()
	for name: String in ["wind_pines", "snow_ticks", "crowd_calm", "crowd_market", "crowd_hush", "crowd_hum", "water", "underwater", "fire", "light_threads", "machine_hum"]:
		var s := _load("res://audio/sfx/%s_loop.ogg" % name, true)
		if not s:
			continue
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "World"
		p.volume_db = SILENT
		add_child(p)
		p.play()
		_loops[name] = p
	for k in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "World"
		add_child(p)
		_shots.append(p)
	hero.stepped.connect(_step)
	world.crowd.light_landed.connect(_chime)
	world.crowd.light_passed.connect(func(from: Vector3, _to: Vector3): if randf() < 0.3: play("light_pass_%d" % randi_range(1, 4), -16.0 + _near(from, 16.0)))


func _load(path: String, loop := false) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if loop and s is AudioStreamOggVorbis:
		s.loop = true
	return s


func play(name: String, db: float, pitch := 1.0) -> void:
	if db < -50.0:
		return
	var s: AudioStream = null
	for end: String in [".wav", ".ogg"]:
		s = s if s else _load("res://audio/sfx/%s%s" % [name, end])
	if not s:
		return
	var p := _shots[_next_shot]
	_next_shot = (_next_shot + 1) % _shots.size()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## Decibels to take off for something at p, heard from the player.
func _near(p: Vector3, reach: float) -> float:
	return -26.0 * clampf(p.distance_to(hero.global_position) / reach, 0.0, 2.4)


func _step(surface: String, strength: float) -> void:
	play("step_%s_%d" % [surface, randi_range(1, 8)], tuning.footsteps + linear_to_db(strength) + randf_range(-2, 2), randf_range(0.94, 1.06))


func _chime(at: Vector3, to_hero: bool) -> void:
	var note := randi_range(4, 10) if to_hero else randi_range(1, 8)
	play("chime_%02d" % note, tuning.chimes + (3.0 if to_hero else _near(at, 30.0)))


func _process(dt: float) -> void:
	if not _score:
		return
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), tuning.music)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), tuning.world_sounds)
	var p := Vector2(hero.global_position.x, hero.global_position.z)
	var below := hero.under
	# how much each place counts here
	var share := {}
	var total := 0.0
	for id: String in world.places:
		var pl: Place = world.places[id]
		var w := 0.0 if below else 1.0 - smoothstep(-6.0, 30.0, p.distance_to(pl.center) - pl.radius)
		share[id] = w
		total += w
	var rate := 1.0 - exp(-dt * 3.0 / tuning.blend_seconds)
	for k in _layers.size():
		var name := _layers[k]
		var amount := 0.0
		for id: String in share:
			var mix: Dictionary = manifest.places_db.get(id, {})
			if share[id] > 0.0 and mix.has(name):
				amount += db_to_linear(float(mix[name])) * share[id]
		amount /= maxf(total, 1.0)
		if below:
			amount = db_to_linear(float({"air": -2, "tree_strings": 0, "moon_drone": -3, "pond_glass": -4, "tree_piano": -9}.get(name, SILENT)))
		elif total < 1.0 and manifest.places_db.path.has(name):  # out between places
			amount += db_to_linear(float(manifest.places_db.path[name])) * (1.0 - total)
		if name in ["air", "low"]:
			amount = maxf(amount, 0.35)
		if name == "shaker_walk":
			amount *= 1.5 if hero.speed > 3.5 else 1.0 if hero.speed > 0.4 else 0.4
		var now := lerpf(db_to_linear(_level[k]), amount, rate)
		_level[k] = linear_to_db(maxf(now, 0.001))
		_sync.set_sync_stream_volume(k, _level[k])
	# the beat drives the lights that are set to follow it
	var t := _score.get_playback_position() + AudioServer.get_time_since_last_mix()
	var b := int(t * 84.0 / 60.0)
	if b != _last_beat:
		_last_beat = b
		beat.emit(b % 4 == 0)
		world.look.hit(1.0 if b % 2 == 0 else 0.55)
	_ambience(dt, p, share)


func _loop(name: String, db: float, dt: float) -> void:
	if _loops.has(name):
		var a: AudioStreamPlayer = _loops[name]
		a.volume_db = linear_to_db(maxf(lerpf(db_to_linear(a.volume_db), db_to_linear(db), 1.0 - exp(-dt * 1.4)), 0.001))


func _far(from: Vector2, to: Vector2, reach: float) -> float:
	var k := clampf(1.0 - from.distance_to(to) / reach, 0.0, 1.0)
	return linear_to_db(maxf(k * k, 0.001))


func _ambience(dt: float, p: Vector2, share: Dictionary) -> void:
	var many := clampf(world.crowd.near_count(p, 16.0) / 45.0, 0.0, 1.0)
	var calm: float = maxf(maxf(share.hub, share.crossing), maxf(maxf(share.lotus, share.blossom), share.bloom))
	_loop("wind_pines", SILENT if hero.under else -4.0, dt)
	_loop("snow_ticks", -4.0, dt)
	_loop("crowd_calm", linear_to_db(maxf(calm * lerpf(0.25, 0.7, many) + 0.12 * many, 0.001)), dt)
	_loop("crowd_market", -4.0 + linear_to_db(maxf(share.market, 0.001)), dt)
	_loop("crowd_hush", linear_to_db(maxf(maxf(share.tree, share.moon), 0.001)), dt)
	_loop("crowd_hum", -11.0 + linear_to_db(maxf(maxf(share.tree * 0.7, share.lotus), 0.001)), dt)
	var well: Vector2 = world.places.tree.center + Vector2(17, 13)
	_loop("water", -4.0 + maxf(_far(p, world.places.pond.center, 34.0), _far(p, world.places.tree.center, 26.0) - 4.0), dt)
	_loop("underwater", -2.0 if hero.under else -8.0 + _far(p, well, 16.0), dt)
	_loop("fire", -5.0 + _far(p, world.places.hub.center, 22.0), dt)
	_loop("light_threads", -6.0 + linear_to_db(maxf(maxf(share.ball, share.blossom * 0.6), 0.001)), dt)
	_loop("machine_hum", -7.0 + _far(p, world.places.market.center + Vector2(-4, -5), 24.0), dt)
	_owl -= dt
	if _owl < 0.0:
		_owl = randf_range(60.0, 120.0)
		play("owl_far_%d" % randi_range(1, 2), -10.0)
	if world.here and world.here.id != _place:
		if _place != "":
			play("place_swell_%d" % randi_range(1, 3), -9.0)
		_place = world.here.id
	_applause -= dt
	if _applause < 0.0:
		_applause = randf_range(30.0, 55.0)
		if share.lotus > 0.5:
			play("crowd_applause_soft", -12.0)
