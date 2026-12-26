shader_type spatial;
uniform sampler2D poster : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D metal : filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
varying flat int finish;
varying vec3 stock;
varying vec3 paint;
varying vec3 p;
varying vec3 face;

void vertex(){
	finish = int(CUSTOM0.w * 32.0 + 0.5);
	stock = CUSTOM0.xyz;
	paint = pow(COLOR.rgb,vec3(2.2));
	p = VERTEX;
	face = NORMAL;
	if(finish == 7){
		float theta = TIME * 0.18;
		mat2 spin = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)));
		VERTEX.xz = UV2 + spin * (VERTEX.xz - UV2);
		NORMAL.xz = spin * NORMAL.xz;
	}
}

void fragment(){
	vec3 n = abs(face);
	vec2 metres = n.y > max(n.z,n.x) ? p.xz : (n.z > n.x ? p.xy : p.zy);
	vec3 ink = paint;
	float rough = stock.x;
	float metallic = stock.y;
	float grain = texture(metal,metres * 0.76).r - 0.63;
	float px = max(0.001, length(fwidth(p)));
	vec3 light = ink * stock.b * 12.0;
	if(finish == 13){
		vec3 print_color = texture(poster,UV).rgb;
		float scan = 1.0 - smoothstep(0.0,0.10,fract(0.84*UV.y - TIME * 0.13));
		light = print_color * (1.44 + 0.31 * scan);
		ink = print_color * 0.28;
	} else if(finish == 3){
		vec2 page=(UV / UV2 + 1.0) * 0.5;
		vec2 chart=page * vec2(3.0,12.0);
		vec2 cell=fract(chart);
		float extent=fract(sin(dot(floor(chart),vec2(2.27,68.43))) * 421.3);
		float bar=step(0.28,cell.y)*step(cell.y,0.57)*step(0.09,cell.x)*step(cell.x,0.28+0.66*extent);
		float header=step(0.88,page.y);
		float active = 1.0-smoothstep(0.0,0.12,abs(page.y-fract(TIME*0.22)));
		light*=0.035+0.67*bar+active*0.09+0.44*header;
		ink*=0.081;
	} else if(finish == 23){
		ink *= 0.39 + texture(timber,metres * vec2(0.45, 1.4)).rgb * 2.15;
	} else if(finish == 24){
		ink *= 0.61 + texture(fabric,metres * 1.9).r;
	} else if(finish == 11){
		light *= 0.69 + 0.31 * cos(TIME*1.55 + p.x*1.7 + p.z + p.y);
	} else if(finish == 0 || finish == 6){
		float edge = min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float polish = (1.0 - smoothstep(0.0,0.009+px,edge)) * (1.0-smoothstep(0.01,0.07,px));
		ink *= 1.0 + grain * 0.33;
		rough += grain*0.19-polish*0.10;
		light += (vec3(0.012,0.021,0.026)+0.084*polish) * metallic;
		if(finish == 6) {
			float rim = 1.0 - max(0.0, dot(NORMAL,VIEW));
			light += vec3(0.042,0.095,0.15)*pow(rim,2.0);
		}
	}
	ALBEDO = ink;
	ROUGHNESS = clamp(rough,0.09,1.0);
	METALLIC = metallic;
	EMISSION = light;
}
