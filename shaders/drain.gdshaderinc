// Colour the Greywether has taken. drain_map: 1 texel = 1 m, painted where he walks (greywether_sequence.gd).
uniform sampler2D drain_map : hint_default_black, filter_linear, repeat_disable;
uniform vec2 map_origin = vec2(0.0);  // world x/z of the map's corner
uniform float map_size = 64.0;
uniform float drain_amount = 1.0;  // tweened to 0 when a field gets its colour back
uniform vec3 drain_tint = vec3(0.75, 0.95, 1.25);
uniform float blight_z = -100000.0;  // north of this the land is already drained, fading in over 18 m

vec3 drain(vec3 c, vec3 world) {
	vec2 uv = (world.xz - map_origin) / map_size;
	vec2 edge = smoothstep(vec2(0.0), vec2(0.05), uv) * smoothstep(vec2(0.0), vec2(0.05), 1.0 - uv);  // nothing past the map
	float drained = texture(drain_map, uv).r * drain_amount * edge.x * edge.y;
	drained = max(drained, clamp((blight_z - world.z) / 18.0, 0.0, 0.92));
	float grey = dot(c, vec3(0.3, 0.59, 0.11)) * 0.6;
	// Cool tint: the meadow's light is peach, a neutral grey would look pink in it.
	return mix(c, drain_tint * grey, drained);
}
