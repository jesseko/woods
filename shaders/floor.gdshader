shader_type spatial;
render_mode unshaded, fog_disabled;
// Made floors: boards, flagstones, big pale tiles, carved rings.
#include "world.gdshaderinc"
uniform int pattern = 0;            // 0 boards, 1 flagstones, 2 large tiles, 3 rings round the middle
uniform vec3 tint : source_color = vec3(0.6, 0.6, 0.6);
uniform float turn = 0.0;
uniform float cell = 0.32;
uniform float gloss = 0.25;
uniform float seam = 0.30;            // how dark the gaps are: 1 is no gap at all
varying vec3 w;
varying vec3 o;
varying vec3 n;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; o = VERTEX; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float ct = cos(turn), st = sin(turn);
	vec2 p = vec2(ct * w.x + st * w.z, -st * w.x + ct * w.z);
	float line = 1.0;
	float id = 0.0;
	float px = min(fwidth(p.x) + fwidth(p.y), 1.0);
	if (pattern == 0) {
		float row = floor(p.y / cell);
		float len = 3.4;
		float along = p.x / len + hash1(row) * 7.0;
		id = hash2(vec2(row, floor(along)));
		vec2 q = vec2(fract(along) * len, fract(p.y / cell) * cell);
		float gap = min(min(q.y, cell - q.y), min(q.x, len - q.x) * 1.0);
		line = smoothstep(0.004, 0.022 + px * 0.6, gap);
		float grain = texture(noise_map, vec2(p.x * 0.06, p.y * 1.7 + id * 5.0)).r;
		id = id * 0.55 + grain * 0.7;
	} else if (pattern == 1 || pattern == 2) {
		float s = pattern == 1 ? cell : cell * 1.0;
		float row = floor(p.y / s);
		float shift = pattern == 1 ? hash1(row) : 0.0;
		vec2 g = vec2(p.x / (s * (pattern == 1 ? 1.5 : 1.0)) + shift, p.y / s);
		id = hash2(floor(g));
		vec2 q = min(fract(g), 1.0 - fract(g)) * s;
		line = smoothstep(0.004, 0.03 + px * 0.6, min(q.x, q.y));
		id = id * 0.6 + texture(noise_map, p * 0.11).r * 0.7;
	} else {
		float r = length(o.xz);
		float a = atan(o.z, o.x);
		float ring = floor(r / cell);
		float parts = max(6.0, floor(ring * 6.283));
		id = hash2(vec2(ring, floor((a / 6.2832 + 0.5) * parts)));
		float qa = fract((a / 6.2832 + 0.5) * parts);
		float d = min(fract(r / cell), 1.0 - fract(r / cell)) * cell;
		d = min(d, min(qa, 1.0 - qa) * r * 6.2832 / parts);
		line = smoothstep(0.004, 0.03 + px * 0.6, d);
		id = id * 0.6 + texture(noise_map, w.xz * 0.11).r * 0.7;
	}
	line = mix(line, 0.80, smoothstep(cell * 0.22, cell * 0.75, px));   // far off, seams melt into the tone
	vec3 c = tint * mix(0.74, 1.12, id) * mix(seam, 1.0, line);
	vec3 lit = light_at(w.xz);
	float up = smoothstep(0.2, 0.8, n.y);
	vec2 dir = light_dir(w.xz, 1.2);
	float side = clamp(dot(n.xz, dir), 0.0, 1.0);
	vec3 col = c * (ambient_light * mix(0.35, 1.0, up) + lit * mix(0.12 + side * 0.9, 1.0, up));
	// a wet sheen toward the light
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - w);
	float graze = pow(1.0 - clamp(eye.y, 0.0, 1.0), 3.0);
	float into = clamp(dot(-normalize(eye.xz + 1e-4), dir), 0.0, 1.0);
	col += light_at(w.xz + dir * 2.5) * graze * into * gloss * line * up * (0.6 + id);
	ALBEDO = col;
}
