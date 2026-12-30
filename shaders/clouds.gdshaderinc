// Slow cloud shadows drifting over the land: shared by ground and foliage so they line up.
float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cloud_hash(i), cloud_hash(i + vec2(1.0, 0.0)), f.x),
		mix(cloud_hash(i + vec2(0.0, 1.0)), cloud_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud_shadow(vec2 xz, float time) {
	float n = cloud_noise(xz * 0.035 + vec2(time * 0.028, time * 0.012));
	return 1.0 - 0.2 * smoothstep(0.48, 0.72, n);
}
