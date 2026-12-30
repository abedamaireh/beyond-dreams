shader_type spatial;
render_mode specular_disabled;
// Ground and paths, all in world space (no texture files), drainable: patches of colour, brush strokes and specks near
// the camera, drifting cloud shadows. A path is laid with rounded cobbles and frays at its edges.
#include "res://shaders/drain.gdshaderinc"
#include "res://shaders/clouds.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.7);
uniform vec3 patch_color : source_color = vec3(0.6);
uniform float patch_scale = 0.22;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;  // a spec texture, tiled by world x/z
uniform bool use_picture = false;
uniform float picture_metres = 6.0;
uniform float detail = 1.0;
uniform bool path = false;  // UV.x runs across it, UV.y along it (both 0..1)

varying vec3 world;

#define hash cloud_hash
#define noise cloud_noise

// Rounded stones: x = how deep inside one (0 = the gap), y = its own random number.
vec2 cobbles(vec2 p) {
	vec2 cell = floor(p);
	float near = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = distance(p, c + 0.5 + (vec2(hash(c), hash(c + 19.7)) - 0.5) * 0.7);
			if (d < near) {
				second = near;
				near = d;
				id = hash(c + 7.3);
			} else {
				second = min(second, d);
			}
		}
	}
	return vec2(smoothstep(0.04, 0.2, second - near), id);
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
	float close = detail * (1.0 - smoothstep(16.0, 46.0, length(VERTEX)));
	if (path) {
		float fray = min(min(UV.x, 1.0 - UV.x) * 5.0, min(UV.y, 1.0 - UV.y) * 24.0);
		if (fray < noise(world.xz * 2.1) * 0.75 + noise(world.xz * 7.0) * 0.25) {
			discard;
		}
		vec2 stone = cobbles(world.xz * 1.55);
		vec3 laid = mix(c * 0.72, c * (0.9 + stone.y * 0.28), stone.x);
		c = mix(c, laid, 0.35 + 0.65 * close);
	} else if (close > 0.01) {
		// Dabs of a soft brush: warped, so no direction shows.
		vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world.xz;
		q += vec2(noise(q * 0.7), noise(q * 0.7 + 31.0)) * 0.7;
		float dab = noise(q * 1.7) * 0.45 + noise(q * 4.6 + 9.0) * 0.35 + noise(q * 11.0) * 0.2;
		c *= 1.0 + (smoothstep(0.25, 0.75, dab) - 0.5) * 0.17 * close;
		vec2 cell = floor(world.xz * 2.6);
		vec2 off = fract(world.xz * 2.6) - 0.5 - (vec2(hash(cell + 3.1), hash(cell + 8.4)) - 0.5) * 0.6;
		float pick = hash(cell);
		if (pick > 0.86) {  // a fallen petal, a pebble
			float speck = 1.0 - smoothstep(0.07, 0.11, length(off * vec2(1.0, 1.0 + pick)));
			c = mix(c, pick > 0.95 ? c * 1.45 + 0.05 : c * 0.68, speck * close);
		}
	}
	ALBEDO = drain(c * cloud_shadow(world.xz, TIME), world);
	ROUGHNESS = 1.0;
}
