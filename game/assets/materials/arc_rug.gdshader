shader_type spatial;
render_mode cull_disabled;
void fragment(){
 vec2 p=(UV-.5)*2.0;
 float a=atan(p.y,p.x);
 float d=pow(pow(abs(p.x),3.2)+pow(abs(p.y),3.2),.3125)+.045*sin(a*5.)+.025*cos(9.*a);
 if(d>.943) discard;
 float contour=d+.058*cos(a*4.)+.025*sin(12.*p.x+5.*p.y);
 float line=min(abs(contour-.79),abs(contour-.815)*1.9);
 float tuft=.89+.09*smoothstep(.49,.503,contour)+.06*sin(19.*contour);
 float thread=fract(sin(dot(floor(UV*1230.),vec2(41.,25.)))*41413.35);
 ALBEDO=mix(vec3(.65,.478,.323),vec3(.342,.194,.097),1.-smoothstep(.003,.009,line))*tuft*(.79+.34*thread);
 ROUGHNESS=.98;
}
