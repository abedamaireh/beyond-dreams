shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Sunflowers and grass (MultiMesh, colours in the vertices): wind sway that grows with height, drainable.
#include "res://shaders/drain.gdshaderinc"
#include "res://shaders/clouds.gdshaderinc"

uniform float sway = 0.05;

varying vec3 world;
varying float shade;  // each plant a little lighter or darker, and under the clouds

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	shade = (0.86 + 0.26 * cloud_hash(floor(root.xz * 7.0))) * cloud_shadow(root.xz, TIME);
	float bend = sway * VERTEX.y * VERTEX.y * 0.25;
	float t = TIME * 0.9 + root.x * 0.35 + root.z * 0.25;
	VERTEX.x += (sin(t) + sin(t * 2.3) * 0.35) * bend;
	VERTEX.z += cos(t * 0.8) * bend * 0.6;
}

void fragment() {
	ALBEDO = drain(COLOR.rgb * shade, world);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	EMISSION = ALBEDO * (0.06 + edge * 0.25);
}

void light() {  // thin petals let light through, so the back isn't black
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (max(n, 0.0) * 0.75 + max(-n, 0.0) * 0.35 + 0.1) * ATTENUATION * LIGHT_COLOR / PI;
}
