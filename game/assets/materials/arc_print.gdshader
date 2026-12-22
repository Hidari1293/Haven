shader_type spatial;
uniform bool landscape=false;
void fragment(){
 vec2 p=UV;
 vec3 c=vec3(.84,.683,.46);
 if(landscape){
  for(int i=0;i<8;i++){
   float k=float(i);
   float h=.28+k*.095+.064*sin(p.x*7.+k*1.3)+.046*cos(p.x*12.+k)+.014*sin(p.x*38.+k);
   h+=.009*sin(p.x*91.+k)+.006*sin(p.x*145.+2.*k)+.004*sin(p.x*389.+k);
   if(p.y>h)c=mix(vec3(.39,.25,.132),vec3(.018,.029,.028),k*.127+sin(k*7.)*.2);
  }
  float river=.57-.144*sin((p.y-.64)*16.)-.32*(p.y-.63);
  if(abs(p.x-river)<(.018+.2*(p.y-.64)) && p.y>.64)c=vec3(.56,.406,.26);
  c*=.895+.19*fract(sin(dot(floor(p*vec2(680.,331.)),vec2(23.67,51.14)))*43541.);
  c*=.88+.12*smoothstep(0.,.05,min(min(p.x,1.-p.x),min(p.y,1.-p.y)));
 }else{
  if(length((p-vec2(.76,.17))*vec2(.7,1.))<.24)c=vec3(.39,.121,.041);
  if(p.x<.48+.16*cos(7.*p.y)&& p.y>.12)c=vec3(.243,.099,.061);
  if(p.y>.52+.16*sin(p.x*4.5))c=vec3(.052,.058,.033);
  if(length(p-vec2(.92,.83))<.31)c=vec3(.38,.204,.079);
 }
 ALBEDO=c*(.89+.11*sin(p.x*1300.)*cos(p.y*840.)+.07*sin(p.y*444.));
 ROUGHNESS=.92;
}
