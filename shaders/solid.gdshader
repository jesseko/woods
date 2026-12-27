shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
// Built things: colour in COLOR, UV2.x = how much it glows by itself.
#include "world.gdshaderinc"
uniform float grain = 0.35;
uniform bool melt_near = false;     // trunks and crowns open up in front of the player
uniform float reach = 5.0;          // how high ground light climbs
varying vec3 w;
varying vec3 n;
varying float v_glow;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_glow = UV2.x;
}
void fragment() {
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	if (melt_near) {
		vec3 to = hero.xyz + vec3(0.0, 1.0, 0.0) - eye;
		float t = clamp(dot(w - eye, to) / dot(to, to), 0.0, 1.0);
		float open = smoothstep(1.3, 1.7, distance(w, eye + to * t) / mix(0.35, 1.0, t)) ;
		open = max(open, smoothstep(0.90, 0.98, t));
		open *= smoothstep(open_view.z, open_view.w, distance(w, eye));
		if (hash2(FRAGCOORD.xy) > mix(0.0, 1.0, open)) { discard; }
	}
	vec3 nn = normalize(n);
	if (dot(nn, eye - w) < 0.0) { nn = -nn; }
	float h = max(w.y - floor_at(w.xz), 0.0);
	vec3 lit = light_at(w.xz + nn.xz * 0.7) * exp(-h / reach) + glow_at(w.xz + nn.xz * 1.5) * 0.35;
	vec2 dir = light_dir(w.xz, 1.6);
	float wrap = clamp(dot(nn, normalize(vec3(dir.x, 0.25, dir.y))) * 0.6 + 0.4, 0.0, 1.0);
	float rough = texture(noise_map, vec2(w.x + w.z, w.y * 0.6) * 0.23).r;
	vec3 c = COLOR.rgb * mix(1.0, 0.45 + 1.1 * rough, grain);
	vec3 col = c * (ambient_light * (0.45 + 0.75 * clamp(nn.y, 0.0, 1.0)) + lit * wrap * wrap);
	col += COLOR.rgb * v_glow;
	ALBEDO = col;
}
