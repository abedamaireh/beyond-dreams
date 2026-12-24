shader_type canvas_item;
// Drawn over the console screen: scanlines, a vignette, and a short tear when `glitch` > 0.
uniform float glitch = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	float line = 0.5 + 0.5 * sin(FRAGCOORD.y * 2.1);
	vec2 d = UV - 0.5;
	float dark = smoothstep(0.28, 0.75, length(d)) * 0.55 + line * 0.07;
	COLOR = vec4(0.0, 0.0, 0.02, dark);
	if (glitch > 0.0) {
		float band = floor(UV.y * 28.0) + floor(TIME * 30.0) * 17.0;
		if (hash(band) > 0.62) {
			vec3 tint = hash(band + 3.0) > 0.5 ? vec3(0.4, 0.9, 1.0) : vec3(1.0, 0.45, 0.6);
			COLOR = vec4(tint, 0.55 * glitch * step(hash(band + 7.0), UV.x + 0.35));
		}
	}
}
