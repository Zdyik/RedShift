// Join non-tileable swatches in part space. Suppress the mirrored edges of
// the first cut with a second, slightly skewed cut on a different repeat.
// Keep the mip footprint continuous through folds and retain grain direction.
uniform sampler2D fir_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D bronze_face : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

vec3 workshop_sample(sampler2D sheet, vec2 p) {
	vec2 q = vec2(1.373*p.x+.173*p.y, .831*p.y-.039*p.x)+vec2(.371,.618);
	vec2 a = 1.-abs(mod(p,2.)-1.);
	vec2 b = 1.-abs(mod(q,2.)-1.);
	vec2 margin = min(a,1.-a);
	float blend = .18+.72*(1.-smoothstep(.0,.19,min(margin.x,margin.y)));
	vec2 da = 1.-2.*mod(floor(p),2.);
	vec2 db = 1.-2.*mod(floor(q),2.);
	vec3 first = textureGrad(sheet,a,dFdx(p)*da,dFdy(p)*da).rgb;
	vec3 other = textureGrad(sheet,b,dFdx(q)*db,dFdy(q)*db).rgb;
	// The coarsest mip carries the swatch's mean reflectance. Preserve
	// the different paint recipes of the cities as well as local colour.
	vec3 average = textureLod(sheet,vec2(.5),12.).rgb;
	return clamp((mix(first,other,blend)+.012)/(average+.012)-1.,vec3(-.81),vec3(1.43));
}

// Along-grain distance first, across-grain second. Dark, porous fibres
// retain dirt and scatter glints more widely than the burnished ridges.
void fir_cut(vec2 metric, float amount, inout vec3 color, inout float rough, inout float relief) {
	vec3 wood = workshop_sample(fir_face,metric*vec2(.348,.756));
	float ridge = dot(wood,vec3(.44,.48,.08));
	color *= 1.+amount*(.47*ridge+.43*wood);
	rough = clamp(rough-amount*.136*ridge,.235,.98);
	relief += .00136*amount*ridge;
}

// Distinguish the green crust from worn, warm metal in the same casting.
void bronze_skin(vec2 st, float rub, float amount, inout vec3 color,
		inout float rough, inout float metal, inout float relief) {
	vec3 scale = workshop_sample(bronze_face,st);
	float oxide = clamp(.83*(scale.g-scale.r)+.32*(scale.b-scale.r),-.67,.88);
	float crust = max(oxide,0.)*(1.-.73*rub);
	float oxide_depth = dot(scale,vec3(.24,.65,.11));
	color *= 1.+amount*(.27*oxide_depth+.31*scale);
	color = mix(color,vec3(.023,.113,.084)*(.94+.58*oxide_depth),crust*amount);
	rough = clamp(rough+amount*(.24*oxide-.06*oxide_depth),.19,.95);
	metal = clamp(metal-.56*oxide*amount,.04,.92);
	relief += amount*(.0007*oxide_depth+.00044*crust);
}
