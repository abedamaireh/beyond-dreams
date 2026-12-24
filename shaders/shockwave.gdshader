shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// An expanding ring on the ground (Hearth Surge, Thunderclap, landings). progress runs 0 -> 1.

uniform vec4 color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float progress = 0.0;
uniform float streaks = 0.0;  // 1 = broken up like lightning

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float jag = streaks * 0.06 * sin(a * 23.0) * sin(a * 9.0 + 2.0);
	float d = r + jag - progress * 0.92;
	float ring = smoothstep(-0.28, 0.0, d) * (1.0 - smoothstep(0.0, 0.05, d));
	ALBEDO = color.rgb * (1.0 + 0.5 * smoothstep(-0.06, 0.0, d));  // hotter at the front
	ALPHA = ring * (1.0 - progress) * step(r, 1.0) * color.a;
}
