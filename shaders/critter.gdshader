shader_type spatial;
render_mode unshaded, cull_disabled;
// Vista.critters(): each moth flaps and circles its own spot. Colours are in the vertices.

void vertex() {
	float p = float(INSTANCE_ID) * 1.7;
	VERTEX.y += abs(VERTEX.x) * sin(TIME * 11.0 + p) * 0.9;  // wing beat
	VERTEX += vec3(sin(TIME * 0.6 + p) * 1.3, sin(TIME * 1.3 + p * 2.0) * 0.4, cos(TIME * 0.47 + p) * 1.3);
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
