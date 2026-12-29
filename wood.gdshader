shader_type spatial;
uniform vec3 base : source_color = vec3(0.3, 0.2, 0.12);
varying vec3 p;
float h(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void vertex(){p=VERTEX;}
void fragment(){
	float a=n(vec2((p.x+p.z)*22.,p.y*3.)), b=n(vec2((p.x-p.z)*7.,p.y*1.2));
	ALBEDO=base*(.45+.6*a+.35*b);
	ROUGHNESS=.95; SPECULAR=.1;
}
