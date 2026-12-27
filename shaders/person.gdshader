shader_type spatial;
render_mode unshaded, fog_disabled;
// One person, or a thousand. Poses live in a texture: 64 frames for each movement, 11 bones across.
#include "world.gdshaderinc"

uniform sampler2D poses : filter_nearest, repeat_disable;
uniform bool seated_crowd = false;   // people who stay put: the card moves them, the processor does nothing
uniform float clip_seconds[24];
uniform float shade : hint_range(0.0, 1.0) = 0.55;   // how dark people stay against the light
uniform float rim : hint_range(0.0, 4.0) = 1.5;
uniform float body_light = 0.0;      // the hero carries a little of their own
uniform vec4 solo_custom = vec4(-1.0); // used when there is no MultiMesh (the hero)
uniform vec4 solo_color = vec4(0.0);

varying flat vec3 v_light;
varying flat vec2 v_dir;
varying flat vec4 v_data;
varying float v_part;
varying float v_high;
varying vec3 v_world;
varying float v_fade;

// skin, top, bottom, hair and shoes, extra (cap, hat, trim)
const vec3 CLOTH[60] = {
	// 0 night: almost black
	vec3(.10,.075,.065), vec3(.035,.038,.045), vec3(.028,.030,.036), vec3(.012,.012,.014), vec3(.05,.05,.055),
	// 1 white robes
	vec3(.16,.12,.10), vec3(.80,.82,.86), vec3(.72,.74,.78), vec3(.03,.03,.035), vec3(.86,.86,.88),
	// 2 silver ball gown
	vec3(.22,.17,.15), vec3(.22,.32,.38), vec3(.30,.42,.50), vec3(.02,.02,.025), vec3(.5,.6,.65),
	// 3 market: rust and denim
	vec3(.22,.14,.10), vec3(.26,.11,.055), vec3(.05,.075,.105), vec3(.02,.016,.014), vec3(.13,.10,.075),
	// 4 market: teal wool
	vec3(.17,.11,.08), vec3(.055,.105,.12), vec3(.045,.045,.05), vec3(.035,.022,.014), vec3(.06,.05,.045),
	// 5 rose
	vec3(.24,.16,.13), vec3(.32,.09,.15), vec3(.16,.05,.085), vec3(.022,.014,.016), vec3(.5,.22,.28),
	// 6 wine red
	vec3(.16,.11,.09), vec3(.18,.022,.026), vec3(.045,.02,.024), vec3(.012,.01,.01), vec3(.24,.03,.03),
	// 7 stone grey
	vec3(.20,.15,.13), vec3(.17,.175,.19), vec3(.09,.092,.10), vec3(.03,.026,.024), vec3(.14,.14,.15),
	// 8 indigo
	vec3(.15,.11,.10), vec3(.075,.07,.19), vec3(.05,.045,.11), vec3(.012,.012,.02), vec3(.2,.18,.4),
	// 9 sand
	vec3(.27,.19,.14), vec3(.38,.33,.26), vec3(.14,.12,.10), vec3(.05,.035,.022), vec3(.32,.26,.18),
	// 10 black gown, bare arms
	vec3(.20,.14,.12), vec3(.028,.026,.034), vec3(.022,.020,.028), vec3(.010,.010,.012), vec3(.08,.08,.1),
	// 11 the hero: pale coat, long red scarf
	vec3(.26,.18,.14), vec3(.105,.118,.130), vec3(.03,.035,.045), vec3(.02,.016,.018), vec3(.52,.05,.035)
};

mat4 bone(int row, int b) {
	vec4 x = texelFetch(poses, ivec2(b * 3, row), 0);
	vec4 y = texelFetch(poses, ivec2(b * 3 + 1, row), 0);
	vec4 z = texelFetch(poses, ivec2(b * 3 + 2, row), 0);
	return transpose(mat4(x, y, z, vec4(0.0, 0.0, 0.0, 1.0)));
}

mat4 posed(float clip, float phase, vec4 ids, vec4 w) {
	int row = int(clip + 0.5) * 64 + int(fract(phase) * 64.0) % 64;
	mat4 m = bone(row, int(ids.x + 0.5)) * w.x + bone(row, int(ids.y + 0.5)) * w.y;
	if (w.z > 0.004) { m += bone(row, int(ids.z + 0.5)) * w.z; }
	if (w.w > 0.004) { m += bone(row, int(ids.w + 0.5)) * w.w; }
	return m;
}

float phase_of(float clip, float walked, float seed) {
	if (clip > 0.5 && clip < 2.5) { return walked; }          // walking and running follow the feet
	return seed * 7.31 + world_clock / clip_seconds[int(clip + 0.5)];
}

