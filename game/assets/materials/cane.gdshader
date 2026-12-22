shader_type spatial;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
 vec2 p=pos.xy*76.;
 float a=abs(fract(p.x)-.5),b=abs(fract(p.y)-.5);
 float diagonal=abs(fract(p.x+p.y)-.5);
 float shadow=smoothstep(.135,.21,min(a,b))*smoothstep(.06,.14,diagonal);
 float f=smoothstep(.2,1.,length(fwidth(p)));
 ALBEDO=mix(vec3(.54,.25,.09),vec3(.059,.021,.006),mix(shadow,.32,f));
 ROUGHNESS=.78;
}
