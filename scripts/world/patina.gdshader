shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 pigment : source_color;
uniform int kind;
varying vec3 world;
float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 f=fract(p), a=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1)),f.x),f.y);
}
void vertex() { world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
	vec2 uv = vec2(world.x+world.z,world.y+world.z*0.71);
	vec3 paint=pigment;
	float stain=noise(uv*1.7);
	float pores=noise(uv*137.);
	float rake=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	float grain=0.;
	ROUGHNESS=0.76;
	if(kind==1){
		grain=noise(uv*vec2(310.,8.));
		METALLIC=0.77;
		ROUGHNESS=0.26+stain*0.16;
		EMISSION=paint*0.07;
	}else if(kind==2){
		paint*=0.86+0.15*noise(uv*vec2(42.,2.));
		paint+=vec3(.11,.026,.008)*pow(rake,3.);
		ROUGHNESS=.88;
	}else if(kind==3){
		vec2 board=world.xz*vec2(.55,5.6);
		board.x+=hash(vec2(floor(board.y),0.));
		vec2 f=fract(board);
		grain=noise(vec2(uv.x*3.,world.z*112.+stain*6.));
		paint*=.64+.47*hash(floor(board))+.25*grain;
		paint*=.56+.44*smoothstep(.002,.018,min(min(f.x,1.-f.x)*7.,min(f.y,1.-f.y)));
		ROUGHNESS=.38+.21*grain;
	}else if(kind==4){
		EMISSION=paint*3.6;
	}else if(kind==5){
		vec2 v=vec2(uv.x,world.y);
		grain=noise(v*vec2(63.,2.6)+stain*1.35);
		paint*=.79+.31*sin(44.*grain+stain*7.);
		ROUGHNESS=.42+.14*grain;
	}
	ALBEDO=paint*(.76+.35*stain+.2*pores);
	ROUGHNESS+=.14*(pores-.5);
	NORMAL=normalize(NORMAL+.026*vec3(pores-.5,grain-.5,0.));
}