void vertex() {
	vec4 act = solo_custom.x < 0.0 ? INSTANCE_CUSTOM : solo_custom;  // movement, steps taken, next movement, how far into it
	vec4 look = solo_custom.x < 0.0 ? COLOR : solo_color;             // clothes, light carried, head turn, seed
	vec3 origin = MODEL_MATRIX[3].xyz;
	float turn = look.b;
	float blend = act.w;
	float next = act.z;
	vec2 push = vec2(0.0);
	if (seated_crowd) {
		vec2 to_hero = hero.xz - origin.xz;
		float far = length(to_hero);
		// heads turn to someone passing, and those standing give way
		float notice = smoothstep(7.0, 2.5, far) * step(0.25, look.a);
		vec3 face = MODEL_MATRIX[2].xyz;
		float side = to_hero.x * face.z - to_hero.y * face.x;
		float ahead = to_hero.x * face.x + to_hero.y * face.z;
		turn += notice * clamp(atan(side, ahead), -1.25, 1.25);
		if (act.x < 7.5) { push = -to_hero / max(far, 0.01) * smoothstep(1.5, 0.2, far) * 0.9; }
		// a ripple of raised arms
		float d = distance(origin.xz, ripple.xy) - ripple.z;
		blend = ripple.w * exp(-d * d * 0.045) * step(fract(look.a * 13.7), 0.85);
		next = act.x < 7.5 ? 5.0 : 9.0;
	}
	vec4 ids = CUSTOM0;
	vec4 w = CUSTOM1;
	// turn the head before posing, about the neck
	float hw = 0.0;
	for (int i = 0; i < 4; i++) { if (int(ids[i] + 0.5) == 2) { hw = w[i]; } }
	float a = turn * hw;
	float ca = cos(a), sa = sin(a);
	vec3 v = vec3(ca * VERTEX.x + sa * VERTEX.z, VERTEX.y, -sa * VERTEX.x + ca * VERTEX.z);
	vec3 n = vec3(ca * NORMAL.x + sa * NORMAL.z, NORMAL.y, -sa * NORMAL.x + ca * NORMAL.z);
	mat4 m = posed(act.x, phase_of(act.x, act.y, look.a), ids, w);
	if (blend > 0.01) {
		float s = smoothstep(0.0, 1.0, blend);
		m = m * (1.0 - s) + posed(next, phase_of(next, act.y, look.a), ids, w) * s;
	}
	VERTEX = (m * vec4(v, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * n);
	v_part = UV2.x;
	v_high = UV2.y;
	v_data = look;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp.xz += push;
	v_world = wp;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_dir = light_dir(origin.xz, 1.1);
	v_light = light_at(origin.xz) * exp(-max(origin.y - floor_at(origin.xz) - 0.3, 0.0) / 3.5) + glow_at(origin.xz) * 0.12;
	v_light /= 1.0 + 0.45 * lum(v_light);   // in a very bright pool people stay readable
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	v_fade = -VERTEX.z;
}

void fragment() {
	// nobody blocks the lens: people right in front of the camera dissolve
	if (v_fade < 1.6 && hash2(FRAGCOORD.xy) > smoothstep(0.7, 1.6, v_fade)) { discard; }
	vec3 n = normalize(NORMAL);
	int suit = clamp(int(v_data.r * 255.0 + 0.5), 0, 11);
	int part = clamp(int(v_part + 0.5), 0, 4);
	vec3 c = CLOTH[suit * 5 + part];
	float vary = fract(v_data.a * 91.7);
	c *= mix(0.72, 1.3, vary);
	if (part == 0) { c = mix(c, c * vec3(0.42, 0.36, 0.33), step(0.45, fract(v_data.a * 57.3))); }

	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - v_world);
	vec3 l = normalize(vec3(v_dir.x, under_top < 0.0 ? 2.5 : 0.42, v_dir.y));
	float wrap = clamp(dot(n, l) * 0.62 + 0.38, 0.0, 1.0);
	wrap *= wrap;
	float edge = pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 2.5);
	float low = mix(1.0, 0.72, smoothstep(0.0, 1.7, v_high));      // light lies on the ground, so feet catch more
	vec3 lit = v_light * low * (under_top < 0.0 ? 0.16 : 1.0);
	vec3 col = c * (ambient_light * (0.55 + 0.45 * n.y) + lit * wrap * (1.0 - shade * (1.0 - 0.75 * smoothstep(0.1, 0.6, lum(c)))) * 2.0);
	col += c * lit * 0.40 * smoothstep(0.25, 0.7, lum(c));   // white robes glow in white light
	col += lit * edge * wrap * rim * (0.10 + 0.5 * c);
	// a candle or small light in the hands
	float hands = v_data.g * exp(-abs(v_high - 1.18) * 3.2) * (0.35 + 0.65 * clamp(dot(n, normalize(vec3(0.0, 0.2, 0.0) + to_eye * 0.2)) + 0.5, 0.0, 1.0));
	col += (c + 0.03) * vec3(1.0, 0.62, 0.30) * hands * 1.3;
	col += c * body_light;
	ALBEDO = col;
}
