shader_type fog;
uniform sampler2D pane : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 source;
uniform vec3 direction;
uniform float pane_size;

void fog() {
	vec3 v = WORLD_POSITION - source;
	vec2 glass = (v.x*direction.zy-v.zy) / pane_size;
	float edge = max(abs(glass.x),abs(glass.y));
	float beam = (1.0-smoothstep(0.43,0.50,edge)) * (1.-smoothstep(2.0,8.0,v.x));
	vec3 tint = textureLod(pane,glass+0.5,4.).rgb;
	// Die langen Streifen liegen parallel zum einfallenden Sonnenlicht.
	float band = glass.y-0.035*glass.x;
	float shafts = exp(-20.*abs(band-0.23))+0.65*exp(-30.*abs(band+0.16));
	DENSITY = beam*(0.002+0.27*shafts);
	ALBEDO = mix(tint,vec3(1.,0.87,0.66),0.66);
}
