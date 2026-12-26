shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
varying vec2 ground;
uniform vec2 facing;
uniform float outer_cos;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	float radius = length(ground);
	float inner = dot(ground,facing) - radius * outer_cos;
	float boundary = 1.0-smoothstep(0.002,0.02,abs(inner));
	float fade = 1.0-smoothstep(0.0,12.0,radius);
	ALBEDO = vec3(1.0,0.47,0.08) * (0.12*fade + 0.77*boundary + 0.19*exp(-radius));
	ALPHA = 0.78;
}
