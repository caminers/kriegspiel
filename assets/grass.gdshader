shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
// Grass and standing corn round the point looked at. A fixed square of tufts is wrapped round
// the camera's aim here, so moving the view costs nothing: a tuft that leaves one side of the
// square comes in at the other, and every tuft keeps its place on the ground in between.
// Each takes its height from the ground's height picture and its colour and kind (meadow or
// corn, nothing in a wood) from the ground's colour picture.

uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D ground_tex : source_color, filter_linear, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float cell = 0.25;
uniform float base_m = 200.0;
uniform float k = 0.05;
uniform float tall = 1.0;
uniform float size = 2.5;            // times life size, as the figures are larger than life
uniform vec2 centre = vec2(0.0);     // the point looked at
uniform float extent = 6.0;          // side of the square of tufts, world units
uniform float wind = 1.0;
uniform float wet = 0.0;
uniform bool corn_only = false;      // the coarse layer: standing corn alone, out over whole fields

float sample_m(ivec2 t) {
	ivec2 top = textureSize(height_tex, 0) - ivec2(1);
	return texelFetch(height_tex, clamp(t, ivec2(0), top), 0).r;
}

float ground_m(vec2 xz) {
	vec2 g = clamp(xz, vec2(0.0), map_size) / cell;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - vec2(i);
	return mix(mix(sample_m(i), sample_m(i + ivec2(1, 0)), f.x),
		mix(sample_m(i + ivec2(0, 1)), sample_m(i + ivec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec2 slot = MODEL_MATRIX[3].xz * extent;                 // the tuft's place in the square
	vec2 at = centre + mod(slot - centre, extent) - extent * 0.5;
	vec3 land = textureLod(ground_tex, at / map_size, 0.0).rgb;
	float tilled = smoothstep(0.02, 0.12, land.r - land.b * 1.05) * smoothstep(0.30, 0.42, land.r);
	float lum = dot(land, vec3(0.3, 0.6, 0.1));
	float open = smoothstep(0.20, 0.30, lum);                // nothing on the dark floor of a wood
	float inside = step(0.0, at.x) * step(at.x, map_size.x) * step(0.0, at.y) * step(at.y, map_size.y);
	float edge = 1.0 - smoothstep(0.22, 0.5, length(at - centre) / extent);   // thin out toward the rim
	float grow = mix(0.55, 1.45, tilled) * open * inside * edge;
	if (corn_only) {
		grow = 0.62 * smoothstep(0.45, 0.8, tilled) * open * inside * edge;   // broad and low: read as a layer, not as blades
	}
	vec3 ax = normalize(MODEL_MATRIX[0].xyz);
	vec3 az = normalize(MODEL_MATRIX[2].xyz);
	vec3 local = VERTEX * size * vec3(1.0, tall * grow, 1.0) * step(0.01, grow);
	float up = COLOR.a;                                      // 0 at the root, 1 at the tip
	float sway = sin(TIME * 1.7 + at.x * 3.1 + at.y * 2.3) * 0.0016 * wind * up * size;
	vec3 world = vec3(at.x, 0.0, at.y) + ax * local.x + az * local.z + vec3(sway, 0.0, sway * 0.4);
	world.y = (ground_m(at) - base_m) * k + local.y;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	vec3 tip = mix(land * vec3(0.98, 1.06, 0.86), land * vec3(1.04, 1.04, 0.86), tilled);
	vec3 col = mix(land, tip, up) * (0.9 + 0.2 * COLOR.r);
	COLOR.rgb = col * mix(1.0, 0.90, wet);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);      // lit as the ground is, both faces
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
