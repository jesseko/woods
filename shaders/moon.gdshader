shader_type spatial;
render_mode unshaded, fog_disabled;
// Great pale spheres, lit from below by the people's floor, with fine plate lines like a drawing.
#include "world.gdshaderinc"
uniform float seed = 0.0;
uniform vec3 tint = vec3(0.80, 0.84, 0.88);
varying vec3 w;
varying vec3 n;
varying vec3 o;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); o = normalize(VERTEX); }
void fragment() {
	float lat = asin(clamp(o.y, -1.0, 1.0)) * 9.0;
	float lon = atan(o.z, o.x) * 7.0;
	vec2 g = vec2(lon + hash1(floor(lat)) * 5.0, lat);
	vec2 px = clamp(fwidth(g), vec2(0.0), vec2(0.5));
	vec2 e = min(fract(g), 1.0 - fract(g));
	float line = min(smoothstep(0.0, 0.02 + px.x, e.x), smoothstep(0.0, 0.02 + px.y, e.y));
	float id = hash2(floor(g) + seed);
	float mark = step(0.93, id) * step(0.5, fract(lon * 9.0)) * step(0.35, fract(lat * 5.0)) * 0.5;
	float smudge = texture(noise_map, o.xy * 0.7 + o.z * 0.4 + seed).r;
	vec3 c = tint * mix(0.74, 1.0, line) * (0.92 + 0.10 * id) * (0.75 + 0.45 * smudge) * (1.0 - mark);
	vec3 nn = normalize(n);
	vec2 dir = light_dir(w.xz, 4.0);
	float wrap = clamp(dot(nn, normalize(vec3(dir.x, -0.35, dir.y))) * 0.6 + 0.45, 0.0, 1.0);
	vec3 lit = (light_at(w.xz + dir * 3.0) * 0.45 + glow_at(w.xz) * 0.9) * wrap;
	ALBEDO = c * (ambient_light * (1.4 + 1.2 * nn.y) + lit);
}
