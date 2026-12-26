// Neon: glass tube signs on smoked plates, one cell of a sheet per quad. UV2.x is a seed for its ballast.
// The plate darkens what is behind it, so the sign reads against a bright wall.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cells = vec2(1.);
uniform float energy = 1.8;
uniform float plate_alpha = .62;
varying float seed;
void vertex(){ seed=UV2.x; }
void fragment(){
	vec2 g=UV*cells;
	vec2 id=clamp(floor(g-1e-5),vec2(0.),cells-1.);
	vec2 f=g-id;
	vec2 dx=dFdx(UV),dy=dFdy(UV);
	if(!FRONT_FACING){f.x=1.-f.x;dx.x=-dx.x;dy.x=-dy.x;}
	// Keep the anisotropic footprint in this sign, including at oblique
	// angles. Distances below are measured in fractions of the short side.
	vec2 cell_size=vec2(textureSize(art,0))/cells;
	vec2 aspect=cell_size/min(cell_size.x,cell_size.y);
	vec2 grad=(abs(dx)+abs(dy))*cells;
	float px=max(.0001,max(grad.x*aspect.x,grad.y*aspect.y));
	float shrink=min(1.,.079/px);
	vec2 guard=max(1.5/cell_size,grad*shrink*.81);
	vec3 c=textureGrad(art,(id+clamp(f,guard,1.-guard))/cells,dx*shrink,dy*shrink).rgb;
	vec2 clearance=min(f,1.-f)*aspect;
	float edge=min(clearance.x,clearance.y);
	float aa=px*.43;
	float trim=(1.-smoothstep(.019,.024+aa,edge))*min(1.,.047/px);
	float lip=(1.-smoothstep(.002,.006+aa,abs(edge-.022)))*min(1.,.011/px);
	float pin=(1.-smoothstep(.005,.009+aa,length(clearance-.013)))*min(1.,.017/px);
	// Steel tray, recessed luminous face and supporting strips. Keep the
	// type bright while the blank smoked backing picks up the structure.
	float light=max(c.r,max(c.g,c.b));
	float backing=1.-smoothstep(.035,.29,light);
	vec2 grid=abs(fract(f*aspect*3.+.5)-.5)/3.;
	float join=(1.-smoothstep(.001,.003+aa,min(grid.x,grid.y)))*min(1.,.006/px);
	float return_light=.77+.23*smoothstep(.006,.094,edge);
	vec3 plate=vec3(.014,.022,.032)*(.41+.53*(1.-f.y))*(1.-.74*join);
	vec3 metal=vec3(.031,.048,.065)+vec3(.15,.18,.205)*(lip+pin*.7);
	// A stable ballast per sign keeps text steady across frame rates.
	float output_gain=.90+.087*fract(seed*7.31+.42);
	ALBEDO=mix(c*energy*output_gain*return_light+plate*backing,metal,trim)+vec3(.003,.004,.007);
	ALPHA=mix(plate_alpha,.95,trim);
}
