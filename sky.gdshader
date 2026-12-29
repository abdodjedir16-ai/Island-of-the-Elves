shader_type sky;
uniform float sun_h; uniform vec3 sun_dir; uniform float storm;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float stars(vec3 d,float scale,float limit){
	vec3 p=d*scale; vec3 c=floor(p); float h=hash(c);
	float tw=.7+.3*sin(TIME*2.0+h*90.0);
	return step(limit,h)*smoothstep(.5,.05,length(fract(p)-.5))*tw;
}
void sky(){
	float up=max(EYEDIR.y,0.0);
	float day=smoothstep(-0.12,0.3,sun_h);
	float night=1.0-day;
	float dusk=1.0-smoothstep(0.0,0.35,abs(sun_h));
	vec3 dc=mix(vec3(.6,.74,.9),vec3(.16,.38,.78),pow(up,.45));
	dc=mix(dc,vec3(.05,.17,.52),pow(up,2.0));
	vec3 c=mix(mix(vec3(.016,.028,.065),vec3(.002,.004,.018),up),dc,day);
	float sd=max(dot(EYEDIR,sun_dir),0.0);
	c+=vec3(1.0,.38,.1)*dusk*pow(1.0-up,4.0)*(.25+.75*sd)*.8;
	c+=vec3(.75,.2,.35)*dusk*pow(1.0-up,9.0)*.4;
	c+=vec3(1.0,.9,.65)*(smoothstep(.9993,.9996,sd)*2.5+pow(sd,200.0)*.3+pow(sd,10.0)*.1)*day;
	float band=1.0-smoothstep(0.0,.45,abs(dot(EYEDIR,normalize(vec3(.6,.35,-.7)))));
	float dust=texture(noise,EYEDIR.xz*1.7+EYEDIR.y).r;
	float high=smoothstep(0.0,.2,EYEDIR.y);
	c+=mix(vec3(.025,.03,.065),vec3(.065,.045,.06),dust)*band*smoothstep(.3,.75,dust)*night*high;
	float s=stars(EYEDIR,90.0,.98)+stars(EYEDIR,190.0,.972)*.7+stars(EYEDIR,320.0,.95-band*.08)*.6;
	c+=mix(vec3(.7,.8,1.0),vec3(1.0,.85,.65),hash(floor(EYEDIR*90.0)))*s*night*high;
	vec3 md=normalize(vec3(-sun_dir.x,max(-sun_dir.y,.35),-sun_dir.z));
	float m=dot(EYEDIR,md);
	float disc=smoothstep(.99885,.99905,m);
	vec3 rx=normalize(cross(md,vec3(0.0,1.0,0.0))); vec3 ry=cross(rx,md);
	vec2 mu=vec2(dot(EYEDIR,rx),dot(EYEDIR,ry))/.046;
	float crater=texture(noise,mu*.45+.3).r*.6+texture(noise,mu*1.3).r*.4;
	float limb=sqrt(clamp(1.0-dot(mu,mu),0.0,1.0));
	c=mix(c,vec3(1.0,.98,.92)*(.35+.9*crater)*(.55+.55*limb),disc*night);
	c+=vec3(.35,.45,.75)*(pow(max(m,0.0),900.0)*.45+pow(max(m,0.0),40.0)*.12)*night*(1.0-disc);
	if(EYEDIR.y>0.0){
		vec2 uv=EYEDIR.xz/(EYEDIR.y+.18)*.22+TIME*vec2(.003,.0015);
		float n=texture(noise,uv).r*.6+texture(noise,uv*3.1).r*.3+texture(noise,uv*9.0).r*.1;
		float cl=smoothstep(.52-storm*.25,.78-storm*.2,n)*smoothstep(0.0,.12,EYEDIR.y);
		float shade=texture(noise,uv+sun_dir.xz*.03).r;
		vec3 cc=mix(vec3(.02,.028,.055),mix(vec3(1.0,.98,.96),vec3(.38,.42,.5),storm),day)*(1.15-shade*.5);
		cc+=vec3(.9,.4,.2)*dusk*.45;
		c=mix(c,cc,cl*mix(.6,.93,max(day,storm))*(1.0-disc*night*.8));
	}
	COLOR=c;
}
