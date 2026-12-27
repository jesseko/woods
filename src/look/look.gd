class_name Look
extends Node3D
## Mist, bloom, colour and grain, and the link from the dials to the shaders.

var tuning := LookTuning.new()
var environment := Environment.new()
var mist := ShaderMaterial.new()
var lens := ShaderMaterial.new()
var people: Array[ShaderMaterial] = []
var shadows: Array[ShaderMaterial] = []
var dots: Array[ShaderMaterial] = []
var clock := 0.0
var beat := 0.0
## What the place you stand in asks for; the world glides these from place to place.
var air := Color(0.05, 0.08, 0.11)
var air_amount := 1.0
var ambient := Color(0.13, 0.155, 0.19)
var place_saturation := 1.0
var focus := 45.0
var from_above := 0.0  ## 1 with the camera high up, 0 behind the shoulder


func _ready() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color.BLACK
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = 0.9
	environment.glow_hdr_scale = 1.2
	environment.glow_bloom = 0.03
	for k in 7:
		environment.set("glow_levels/%d" % (k + 1), [0.0, 0.7, 1.0, 0.8, 0.6, 0.35, 0.0][k])
	environment.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)

	mist.shader = preload("res://shaders/mist.gdshader")
	mist.render_priority = -100
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.material_override = mist
	node.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(node)

	lens.shader = preload("res://shaders/lens.gdshader")
	var layer := CanvasLayer.new()
	layer.layer = 1
	var cover := ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.material = lens
	layer.add_child(cover)
	add_child(layer)

	var noise := NoiseTexture2D.new()
	noise.width = 512
	noise.height = 512
	noise.seamless = true
	noise.generate_mipmaps = true
	var f := FastNoiseLite.new()
	f.seed = 3
	f.frequency = 0.012
	f.fractal_octaves = 5
	noise.noise = f
	RenderingServer.global_shader_parameter_set("noise_map", noise)
	_noise = noise

var _noise: NoiseTexture2D


func hit(strength := 1.0) -> void:
	beat = maxf(beat, strength)


func _process(dt: float) -> void:
	clock += dt
	beat = maxf(beat - dt * 2.4, 0.0)
	var t := tuning
	RenderingServer.global_shader_parameter_set("world_clock", clock)
	RenderingServer.global_shader_parameter_set("pulse", beat)
	RenderingServer.global_shader_parameter_set("light_gain", t.lamp_strength)
	RenderingServer.global_shader_parameter_set("mist_thickness", 0.012 * t.mist * lerpf(1.0, t.mist_from_above, from_above))
	mist.set_shader_parameter("low_thick", lerpf(0.9, 2.6, from_above))
	var a := ambient.srgb_to_linear() * t.night_light
	RenderingServer.global_shader_parameter_set("ambient_light", Vector3(a.r, a.g, a.b))
	mist.set_shader_parameter("focus", focus * from_above)
	mist.set_shader_parameter("low_light", 0.5 * t.mist_near_ground)
	mist.set_shader_parameter("high_light", t.mist_high)
	mist.set_shader_parameter("wisps", t.mist_wisps)
	mist.set_shader_parameter("far_colour", air)
	mist.set_shader_parameter("far_mist", air_amount * t.mist_high * lerpf(2.0, 1.0, from_above))
	environment.glow_intensity = 0.85 * t.bloom
	environment.tonemap_exposure = t.exposure
	environment.adjustment_saturation = t.saturation * place_saturation
	environment.adjustment_contrast = t.contrast
	lens.set_shader_parameter("vignette", t.dark_border)
	lens.set_shader_parameter("grain", t.grain)
	lens.set_shader_parameter("stipple", t.stipple)
	for m in people:
		m.set_shader_parameter("shade", t.people_darkness)
		m.set_shader_parameter("rim", t.people_edge_light)
	for m in shadows:
		m.set_shader_parameter("strength", t.shadow_strength)
	for m in dots:
		m.set_shader_parameter("bright", t.sparks)
