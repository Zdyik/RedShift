// The display batch and the held object use the same mould. In both
// cases UV.x is angle * 0.2. Opposing parting lines sit under the label.
void pressed_glass(vec2 uv,vec2 tag,float pixel,inout vec3 dye,inout float rough,inout float height){
	if(abs(tag.x-982.)>.125 || pixel>.01)return;
	float r=tag.y*.001;
	float a=uv.x*5.;
	float fine=1.-smoothstep(.0012,.009,pixel);
	float seam=abs(r*sin(a+.297+.008*sin(uv.y*51.)));
	float lip=(1.-smoothstep(.00022,.00072+.55*pixel,seam))*fine;
	float rub=1.-smoothstep(.001,.004+pixel,abs(uv.y-r*.147));
	float score=vnoise2(vec2(a*26.,uv.y*641.));
	float haze=smoothstep(.27,.78,score)*rub*fine;
	rough+=.061*lip+.32*haze;
	height+=.00031*lip-.000083*haze;
	dye=mix(dye,vec3(.41,.46,.42),.039*lip+.16*haze);
}
