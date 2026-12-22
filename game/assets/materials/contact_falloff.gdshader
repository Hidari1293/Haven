shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment(){
 vec2 r=abs(UV*2.-1.);
 float d=pow(pow(r.x,3.)+pow(r.y,3.),1./3.);
 ALBEDO=vec3(.014,.005,.002);
 ALPHA=.54*(1.-smoothstep(.25,1.,d));
}
