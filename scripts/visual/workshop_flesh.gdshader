shader_type spatial;
render_mode cull_disabled;
uniform vec4 pigment : source_color;
uniform float wet;
uniform float pulse;
uniform float glow;
uniform float swallow;
uniform float gape;
uniform float emergence = 1.;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){
	p=VERTEX;
	float beat=sin(TIME*2.4+VERTEX.x*.7+VERTEX.y)*.65+sin(TIME*4.8+VERTEX.x*1.4+VERTEX.y*2.)*.35;
	// A shared contraction keeps teeth, gums and strands together.
	if(p.z < -5.9){
		float center=abs(p.x)<3.0 ? 0. : sign(p.x)*6.;
		vec2 local=p.xy-vec2(center, 2.54);
		float ring=1.-smoothstep(1.35,2.45,length(local*vec2(.78,1.)));
		float twitch=.027*sin(TIME*1.85+center)-swallow*.21+gape*.52;
		VERTEX.xy+=local*ring*twitch;
		VERTEX.z+=ring*swallow*.18;
	}
	float tug=1.-smoothstep(.25,1.8,length(p-vec3(-6.5,1.2,7.6)));
	VERTEX.xy-=(p.xy-vec2(-6.5,1.2))*tug*.33*swallow;
	VERTEX+=NORMAL*beat*pulse*.013*smoothstep(.05,.44,VERTEX.y);
}
void fragment(){
	vec2 q=vec2(p.x+p.z*.71,p.y+p.z*.39);
	float field=texture(grain,q*.19).r;
	if(emergence<1. && field>emergence){discard;}
	float detail=texture(grain,q*2.3).r;
	float pores=texture(grain,q*8.).r;
	float strand=sin((p.y+.63*p.x+.37*p.z)*112.+detail*11.+field*29.);
	float cut=1.-smoothstep(.0,.09,abs(detail+.25*field-.62));
	vec3 skin=pigment.rgb*(.52+.86*field+.37*pores+.11*strand);
	skin=mix(skin,skin*vec3(.48,.19,.33),cut*.67*pulse);
	ALBEDO=skin;
	ROUGHNESS=clamp(wet+.21*(pores-.5)+.085*strand,.16,.73);
	SPECULAR=.49;
	NORMAL=normalize(NORMAL+vec3(detail-.5,pores-.5,strand*.2)*.32);
	EMISSION=skin*(glow+.21*swallow)*(.84+.16*sin(TIME*2.7+p.x));
}
