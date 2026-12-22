shader_type spatial;
varying vec3 point;
uniform sampler2D screen_tex:hint_screen_texture,repeat_disable,filter_linear_mipmap;
void vertex(){point=VERTEX;}
void fragment(){
 float flute=sin(point.x*314.);
 vec3 scene=textureLod(screen_tex,SCREEN_UV+vec2(.0031*flute,0.),3.45).rgb;
 NORMAL=normalize(NORMAL+vec3(flute*.18,0.,0.));
 ALBEDO=vec3(.066,.04,.023);
 EMISSION=scene*vec3(.46,.42,.36);
 ALPHA=.91;
 ROUGHNESS=.27;
 METALLIC=.34;
}
