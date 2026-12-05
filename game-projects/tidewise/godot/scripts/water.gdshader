shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep_color : source_color = vec4(0.015, 0.28, 0.63, 1.0);
uniform vec4 top_color : source_color = vec4(0.06, 0.68, 0.89, 1.0);
void vertex() {
	VERTEX.z += sin(VERTEX.x * 0.65 + TIME * 1.8) * 0.10 * UV.y;
}
float cells(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float first = 5.0;
	float second = 5.0;
	for (int x=-1; x<=1; x++) {
		for (int y=-1; y<=1; y++) {
			vec2 offset = vec2(float(x),float(y));
			vec2 seed = cell+offset;
			vec2 jitter = fract(sin(vec2(dot(seed,vec2(127.1,311.7)),dot(seed,vec2(269.5,183.3))))*43758.5453);
			float d = length(offset+jitter-local);
			if (d<first) {second=first;first=d;} else {second=min(second,d);}
		}
	}
	return second-first;
}
void fragment() {
	vec2 uv = UV * vec2(52.0,10.0) + vec2(sin(TIME*0.3)*0.3,TIME*0.35);
	float pattern = 1.0-smoothstep(0.012,0.055,cells(uv));
	float ripples = sin(UV.x*420.0+TIME*2.0+sin(UV.y*40.0))*0.035;
	vec3 water = mix(deep_color.rgb,top_color.rgb,UV.y);
	ALBEDO = mix(water,vec3(0.45,0.88,0.98),pattern*0.22);
	NORMAL = normalize(NORMAL+vec3(ripples,cos(UV.y*55.0-TIME*3.0)*0.07,0.0));
	ROUGHNESS = 0.2;
	SPECULAR = 0.65;
	EMISSION = water*0.12;
}
