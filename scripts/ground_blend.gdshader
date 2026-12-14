shader_type spatial;
render_mode cull_disabled;
uniform sampler2D soil_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 float variation=noise2(p/19.0)*0.65+noise2(p/4.0)*0.35;
 vec3 soil=texture(soil_tex,p/4.5).rgb*vec3(0.91,0.87,0.78);
 vec3 grass=texture(grass_tex,p/3.2).rgb*vec3(0.88,0.94,0.75);
 ALBEDO=mix(soil,grass,smoothstep(0.34,0.72,variation));
 ALBEDO*=0.85+0.24*noise2(p/27.0);
 ROUGHNESS=0.95;
}
