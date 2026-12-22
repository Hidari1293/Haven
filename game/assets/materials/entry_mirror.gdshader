shader_type spatial;
render_mode unshaded, fog_disabled;
uniform sampler2D view_map : source_color, filter_linear;
void fragment(){
 vec2 p=(UV-.5)*vec2(.98,1.48);
 p=mat2(vec2(.993,-.117),vec2(.117,.993))*p;
 if(length(p/vec2(.378,.677))>1.)discard;
 vec2 sample_uv=vec2(1.-UV.x,UV.y);
 ALBEDO=texture(view_map,sample_uv).rgb*vec3(.72,.68,.61)+vec3(.017,.014,.012);
}
