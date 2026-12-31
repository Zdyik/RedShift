// The row and column of the opening in a 4 x 4 elevation, not the
// paint index of the building mesh. Shared by the room and the solid sill.
vec2 jing_origin(float house,int side) {
	// Match the original packed axial normal once, in the vertex stage.
	// An interpolated normal can otherwise select the neighbouring row.
	float n=1./65535.;
	float dir=side==0 ? 11.-3.*n : (side==1 ? 3.-11.*n : (side==2 ? -11. : -3.-11.*n));
	return floor(4.*hash22(vec2(house*61.7,dir)));
}

int jing_tile(vec2 cell) {
	ivec2 p=ivec2(mod(floor(cell),4.));
	return p.y*4+p.x;
}

// Plain paper houses slide one of the inner two shutters over an outer
// leaf. The room shader and the solid sash must agree on the open quarter.
float jing_slide(int k) {
	if (k==1 || k==4 || k==9 || k==11) return -1.;
	if (k==3 || k==6 || k==12 || k==14) return 1.;
	return .0;
}

bool jing_folded(float layer,int k) {
	if (layer==2.) return k==1 || k==3 || k==4 || k==6 || k==10 || k==12 || k==15;
	if (layer==1.) return k==1 || k==3 || k==4 || k==6 || k==9 || k==11 || k==12 || k==14;
	return false;
}

// Visible gap between the inner stiles of the original photograph.
// The leaf at ink 3 is only half open. The lower two rows break parity.
vec4 jing_gap(float layer,int k) {
	if ((layer==1. || layer==2.) && !jing_folded(layer,k)) return vec4(.0);
	if (layer==2.) {
		if (k==3) return vec4(.493,.733,.232,.66);
		if (k==15) return vec4(.272,.698,.23,.682);
		if (k==4) return vec4(.301,.727,.23,.672);
		return vec4(.294,.706,.23,.676);
	}
	if (layer==1.) return vec4(.312,.686,.225,.695);
	if (layer==0. && k==11) return vec4(.244,.358,.509,.694);
	if (layer==3. && (k==6 || k==12)) return vec4(.573,.692,.501,.637);
	return vec4(0.);
}

// Keep stock on its original sill and vary its position with the household.
vec3 jing_stock(float layer,int k) {
	if (!jing_folded(layer,k)) return vec3(.0);
	if (layer==2.) {
		if (k==3 || k==12) return vec3(.0,1.,float(k==12));
		return vec3(1.,.0,float(k==1 || k==10 || k==15));
	}
	if (layer==1.) return vec3(float(k==3 || k==9),float(k==4 || k==11 || k==12),float(k==9));
	return vec3(.0);
}
