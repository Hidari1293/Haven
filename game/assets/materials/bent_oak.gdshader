shader_type spatial;
render_mode cull_disabled;
void fragment(){
 vec2 p=UV;
 float drift = sin(3.7*p.x + 2.3*sin(p.y*12.))+0.45*cos(8.*p.x+8.2*p.y);
 float v=p.y*158.+drift+1.35*sin(10.*p.y+sin(p.x*2.8));
 float fine = 1.-smoothstep(.4,2.4,fwidth(v));
 float g=0.79+0.102*sin(v)+0.088*cos(.38*v+drift)+fine*(0.084*sin(3.2*v+sin(1.2*v))+0.044*sin(v*8.75));
 ALBEDO=vec3(0.135,0.056,0.018)*g;
 ROUGHNESS=0.48-g*0.096;
 CLEARCOAT=0.24;
 CLEARCOAT_ROUGHNESS=0.38;
}
