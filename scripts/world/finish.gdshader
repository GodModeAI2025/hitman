shader_type spatial;
uniform vec3 pigment : source_color;
uniform bool brass;
uniform bool fabric;
uniform sampler2D pane : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 ray;
uniform vec3 opening;
uniform float centers[5];
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

float grain(vec2 v) {
	vec3 p = fract(vec3(v.xyx) * 0.1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float variation(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = smoothstep(vec2(0),vec2(1),fract(uv));
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
	           mix(grain(i+vec2(0,1)),grain(i+1.0),f.x),f.y);
}

float stroke(float v, float width) {
	return 1.0-smoothstep(width,width+max(0.001,fwidth(v)),abs(v));
}

void fragment() {
	vec2 uv = world.xz + world.y * vec2(0.91,0.63);
	bool marble = opening.z>0.0 && !fabric && world.y<0.003;
	float patina = 0.56*variation(uv*2.7)+0.29*variation(uv*12.0)+0.15*variation(uv*71.0);
	float fleck = (grain(floor(uv*280.0))-0.5) * clamp(1.5-length(fwidth(uv))*130.0,0.0,1.0);
	vec3 col = pigment;
	if (fabric) {
		vec2 repeat_uv = vec2(uv.x,uv.y*0.76);
		vec2 tile = abs(fract(repeat_uv/0.75+0.5)-0.5);
		float diamond = tile.x+tile.y;
		col *= 0.86 + 0.14*stroke(diamond-0.44,0.018) + 0.1*stroke(diamond-0.49,0.007);
		col *= 1.0+0.46*stroke(diamond,0.045);
		float band = abs(uv.x);
		float v = abs(fract(uv.y*2.6)-0.5);
		if (band>1.63) {
			col *= 0.54;
			float line = abs(band-1.785);
			float pattern = max(stroke(line+v*0.45-0.112,0.01),stroke(line-0.14,0.008));
			col = mix(col,vec3(0.42,0.22,0.082),pattern*0.72);
		}
	} else if (marble) {
		vec2 tile = abs(fract(world.xz*0.72)-0.5);
		col *= 1.0-0.66*stroke(max(tile.x,tile.y)-0.5,0.003);
		float vein = variation(uv*vec2(1.0,2.0)+patina*2.1);
		col += vec3(0.031)*vein + vec3(0.018)*stroke(vein-0.42,0.023);
	} else if (!brass) {
		float stripe = abs(fract(uv.x*1.3)-0.5);
		col *= 0.79+0.27*variation(vec2(uv.x*3.,uv.y*42.0+patina*4.0));
		col *= 1.0+0.23*stroke(stripe-0.14,0.008);
	}
	// Gefärbtes Durchlicht auf Marmor und Läufer. Die Sonne liefert die bewegten Schatten.
	if (fabric || marble) {
		vec2 hit = world.zy - (world.x-opening.x)*ray.zy;
		float delta = hit.x-centers[0];
		for (int i=1;i<centers.length();i++) {
			float d = hit.x-centers[i];
			if (abs(d)<abs(delta)) delta=d;
		}
		vec2 pane_uv = vec2(delta,hit.y-opening.y)/opening.z;
		float weight = 1.-smoothstep(0.41,0.5,max(abs(pane_uv.x),abs(pane_uv.y)));
		vec3 hue = textureLod(pane,vec2(0.5)-pane_uv,3.).rgb;
		col = mix(col, col*(0.35+0.85*hue)+vec3(0.01,0.027,0.044)*hue, weight);
	}
	ALBEDO = col*(0.68+0.61*patina+0.22*fleck);
	ROUGHNESS = (brass?0.26:(fabric?0.73:(marble?0.065:0.4))) + patina*0.19+fleck*0.07;
	METALLIC = brass?0.6:(marble?0.33:0.03);
}
