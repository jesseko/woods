shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_always;
// Still dark water. It mirrors what is on the screen by walking the reflected ray through the picture.
#include "world.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.02, 0.05, 0.08);
uniform float mirror = 0.85;
uniform float lit_water = 0.22;
uniform vec3 hole = vec3(0.0);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (distance(w.xz, hole.xy) < hole.z) { discard; }
	vec2 q = w.xz;
	float t = world_clock;
	vec2 slope = vec2(textureLod(noise_map, q * 0.06 + vec2(t * 0.010, 0.0), 0.0).r - textureLod(noise_map, q * 0.06 + vec2(0.012, t * 0.008), 0.0).r,
		textureLod(noise_map, q * 0.05 - vec2(0.0, t * 0.012), 0.0).r - textureLod(noise_map, q * 0.05 + vec2(t * 0.007, 0.013), 0.0).r);
	vec3 n = normalize(vec3(slope.x * 0.35, 1.0, slope.y * 0.35));
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 eye = normalize(VERTEX);
	vec3 r = reflect(eye, vn);
	float fres = mix(0.28, 1.0, pow(1.0 - clamp(dot(-eye, vn), 0.0, 1.0), 3.0));
	vec3 seen = vec3(0.0);
	float got = 0.0;
	float step_len = 0.35;
	vec3 p = VERTEX;
	float jitter = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	p += r * step_len * jitter;
	for (int i = 0; i < 26; i++) {
		p += r * step_len;
		step_len *= 1.13;
		vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
		vec2 uv = c.xy / c.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
		float d = textureLod(depth_texture, uv, 0.0).r;
		vec4 s = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(d, 1e-6), 1.0);
		float z = s.z / s.w;
		if (p.z < z && z - p.z < step_len * 1.6 + 0.6) {
			vec2 e = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(1.0), vec2(0.92), uv);
			seen = textureLod(screen, uv, 1.0).rgb;
			got = e.x * e.y;
			break;
		}
	}
	vec3 lit = light_at(q);
	vec3 sky = glow_at(q + (INV_VIEW_MATRIX * vec4(r, 0.0)).xz * 7.0) * 0.30 + ambient_light * 0.8;
	vec3 col = deep * (ambient_light * 8.0 + lit * 1.3) + lit * lit_water * 0.12;
	col += mix(sky, seen, got) * fres * mirror;
	// light caught on small waves
	float glint = textureLod(noise_map, q * vec2(0.9, 0.9) + slope * 2.0 + t * 0.02, 0.0).r;
	col += lit * smoothstep(0.66, 0.80, glint) * 0.45;
	ALBEDO = col;
}
