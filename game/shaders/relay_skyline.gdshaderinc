#include "res://shaders/window_coverage.gdshaderinc"

// Address is the same low three bits in the storey and massing proxies.
// One transfer slab supports the service storey and one the retail podium.
bool transfer_storey(float level,float floors,float address){
	return (level==1. && floors>=6.) ||
		(floors>9. && level>=2. && level<floors-2. && mod(level+1.+mod(address,4.),6.)<1.);
}

// Both the streamed floor and its single-box skyline replacement use
// the same address space. Neither world motion nor MultiMesh order can
// change the rooms' occupants. Metres run from the left bottom of the wall.
void skyline_wall(vec2 uv,vec2 span,vec2 pixel,float style,float address,float aspect,
		out vec3 base,out vec3 glow,out float rough,out float spec){
	vec2 cells=vec2(max(1.,round(span.x/3.34)),round(span.y/3.8));
	vec2 grid=uv*cells/span;
	vec2 px=max(vec2(.0001),pixel*cells/span);
	float level=floor(grid.y);
	float seed=address*7.+aspect*3.+style;
	float plant=float(cells.y>9. && level>=3. && level<cells.y-1. && mod(level+mod(address,4.),6.)<1.);
	float service=mix(plant,1./6.,smoothstep(.2,.66,px.y)*step(9.5,cells.y));
	float readable=1.-smoothstep(.21,.72,px.y);
	float transfer=float(transfer_storey(level,cells.y,address))*readable;
	float crown=float(level==cells.y-1. && level>0.)*readable;
	float shop=float(level==0.)*readable;
	vec2 margin=vec2(.067,.14);
	vec3 stone=vec3(.042,.071,.096);
	if(style==0.) {margin=vec2(.162,.251);stone=vec3(.201,.067,.039);}
	else if(style==1.) {margin=vec2(.135,.252);stone=vec3(.128,.059,.043);}
	else if(style==2.) {margin=vec2(.228,.117);stone=vec3(.374,.256,.149);}
	else if(style==4.) {margin=vec2(.194,.221);stone=vec3(.335,.308,.269);}
	else if(style==5.) {margin=vec2(.105,.186);stone=vec3(.044,.081,.083);}
	margin=mix(margin,vec2(.059,.327),service);
	margin.y=mix(margin.y,.226,transfer);
	margin.y=mix(margin.y,.102,shop);
	vec2 coverage=window_coverage(grid,margin,px);
	float glass=coverage.x*coverage.y;
	vec2 cell=hash22(floor(grid)+seed);
	vec2 activity=vec2(.36,.52);
	float unit=vnoise2(grid*activity+seed);
	float size=max(px.x,px.y);
	float blur=smoothstep(.105,.5,size);
	float district=mix(unit,.5,smoothstep(.86,2.6,size));
	float lit=mix(smoothstep(.48,.84,.68*cell.x+.32*unit),.16+.29*district,blur);
	// One fitting family per riser. Vary the number of active suites,
	// rather than interleaving saturated warm/cold panes in one flat.
	float wire=hash11(address*2.31+style*7.);
	vec3 tint=mix(vec3(1.,.73,.49),vec3(.59,.77,1.),.58*wire+.42*mix(cell.y,.54,blur));
	tint=mix(tint,vec3(.48,.67,.82),service);
	tint=mix(tint,vec3(1.,.728,.452),shop*.77);
	lit=mix(lit,.53,shop*.69);
	lit*=1.-.31*transfer+.21*crown;
	float elevation=clamp(uv.y/span.y,0.,1.);
	// Retain the recess below each slab even past the last shadow split.
	float ledge=1.-window_coverage(grid,vec2(0.,.048),px).y;
	float canyon=mix(.66,1.,smoothstep(0.,.84,elevation));
	stone*=mix(.44,.66,hash11(seed+8.))*canyon*(.88+.17*district);
	stone=mix(stone,vec3(.043,.054,.064),service*.64);
	stone=mix(stone,vec3(.048,.058,.061),transfer*.56);
	stone*=1.+.27*crown;
	base=mix(stone,vec3(.008,.018,.028),glass)*(1.-.47*ledge);
	vec3 sky=vec3(.008,.015,.024)*(.58+.81*elevation);
	glow=mix(stone*.052,sky+tint*lit*(.086-.053*service),glass)*(1.-.62*ledge);
	rough=mix(.765,.39+.16*blur,glass);
	spec=mix(.205,.256,glass)*(1.-.33*blur);
}
