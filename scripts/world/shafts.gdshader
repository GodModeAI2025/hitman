shader_type fog;
uniform sampler2D pane : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 source;
uniform vec3 axis;
uniform vec3 right;
uniform float angle_tan;

void fog() {
	vec3 v = WORLD_POSITION - source;
	float t = dot(v,axis);
	float r = max(0.3,1.08+angle_tan*t*0.43);
	vec2 proj = vec2(dot(v,right),dot(v,cross(right,axis)))/r;
	float radius = length(proj);
	float beam = smoothstep(0.25,1.8,t)*(1.0-smoothstep(5.5,8.,t))*(1.0-smoothstep(0.64,1.,radius));
	vec3 filter_color = textureLod(pane,0.5+proj*0.5,3.).rgb;
	float slats = pow(0.5+0.5*cos(15.*dot(v.xy,normalize(vec2(-axis.y,axis.x)))),2.);
	float density = beam*(0.002+slats*0.031);
	DENSITY = density;
	ALBEDO = vec3(0.89,0.83,0.71);
	EMISSION = mix(filter_color,vec3(1.,0.72,0.31),0.38)*beam*slats*1.35;
}
