shader_type spatial;
// Backlit acrylic faces in folded metal channels. At the museum and the
// concierge counter the same dies stamp solid satin metal (backlight = 0).
uniform sampler2D brush : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hairlines : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lacquer;
uniform float exposure;
varying vec3 plate;
varying flat float stamp;
varying flat float batch_key;
varying flat vec3 across;
varying flat vec3 up;

void vertex(){
	// Use the whole run as the coordinate frame. The same rain streak or
	// sheet-metal scratch crosses adjacent strokes and counters.
	plate=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	stamp=round(UV.x);
	// Grid frequencies repeat after a 192 m origin shift.
	batch_key=fract(dot(MODEL_MATRIX[3].xyz,vec3(.1875,.269,.3125)));
	across=normalize(MODELVIEW_MATRIX[0].xyz);
	up=normalize(MODELVIEW_MATRIX[1].xyz);
}
void fragment(){
	vec2 uv=plate.xy;
	float pixel=max(.0001,length(fwidth(uv)));
	float face=1.-step(.5,stamp);
	float rolled=step(1.5,stamp);
	float dry=texture(brush,uv*vec2(.87,2.72)).r;
	float run=texture(brush,uv*vec2(2.41,.32)+batch_key).r;
	float score=texture(hairlines,uv*1.36).r;
	float dirt=clamp(.62*(.67-dry)+exposure*.46*smoothstep(.4,.89,1.-run),0.,.45);
	float grain=1.-smoothstep(.012,.06,pixel);
	float front=clamp(dot(VIEW,NORMAL),0.,1.);
	float skirt=1.-smoothstep(-.06,.029,plate.z);
	float socket=skirt*(1.-face);
	vec3 paint=pow(lacquer.rgb,vec3(2.2));
	float acrylic=step(.001,lacquer.a);
	float rim=1.-smoothstep(.0,.38,abs(UV.y-.55));
	float oxide=exposure*smoothstep(.47,.85,1.-run+.56*score)*(.37+.63*skirt);
	vec3 edge=mix(vec3(.23,.175,.085),.024+.033*paint,acrylic);
	edge=mix(edge,vec3(.19,.052,.015),oxide);
	edge+=rolled*(.043+rim*.25)*mix(vec3(1.,.89,.72),paint,.21);
	float polish=score*grain;
	vec3 brushed=paint*(1.+grain*(.32*(dry-.67)+.25*polish));
	// Non-lit numbers are cut from one sheet. Brush lines continue across
	// strokes and the recessed collar catches a darker, oxidised edge.
	float solid=1.-acrylic;
	float mill=texture(brush,uv*vec2(.72,17.8)+batch_key).r;
	float tooth=(mill-.52)*grain*solid;
	float film=solid*smoothstep(.45,.92,dry+.36*run-.17*polish);
	brushed*=1.+.46*tooth-.22*film;
	edge=mix(edge,paint*(.15+.17*rim+.59*rim*rolled),solid*(1.-.6*oxide));
	ALBEDO=mix(edge,brushed*(1.-.62*acrylic),face)*(1.-.82*dirt-.59*socket);
	ALBEDO=mix(ALBEDO,vec3(.56,.48,.37),polish*.31);
	METALLIC=mix(.72-.51*oxide,.54-.45*acrylic-.12*film,face);
	ROUGHNESS=clamp(.32+.32*(dry-.57)+.34*dirt+.22*socket-.12*polish+.14*acrylic*face+.23*oxide-.095*rim*rolled+.17*tooth+.08*film,.18,.81);
	AO=1.-.73*socket;
	AO_LIGHT_AFFECT=.42;
	vec2 relief=texture(micro,uv*1.41).rg-.5;
	NORMAL=normalize(NORMAL+face*(grain*.37*(across*relief.x+up*relief.y)+up*.16*tooth));
	float lens=(1.-.65*dirt-.33*polish)*(1.-.48*pow(1.-front,2.));
	// The return and the lip never emit. Under the frosted acrylic the
	// diffuser yellows from the drain edge up. Each driver feeds one bay.
	float old=smoothstep(.04,.96,.52+.45*batch_key+.12*uv.x-.51*uv.y);
	float bay=floor(uv.x*2.68+batch_key);
	float current=fract(sin(bay*17.3+batch_key*11.2)*381.46);
	float driver=.82+.18*current-.19*exposure*step(.93,current);
	float tube=cos(uv.y*31.2+.35*run+batch_key*1.4);
	float bed=1.+(.095*tube+.045*cos(uv.x*17.7))*grain;
	float hot=exp(-dot(uv+vec2(.41,-.19),uv+vec2(.41,-.19))*3.7);
	vec3 aged=mix(vec3(1.),vec3(.96,.815,.59),old*(.36+exposure*.58));
	float distance_loss=1.-.24*smoothstep(22.,107.,length(VERTEX));
	EMISSION=mix(paint,vec3(1.),.096*hot)*aged*lacquer.a*face*lens*driver*bed
		*(1.04+.27*hot-.19*old)*distance_loss;
}
