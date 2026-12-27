shader_type canvas_item;
render_mode blend_add, unshaded;
// Draws one lamp into the light map. Colour and strength come in as INSTANCE_CUSTOM, a holds the kind and a seed.
global uniform float world_clock;  // not the shared file: it reads the pictures this one is drawing
global uniform float pulse;
varying flat vec4 lamp;
void vertex() {
	lamp = INSTANCE_CUSTOM;
	float kind = floor(lamp.a);
	float seed = fract(lamp.a) * 91.0;
	float k = 1.0;
	if (kind == 1.0) { k = 0.80 + 0.14 * sin(world_clock * 9.0 + seed) * sin(world_clock * 5.3 + seed * 3.0) + 0.10 * sin(world_clock * 17.0 + seed); }  // fire
	if (kind == 2.0) { k = 0.78 + 0.22 * sin(world_clock * 0.7 + seed); }     // breathes
	if (kind == 3.0) { k = 0.62 + 0.55 * pulse; }                            // on the beat
	lamp.rgb *= k;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float edge = clamp(1.0 - d * d, 0.0, 1.0);
	bool flat_pool = floor(lamp.a) == 4.0;   // an even pool, for a whole floor
	COLOR = vec4(lamp.rgb * edge * edge / (flat_pool ? 1.0 : 1.0 + 9.0 * d * d), 1.0);
}
