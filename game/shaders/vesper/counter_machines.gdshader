shader_type spatial;
#include "res://shaders/task_lighting.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"

uniform sampler2D burnish : repeat_enable, filter_linear_mipmap;
uniform sampler2D scoring : repeat_enable, filter_linear_mipmap;
uniform sampler2D pits : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat vec2 stock;
varying flat int part;
varying vec3 face;

void vertex() {
	p=VERTEX;
	stock=CUSTOM0.xy;
	part=int(CUSTOM0.w*32.+.5);
	face=NORMAL;
}

// Resolve surface relief in view space, including the undersides and the
// curved fronts of the valves. Heights are local to the current fitting.
vec3 bump(vec3 pos,vec3 n,float h) {
	vec3 dx=dFdx(pos),dy=dFdy(pos);
	vec3 u=cross(dy,n),v=cross(n,dx);
	float det=dot(dx,u);
	return normalize(n-(u*dFdx(h)+v*dFdy(h))*sign(det)/max(abs(det),1.e-10));
}

// The overhead serving rail, port opening and suspended lanterns in
// machine coordinates. Reflection width follows the brushed surface.
vec3 pass_light(vec3 r,vec3 at,float matte) {
	vec3 d=r+at*.166;
	float width=.033+.36*matte;
	float rail=exp2(-abs(d.y-.58)/width)*smoothstep(-.1,.38,r.z);
	float port=exp2(-abs(d.x-.74)/(width+.025))*(1.-smoothstep(.14,.68,abs(d.y+.04)));
	float lantern=exp2(-dot(d.xy-vec2(-.52,.46),d.xy-vec2(-.52,.46))/(width*width));
	float amber=exp2(-abs(d.x+.83)/width)*(.34+.66*max(d.z,.0));
	return vec3(1.,.46,.16)*(.78*rail+1.98*lantern+.42*amber)+vec3(.24,.58,.91)*.68*port;
}

// Trilinear noise in the volume of the food. Opposite faces of an
// irregular piece of chicken don't share a planar scratch pattern.
vec4 seasoning(vec3 c) {
	vec4 k=vec4(0.,.1031,.1137,.2168)+dot(c,vec3(.1031,.1137,.1391));
	k=fract(k);
	k*=k+31.32;
	return fract(k*(k+11.37));
}

float crust_noise(vec3 pos) {
	vec3 c=floor(pos);
	vec3 t=smoothstep(vec3(.0),vec3(1.),fract(pos));
	vec4 samples=mix(seasoning(c),seasoning(c+vec3(.0,.0,1.)),t.z);
	vec2 rows=mix(samples.xz,samples.yw,t.x);
	return mix(rows.x,rows.y,t.y);
}

