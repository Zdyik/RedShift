// The air in the trade canyon: neon caught in the damp. Rose at street level, violet, then teal under the vault.
// h is metres above the street. thick is the share of the view it fills.
vec3 air_tint(float h, float along){
	float s=.5+.5*sin(along*.011+1.3);
	vec3 low=mix(vec3(.147,.053,.099),vec3(.079,.065,.172),s);
	vec3 mid=vec3(.054,.071,.155);
	vec3 top=mix(vec3(.006,.085,.150),vec3(.018,.052,.165),s);
	vec3 c=h<70.?mix(low,mid,smoothstep(-5.,70.,h)):mix(mid,top,smoothstep(70.,190.,h));
	return mix(vec3(dot(c,vec3(.3,.5,.2))),c,.70);
}
// Keep shop signs intact up close. Compress the contrast of later blocks
// more strongly than the final stretch up to the vault.
float air_thick(float dist){
	return .18*smoothstep(21.,158.,dist)+.53*(1.-exp(-max(dist-61.,0.)/641.));
}

// Industrial glazing and brickwork must retreat together on the daylight
// decks. These are effective indoor extinction lengths, not outdoor weather.
// Leave the foreground, sky, cockpit, signs and playable interiors untouched.
float terrace_transmission(float metres){
	// One extinction curve across all three representations. Avoid
	// adding a bright grey pedestal to every layer of unlit windows.
	return .13+.87*exp2(-max(0.,metres-32.)/486.);
}
vec3 terrace_scatter(float transmission){
	return vec3(.063,.091,.124)*(1.-transmission);
}
