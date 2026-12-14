shader_type sky;
uniform vec4 zenith : source_color = vec4(0.23,0.47,0.76,1.0);
uniform vec4 horizon : source_color = vec4(0.67,0.77,0.83,1.0);
uniform vec4 cloud_tint : source_color = vec4(0.90,0.94,0.98,1.0);
uniform float cloud_cover : hint_range(0.0,1.0) = 0.42;
uniform float sun_strength = 0.75;
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453);
}
float noise2(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),u.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),u.x),u.y);
}
float cloud_noise(vec2 p) {
	float v=0.52*noise2(p);
	p=p*2.03+vec2(13.1,7.7);
	v+=0.26*noise2(p);
	p=p*2.02+vec2(4.2,9.1);
	v+=0.13*noise2(p);
	p=p*2.04;
	v+=0.065*noise2(p);
	return v;
}
void sky() {
	float height=max(EYEDIR.y,0.0);
	vec3 base=mix(horizon.rgb,zenith.rgb,pow(height,0.46));
	vec2 plane=EYEDIR.xz/(height+0.17)*2.3;
	float n=cloud_noise(plane+vec2(18.6,7.3));
	float cover=smoothstep(0.70-cloud_cover*0.38,0.89-cloud_cover*0.38,n);
	cover*=smoothstep(0.01,0.18,height);
	float softness=0.73+0.27*noise2(plane*1.2+vec2(1.0,3.0));
	COLOR=mix(base,cloud_tint.rgb*softness,cover*0.95);
	if (LIGHT0_ENABLED) {
		float s=max(dot(EYEDIR,LIGHT0_DIRECTION),0.0);
		COLOR+=LIGHT0_COLOR*sun_strength*(pow(s,90.0)*0.15+pow(s,1800.0)*0.75);
	}
	COLOR=mix(COLOR,vec3(0.19,0.18,0.15),smoothstep(0.0,0.2,-EYEDIR.y));
}
