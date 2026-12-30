// Fired kitchen tiles. The rim is formed in the batched mesh. The glaze
// thins over its crest and settles in the hollow just inside it.
void supper_glaze(vec2 q,vec2 uv,float margin,float seed,inout vec3 c,
		inout float rough,inout float ao,inout float bump){
	float px=max(.0001,length(fwidth(uv)));
	float local=1.-smoothstep(.003,.017,px);
	vec2 cut=uv+vec2(seed,seed*5.);
	float flux=vnoise2(cut*24.);
	float streak=vnoise2(cut*vec2(103.,21.));
	float grit=vnoise2(cut*337.);
	float pore=smoothstep(.72,.93,grit)*local;
	float rim=1.-smoothstep(.001,.004+px,margin);
	float pool=1.-smoothstep(.001,.006+px,abs(margin-.006-.003*flux));
	float shade=1.-smoothstep(.9,1.035,q.y);
	float sink=1.-smoothstep(.15,.6,abs(q.x+.88));
	float deposits=pore*sink*(1.-smoothstep(.99,1.39,q.y));
	float film=(1.-smoothstep(.36,.99,abs(q.x-1.51)))*smoothstep(.4,.78,streak);
	c*=.736+.312*flux+.128*streak-.36*pore;
	c*=1.-.17*shade-.35*rim;
	c*=mix(vec3(1.),vec3(.65,.79,.78),pool*.76);
	c=mix(c,vec3(.69,.653,.56),deposits*.42);
	rough=.17+.114*flux+.13*film+.22*pore+.04*streak+.11*rim;
	ao=1.-.27*shade-.26*rim;
	bump=.0015*(flux-.5)+.00045*(streak-.5)-.00029*pore-.0013*pool;
}
