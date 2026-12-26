// Arc length and axial offset from the market centre, in metres. One
// coverage lookup serves the streaks, puddles and reflected signs.
uniform sampler2D street_canopy : hint_default_black, filter_linear_mipmap, repeat_disable;
vec2 market_roof(vec2 deck,float lod){
	vec2 uv=deck/vec2(256.,128.)+.5;
	return textureLod(street_canopy,uv,lod).rg;
}
float market_extent(vec2 deck){
	return 1.-smoothstep(122.,127.,max(abs(deck.x),abs(deck.y)*2.));
}
