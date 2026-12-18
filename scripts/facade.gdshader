shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D surface_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 wall_tint : source_color = vec4(0.72,0.68,0.61,1.0);
uniform vec4 glass_tint : source_color = vec4(0.14,0.21,0.25,1.0);
uniform float architecture = 0.0;
uniform float night_amount : hint_range(0.0,1.0) = 0.0;

float hash2(vec2 v) {
	return fract(sin(dot(v, vec2(127.1,311.7))) * 43758.5453);
}
varying vec3 world_pos;
varying vec4 source_tint;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;source_tint=COLOR;}
void fragment() {
	vec2 bay = fract(UV);
	vec2 cell = floor(UV);
	float random = hash2(cell + floor(world_pos.xz/7.0));
	vec3 plaster = texture(surface_tex,UV2 / 3.2).rgb;
	vec3 base = plaster * wall_tint.rgb * source_tint.rgb;
	float pattern = floor(source_tint.a * 4.0 + 0.5);
	base *= 0.86 + 0.14 * sin(world_pos.x * 0.09 + world_pos.z * 0.13);
	float variation=hash2(floor(world_pos.xz/14.0));
	base=mix(base,base*vec3(1.17,0.92,0.76),smoothstep(0.65,0.98,variation)*0.36);
	base=mix(base,base*vec3(0.83,1.05,1.10),(1.0-smoothstep(0.0,0.15,variation))*0.27);
	float weathering=plaster.r;
	base *= 0.89+0.20*weathering;
	base = mix(base,base*vec3(0.78,0.81,0.75),0.45*(1.0-smoothstep(0.0,1.4,UV2.y)));
	float edge = smoothstep(0.0,0.08,bay.x) * smoothstep(0.0,0.08,1.0-bay.x);
	float opening = smoothstep(0.19,0.22,bay.x) * (1.0-smoothstep(0.78,0.81,bay.x))
		* smoothstep(0.30,0.34,bay.y) * (1.0-smoothstep(0.79,0.82,bay.y));
	float frame = smoothstep(0.16,0.19,bay.x) * (1.0-smoothstep(0.81,0.84,bay.x))
		* smoothstep(0.27,0.30,bay.y) * (1.0-smoothstep(0.82,0.85,bay.y));
	if (architecture > 0.5 && architecture < 1.5) {
		opening = smoothstep(0.04,0.065,bay.x)*(1.0-smoothstep(0.935,0.96,bay.x))*smoothstep(0.04,0.07,bay.y)*(1.0-smoothstep(0.93,0.96,bay.y));
		frame = 1.0;
	} else if (architecture > 1.5 && architecture < 2.5 && UV2.y < 3.1) {
		opening = smoothstep(0.07,0.10,bay.x)*(1.0-smoothstep(0.9,0.93,bay.x))*smoothstep(0.08,0.10,bay.y)*(1.0-smoothstep(0.83,0.86,bay.y));
		frame = 1.0;
	} else if (architecture > 2.5) {
		opening *= 0.18 * step(0.72,bay.y);
		frame *= 0.25;
		base *= 0.80+0.20*sin(UV2.x*17.0);
	}
	float building_variant=hash2(floor(world_pos.xz/31.0));
	// Inexpensive plaster bands, painted plinths and subtle brick joints.
	float plinth=1.0-smoothstep(0.48,0.58,UV2.y);
	base=mix(base,base*vec3(0.72,0.77,0.76),plinth*0.44);
	float course=fract(UV2.y/0.24);
	float joint=1.0-smoothstep(0.02,0.10,min(course,1.0-course));
	float brickrow=floor(UV2.y/0.24);
	float brick=fract(UV2.x/0.47+mod(brickrow,2.0)*0.5);
	joint=max(joint,(1.0-smoothstep(0.02,0.06,min(brick,1.0-brick))));
	base=mix(base,base*0.77,joint*0.35*step(0.87,building_variant)*(1.0-step(0.5,architecture)));
	// Low-cost architectural variation without new draw calls.
	if (architecture < 0.5 && building_variant > 0.70) {
		opening *= smoothstep(0.23,0.27,bay.x)*(1.0-smoothstep(0.73,0.77,bay.x));
	}
	// Residential jalis, painted market bays, institutional pilasters and
	// corrugated sheds share the same shader and the existing material groups.
	float detail_fade = 1.0-smoothstep(0.03,0.14,length(fwidth(UV)));
	if (architecture < 0.5 && pattern < 0.5) {
		vec3 limewash = mix(vec3(0.86,0.68,0.53),vec3(1.0,0.89,0.72),building_variant);
		base *= mix(vec3(1.0),limewash,0.65);
		float lattice = step(0.48,abs(fract(bay.x*8.0)-0.5)+abs(fract(bay.y*8.0)-0.5));
		base = mix(base,base*0.69,joint*0.33);
		opening *= 1.0-0.65*lattice*detail_fade*step(0.63,random);
	} else if (architecture < 0.5 && pattern < 1.5) {
		base *= vec3(0.91,0.98,1.05);
		base *= 0.78+0.22*smoothstep(0.0,0.07,bay.y);
		opening *= smoothstep(0.07,0.13,bay.x)*(1.0-smoothstep(0.87,0.93,bay.x));
	} else if (pattern > 1.5 && pattern < 2.5) {
		float pilaster = 1.0-smoothstep(0.075,0.10,min(bay.x,1.0-bay.x));
		base = mix(base*vec3(1.10,0.98,0.85),vec3(0.72,0.61,0.44),pilaster*0.64);
		opening *= 1.0-pilaster;
	} else if (pattern > 2.5 && pattern < 3.5 && UV2.y < 3.0) {
		float slat = smoothstep(0.24,0.39,fract(UV2.y*11.0));
		vec3 painted_steel = mix(vec3(0.29,0.14,0.07),vec3(0.10,0.32,0.29),building_variant);
		base = mix(base,painted_steel*(0.68+0.32*slat*detail_fade),edge*0.86);
		frame *= 0.25;
		opening *= 0.24;
	} else if (pattern > 3.5) {
		base *= mix(1.0,0.70+0.30*smoothstep(0.1,0.47,fract(UV2.x*5.7)),detail_fade);
	}
	float mullion = (1.0-smoothstep(0.010,0.023,abs(bay.x-0.50)))*step(0.21,building_variant);
	float sill = (1.0-smoothstep(0.025,0.045,abs(bay.y-0.265))) * edge;
	float band = 1.0-smoothstep(0.025,0.06,bay.y);
	// Reuse the weathering sample rather than fetching a third wall texture.
	base *= 0.91+weathering*0.15;
	vec3 glass = glass_tint.rgb * (0.62+0.70*bay.y+random*0.16);
	glass = mix(glass,vec3(0.035,0.046,0.050),0.23*step(0.65,random));
	ALBEDO = mix(base,wall_tint.rgb*0.68,frame);
	ALBEDO = mix(ALBEDO,glass,opening*(1.0-mullion));
	ALBEDO = mix(ALBEDO,wall_tint.rgb*0.92,max(sill,band*0.35));
	ALBEDO *= mix(0.67,1.0,smoothstep(0.0,1.4,UV2.y));
	ROUGHNESS = mix(0.87,0.34,opening);
	METALLIC = (architecture > 0.5 && architecture < 1.5 ? 0.28 : 0.08) * opening;
	EMISSION = vec3(1.0,0.57,0.20)*opening*step(0.78,random)*night_amount*0.60;
}
