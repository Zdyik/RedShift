// Cladding stays in ship or wing space. Keep derivatives continuous at
// panel boundaries, even where adjoining pieces use opposite cuts.
uniform sampler2D skin_stock : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

vec4 sheet_cut(vec2 chart, bool heated) {
	vec2 dx=dFdx(chart);
	vec2 dy=dFdy(chart);
	vec2 cell=floor(chart);
	vec2 p=fract(chart);
	vec2 sign_uv=vec2(1.);
	float batch=fract(dot(cell,vec2(.381966,.754878)));
	if(heated) {
		sign_uv.x=1.-2.*mod(cell.x,2.);
	}else{
		sign_uv=vec2(batch<.55?1.:-1.,fract(batch*5.19)<.5?1.:-1.);
	}
	// Retain the oxide colour of the hot stock while the pearl skin
	// takes the ship's original livery rather than the reference lighting.
	vec2 uv=.5+(p-.5)*sign_uv*.976;
	vec3 cut=textureGrad(skin_stock,uv,dx*sign_uv,dy*sign_uv).rgb;
	vec3 mean=textureLod(skin_stock,vec2(.5),10.).rgb;
	vec3 grain=clamp((cut-mean)/(mean+.022),vec3(-.92),vec3(1.14));
	float px=max(.0003,length(abs(dx)+abs(dy)));
	vec2 edge=min(p,1.-p);
	float joint=(1.-smoothstep(.002,.003+px*.47,min(edge.x,edge.y)))*min(1.,.007/px);
	float fine=1.-smoothstep(.057,.26,px);
	return vec4((grain+(batch-.5)*(heated?.13:.076))*fine,joint);
}

float sheet_finish(vec4 cut, bool heated, float weight, inout vec3 base, inout float rough) {
	float value=dot(cut.rgb,vec3(.2126,.7152,.0722));
	float score=weight*cut.a;
	float material=weight*(heated?.85:1.31);
	base*=clamp(1.+material*(cut.rgb*.84+value*.16),vec3(.118),vec3(1.72))*(1.-.59*score);
	rough+=score*.14-weight*value*(heated?.175:.25);
	return weight*value*(heated?.0055:.0068)-.012*score;
}

// The pressure cuff, struts and movable leaves all share coordinates in
// the drive's frame. A second narrow cut runs along the axis of the jet.
// Use the oxide grain to break up the front and back of each heat band.
float temper_drive(vec2 sheet, vec4 stock, float z, inout vec3 base, inout float rough) {
	vec2 long_cut=sheet*vec2(3.75,.23);
	vec2 uv=.018+.964*vec2(fract(long_cut.x),long_cut.y+.607);
	vec3 brush=textureGrad(skin_stock,uv,dFdx(long_cut),dFdy(long_cut)).rgb;
	float drag=clamp((brush.g-.129)*3.46,-.36,.48);
	float leaf=abs(fract((sheet.x-.072)*5.+.5)-.5)*2.;
	float front=z+.28*stock.g+.31*drag-.146*leaf;
	float straw=1.-smoothstep(.13,.49,min(abs(front-54.33),abs(front-51.11)));
	float blue=1.-smoothstep(.21,.73,min(abs(front-53.67),abs(front-50.43)));
	float carbon=smoothstep(54.48,55.54,front);
	float exposed=smoothstep(.73,.98,leaf);
	vec3 temper=mix(vec3(1.08,1.04,.94),vec3(.54,.69,1.27),blue);
	temper=mix(temper,vec3(1.33,.827,.398),straw);
	base*=temper*(1.+.93*drag+.24*exposed)*(1.-.69*carbon);
	rough=clamp(rough-.13*drag+.052*blue+.19*carbon-.058*exposed,.24,.84);
	return .004*drag-.0048*carbon;
}
