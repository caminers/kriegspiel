shader_type spatial;
// The ground. A flat grid is lifted to the surveyed heights here, so changing the relief
// exaggeration costs nothing, and the colour is either the landscape or the topographic map.

uniform sampler2D height_tex : filter_nearest, repeat_disable;   // metres above sea level, one texel a sample
uniform sampler2D ground_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D topo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);   // world units
uniform float cell = 0.25;                    // world units between height samples
uniform float base_m = 200.0;
uniform float k = 0.05;                       // world units of height per metre (the exaggeration)
uniform float map_mix = 0.0;                  // 0 = landscape, 1 = topographic map
uniform float contours = 0.0;                 // 1 = contour lines over the landscape

varying vec2 world_xz;
varying float metres;

float sample_m(ivec2 t) {
	ivec2 top = textureSize(height_tex, 0) - ivec2(1);
	return texelFetch(height_tex, clamp(t, ivec2(0), top), 0).r;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec2 p = clamp((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz, vec2(0.0), map_size);
	ivec2 t = ivec2(round(p / cell));
	float h = sample_m(t);
	VERTEX.xz = p - MODEL_MATRIX[3].xz;
	VERTEX.y = (h - base_m) * k;
	float hl = sample_m(t - ivec2(1, 0));
	float hr = sample_m(t + ivec2(1, 0));
	float hu = sample_m(t - ivec2(0, 1));
	float hd = sample_m(t + ivec2(0, 1));
	NORMAL = normalize(vec3((hl - hr) * k, 2.0 * cell, (hu - hd) * k));
	world_xz = p;
	metres = h;
}

// Strength of a contour line every `step` metres, about `px` pixels wide.
float contour(float step_m, float px) {
	float f = metres / step_m;
	float w = fwidth(f);
	float line = 1.0 - smoothstep(px * 0.5 * w, (px * 0.5 + 1.0) * w, abs(fract(f - 0.5) - 0.5));
	return line * clamp(1.5 - w * 6.0, 0.0, 1.0);          // fade out where the lines would run together
}

void fragment() {
	vec2 uv = world_xz / map_size;
	vec3 land = texture(ground_tex, uv).rgb;
	// grain too fine for the picture: tufts and furrows a few metres across, seen only close to
	float near = clamp(1.0 - fwidth(world_xz.x) * 14.0, 0.0, 1.0);
	float grain = noise(world_xz * 34.0) * 0.6 + noise(world_xz * 110.0) * 0.4;
	land *= 1.0 + (grain - 0.5) * 0.22 * near;
	float lines = max(contour(10.0, 1.0) * 0.45, contour(50.0, 1.8) * 0.75) * contours;
	land = mix(land, vec3(0.30, 0.19, 0.10), lines);
	// the map has its own hill shading drawn in, so it is shown as printed, not lit again
	ALBEDO = land * (1.0 - map_mix);
	EMISSION = texture(topo_tex, uv).rgb * map_mix;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
