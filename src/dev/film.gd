class_name Film
extends Node
## Plays the demo by itself from a list of scenes, for filming with --write-movie, and for testing with nobody there.
##   godot --path . --write-movie out.avi --fixed-fps 30 -- --film=hub,market
##   ... -- --film=hub --grab=/tmp/hub.png,2.5      saves a picture that many seconds into the first scene, then stops

## place, seconds, camera, start (from the place's middle), points to walk to, run, hold the light up from-to,
## first zoom, last zoom, and a tilt if the scene wants its own
const SCENES := {
	"crossing": ["crossing", 9.0, 0, Vector2(15, 13), [Vector2(8, 9), Vector2(2, 5), Vector2(-7, 1)], false, Vector2(3.5, 7.5), 1.2, 0.95],
	"hub": ["hub", 9.0, 0, Vector2(21, 9), [Vector2(13, 9), Vector2(7, 13), Vector2(-2, 15)], false, Vector2.ZERO, 1.55, 1.05],
	"hub_low": ["hub", 7.0, 2, Vector2(21, 14), [Vector2(12, 9), Vector2(10.5, 3)], false, Vector2.ZERO, 1.0, 1.0],
	"market": ["market", 9.0, 0, Vector2(9, 12), [Vector2(7, 5), Vector2(0, 3.5), Vector2(-9, 3)], false, Vector2.ZERO, 0.95, 0.75],
	"market_low": ["market", 8.0, 2, Vector2(8, 21), [Vector2(8, 11), Vector2(3.5, 5)], false, Vector2.ZERO, 1.0, 1.0],
	"lotus": ["lotus", 9.0, 0, Vector2(6, 13), [Vector2(3, 7), Vector2(0.5, 1), Vector2(-2, -6)], false, Vector2.ZERO, 1.35, 1.12, 22.0],
	"lotus_low": ["lotus", 7.0, 2, Vector2(5, 19), [Vector2(1, 8), Vector2(0, 2)], false, Vector2(4.0, 7.0), 1.1, 1.0],
	"blossom": ["blossom", 9.0, 0, Vector2(-16, 11), [Vector2(-4, 1), Vector2(-3, -6)], false, Vector2.ZERO, 1.25, 1.0],
	"blossom_low": ["blossom", 8.0, 2, Vector2(-28, 20), [Vector2(-10, 7), Vector2(3, -2)], true, Vector2.ZERO, 1.2, 1.0],
	"bloom": ["bloom", 9.0, 0, Vector2(9, 4), [Vector2(4, 9), Vector2(0, 16), Vector2(-4, 20)], false, Vector2.ZERO, 1.3, 1.0],
	"pond": ["pond", 9.0, 0, Vector2(23, 13), [Vector2(18, 13), Vector2(14, 18), Vector2(6, 22)], false, Vector2.ZERO, 1.2, 0.95],
	"pond_low": ["pond", 7.0, 2, Vector2(29, 12), [Vector2(21, 9)], false, Vector2.ZERO, 1.2, 1.0],
	"tree": ["tree", 9.0, 0, Vector2(6, 25), [Vector2(5, 17), Vector2(3, 10), Vector2(-3, 9.5)], false, Vector2(5.5, 8.6), 1.35, 1.05],
	"tree_low": ["tree", 8.0, 2, Vector2(2, 27), [Vector2(1, 14), Vector2(1, 9)], false, Vector2(5.0, 8.0), 1.7, 1.4],
	"well": ["tree", 7.0, 0, Vector2(26, 24), [Vector2(23, 20), Vector2(22, 19.5)], false, Vector2.ZERO, 0.75, 0.55],
	"moon": ["moon", 9.0, 0, Vector2(16, 6), [Vector2(9, 5), Vector2(3, 6), Vector2(-4, 6)], false, Vector2.ZERO, 1.15, 0.9],
	"moon_low": ["moon", 7.0, 2, Vector2(22, -11), [Vector2(4, -1)], false, Vector2.ZERO, 1.2, 1.0],
	"ball": ["ball", 9.0, 0, Vector2(10, 4), [Vector2(3, 4), Vector2(-3, 6), Vector2(-8, 8)], false, Vector2.ZERO, 1.05, 0.8],
	"ball_low": ["ball", 8.0, 2, Vector2(12, -14), [Vector2(9, -5), Vector2(1, 3)], false, Vector2.ZERO, 1.0, 1.0],
}
const DIVE := "under"
const ORDER := "crossing,hub,market,market_low,lotus,blossom_low,bloom,moon,ball_low,ball,pond,tree_low,well,under"

