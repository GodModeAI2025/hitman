shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
instance uniform vec2 expression = vec2(0.);
instance uniform vec4 character = vec4(1.,1.,1.,0.);
instance uniform vec3 uniform_color = vec3(0.);
instance uniform float glint = 0.;
instance uniform vec2 motion = vec2(0.,.42);
uniform vec3 tint : source_color;
uniform bool artist;
uniform bool brushed;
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
	if (UV2.x>.5 && UV2.y>1.515) {
		float chin = 1.-smoothstep(1.55,1.67,UV2.y);
		VERTEX.x *= mix(character.y,character.x,chin);
	}
	if (brushed && UV2.x>2.5 && UV2.x<3.5) {
		float fringe = (1.-smoothstep(1.65,1.763,VERTEX.y))*(1.-smoothstep(-.105,-.054,VERTEX.z));
		VERTEX.y+=.051*fringe;
		VERTEX.z-=.004*fringe;
	}
	// Die Finger beugen sich zur Handfläche, der Daumen bleibt frei.
	if (UV2.x>.5 && UV2.x<1.5 && VERTEX.y<.81 && abs(VERTEX.x)>.128) {
		float bend=motion.y*(1.-smoothstep(.65,.766,VERTEX.y));
		float s=sign(VERTEX.x);
		VERTEX.x-=s*.057*bend;
		VERTEX.y+=.084*bend*bend;
		VERTEX.z*=1.-.4*bend;
		float a=-s*bend*1.67;
		NORMAL.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*NORMAL.xy;
	}
	if (artist && UV2.x<.5 && VERTEX.y<1.03 && VERTEX.z>.09) {
		float hem=1.-smoothstep(.4,1.03,VERTEX.y);
		VERTEX.z+=.23*hem*max(0.,motion.x*sign(VERTEX.x));
		VERTEX.x+=.035*hem*motion.x;
	}
	local = VERTEX;
	outward = NORMAL;
}

float grain(vec2 cell) {
	vec3 v=fract(cell.xyx*vec3(.1031,.11369,.13787));
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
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
		if(part<1.5) base=texture(face_map,UV).rgb*.59*character.z;
		else if(part<2.5) base=texture(iris_map,UV+vec2(.003*sin(expression.y*33.),0.)).rgb*.73;
		else if(part<3.5) {
			vec4 hair=texture(hair_map,UV);
			if(hair.a<.32) discard;
			base=hair.rgb*hair_tone*(.77+.5*(grain(floor(UV*vec2(740.,18.)))-.5)*(1.-smoothstep(.001,.003,fwidth(UV.x))))+vec3(.114,.071,.047)*(1.-hair.a);
		}
		if(part>5.5) {
			vec4 brows=texture(brow_map,UV);
			if(brows.a<.32) discard;
			base=brows.rgb*.72+vec3(.102,.054,.03)*(.23+.82*(1.-brows.a));
		} else if(part>4.5){
			base = texture(suit_map,UV).rgb;
			float brightness=pow(dot(base,vec3(.3,.59,.11)),.455);
			vec3 dyed = (uniform_color.x>0. ? uniform_color : tint) * clamp(pow(brightness*6.1,1.42),.2,2.);
			base = mix(dyed,base,smoothstep(.22,.62,brightness));
			base *= mix(.53,1.,smoothstep(.77,1.03,UV2.y));
		}
	}
	float weave = sin(UV.x*3920.)*sin(UV.y*4190.);
	float edge = 1.-max(0.,dot(NORMAL,VIEW));
	float pattern = 0.;
	bool metal = part<.5 && UV.y>1.5;
	if ((part>4.5 && part<5.5) || (part<.5 && UV.y<0.5)) {
		float fold = sin(UV2.y*77.+sin(UV.x*18.)*2.85);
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
	if (part>.5 && part<1.5 && -VERTEX.z<4.) {
		// Feinstruktur sitzt auf der Haut und blendet mit der Pixelgröße aus.
		float detail = (1.-smoothstep(.00046,.0024,length(fwidth(local))))*(1.-smoothstep(2.,4.,-VERTEX.z));
		float pore = grain(floor(UV*4560.))-.5;
		vec3 low = textureLod(face_map,UV,3.).rgb*.59*character.z;
		vec3 delta=clamp(base-low,vec3(-.043),vec3(.043));
		float beard=(1.-smoothstep(1.555,1.645,UV2.y))*smoothstep(1.512,1.533,UV2.y)*character.w;
		base *= mix(vec3(1.),vec3(.96,.95,1.),detail)*(1.+detail*.10*pore);
		base = mix(base,base*vec3(.57,.65,.76),beard*(.59+detail*.69*pore)*(1.-smoothstep(3.,4.,-VERTEX.z)));
		base+=delta*.78*detail;
		float h = dot(delta,vec3(.28,.6,.12))+.009*pore;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 r = cross(dy,NORMAL), s = cross(NORMAL,dx);
		float det=dot(dx,r);
		vec3 g = (r*dFdx(h)+s*dFdy(h))*sign(det);
		NORMAL=normalize(NORMAL-clamp(g*.0016/max(abs(det),.0000001),vec3(-.19),vec3(.19))*detail);
		BACKLIGHT = base*vec3(.22,.073,.043)*(1.-smoothstep(3.,4.,-VERTEX.z));
	}
	ALBEDO = base;
	ROUGHNESS = metal?0.38:(part>1.5 && part<2.5 ? 0.21 : 0.65-0.25*pattern);
	if(part>.5 && part<1.5) ROUGHNESS=.58+.12*(grain(floor(UV*1500.))-.5)*(1.-smoothstep(1.,2.,-VERTEX.z));
	METALLIC = metal?0.62:0.35*pattern;
}
