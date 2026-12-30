shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Inverted hull: the back faces, pushed out along their normals, show as an ink outline.

uniform vec4 ink : source_color = vec4(0.09, 0.07, 0.1, 1.0);
uniform float width = 0.009;

void vertex() {
	// Eyes are marked with an alpha a hair under 1: a line round them shows as scratches.
	VERTEX = COLOR.a > 0.985 && COLOR.a < 0.999 ? vec3(0.0) : VERTEX + NORMAL * width;
}

void fragment() {
	ALBEDO = ink.rgb;
}
