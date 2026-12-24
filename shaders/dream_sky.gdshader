shader_type sky;
// Painted dream sky: gradient + soft streaky clouds. No TIME on purpose: an animated sky re-renders every frame.

uniform vec3 horizon : source_color = vec3(0.96, 0.75, 0.6);
uniform vec3 top : source_color = vec3(0.85, 0.55, 0.55);
uniform vec3 cloud : source_color = vec3(1.0, 0.9, 0.78);
uniform float clouds = 0.6;
uniform sampler2D panorama : source_color, filter_linear;  // a spec sky: equirectangular
uniform bool use_panorama = false;
uniform vec3 sun_dir = vec3(-0.38, 0.23, -0.9);  // where the sleeping sun rests

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, smoothstep(0.02, 0.65, h));
	if (EYEDIR.y > 0.01) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.25) * vec2(1.6, 3.6);
		float n = noise(p) * 0.55 + noise(p * 2.3) * 0.3 + noise(p * 5.1) * 0.15;
		c = mix(c, cloud, smoothstep(0.5, 0.8, n) * clouds * smoothstep(0.02, 0.2, h));
	}
	float near_sun = max(dot(normalize(EYEDIR), normalize(sun_dir)), 0.0);
	c += vec3(0.16, 0.1, 0.04) * pow(near_sun, 24.0) + vec3(0.1, 0.05, 0.02) * pow(near_sun, 4.0);
	c = mix(c, horizon, (1.0 - smoothstep(0.0, 0.09, h)) * 0.5);  // haze along the horizon
	if (use_panorama) {
		c = texture(panorama, SKY_COORDS).rgb;
	}
	COLOR = c;
}
