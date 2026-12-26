shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// Darkens everything that stands on ground the picked unit cannot see: the mask is painted by
// sight_mask.gdshader, and the place each pixel shows is read back from the depth picture.

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(280.0, 240.0);
uniform float dark = 0.60;
uniform vec3 tone : source_color = vec3(0.05, 0.07, 0.14);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 world = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec2 uv = world.xz / map_size;
	bool off = any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)));
	ALBEDO = tone;
	ALPHA = off ? 0.0 : (1.0 - smoothstep(0.25, 0.75, texture(mask, uv).r)) * dark;
}
