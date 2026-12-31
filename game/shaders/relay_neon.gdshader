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
	// For distant blades, integrate four inner regions of this exact atlas
	// cell. Unrestricted coarse mips can mix the neighbouring sign's colour.
	float subpixel=smoothstep(.067,.26,px);
	if(subpixel>0.){
		vec3 mean=vec3(0.);
		float mip=max(0.,floor(log2(min(cell_size.x,cell_size.y)))-3.);
		for(int i=0;i<4;i++){
			vec2 at=vec2(float(i&1),float(i>>1))*.46+.27;
			mean+=textureLod(art,(id+at)/cells,mip).rgb*.25;
		}
		float peak=max(c.r,max(c.g,c.b));
		c=mix(c/(1.+.24*subpixel*peak),mean*1.085,subpixel);
	}
	// Resolve a hot gas column in its coloured glass jacket. The two
	// diffuse returns belong to the sign itself and follow its face;
	// the camera's bloom is applied later. Cap mip footprints inside
	// this tile so a bright neighbour cannot tint a narrow blade.
	float sign_detail=1.-smoothstep(.015,.059,px);
	vec3 halo=vec3(0.);
	if(sign_detail>.0){
		vec2 pad=max(vec2(.038)/aspect,guard);
		vec2 at=(id+clamp(f,pad,1.-pad))/cells;
		float scale=min(cell_size.x,cell_size.y);
		vec3 tube=textureLod(art,at,max(.0,log2(scale*max(px,.009)))).rgb;
		vec3 spill=textureLod(art,at,max(.0,log2(scale*max(px,.029)))).rgb;
		float core=clamp(max(c.r,max(c.g,c.b))-max(tube.r,max(tube.g,tube.b)),.0,1.);
		float front=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
		float transmission=.79+.21*sqrt(front);
		float glass=.81+.44*core;
		halo=(.139*tube+.092*spill)*sign_detail*transmission;
		c*=mix(1.,glass*transmission,sign_detail);
	}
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
	ALBEDO=mix((c+halo)*energy*output_gain*return_light+plate*backing,metal,trim)+vec3(.003,.004,.007);
	ALPHA=mix(plate_alpha,.95,trim);
}
