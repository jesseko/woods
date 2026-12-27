shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
// The bright ball and soft glow of a bulb, a candle, a lantern. COLOR = colour. INSTANCE_CUSTOM = size, kind, seed, core.
#include "world.gdshaderinc"
varying flat vec3 tint;
varying flat float core;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz;
	float f = 1.0;
	if (k.y > 0.5 && k.y < 1.5) { f = 0.85 + 0.15 * sin(world_clock * 11.0 + k.z * 90.0) * sin(world_clock * 6.1 + k.z * 40.0); }
	if (k.y > 1.5 && k.y < 2.5) { f = 0.75 + 0.25 * sin(world_clock * 0.8 + k.z * 40.0); }
	if (k.y > 2.5) { f = 0.6 + 0.6 * pulse; }
	vec3 view = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	float px = -view.z / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5);
	float real = max(k.x, px * 1.5);
	view.xy += (UV * 2.0 - 1.0) * real;
	view.z += 0.12;
	VERTEX = view;
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
	tint = COLOR.rgb * f * through_mist(view) * smoothstep(0.5, 2.0, -view.z);
	core = k.w;
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float glow = pow(max(1.0 - d, 0.0), 3.0) * 0.55;
	float ball = core > 0.001 ? smoothstep(core, core * 0.6, d) * 3.0 : 0.0;
	ALBEDO = tint * (glow + ball);
}
