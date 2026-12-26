shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
instance uniform vec2 expression = vec2(0.);
instance uniform float glint = 0.;
uniform vec3 tint : source_color;
uniform bool artist;
uniform vec3 hair_tone = vec3(1.0);
uniform sampler2D brow_map : source_color, filter_linear_mipmap;
uniform sampler2D suit_map : source_color, filter_linear_mipmap;
uniform sampler2D face_map : source_color, filter_linear_mipmap;
uniform sampler2D hair_map : source_color, filter_linear_mipmap;
uniform sampler2D iris_map : source_color, filter_linear_mipmap;
varying vec3 local;
varying vec3 outward;

void vertex() {
	// Im Hautnetz codieren RGB die Verschiebung in 1/6000 m, A trennt Lider und Mund.
	if (UV2.x>.5 && UV2.x<1.5) {
		VERTEX += (COLOR.rgb*255.-128.)/6000. * mix(expression.x,expression.y,COLOR.a);
	}
	local = VERTEX;
	outward = NORMAL;
}

float stitch(float d, float r) {
	float w = max(0.0003, fwidth(d)*0.75);
	return 1.0-smoothstep(r-w,r+w,abs(d));
}

void fragment() {
	vec3 base = COLOR.rgb;
	float part=UV2.x;
	if(part>0.5) {
		base = pow(base,vec3(2.2));
		if(part<1.5) base=texture(face_map,UV).rgb*.58;
		else if(part<2.5) base=texture(iris_map,UV).rgb*.69;
		else if(part<3.5) {
			vec4 hair=texture(hair_map,UV);
			if(hair.a<.32) discard;
			base=hair.rgb*hair_tone*.74+vec3(.083,.039,.019)*(1.-hair.a);
		}
		if(part>5.5) {
			vec4 brows=texture(brow_map,UV);
			if(brows.a<.32) discard;
			base=brows.rgb*.51+vec3(.085,.044,.023)*(1.-brows.a);
		} else if(part>4.5){
			base = texture(suit_map,UV).rgb;
			float brightness=pow(dot(base,vec3(.3,.59,.11)),.455);
			vec3 dyed = tint * clamp(pow(brightness*6.1,1.42),.2,2.);
			base = mix(dyed,base,smoothstep(.22,.62,brightness));
			base *= mix(.53,1.,smoothstep(.77,1.03,UV2.y));
		}
	}
	float weave = sin((local.x+local.z)*1310.)*sin(local.y*1560.);
	float edge = 1.-max(0.,dot(NORMAL,VIEW));
	float pattern = 0.;
	bool metal = part<.5 && UV.y>1.5;
	if ((part>4.5 && part<5.5) || (part<.5 && UV.y<0.5)) {
		float fold = sin(local.y*77.+sin(UV.x*18.)*2.85);
		base *= 1.+(.05+.065*abs(outward.y))*fold;
		float fabric = 1.0-0.18*abs(sin(UV.x*18.85+sin(local.y*30.)*0.8));
		base *= fabric * (1.0+0.085*weave*clamp(1.0-length(fwidth(local))*200.,0.,1.));
		base += pow(edge,3.0)*vec3(0.035,0.029,0.043);
	}
	// Goldstickerei des Rückenteils in den lokalen Stoffkoordinaten.
	if(artist && part>4.5 && outward.z>0. && abs(local.x)<.205 && UV2.y>1.09 && UV2.y<1.46) {
		vec2 p = vec2(abs(local.x),UV2.y-1.30);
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
	if (part>1.5 && part<2.5 && -VERTEX.z<2.) {
		// Kleiner Reflex der Rampe im Auge, aus der Blickrichtung berechnet.
		vec3 light = normalize(VIEW+vec3(-.21,.14,0.));
		EMISSION += vec3(.34,.28,.24)*(1.-smoothstep(.85,2.,-VERTEX.z))*pow(max(0.,dot(NORMAL,light)),440.);
	}
	if (part>.5 && part<1.5) {
		float pore = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
		base *= vec3(.91,.93,.97)*(.97+.06*pore);
		BACKLIGHT = base*vec3(.12,.06,.03);
	}
	ALBEDO = base;
	ROUGHNESS = metal?0.38:(part>1.5 && part<2.5 ? 0.21 : 0.65-0.25*pattern);
	METALLIC = metal?0.62:0.35*pattern;
}
