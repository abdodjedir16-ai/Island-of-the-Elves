shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 blade_color : source_color = vec4(0.19,0.38,0.075,1.0);
uniform float wind_strength = 0.11;
varying float height_factor;
void vertex(){
 height_factor=clamp(VERTEX.y*2.5,0.0,1.0);
 float seed=float(INSTANCE_ID)*0.17+VERTEX.x*4.0+VERTEX.z*2.0;
 float breeze=sin(TIME*1.25+seed)*wind_strength;
 VERTEX.x += breeze*height_factor;
 VERTEX.z += cos(TIME*0.9+seed*0.73)*wind_strength*0.55*height_factor;
}
void fragment(){
 float variation=0.85+0.15*sin(UV.x*31.0+height_factor*9.0);
 ALBEDO=mix(blade_color.rgb*0.4,blade_color.rgb*1.35+vec3(0.06,0.05,0.0),height_factor)*variation;
 BACKLIGHT=vec3(0.15,0.2,0.05);
 ROUGHNESS=0.94;
}
