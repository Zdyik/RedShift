shader_type spatial;
uniform int region=0;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
	vec2 p=point.xz;
	float t=TIME*.61;
	float ripple=sin(p.x*2.3+sin(p.y*2.2+t)+t)+sin(p.y*4.1-t+p.x*.46)+sin(p.x*6.4+sin(p.y*4.6-t));
	float bands=pow(.5+.5*cos(p.y*6.6+sin(p.x*.61)*1.24+sin(p.y*1.38)),4.);
	float ice=pow(.5+.5*cos(1.1*p.x+1.3*p.y+sin(p.x*2.6)+sin(p.y*1.54)),16.);
	float spec=pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	vec3 col=vec3(.018,.22,.265)+vec3(.016,.078,.085)*ripple*.42;
	if(region==1) col=mix(vec3(.26,.086,.033),vec3(.63,.306,.101),bands*.53);
	if(region==2) col=mix(vec3(.071,.179,.297),vec3(.27,.56,.63),ice*.42);
	ALBEDO=col;
	ROUGHNESS=region==1?.86:.16;
	METALLIC=region==1?.12:.38;
	EMISSION=col*(region==1?.08:.17+.42*spec);
	if(region!=1) NORMAL=normalize(NORMAL+vec3(.032*ripple,0.,.015*cos(p.x*4.+t)));
}
