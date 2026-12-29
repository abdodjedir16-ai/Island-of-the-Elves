shader_type spatial;
render_mode blend_mix, cull_disabled;
uniform sampler2D waves : hint_normal, repeat_enable;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform float wave_height = 0.12;
uniform vec3 player_pos;
uniform float ripple;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
// slope of one travelling wave
vec2 swell(vec2 p,vec2 d,float len,float amp){
	float k=6.2831/len;
	return d*cos(dot(p,d)*k-TIME*sqrt(9.8*k))*amp;
}
void fragment(){
	vec2 p=wp.xz;
	float depth=max(0.0,(texture(heights,(p+903.0)/1806.0).r-0.5)*6.0);
	vec2 a=texture(waves,p*0.09+TIME*vec2(0.022,0.014)).xy-0.5;
	vec2 b=texture(waves,p*0.23-TIME*vec2(0.031,0.027)).xy-0.5;
	vec2 s=swell(p,normalize(vec2(1.0,0.35)),11.0,0.09)+swell(p,normalize(vec2(0.6,-0.8)),6.3,0.07)+swell(p,normalize(vec2(-0.2,1.0)),3.1,0.05);
	float far=1.0/(1.0+length(VERTEX)*0.012);
	vec2 n=s*far+(a*0.55+b*0.35)*mix(0.35,1.0,far);
	vec2 dp=p-player_pos.xz; float dl=length(dp);
	float ring=sin(dl*9.0-TIME*7.0)*exp(-dl*0.7)*ripple;
	n+=dp/max(dl,0.01)*ring*0.6;
	NORMAL=normalize((VIEW_MATRIX*vec4(n.x,1.0,n.y,0.0)).xyz);
	float fres=0.03+0.97*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),5.0);
	float deep=1.0-exp(-depth*0.55);
	vec3 body=mix(vec3(0.09,0.30,0.24),vec3(0.004,0.045,0.085),deep);
	float lace=texture(waves,p*0.6+a*0.4+TIME*0.03).x;
	float shore=1.0-smoothstep(0.0,0.7,depth);
	float foam=shore*smoothstep(0.45,0.62,lace+0.18*sin(depth*13.0-TIME*2.0));
	foam=clamp(foam+max(ring,0.0)*0.4,0.0,1.0);
	ALBEDO=mix(mix(body,vec3(0.30,0.45,0.58),fres*0.8),vec3(0.75,0.8,0.82),foam);
	ALPHA=clamp(mix(0.25,0.93,deep)+fres*0.4+foam*0.5,0.0,0.96);
	ROUGHNESS=mix(0.08,0.8,foam); SPECULAR=0.6; METALLIC=0.1;
}
