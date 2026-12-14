shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment(){
 vec2 p=(UV-vec2(0.5))*2.0;
 float broad=1.0-smoothstep(0.25,1.0,length(p));
 float core=1.0-smoothstep(0.12,0.88,length(p*vec2(1.32,1.12)));
 ALBEDO=vec3(0.025,0.031,0.035);
 ALPHA=clamp(broad*0.18+core*0.31,0.0,0.49);
}
