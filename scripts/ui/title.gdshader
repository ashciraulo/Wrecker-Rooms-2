shader_type canvas_item;

// A loose connection in the fluorescent and two pools of headlight spill.
void fragment(){
	vec3 ink=texture(TEXTURE,UV).rgb;
	vec2 p=UV*vec2(1.7778,1.);
	float tick=floor(TIME*16.);
	float noise=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233))+tick)*43758.5);
	float ballast=step(.92,fract(sin(tick*71.7)*1337.))*step(.6,sin(TIME*1.33));
	float lamp=exp(-length((p-vec2(1.6,.16))*vec2(4.,7.)));
	float glow=exp(-16.*distance(p,vec2(.813,.65)))+exp(-14.*distance(p,vec2(1.32,.597)));
	float pulse=.67+.25*sin(TIME*3.14)+.08*sin(TIME*9.43);
	ink*=1.-ballast*lamp*.94;
	ink+=vec3(1.,.53,.16)*(glow*pulse+.26*lamp*(1.-ballast));
	COLOR=vec4(ink+.038*(noise-.5),1.);
}