var main: Node


static func wanted() -> bool:
	return option("film") != ""


static func option(name: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.get_slice("=", 1)
	return ""


func run(m: Node) -> void:
	main = m
	main.hud.visible = option("words") != ""
	main.hud._help_show = 0.0
	var list := option("film")
	if list == "all":
		list = ORDER
	var grab := option("grab").split(",")
	var hero: Hero = main.hero
	var rig: CameraRig = main.rig
	hero.auto = true
	for name in list.split(","):
		if name == DIVE:
			main.dive()
			await get_tree().create_timer(0.6).timeout
			var u := 0.0
			var stop: float = float(option("seconds")) if option("seconds") != "" else 10.0
			while u < stop:
				u += get_process_delta_time()
				hero.steer = Vector2(main.world.under.RIVER).rotated(0.25 * sin(u * 0.5)) * 0.8
				main.world.look.lens.set_shader_parameter("fade", 0.0 if grab.size() == 2 else 1.0 - smoothstep(0.0, 0.7, u) * smoothstep(stop, stop - 0.6, u))
				await get_tree().process_frame
				if grab.size() == 2 and u >= float(grab[1]):
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(grab[0].replace("%", name))
					break
			hero.under = false
			main.world.show_land(true)
			continue
		var s: Array = SCENES[name]
		var place: Place = main.world.places[s[0]]
		var points: Array = s[4]
		hero.place_at(place.center + s[3])
		hero.yaw = Place.facing(s[3], points[0])
		rig.set_mode(s[2])
		rig._mix = 1.0 if s[2] < 2 else 0.0
		rig.zoom = s[7]
		rig.snap()
		if s[2] == 0:
			rig.turn = deg_to_rad(rig.tuning.above_turn)
		var high: bool = s[2] < 2
		rig.distance = (rig.tuning.above_distance if high else rig.tuning.behind_distance) * s[7]
		rig.tuning.above_tilt = s[9] if s.size() > 9 else 31.0
		rig.tilt = deg_to_rad(rig.tuning.above_tilt) if high else 0.22
		rig.lens = rig.tuning.above_lens if high else rig.tuning.behind_lens
		main.world.settle(place.center + s[3], 1.0)
		if grab.size() == 2:
			main.world.look.clock += 3.0
		var t := 0.0
		var at := 0
		var long: float = float(option("seconds")) if option("seconds") != "" else s[1]
		while t < long:
			var dt := get_process_delta_time()
			t += dt
			rig.zoom = lerpf(s[7], s[8], smoothstep(0.0, long, t))
			var p := Vector2(hero.global_position.x, hero.global_position.z)
			var go: Vector2 = place.center + points[mini(at, points.size() - 1)] - p
			if go.length() < 0.8 and at < points.size():
				at += 1
			hero.steer = go.normalized() if at < points.size() else Vector2.ZERO
			hero.wants_run = s[5]
			hero.auto_light = s[6].y > 0.0 and t > s[6].x and t < s[6].y
			var edge := smoothstep(0.0, 0.7, t) * smoothstep(long, long - 0.6, t)
			main.world.look.lens.set_shader_parameter("fade", 0.0 if grab.size() == 2 else 1.0 - edge)
			await get_tree().process_frame
			if grab.size() == 2 and t >= float(grab[1]):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(grab[0].replace("%", name))
				break
	if option("report") != "":
		print("frames a second here: ", Engine.get_frames_per_second())
	get_tree().quit()
