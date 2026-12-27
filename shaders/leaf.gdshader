shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
// Leaves and blossom as separate dots. COLOR = tint, UV2 = size and how near the outside of the crown.
#include "world.gdshaderinc"
uniform vec3 colour = vec3(1.0);     // multiplies the dots: white for a dark pine, pink for blossom
uniform float plump = 1.0;           // size of the dots
uniform float glow = 0.0;            // blossom gives off a little of its own light
uniform bool melt_near = true;
uniform bool tall = true;            // pines also open up overhead; blossom only where it hides you
uniform float reach = 6.0;
varying vec3 col;
varying float keep;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 root = MODEL_MATRIX[3].xyz;
	o.xz += vec2(sin(world_clock * 0.7 + root.x + o.y * 0.4), cos(world_clock * 0.6 + root.z)) * 0.035 * clamp((o.y - root.y) * 0.25, 0.0, 1.5);
	vec3 view = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	float px = -view.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5);
	float real = clamp(UV2.x * plump * length(MODEL_MATRIX[0].xyz), px * 0.85 * plump, max(px * 7.0, 0.02));
	view.xy += UV * real;
	VERTEX = view;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	float h = max(o.y - floor_at(o.xz), 0.0);
	vec3 lit = light_at(o.xz) * exp(-h / reach) * 0.8 + glow_at(o.xz) * 0.45;
	float deep = UV2.y;
	vec3 c = COLOR.rgb * colour * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, step(0.001, INSTANCE_CUSTOM.a));
	col = c * (ambient_light * mix(0.35, 1.2, deep) + lit * mix(0.18, 1.15, deep * deep) + glow * deep * deep * (0.6 + 0.4 * sin(world_clock * 0.5 + root.x)));
	keep = 1.0;
	if (melt_near) {
		vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 to = hero.xyz + vec3(0.0, 1.0, 0.0) - eye;
		float t = clamp(dot(o - eye, to) / dot(to, to), 0.0, 1.0);
		keep = mix(0.05, 1.0, max(smoothstep(2.0, 7.0, distance(o, eye + to * t)), smoothstep(0.92, 1.0, t)));
		if (tall) { keep *= smoothstep(open_view.x, open_view.y, length(view)); }
		if (keep < 0.01 || hash1(float(VERTEX_ID / 4)) > keep) { POSITION = vec4(0.0, 0.0, -10.0, 1.0); }
	}
}
void fragment() {
	if (dot(UV, UV) > 1.0) { discard; }
	ALBEDO = col;
}
