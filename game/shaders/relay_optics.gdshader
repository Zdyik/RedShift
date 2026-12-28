shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D packed_arm : filter_linear_mipmap;
uniform sampler2D surface_n : hint_normal, filter_linear_mipmap;
uniform bool glass = false;
uniform bool rangefinder = false;
varying vec3 p;
varying vec3 local_n;

void vertex(){
	p=VERTEX;
	local_n=NORMAL;
}

void fragment(){
	// Work in the lens frame. The camera is mounted with its objective
	// towards +Z. A recessed stop shifts relative to the filter as we move.
	vec3 eye=normalize(transpose(mat3(VIEW_MATRIX*MODEL_MATRIX))*VIEW);
	vec3 n=normalize(local_n);
	if(!FRONT_FACING)n=-n;
	float facing=clamp(dot(eye,n),0.,1.);
	vec3 r=reflect(-eye,n);
	float graze=pow(1.-facing,5.);
	if(glass){
		vec2 st=(p.xy-vec2(.00797,.03381))/.021;
		vec2 iris=st-eye.xy*.26;
		float blade=cos(6.2831853/8.*round(atan(iris.y,iris.x)*1.27323954)-atan(iris.y,iris.x));
		float d=length(iris)*blade;
		float aperture=smoothstep(.32,.38,d);
		float ridge=sin(d*43.)*(1.-smoothstep(.018,.105,fwidth(d)));
		vec3 coating=rangefinder && p.z>.04 ? mix(vec3(.005,.009,.013),
			vec3(.032,.058,.074)*(1.+.14*ridge),aperture):vec3(.013,.026,.034);
		// The front and rear coatings return different parts of the luminaire.
		float bright=1.-smoothstep(.04,.19,abs(r.y-.32-.27*r.x));
		float second=1.-smoothstep(.015,.084,abs(r.x+.32+.11*r.y));
		ALBEDO=coating;
		EMISSION=coating*.24+vec3(.14,.27,.31)*bright+vec3(.102,.071,.13)*second+vec3(.095,.17,.19)*graze;
		ROUGHNESS=.119;
		METALLIC=.18;
		SPECULAR=.54;
	}else{
		vec3 arm=texture(packed_arm,UV).rgb;
		vec3 base=texture(pigment,UV).rgb;
		// Gentle warm diffuse return from the pale stone below, cooler
		// borrowed light from the open front. Retain the scanned cavity AO.
		float up=clamp(.5+.5*n.y,0.,1.);
		float window=smoothstep(-.28,.67,r.z);
		float bank=(1.-smoothstep(.0,.15+arm.g*.73,abs(r.y-.76)))*smoothstep(-.42,.34,r.z);
		vec3 f0=mix(vec3(.04),base,arm.b);
		vec3 reflection=mix(f0,vec3(1.),graze)*(vec3(.36,.43,.51)*window+vec3(1.15,.91,.7)*bank);
		vec3 diffuse=base*mix(vec3(.61,.45,.32),vec3(.23,.28,.35),up);
		ALBEDO=base;
		AO=arm.r;
		AO_LIGHT_AFFECT=.34;
		ROUGHNESS=max(.16,arm.g);
		METALLIC=arm.b;
		NORMAL_MAP=texture(surface_n,UV).rgb;
		EMISSION=arm.r*((1.-arm.b)*diffuse+(1.-arm.g*.76)*reflection);
	}
}
