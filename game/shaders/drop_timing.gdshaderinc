#ifndef REDSHIFT_DROP_TIMING
#define REDSHIFT_DROP_TIMING
const float PINCH = .066;
const float TIP_Y = .021;
const float TIP_V = .334;
const float TIP_RETURN = PINCH+(TIP_V+sqrt(TIP_V*TIP_V+19.62*TIP_Y))/9.81;

vec2 drop_lean(float seed){
	return .085*vec2(cos(seed*TAU),sin(seed*TAU));
}

float rain_scale(float size){ return .28+.72*size; }
#endif
