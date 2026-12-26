shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
instance uniform float glint = 0.;
varying vec3 local;
varying vec3 outward;

void vertex() {
	local = VERTEX;
	outward = NORMAL;
}

float stitch(float d, float r) {
	float w = max(0.0003, fwidth(d)*0.75);
	return 1.0-smoothstep(r-w,r+w,abs(d));
}

void fragment() {
	vec3 base = COLOR.rgb;
	float weave = sin((local.x+local.z)*1310.)*sin(local.y*1560.);
	float edge = 1.-max(0.,dot(NORMAL,VIEW));
	float pattern = 0.;
	bool metal = UV.y>1.5;
	if (UV.y<0.5) {
		float fabric = 1.0-0.18*abs(sin(UV.x*18.85+sin(local.y*30.)*0.8));
		base *= fabric * (1.0+0.085*weave*clamp(1.0-length(fwidth(local))*200.,0.,1.));
		base += pow(edge,3.0)*vec3(0.035,0.029,0.043);
	}
	// Goldstickerei des Rückenteils in den lokalen Stoffkoordinaten.
	if(UV.y < -0.5 && outward.z>0.) {
		vec2 p = vec2(abs(UV.x-0.25)*1.24,UV2.y-1.30);
		float d = abs(p.x)+abs(p.y)*0.69;
		pattern = max(stitch(d-0.084,0.0025),stitch(d-0.096,0.001));
		float r = length(p);
		pattern += stitch(r-0.045,0.002);
		pattern += step(0.011,r)*step(r,0.037)*stitch(sin(atan(p.y,max(.0001,p.x))*6.),0.12);
		pattern += stitch(r,0.008);
		pattern += step(0.088,d)*step(d,0.175)*stitch(p.x-.008,0.0012);
		pattern += step(0.088,d)*step(d,0.177)*stitch(p.y,0.0015);
		pattern += stitch(p.x-0.195,0.0016)*step(UV2.y,1.42);
		pattern = min(1.0,pattern);
		base = mix(base,vec3(0.85,0.44,0.13),pattern);
	}
	EMISSION = vec3(3.2,1.42,0.37)*pattern*glint;
	ALBEDO = base;
	ROUGHNESS = metal?0.38:(0.74-0.25*pattern);
	METALLIC = metal?0.62:0.35*pattern;
}
