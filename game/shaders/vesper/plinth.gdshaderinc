// At street height a ceramic flood course, folded bead and drain slots
// protect the panel feet. Local coordinates keep cuts fixed at the returns.
uniform sampler2D plinth_stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D masonry_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D masonry_ao : filter_linear_mipmap, repeat_enable;
void street_plinth(vec2 m, float age, float px, vec3 u, vec3 v, inout vec3 base,
		inout float rough, inout float metal, inout vec3 normal){
	float fade = (1.-smoothstep(.015,.08,px))*(1.-smoothstep(3.54,4.6,m.y));
	if(fade<=.001) return;
	vec2 course = vec2(m.x/1.24,m.y/.392);
	float batch = fract(dot(floor(course),vec2(.621,.381))+age);
	vec2 uv = vec2(m.x,-m.y)*.68+vec2(age*.8,batch*.31);
	vec3 calcite = texture(plinth_stone,uv).rgb;
	float cavities = 1.-texture(masonry_ao,uv).r;
	vec2 relief = texture(masonry_n,uv).rg*2.-1.;
	vec2 d = (.5-abs(fract(course)-.5))*vec2(1.24,.392);
	float mortar = 1.-smoothstep(.003,.011+.43*px,min(d.x,d.y));
	float shoe = 1.-smoothstep(.761,.794,m.y);
	float lip = 1.-smoothstep(.009,.021+.5*px,abs(m.y-.781));
	float salt = smoothstep(.08,.23,calcite.g)*(1.-smoothstep(.08,.47,m.y));
	float slot = 1.-smoothstep(.041,.057+.5*px,abs(fract(m.x/.62)-.5));
	slot *= 1.-smoothstep(.012,.018+.5*px,abs(m.y-.728));
	vec3 clinker = calcite*vec3(.31,.388,.464)*(.54+.65*batch+.26*salt);
	clinker *= (1.-.68*mortar)*(1.-.89*slot);
	// Water creeping down from a sill follows a break in the folded return.
	float run = abs(fract(m.x/1.24+.012*relief.x)-.068);
	float stain = (1.-smoothstep(.012,.09+.04*batch,run))*(1.-smoothstep(.77,2.85,m.y));
	vec3 wall = base*(.8+1.25*calcite.g);
	wall = mix(wall,wall*.49+vec3(.034,.015,.008),stain*age);
	base = mix(base,mix(mix(wall,clinker,shoe),vec3(.142,.162,.174)*(.57+calcite*2.),lip),fade);
	rough = mix(rough,.49+.42*calcite.g-.18*lip,fade*max(shoe,.64*stain));
	metal = mix(metal,.045+.68*lip,fade*max(shoe,lip));
	// Accumulated moisture follows mortar joints and pores. It wicks
	// farther up the absorbent masonry than up the metal flashing.
	float wick = 1.-smoothstep(.014,.095+.15*cavities+.076*mortar+.031*age,m.y);
	float bead = 1.-smoothstep(.0,.016+px,m.y);
	base *= 1.-fade*(.25*wick+.27*bead+.32*cavities*shoe);
	rough = mix(rough,.33,fade*wick*(1.-.53*mortar));
	vec2 roll = (1.-smoothstep(vec2(.0),vec2(.016+px*.47),d))*sign(fract(course)-.5)*shoe;
	vec2 ripple = fade*(relief*(.16+.27*shoe)+roll*.27+vec2(0.,lip*.41*sign(m.y-.781)));
	normal = normalize(normal+u*ripple.x+v*ripple.y);
}
