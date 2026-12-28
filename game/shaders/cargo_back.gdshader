shader_type canvas_item;
render_mode unshaded;

// Copy the player's view before the inventory layer. Its mip chain gives
// defocus without a second world camera or a GPU-to-CPU screenshot.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 frame = vec2(1.);
uniform vec4 hand_rect;
uniform vec2 source;
uniform float inspect = 0.;
uniform float reveal = 0.;
uniform float power = 0.;
uniform float elapsed = 0.;

void fragment() {
	vec2 p = (UV-.5)*frame+.5;
	vec2 xy = p*vec2(1600.,900.);
	float lod = max(0.,2.29 + log2(1./(900.*SCREEN_PIXEL_SIZE.y)))*reveal;
	vec3 world = textureLod(scene,SCREEN_UV,lod).rgb;
	vec3 ink = vec3(.009,.034,.057);
	float lum = dot(world,vec3(.2126,.7152,.0722));
	world = mix(world,lum*vec3(.72,.96,1.10),.42*reveal);
	float sides = .43*smoothstep(.32,.71,p.x);
	float top = .35*(1.-smoothstep(.0,.23,p.y));
	float foot = smoothstep(.63,.88,p.y);
	world *= 1.-.27*smoothstep(.42,.98,lum)*reveal;
	vec3 col = mix(world,ink,reveal*min(.91,.37+sides+top));
	col *= 1.-.25*reveal*dot(p-.5,p-.5);

	// The hand render is premultiplied. Keep the skin and the optics sharp.
	vec2 uv = (xy-hand_rect.xy)/hand_rect.zw;
	vec4 glove = texture(TEXTURE,clamp(uv,vec2(.001),vec2(.999)));
	glove *= smoothstep(0.,.035,uv.x)*(1.-smoothstep(.95,.999,uv.y));
	glove *= step(0.,uv.y)*step(uv.x,1.);
	col = glove.rgb + col*(1.-glove.a);
	col = mix(col,ink,.95*foot*reveal);
	col = mix(col,col*.21+ink*.72,inspect*reveal);

	vec2 d = xy-source;
	float h = -d.y;
	float cone = max(0.,1.-abs(d.x)/max(1.,h*.78+12.));
	float rays = .78+.13*sin(d.x/(abs(h)+32.)*62.+elapsed*.6)+.09*sin(d.x/(abs(h)+7.)*131.-elapsed);
	float beam = cone*cone*rays*smoothstep(-4.,16.,h)*(1.-smoothstep(52.,350.,h));
	float lens = exp(-abs(d.y)*.093-abs(d.x)*.034);
	float bloom = exp(-length(d*vec2(1.,1.52))*.019);
	vec2 center = (xy-vec2(536.,285.))/vec2(290.,225.);
	float haze = exp(-dot(center,center));
	col += vec3(.14,.81,1.)*(beam*.29+lens*.65+bloom*.42+haze*.098)*power;
	COLOR = vec4(col,1.);
}
