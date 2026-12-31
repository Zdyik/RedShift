// The support plane subtends half of a vertical bark normal's cosine
// hemisphere and none of an upward-facing one. Limit it to the first few
// centimetres, where neither screen depth nor the broad GI grid fits.
uniform bool root_contact = true;
float root_visibility(float height_m, float facing, float range_m) {
	float hemisphere = clamp(.5-.5*facing,0.,1.);
	float tight = 1.-smoothstep(.001,.037,height_m);
	float soft_gap = 1.-smoothstep(.003,.128,height_m);
	float blocked = hemisphere*(.40*tight+.34*soft_gap);
	return 1.-blocked*(1.-smoothstep(11.,24.,range_m));
}
