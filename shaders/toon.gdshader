shader_type spatial;
render_mode specular_disabled;
// Every hand-built character and prop (see vfx/mesh_kit.gd). Colour comes from the vertices (plain sRGB);
// vertex alpha < 1 marks a glowing part. Soft two-tone light plus a warm rim so characters pop off the fog.

uniform float rim = 0.35;
uniform vec3 rim_color : source_color = vec3(1.0, 0.86, 0.68);
uniform float glow = 1.0;             // strength of the glowing parts (0 = dull steel)
uniform vec3 glow_color : source_color = vec3(1.0);
uniform float glow_tint = 0.0;        // 1 = glowing parts take glow_color instead of their own
uniform float flash = 0.0;            // hit flash
uniform vec3 drain_tint = vec3(0.8, 0.95, 1.2);
uniform float grey_below = -100.0;    // everything below this world height has lost its colour (Pip)

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float drained = 1.0 - smoothstep(grey_below - 0.14, grey_below, height);
	float grey = dot(c, vec3(0.3, 0.59, 0.11)) * 0.55 + 0.03;
	c = mix(c, drain_tint * grey, drained);
	ROUGHNESS = 1.0;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lamp = (1.0 - COLOR.a) * glow;
	c *= 1.0 - min(lamp, 1.0) * glow_tint;  // a burning blade shows its fire, not its steel
	ALBEDO = mix(c, vec3(1.0), flash);
	EMISSION = rim_color * edge * rim * (1.0 - drained * 0.8) * (c + 0.12)
		+ mix(COLOR.rgb, glow_color, glow_tint) * lamp * mix(2.6, 1.25, glow_tint)
		+ vec3(flash * 0.8);
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.06, 0.1, n) * 0.6 + smoothstep(0.38, 0.62, n) * 0.4;
	vec3 lit = mix(vec3(0.05, 0.03, 0.13), vec3(1.0), band);  // the dark side leans violet instead of grey
	float shine = smoothstep(0.5, 0.75, pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 28.0)) * step(0.0, n);
	DIFFUSE_LIGHT += (lit * 0.88 + shine * 0.1) * ATTENUATION * LIGHT_COLOR / PI;
}