void fragment() {
	vec3 ink=pow(COLOR.rgb,vec3(2.2));
	float matte=stock.x,metal=stock.y;
	float ao=.39+.61*smoothstep(.0,.036,p.y);
	float px=length(fwidth(p));
	float near=1.-smoothstep(.003,.014,px);
	float fine=1.-smoothstep(.001,.004,px);
	vec3 glow=vec3(0.);
	mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec2 q=p.xy+vec2(.56,.84)*p.z;
	float speck=texture(burnish,q*vec2(2.6,3.6)).r;
	float scar=texture(scoring,q*vec2(1.04,1.32)).r;
	float fleck=texture(pits,(p.xz+p.y*vec2(.73,-.49))*3.11).r;
	float pit=clamp(.52+(fleck-.33)*3.46,.0,1.);
	float h=.00023*(speck-.655)+.00012*scar;
	float glaze=.0;
	if(is_drink(UV2)){
		vessel_surface(UV,UV2,p.x*8.6,VERTEX,VIEW,NORMAL,ink,matte);
		ao*=.76;
	}else if(part==1 || part==14){
		vec2 st=part==1?UV*vec2(.29,2.11):vec2(p.x+1.1*p.y,p.z)*vec2(5.,.79);
		float curl=texture(grain,st.yx).r;
		ink*=clamp(.88+2.41*(curl-.34),.38,1.72)*(.72+.46*speck);
		h+=.00043*(curl-.35);
		matte+=.21*(curl-.26);
		if(part==14){
			float burnt=1.-smoothstep(.294,.39,abs(p.z)+.056*(pit-.5)+.13*(speck-.63));
			ink*=mix(vec3(1.),vec3(.29,.16,.13),burnt);
		}else glaze=.29;
	}else if(part==2){
		// Overlapping hammer blows, angular distance in metres. Each
		// cell has a slightly different offset, depth and strike radius.
		vec2 cell=UV*vec2(47.,54.);
		cell+=.134*sin(cell.yx*vec2(1.73,.912)+cell*.43);
		cell.x+=.5*mod(floor(cell.y),2.);
		float die=vessel_hash(floor(cell));
		vec2 st=fract(cell)-.5+vec2(.22,-.167)*(die-.5);
		h-=.00153*(1.-smoothstep(.04,.39+.134*die,length(st)))*(.36+.64*die);
		ink*=.61+.47*speck+.084*die;
		matte+=.09*(pit-.47);
		float flange=length(vec2(p.x-.453*clamp(round(p.x/.453),-1.,1.),p.y-.621));
		if(p.z>-.125)ao*=.32+.68*smoothstep(.065,.101,flange);
		ao*=.41+.59*smoothstep(.082,.14,p.y);
	}else if(part==3){
		vec2 tool=UV*vec2(215.,270.);
		float tooth=sin(6.283*tool.x)*sin(6.283*tool.y)*fine;
		h+=.00032*tooth;
		ink*=.8+.18*tooth;
	}else if(part==9 || part==10){
		float coal=texture(pits,(p.xy+p.z*vec2(.5,-.84))*1.104).r;
		float pulse=.93+.07*sin(TIME*1.72+23.*p.x+14.*p.z);
		float burn=smoothstep(.15,.49,coal+.13*(pit-.52));
		float heat=part==9?.12+.71*burn:(1.-smoothstep(.17,.198,p.y))*burn*.45;
		ink*=.32+1.14*pit+.27*speck;
		h+=.00181*(pit-.57);
		glow+=mix(vec3(.71,.032,.003),vec3(2.64,.39,.025),burn)*heat*pulse;
		ao*=.74+.26*smoothstep(.16,.2,p.y);
	}else if(part>=11 && part<=13){
		// Glazed folds cook unevenly. A faint lattice mark follows the
		// grate pitch, interrupted by islands of oil and blistered skin.
		float crust=crust_noise(p*vec3(40.,49.,31.));
		float sugar=crust_noise(p*vec3(237.,305.,316.));
		float flesh=crust_noise(p*vec3(99.,165.,125.));
		float scorch=smoothstep(.53,.76,crust+.34*(flesh-.51)+.26*(sugar-.47));
		float grill=abs(fract((p.z+.286)/.052+.136*flesh)-.5);
		float stripe=smoothstep(.33,.48,grill)*smoothstep(.35,.73,flesh);
		scorch=clamp(scorch+.45*stripe,.0,1.);
		if(part==13){
			float layer=sin(674.*(p.z+.59*length(p.xy-vec2(round(p.x/.176)*.176,.28))));
			ink*=.88+.12*layer;
			h+=.00029*layer;
			scorch*=.51;
		}
		ink*=mix(vec3(1.),vec3(.071,.046,.039),scorch);
		ink*=.38+.58*flesh+.43*sugar;
		h=(.00217*flesh+.00106*sugar+.0031*crust)*(part==11?1.:.37);
		matte+=.13*scorch+.16*(.55-sugar);
		ao*=.37+.63*smoothstep(.221,.305,p.y);
		glow+=vec3(.217,.047,.005)*(1.-smoothstep(.236,.302,p.y))*(.38+.79*pit);
		glaze=.17+.34*sugar;
	}else if(part==15){
		ink*=.23+.63*pit+.46*speck;
		h+=.00092*(pit-.51);
		matte+=.34*(speck-.56);
		float hot=smoothstep(.19,.217,p.y)*(1.-smoothstep(.3,.343,abs(p.z)));
		glow+=vec3(.115,.027,.004)*hot*(.34+.71*pit);
	}else{
		float stain=texture(burnish,vec2(p.x+p.z*.43,p.y)*vec2(11.2,1.37)).r;
		float runs=smoothstep(.742,.864,stain+.12*(pit-.5));
		if(part==4 || part==5){
			// Coffee oils and condensed beads collect at different
			// heights on the two cups and the perforated drip plate.
			float cup=length(vec2(abs(p.x+.17)-.172,p.z-.115));
			if(part==4 && p.y<.19 && p.x<.36){
				float rim=smoothstep(.158,.173,p.y);
				float mark=clamp(.64*runs+.48*rim*pit,.0,.83);
				ink*=mix(vec3(1.),vec3(.36,.146,.044),mark);
				ao*=.39+.61*smoothstep(.087,.111,p.y);
			}
			if(part==5){
				float wet=smoothstep(.71,.86,speck+.09*(pit-.54));
				ink*=mix(vec3(1.),vec3(.57,.294,.157),runs*.69);
				h+=.00036*wet;
				matte-=wet*.16;
				if(p.y>.077 && p.y<.095)ao*=.24+.76*smoothstep(.03,.069,cup);
			}
			glaze=.12;
		}else if(part==6){
			float weave=texture(grain,p.xz*vec2(4.,12.)).r;
			ink*=.57+weave;
			ao*=.32+.68*smoothstep(.067,.12,length(p.xz-vec2(.62,.113)));
		}else if(part==7 || part==8 || part==16 || part==17){
			glaze=part==8?.144:.41;
			if(part==17){
				vec2 coffee=UV*vec2(28.65,33.);
				coffee.x+=.5*mod(floor(coffee.y),2.);
				float phase=vessel_hash(floor(coffee));
				vec2 bean=fract(coffee)-.5+vec2(.12,-.17)*(phase-.5);
				bean.x+=bean.y*(2.*phase-.89);
				float bean_r=length(bean*vec2(1.43,1.));
				float skin=(1.-smoothstep(.14,.57,bean_r))*smoothstep(.0,.079,abs(bean.x+.03*cos(bean.y*10.)));
				ink*=.62+1.04*skin;
				h+=.00074*skin;
			}
		}
		ink*=.69+.43*speck+.086*scar;
		matte+=.19*(speck-.63)+.054*runs;
	}
	if(near>0.)NORMAL=bump(VERTEX,NORMAL,h*near);
	matte=clamp(matte+.089*(1.-near),.13,.94);
	if(metal>.16 || glaze>.0){
		vec3 ray=normalize(reflect(-VIEW,NORMAL)*axes);
		float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
		vec3 light=pass_light(ray,p,matte)*(.54+.63*speck);
		glow+=light*((vec3(.045)+ink*.68)*metal+glaze*(.14+.56*rim))*(1.-matte*.61);
	}
	vec4 bounce=vec4(0.);
	if(beam_count>0){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		mat3 frame=mat3(INV_VIEW_MATRIX);
		bounce=local_return(world,frame*NORMAL,frame*VIEW,ink,metal,matte,ao);
	}
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=matte;
	AO=ao;
	AO_LIGHT_AFFECT=.55;
	EMISSION=(glow+ink*vec3(.127,.083,.041)*(1.-.72*bounce.a))*ao+bounce.rgb;
}
