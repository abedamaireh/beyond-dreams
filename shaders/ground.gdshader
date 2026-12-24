shader_type spatial;
render_mode specular_disabled;
// Ground and paths: soft patches of colour in world space (no texture files), drainable.
#include "res://shaders/drain.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.7);
uniform vec3 patch_color : source_color = vec3(0.6);
uniform float patch_scale = 0.22;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;  // a spec texture, tiled by world x/z
uniform bool use_picture = false;
uniform float picture_metres = 6.0;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = noise(world.xz * patch_scale) * 0.65 + noise(world.xz * patch_scale * 4.3) * 0.35;
	vec3 c = mix(albedo, patch_color, smoothstep(0.35, 0.7, n));
	if (use_picture) {
		c = texture(picture, world.xz / picture_metres).rgb;
	}
	ALBEDO = drain(c, world);
	ROUGHNESS = 1.0;
}
