shader_type canvas_item;
// A soft dark plum frame. Only blends over the picture (no screen texture), so it is nearly free on the web.
uniform float strength = 0.34;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	COLOR = vec4(0.12, 0.04, 0.12, strength * smoothstep(0.55, 1.65, dot(p, p)));
}
