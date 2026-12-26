shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
varying vec2 ground;
uniform vec2 facing;
uniform float outer_cos;
uniform float reach;

void vertex() {
	ground = VERTEX.xz;
}

float line(float d, float width) {
	return 1.0-smoothstep(width, width+max(fwidth(d),0.002),abs(d));
}

void fragment() {
	float radius = length(ground);
	float inner = dot(ground,facing) - radius * outer_cos;
	float fade = 1.0-smoothstep(1.0,12.0,radius);
	// Ein einzelner Lichtbogen läuft von den Füßen des Beobachters durch den Keil.
	float d = radius-reach;
	float pulse = (1.0-smoothstep(5.5,10.5,reach))*smoothstep(0.0,0.65,reach);
	float wave = (line(d,0.014)+0.29*line(d+0.12,0.006))*pulse;
	float filament = line(inner-0.014,0.007)+0.34*line(inner-0.052,0.003);
	float halo = 0.13*exp(-16.0*abs(inner))+pulse*0.33*exp(-7.0*abs(d));
	vec3 amber = vec3(1.0,0.40,0.065);
	vec3 gold = vec3(1.0,0.64,0.22);
	ALBEDO = amber*(0.038*fade+halo+0.34*exp(-radius))
		+ gold*(filament*(0.60+1.10*pulse*exp(-abs(d)))+wave*1.35);
	ALPHA = 0.86;
}
