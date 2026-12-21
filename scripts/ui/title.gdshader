shader_type canvas_item;
uniform sampler2D screen: hint_screen_texture,filter_nearest;
void fragment(){
	vec2 p=SCREEN_UV;
	vec3 c=texture(screen,p).rgb;
	float grit=fract(sin(dot(floor(FRAGCOORD.xy),vec2(38.5,47.2))+floor(TIME*12.))*7491.);
	c*=.11+.93*smoothstep(.17,.68,p.x);
	c*=1.1-.82*dot(p-.5,p-.5);
	c*=.91+.09*sin(FRAGCOORD.y*3.14);
	COLOR=vec4(c+vec3(.019,.011,.008)+.055*(grit-.5),1.);
}
