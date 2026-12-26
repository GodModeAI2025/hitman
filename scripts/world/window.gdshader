shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool rain;
uniform float time;
uniform float night = 1.;
uniform float tunnel;
varying vec3 world;
float hash(float n) {return fract(sin(n*72.145)*1393.55);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float y=world.y;
	float u=world.z;
	vec3 sky=mix(vec3(.86,.43,.27),vec3(.016,.039,.098),night);
	vec3 col=sky*max(.12,1.58-.51*y);
	if(rain){
		float x=world.x*82.;
		float speed=hash(floor(x));
		float drop=fract(.73*y+time*(.8+speed)+speed*17.);
		float streak=smoothstep(.79,1.,drop)*smoothstep(.24,0.,abs(fract(x)-.5))*speed;
		col=vec3(.008,.017,.041)*(.34+y*.27)+streak*vec3(.09,.17,.25);
	}else{
		for(int j=0;j<3;j++){
			float k=float(j);
			float pos=(u-time*(.8+k*k*2.7))*(1.3+k*.8);
			float top=1.28-.11*k+.16*sin(pos*.11)+hash(floor(pos))*.53;
			float branches=hash(floor((y+.03*sin(pos*12.))*62.)+floor(pos));
			float edge=top-abs(fract(pos)-.5)*(.57+.41*branches)+.059*branches;
			col=mix(col,sky*(.25-.082*k),1.-smoothstep(edge-.025,edge+.025,y));
		}
		float pole=abs(fract((u-time*18.)/27.)-.5);
		col*=smoothstep(.002,.011,pole);
	}
	ALBEDO=rain?col:mix(col,vec3(.029,.049,.075)+vec3(.03)*pow(max(0.,1.-dot(NORMAL,VIEW)),3.),tunnel);
	ALPHA=rain?1.:1.-tunnel*.92;
}
