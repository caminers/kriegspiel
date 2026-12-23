shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
// Standing corn and grass, a tile of tufts at a time (scripts/grass.gd). Each tuft takes its
// height from the ground's height picture and its colour and kind (corn on tilled ground, short
// grass on meadow, nothing in a wood) from the ground's colour picture; the picture of bare
// ground keeps it off roads and houses.

uniform sampler2D height_tex : filter_nearest, repeat_disable;
uniform sampler2D ground_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D bare_tex : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float cell = 0.25;
uniform float base_m = 200.0;
uniform float k = 0.05;
uniform float tall = 1.0;
uniform vec2 centre = vec2(0.0);     // the point looked at
uniform float reach = 10.0;          // how far out it grows
uniform float stand = 1.0;           // 1 = full height, 0 = sunk into the ground
uniform float wind = 1.0;
uniform float wet = 0.0;

const float CORN = 0.0165;           // world units: larger than life, as the figures are
const float GRASS = 0.0060;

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
	vec2 at = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xz;      // the tuft's root
	vec3 land = textureLod(ground_tex, at / map_size, 0.0).rgb;
	float tilled = smoothstep(0.004, 0.030, land.r - land.g);      // yellower than green
	float lum = dot(land, vec3(0.3, 0.6, 0.1));
	float open = smoothstep(0.075, 0.115, lum);              // nothing on the dark floor of a wood
	land = mix(vec3(dot(land, vec3(0.3, 0.6, 0.1))), land, 0.80) * mix(vec3(1.12, 1.20, 1.14), vec3(1.05, 1.07, 1.12), tilled);   // the picture's colours are a little strong under this light
	float bare = 1.0 - smoothstep(0.25, 0.5, textureLod(bare_tex, at / map_size, 0.0).r);
	float edge = 1.0 - smoothstep(0.75, 1.0, length(at - centre) / reach);
	float corn = step(0.35 + 0.3 * UV2.x, tilled);
	float grow = open * bare * edge * stand;
	float up = COLOR.a;                                      // 0 at the root, 1 at the tip
	float high = mix(GRASS, CORN, corn) * tall * mix(0.8, 1.2, fract(UV2.x * 7.3));
	float across = mix(1.15, 1.0, corn);
	vec3 bend = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 0.0)).xyz * across;
	float gust = sin(TIME * 1.7 + at.x * 3.1 + at.y * 2.3) + 0.5 * sin(TIME * 3.1 + at.x * 9.0);
	bend.xz += vec2(1.0, 0.4) * gust * 0.0022 * wind * up * mix(0.4, 1.0, corn);
	vec3 world = vec3(at.x, (ground_m(at) - base_m) * k, at.y);
	if (grow > 0.04) {                                       // otherwise the tuft shrinks to a point and is not drawn
		world += bend + vec3(0.0, VERTEX.y * high * grow, 0.0);
	}
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	// dark between the stalks, light at the ears
	vec3 ear = land * mix(vec3(1.36, 1.36, 1.12), vec3(1.78, 1.74, 1.50), corn);
	vec3 foot = land * mix(vec3(0.62, 0.70, 0.58), vec3(0.42, 0.37, 0.31), corn);
	float patch_ = 0.5 + 0.5 * sin(at.x * 5.3 + 2.0 * sin(at.y * 3.7)) * sin(at.y * 6.1 + 2.0 * sin(at.x * 2.9));
	vec3 col = mix(foot, ear, up) * (0.70 + 0.44 * COLOR.r) * mix(0.90, 1.18, fract(UV2.x * 13.7)) * mix(0.92, 1.10, patch_);
	col = mix(land, col, smoothstep(0.0, 0.5, grow));        // into the ground's own colour at the rim
	COLOR.rgb = col * mix(1.0, 0.90, wet);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);      // lit as the ground is, both faces
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
